`timescale 1ns / 1ps

module yolo_accelerator_top_tb;

    // --- System Parameters ---
    parameter DATA_WIDTH = 8;
    parameter ACC_WIDTH = 24;
    parameter ND = 16;
    parameter NF = 16;
    parameter XPAR = 3;

    // --- Inputs (From Zynq DMA) ---
    reg clk;
    reg rst_n;
    reg axi_valid;
    reg axi_weight_valid;
    reg [(ND*DATA_WIDTH)-1:0] axi_weight_data; // 128-bit filter stream
    reg [(ND*DATA_WIDTH)-1:0] axi_data;        // 128-bit image stream

    // --- Outputs (To Zynq DMA) ---
    wire out_valid;
    wire [(NF*XPAR*DATA_WIDTH)-1:0] quantized_out_bus; // 384-bit finished pixels

    // --- Instantiate the Motherboard ---
    yolo_accelerator_top #(
        .DATA_WIDTH(DATA_WIDTH), .ACC_WIDTH(ACC_WIDTH),
        .ND(ND), .NF(NF), .XPAR(XPAR)
    ) uut (
        .clk(clk), .rst_n(rst_n),
        .axi_valid(axi_valid),
        .axi_weight_valid(axi_weight_valid),
        .axi_weight_data(axi_weight_data),
        .axi_data(axi_data),
        .out_valid(out_valid),
        .quantized_out_bus(quantized_out_bus)
    );

    // --- 100 MHz System Clock ---
    always #5 clk = ~clk;

    // --- Probes for Waveform Readability ---
    // The UUT outputs 48 pixels total (16 PEs * 3 Windows).
    // Let's probe exactly "Window 0" for PE 0, PE 1, and PE 2.
    wire signed [7:0] pe0_win0 = quantized_out_bus[7:0];
    wire signed [7:0] pe1_win0 = quantized_out_bus[31:24]; 
    wire signed [7:0] pe2_win0 = quantized_out_bus[55:48]; 

    integer i;

    initial begin
        // 0. Power On & Reset System
        clk = 0; rst_n = 0;
        axi_valid = 0; axi_weight_valid = 0;
        axi_weight_data = 0; axi_data = 0;

        #20 rst_n = 1;
        #10;

        // ==========================================
        // PHASE 1: Load the Filters (FFU)
        // ==========================================
        // We act like the DMA, streaming 16 chunks of weights.
        // PE0 gets 1s, PE1 gets 2s, PE2 gets 3s, etc.
        for (i = 0; i < NF; i = i + 1) begin
            @(negedge clk);
            axi_weight_valid = 1;
            axi_weight_data = { 16{i[7:0] + 8'h01} }; 
        end
        
        // Lock the weights!
        @(negedge clk);
        axi_weight_valid = 0;
        axi_weight_data = 0;
        #20;

        // ==========================================
        // PHASE 2: Stream the Image Data (FRU)
        // ==========================================
        // We will feed a block of '1's, followed by '-2's to test the Leaky ReLU!
        
        // Load Window 0 (All 1s)
        @(negedge clk);
        axi_valid = 1;
        axi_data = { 16{8'sd1} }; 
        
        // Load Window 1 (All 0s)
        @(negedge clk);
        axi_data = { 16{8'sd0} }; 

        // Load Window 2 (All 0s) -> FRU Locks, Array FIRES!
        @(negedge clk);
        axi_data = { 16{8'sd0} }; 
        
        // Stream a second wave (Negative Image Data)
        @(negedge clk);
        axi_data = { 16{-8'sd2} }; // Expect Leaky ReLU bit-shifting here!
        @(negedge clk);
        axi_data = 0;
        @(negedge clk);
        axi_data = 0;

        // Stop streaming and let the pipeline flush
        @(negedge clk);
        axi_valid = 0;

        #150;
        $finish;
    end

    // --- Automatic Console Verification ---
    always @(posedge clk) begin
        // Only print when the hardware physically asserts the valid flag!
        if (out_valid) begin
            $display("Time: %0t | SYSTEM VALID! | PE 0: %d | PE 1: %d | PE 2: %d", 
                     $time, pe0_win0, pe1_win0, pe2_win0);
        end
    end

endmodule