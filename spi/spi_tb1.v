// Code your testbench here
// or browse Examples
// =====================================================================
// Testbench for SPI Master - Mode 0 (CPOL = 0, CPHA = 0)
//   - Simulates a full-duplex SPI Slave sending 0x3C while Master sends 0xA5
//   - Verifies Mode 0 timing (sample on posedge SCLK, shift on negedge SCLK)
// =====================================================================
`timescale 1ns / 1ps

module spi_tb;

    parameter DATA_WIDTH = 8;
    parameter CLK_DIV    = 50;
    parameter CNT_WIDTH  = 6;
    parameter CLK_PERIOD = 10; // 100 MHz system clock => 10 ns period

    // Testbench Signals
    reg                   clk;
    reg                   rst_n;
    reg                   start;
    reg  [DATA_WIDTH-1:0] tx_data;
    wire [DATA_WIDTH-1:0] rx_data;
    wire                  busy;
    wire                  done;

    // SPI Interface Signals
    wire                  sclk;
    wire                  mosi;
    reg                   miso;
    wire                  cs_n;

    // Simulated SPI Slave Registers
    reg  [DATA_WIDTH-1:0] slave_tx_data;
    reg  [DATA_WIDTH-1:0] slave_rx_data;

    // Instantiate Unit Under Test (UUT)
    spi_master #(
        .DATA_WIDTH(DATA_WIDTH),
        .CLK_DIV(CLK_DIV),
        .CNT_WIDTH(CNT_WIDTH)
    ) uut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .tx_data(tx_data),
        .rx_data(rx_data),
        .busy(busy),
        .done(done),
        .sclk(sclk),
        .mosi(mosi),
        .miso(miso),
        .cs_n(cs_n)
    );

    // Waveform Dump
    initial begin
        $dumpfile("spi_tb.vcd");
        $dumpvars(0, spi_tb);
    end

    // System Clock Generation (100 MHz)
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // ---- Simulated SPI Slave Behavior (Mode 0) ----

    // Pre-load slave TX byte and drive MSB immediately when selected
    always @(negedge cs_n) begin
        slave_tx_data <= 8'h3C;
        miso          <= 1'b0; // MSB of 8'h3C (0011_1100) is 0
    end

    // Sample MOSI from Master on rising edge of SCLK
    always @(posedge sclk) begin
        if (!cs_n)
            slave_rx_data <= {slave_rx_data[DATA_WIDTH-2:0], mosi};
    end

    // Shift next MISO bit out on falling edge of SCLK
    always @(negedge sclk) begin
        if (!cs_n) begin
            slave_tx_data <= {slave_tx_data[DATA_WIDTH-2:0], 1'b0};
            miso          <= slave_tx_data[DATA_WIDTH-2];
        end
    end

    // ---- Test Sequence ----
    initial begin
        // Initialize Inputs
        rst_n         = 1'b0;
        start         = 1'b0;
        tx_data       = {DATA_WIDTH{1'b0}};
        miso          = 1'b0;
        slave_tx_data = {DATA_WIDTH{1'b0}};
        slave_rx_data = {DATA_WIDTH{1'b0}};

        // Apply Synchronous Reset for 5 clock cycles
        repeat (5) @(posedge clk);
        rst_n = 1'b1;
        repeat (5) @(posedge clk);

        // Start Full-Duplex Transaction #1
        $display("[%0t ns] Starting SPI Transfer #1: Master TX = 0xA5, Slave TX = 0x3C", $time);
        @(posedge clk);
        tx_data <= 8'hA5;
        start   <= 1'b1;
        @(posedge clk);
        start   <= 1'b0;

        // Wait until transfer completes
        @(posedge done);
        @(posedge clk);

        $display("[%0t ns] Transfer #1 Complete!", $time);
        $display("  Master Sent     : 0xA5 | Slave Received  : 0x%02X", slave_rx_data);
        $display("  Slave Sent      : 0x3C | Master Received : 0x%02X", rx_data);

        // Self-Check Verification
        if (slave_rx_data === 8'hA5 && rx_data === 8'h3C)
            $display("RESULT: PASS - Full-duplex data matched!");
        else
            $display("RESULT: FAIL - Data mismatch detected!");

        repeat (20) @(posedge clk);
        $display("[%0t ns] Simulation Finished.", $time);
        $finish;
    end

endmodule
