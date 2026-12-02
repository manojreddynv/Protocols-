module ahb_top #(
    parameter DATA_W = 32,
    parameter ADDR_W = 32,
    parameter DEPTH  = 256
) (
    input  wire                HCLK,
    input  wire                HRESETn,

    // Simple trigger interface from testbench/user logic
    input  wire                start_write,
    input  wire                start_read,
    input  wire [ADDR_W-1:0]   req_addr,
    input  wire [DATA_W-1:0]   req_wdata,
    input  wire [2:0]          req_burst,

    // Status back to testbench/user logic
    output wire                xfer_done,
    output wire [DATA_W-1:0]   rdata_out,
    output wire                error_seen
);
    // Shared AHB bus wires
    wire [ADDR_W-1:0] HADDR;
    wire              HWRITE;
    wire [2:0]        HSIZE;
    wire [2:0]        HBURST;
    wire [1:0]        HTRANS;
    wire [DATA_W-1:0] HWDATA;
    wire [DATA_W-1:0] HRDATA;
    wire              HREADY;
    wire              HRESP;

    // Decoder select lines
    wire              HSEL_1;
    wire              HSEL_2;

    // Per-slave response signals
    wire [DATA_W-1:0] HRDATA_1;
    wire              HREADYOUT_1;
    wire              HRESP_1;

    wire [DATA_W-1:0] HRDATA_2;
    wire              HREADYOUT_2;
    wire              HRESP_2;

    ahb_master_basic #(
        .DATA_W(DATA_W),
        .ADDR_W(ADDR_W)
    ) u_master (
        .HCLK(HCLK),
        .HRESETn(HRESETn),
        .HREADY(HREADY),
        .HRESP(HRESP),
        .HRDATA(HRDATA),
        .start_write(start_write),
        .start_read(start_read),
        .req_addr(req_addr),
        .req_wdata(req_wdata),
        .req_burst(req_burst),
        .HADDR(HADDR),
        .HWRITE(HWRITE),
        .HSIZE(HSIZE),
        .HBURST(HBURST),
        .HTRANS(HTRANS),
        .HWDATA(HWDATA),
        .xfer_done(xfer_done),
        .rdata_out(rdata_out),
        .error_seen(error_seen)
    );

    ahb_address_decoder #(
        .ADDR_W(ADDR_W)
    ) u_decoder (
        .HADDR(HADDR),
        .HSEL_1(HSEL_1),
        .HSEL_2(HSEL_2)
    );

    ahb_memory_slave #(
        .DATA_W(DATA_W),
        .ADDR_W(ADDR_W),
        .DEPTH(DEPTH),
        .WAIT_STATES(0)
    ) u_slave_1 (
        .HCLK(HCLK),
        .HRESETn(HRESETn),
        .HSEL(HSEL_1),
        .HREADY(HREADY),
        .HTRANS(HTRANS),
        .HWRITE(HWRITE),
        .HADDR(HADDR),
        .HWDATA(HWDATA),
        .HRDATA(HRDATA_1),
        .HREADYOUT(HREADYOUT_1),
        .HRESP(HRESP_1)
    );

    ahb_memory_slave #(
        .DATA_W(DATA_W),
        .ADDR_W(ADDR_W),
        .DEPTH(DEPTH),
        .WAIT_STATES(2)
    ) u_slave_2 (
        .HCLK(HCLK),
        .HRESETn(HRESETn),
        .HSEL(HSEL_2),
        .HREADY(HREADY),
        .HTRANS(HTRANS),
        .HWRITE(HWRITE),
        .HADDR(HADDR),
        .HWDATA(HWDATA),
        .HRDATA(HRDATA_2),
        .HREADYOUT(HREADYOUT_2),
        .HRESP(HRESP_2)
    );

    ahb_read_response_mux #(
        .DATA_W(DATA_W)
    ) u_mux (
        .HCLK(HCLK),
        .HRESETn(HRESETn),
        .HREADY(HREADY),
        .HSEL_1(HSEL_1),
        .HSEL_2(HSEL_2),
        .HRDATA_1(HRDATA_1),
        .HREADYOUT_1(HREADYOUT_1),
        .HRESP_1(HRESP_1),
        .HRDATA_2(HRDATA_2),
        .HREADYOUT_2(HREADYOUT_2),
        .HRESP_2(HRESP_2),
        .HRDATA(HRDATA),
        .HREADY_OUT_BUS(HREADY),
        .HRESP(HRESP)
    );
endmodule
