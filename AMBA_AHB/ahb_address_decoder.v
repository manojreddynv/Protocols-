module ahb_address_decoder #(
    parameter ADDR_W = 32
) (
    input  wire [ADDR_W-1:0] HADDR,
    output reg               HSEL_1,
    output reg               HSEL_2
);
    always @(*) begin
        HSEL_1 = 1'b0;
        HSEL_2 = 1'b0;

        case (HADDR[31:28])
            4'h0: HSEL_1 = 1'b1;
            4'h1: HSEL_2 = 1'b1;
            default: ;
        endcase
    end
endmodule
