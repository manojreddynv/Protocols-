`timescale 1ns/1ps

module tb_ahb_top;
    localparam DATA_W = 32;
    localparam ADDR_W = 32;
    localparam DEPTH  = 256;

    reg               HCLK;
    reg               HRESETn;
    reg               start_write;
    reg               start_read;
    reg  [ADDR_W-1:0] req_addr;
    reg  [DATA_W-1:0] req_wdata;
    reg  [2:0]        req_burst;

    wire              xfer_done;
    wire [DATA_W-1:0] rdata_out;
    wire              error_seen;

    ahb_top #(
        .DATA_W(DATA_W),
        .ADDR_W(ADDR_W),
        .DEPTH(DEPTH)
    ) dut (
        .HCLK(HCLK),
        .HRESETn(HRESETn),
        .start_write(start_write),
        .start_read(start_read),
        .req_addr(req_addr),
        .req_wdata(req_wdata),
        .req_burst(req_burst),
        .xfer_done(xfer_done),
        .rdata_out(rdata_out),
        .error_seen(error_seen)
    );

    // 10 ns clock
    initial begin
        HCLK = 1'b0;
        forever #5 HCLK = ~HCLK;
    end

    // Task to issue one single write transfer
    task do_write(input [ADDR_W-1:0] addr, input [DATA_W-1:0] wdata);
        begin
            @(posedge HCLK);
            req_addr    <= addr;
            req_wdata   <= wdata;
            req_burst   <= 3'b000;
            start_write <= 1'b1;
            start_read  <= 1'b0;

            @(posedge HCLK);
            start_write <= 1'b0;

            wait (xfer_done == 1'b1);
            @(posedge HCLK);
        end
    endtask

    // Task to issue one single read transfer and check expected data
    task do_read(input [ADDR_W-1:0] addr, input [DATA_W-1:0] exp_data);
        begin
            @(posedge HCLK);
            req_addr    <= addr;
            req_wdata   <= {DATA_W{1'b0}};
            req_burst   <= 3'b000;
            start_read  <= 1'b1;
            start_write <= 1'b0;

            @(posedge HCLK);
            start_read <= 1'b0;

            wait (xfer_done == 1'b1);
            if (rdata_out === exp_data && !error_seen) begin
                $display("[PASS] Read @ 0x%08h -> got 0x%08h", addr, rdata_out);
            end else begin
                $display("[FAIL] Read @ 0x%08h -> got 0x%08h (err=%b), expected 0x%08h",
                         addr, rdata_out, error_seen, exp_data);
            end
            @(posedge HCLK);
        end
    endtask

    // Task to issue a 4-beat burst (INCR4 = 3'b011, WRAP4 = 3'b010)
    task do_burst(input is_write, input [2:0] btype, input [ADDR_W-1:0] addr, input [DATA_W-1:0] start_wdata);
        integer i;
        begin
            @(posedge HCLK);
            req_addr    <= addr;
            req_wdata   <= start_wdata;
            req_burst   <= btype;
            start_write <= is_write;
            start_read  <= ~is_write;

            @(posedge HCLK);
            start_write <= 1'b0;
            start_read  <= 1'b0;

            for (i = 0; i < 4; i = i + 1) begin
                wait (xfer_done == 1'b1);
                if (!is_write) begin
                    $display("[BURST READ] beat %0d -> got 0x%08h (err=%b)", i, rdata_out, error_seen);
                end
                @(posedge HCLK);
            end
        end
    endtask

    initial begin
        $dumpfile("ahb_top.vcd");
        $dumpvars(0, tb_ahb_top);

        HRESETn     = 1'b0;
        start_write = 1'b0;
        start_read  = 1'b0;
        req_addr    = {ADDR_W{1'b0}};
        req_wdata   = {DATA_W{1'b0}};
        req_burst   = 3'b000;

        repeat (3) @(posedge HCLK);
        HRESETn = 1'b1;
        repeat (2) @(posedge HCLK);

        // 1. Single Write & Read on Slave 1 (0 wait states)
        do_write(32'h0000_0004, 32'hA5A5_1111);
        do_read (32'h0000_0004, 32'hA5A5_1111);

        // 2. Single Write & Read on Slave 2 (2 wait states)
        do_write(32'h1000_0008, 32'h5A5A_2222);
        do_read (32'h1000_0008, 32'h5A5A_2222);

        // 3. Out-of-Range ERROR on Slave 1 (0x0000_0400 > 0x3FF)
        @(posedge HCLK);
        req_addr    <= 32'h0000_0400;
        req_wdata   <= 32'hDEAD_BEEF;
        req_burst   <= 3'b000;
        start_write <= 1'b1;
        @(posedge HCLK);
        start_write <= 1'b0;
        wait (xfer_done == 1'b1);
        if (error_seen)
            $display("[PASS] Out-of-range @ 0x00000400 triggered ERROR");
        else
            $display("[FAIL] Out-of-range @ 0x00000400 did NOT trigger ERROR");
        @(posedge HCLK);

        // 4. INCR4 Burst Write & Read on Slave 1 (0x10 -> 0x14 -> 0x18 -> 0x1C)
        do_burst(1'b1, 3'b011, 32'h0000_0010, 32'h1111_0000);
        do_burst(1'b0, 3'b011, 32'h0000_0010, 32'h0);

        // 5. WRAP4 Burst Write & Read on Slave 1 (0x28 -> 0x2C -> 0x20 -> 0x24)
        do_burst(1'b1, 3'b010, 32'h0000_0028, 32'h2222_0000);
        do_burst(1'b0, 3'b010, 32'h0000_0028, 32'h0);

        repeat (4) @(posedge HCLK);
        $finish;
    end
endmodule
