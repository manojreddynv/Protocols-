module ahb_memory_slave #(
    parameter DATA_W      = 32,
    parameter ADDR_W      = 32,
    parameter DEPTH       = 256,
    parameter WAIT_STATES = 0
) (
    input  wire                HCLK,
    input  wire                HRESETn,
    input  wire                HSEL,
    input  wire                HREADY,
    input  wire [1:0]          HTRANS,
    input  wire                HWRITE,
    input  wire [ADDR_W-1:0]   HADDR,
    input  wire [DATA_W-1:0]   HWDATA,
    output reg  [DATA_W-1:0]   HRDATA,
    output wire                HREADYOUT,
    output wire                HRESP
);
    localparam [1:0] IDLE     = 2'b00;
    localparam [1:0] BUSY     = 2'b01;
    localparam [1:0] NONSEQ   = 2'b10;
    localparam [1:0] SEQ      = 2'b11;

    localparam [1:0] ERR_IDLE = 2'b00;
    localparam [1:0] ERR_CYC1 = 2'b01;
    localparam [1:0] ERR_CYC2 = 2'b10;

    reg [DATA_W-1:0] mem [0:DEPTH-1];

    reg              data_phase_valid;
    reg              data_phase_sel;
    reg              data_phase_write;
    reg [ADDR_W-1:0] data_phase_addr;
    reg [3:0]        wait_cnt;
    reg [1:0]        err_state;

    // 256 words = 1024 bytes (0x000 to 0x3FF). Any bit in [27:10] means out of range.
    wire addr_out_of_range = (HADDR[27:10] != 18'd0);
    wire real_trans        = (HTRANS == NONSEQ) || (HTRANS == SEQ);
    wire new_addr_valid    = HSEL && HREADY && real_trans;

    assign HREADYOUT = (wait_cnt == 4'd0) && (err_state != ERR_CYC1);
    assign HRESP     = (err_state == ERR_CYC1) || (err_state == ERR_CYC2);

    always @(posedge HCLK or negedge HRESETn) begin
        if (!HRESETn) begin
            data_phase_valid <= 1'b0;
            data_phase_write <= 1'b0;
            data_phase_sel   <= 1'b0;
            wait_cnt         <= 4'd0;
            err_state        <= ERR_IDLE;
            data_phase_addr  <= {ADDR_W{1'b0}};
            HRDATA           <= {DATA_W{1'b0}};
        end else if (HREADY) begin
            if (data_phase_valid && data_phase_sel && data_phase_write) begin
                mem[data_phase_addr[9:2]] <= HWDATA;
            end

            if (new_addr_valid && addr_out_of_range) begin
                data_phase_valid <= 1'b0;
                data_phase_sel   <= 1'b0;
                data_phase_write <= 1'b0;
                wait_cnt         <= 4'd0;
                err_state        <= ERR_CYC1;
            end else begin
                err_state        <= ERR_IDLE;
                data_phase_valid <= new_addr_valid;
                data_phase_sel   <= new_addr_valid;

                if (new_addr_valid) begin
                    data_phase_write <= HWRITE;
                    data_phase_addr  <= HADDR;
                    wait_cnt         <= WAIT_STATES;
                    if (!HWRITE) begin
                        HRDATA <= mem[HADDR[9:2]];
                    end
                end else begin
                    data_phase_write <= 1'b0;
                end
            end
        end else if (wait_cnt != 4'd0) begin
            wait_cnt <= wait_cnt - 4'd1;
        end else if (err_state == ERR_CYC1) begin
            err_state <= ERR_CYC2;
        end
    end
endmodule
