module ahb_master_basic #(
    parameter DATA_W = 32,
    parameter ADDR_W = 32
) (
    input  wire                HCLK,
    input  wire                HRESETn,
    input  wire                HREADY,
    input  wire                HRESP,
    input  wire [DATA_W-1:0]   HRDATA,

    // Simple user/testbench request interface
    input  wire                start_write,
    input  wire                start_read,
    input  wire [ADDR_W-1:0]   req_addr,
    input  wire [DATA_W-1:0]   req_wdata,
    input  wire [2:0]          req_burst,

    // AHB master bus outputs
    output reg  [ADDR_W-1:0]   HADDR,
    output reg                 HWRITE,
    output reg  [2:0]          HSIZE,
    output reg  [2:0]          HBURST,
    output reg  [1:0]          HTRANS,
    output reg  [DATA_W-1:0]   HWDATA,

    // Status back to requester
    output reg                 xfer_done,
    output reg  [DATA_W-1:0]   rdata_out,
    output reg                 error_seen
);
    localparam [1:0] IDLE         = 2'b00;
    localparam [1:0] BUSY         = 2'b01;
    localparam [1:0] NONSEQ       = 2'b10;
    localparam [1:0] SEQ          = 2'b11;

    localparam [2:0] SIZE_WORD    = 3'b010;
    localparam [2:0] BURST_SINGLE = 3'b000;
    localparam [2:0] BURST_WRAP4  = 3'b010;
    localparam [2:0] BURST_INCR4  = 3'b011;

    reg              data_phase_active;
    reg              data_phase_is_write;
    reg [DATA_W-1:0] pending_wdata;
    reg [2:0]        burst_rem;

    always @(posedge HCLK or negedge HRESETn) begin
        if (!HRESETn) begin
            HADDR               <= {ADDR_W{1'b0}};
            HWRITE              <= 1'b0;
            HSIZE               <= SIZE_WORD;
            HBURST              <= BURST_SINGLE;
            HTRANS              <= IDLE;
            HWDATA              <= {DATA_W{1'b0}};
            xfer_done           <= 1'b0;
            rdata_out           <= {DATA_W{1'b0}};
            error_seen          <= 1'b0;
            data_phase_active   <= 1'b0;
            data_phase_is_write <= 1'b0;
            pending_wdata       <= {DATA_W{1'b0}};
            burst_rem           <= 3'd0;
        end else if (HREADY) begin
            xfer_done  <= 1'b0;
            error_seen <= 1'b0;

            // 1. Finish data phase from the previous address phase
            if (data_phase_active) begin
                xfer_done <= 1'b1;
                if (HRESP) begin
                    error_seen <= 1'b1;
                end else if (!data_phase_is_write) begin
                    rdata_out <= HRDATA;
                end
            end

            // 2. Drive data phase outputs if a transfer just entered data phase
            if ((HTRANS == NONSEQ) || (HTRANS == SEQ)) begin
                data_phase_active   <= 1'b1;
                data_phase_is_write <= HWRITE;
                if (HWRITE) begin
                    HWDATA <= pending_wdata;
                end
            end else begin
                data_phase_active   <= 1'b0;
                data_phase_is_write <= 1'b0;
            end

            // 3. Issue next beat of an active burst, or start a new transfer
            if (burst_rem != 3'd0) begin
                HTRANS    <= SEQ;
                burst_rem <= burst_rem - 3'd1;

                if (HBURST == BURST_WRAP4) begin
                    HADDR <= {HADDR[ADDR_W-1:4], (HADDR[3:0] + 4'd4)};
                end else begin
                    HADDR <= HADDR + 32'd4;
                end

                if (HWRITE) begin
                    pending_wdata <= pending_wdata + 32'd1;
                end
            end else if (start_write || start_read) begin
                HADDR         <= req_addr;
                HWRITE        <= start_write ? 1'b1 : 1'b0;
                HSIZE         <= SIZE_WORD;
                HBURST        <= req_burst;
                HTRANS        <= NONSEQ;
                pending_wdata <= req_wdata;
                burst_rem     <= ((req_burst == BURST_INCR4) || (req_burst == BURST_WRAP4)) ? 3'd3 : 3'd0;
            end else begin
                HTRANS        <= IDLE;
            end
        end
    end
endmodule
