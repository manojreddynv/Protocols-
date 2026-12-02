module ahb_read_response_mux #(
    parameter DATA_W = 32
) (
    input  wire                HCLK,
    input  wire                HRESETn,
    input  wire                HREADY,
    input  wire                HSEL_1,
    input  wire                HSEL_2,
    input  wire [DATA_W-1:0]   HRDATA_1,
    input  wire                HREADYOUT_1,
    input  wire                HRESP_1,
    input  wire [DATA_W-1:0]   HRDATA_2,
    input  wire                HREADYOUT_2,
    input  wire                HRESP_2,
    output reg  [DATA_W-1:0]   HRDATA,
    output reg                 HREADY_OUT_BUS,
    output reg                 HRESP
);
    reg [1:0] active_slave_sel;

    always @(posedge HCLK or negedge HRESETn) begin
        if (!HRESETn) begin
            active_slave_sel <= 2'b00;
        end else if (HREADY) begin
            active_slave_sel <= {HSEL_2, HSEL_1};
        end
    end

    always @(*) begin
        case (active_slave_sel)
            2'b01: begin
                HRDATA         = HRDATA_1;
                HREADY_OUT_BUS = HREADYOUT_1;
                HRESP          = HRESP_1;
            end
            2'b10: begin
                HRDATA         = HRDATA_2;
                HREADY_OUT_BUS = HREADYOUT_2;
                HRESP          = HRESP_2;
            end
            default: begin
                HRDATA         = {DATA_W{1'b0}};
                HREADY_OUT_BUS = 1'b1;
                HRESP          = 1'b0;
            end
        endcase
    end
endmodule
