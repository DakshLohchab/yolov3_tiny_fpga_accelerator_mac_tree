`timescale 1ns / 1ps

module processing_element_tb;

    parameter DATA_WIDTH = 8;
    parameter ACC_WIDTH = 24;
    parameter ND = 16;
    parameter XPAR = 3;

    // --- Inputs ---
    reg clk;
    reg rst_n;
    reg acc_clear;
    reg [(ND*DATA_WIDTH)-1:0] weight_bus;
    reg [(XPAR*ND*DATA_WIDTH)-1:0] activation_bus;

    // --- Outputs ---
    wire [(XPAR*ACC_WIDTH)-1:0] pe_out_bus;

    // --- Unpacked Output Wires (For easy reading in the waveform) ---
    wire signed [ACC_WIDTH-1:0] pixel_0 = pe_out_bus[23:0];
    wire signed [ACC_WIDTH-1:0] pixel_1 = pe_out_bus[47:24];
    wire signed [ACC_WIDTH-1:0] pixel_2 = pe_out_bus[71:48];

    // --- Easy-to-read Input Arrays ---
    reg signed [7:0] w_arr [0:15];
    reg signed [7:0] act_win0 [0:15];
    reg signed [7:0] act_win1 [0:15];
    reg signed [7:0] act_win2 [0:15];

    // --- Dynamic Bus Packing ---
    integer i;
    always @(*) begin
        for(i = 0; i < 16; i = i + 1) begin
            weight_bus[i*8 +: 8] = w_arr[i];
            
            // Pack the 3 windows into the 384-bit activation bus
            activation_bus[i*8 +: 8]       = act_win0[i]; // Window 0 (Bits 0-127)
            activation_bus[(128+i*8) +: 8] = act_win1[i]; // Window 1 (Bits 128-255)
            activation_bus[(256+i*8) +: 8] = act_win2[i]; // Window 2 (Bits 256-383)
        end
    end

    // Instantiate the Processing Element
    processing_element #(
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH),
        .ND(ND),
        .XPAR(XPAR)
    ) uut (
        .clk(clk),
        .rst_n(rst_n),
        .acc_clear(acc_clear),
        .weight_bus(weight_bus),
        .activation_bus(activation_bus),
        .pe_out_bus(pe_out_bus)
    );

    always #5 clk = ~clk; // 100 MHz clock

    integer j;
    initial begin
        // Initialize Inputs
        clk = 0;
        rst_n = 0;
        acc_clear = 0;
        
        for (j = 0; j < 16; j = j + 1) begin
            w_arr[j] = 0; act_win0[j] = 0; act_win1[j] = 0; act_win2[j] = 0;
        end

        #20 rst_n = 1;

        // =========================================================
        // CYCLE 1: Send Depth Chunk 1 (Start of a new output pixel)
        // =========================================================
        @(negedge clk);
        acc_clear = 1; // Assert clear to reset accumulators for this new pixel
        
        for (j = 0; j < 16; j = j + 1) begin
            w_arr[j]    = 8'd1; // All 16 weights = 1
            act_win0[j] = 8'd1; // Window 0: 16 * 1 * 1 = 16 expected
            act_win1[j] = 8'd2; // Window 1: 16 * 1 * 2 = 32 expected
            act_win2[j] = 8'd3; // Window 2: 16 * 1 * 3 = 48 expected
        end

        // =========================================================
        // CYCLE 2: Send Depth Chunk 2 (Continuing the plunge)
        // =========================================================
        @(negedge clk);
        acc_clear = 0; // Turn off clear! We want to accumulate now.
        
        for (j = 0; j < 16; j = j + 1) begin
            w_arr[j]    = 8'd1; // Weights still 1
            act_win0[j] = 8'd1; // Window 0 expected total: 16 + 16 = 32
            act_win1[j] = 8'd2; // Window 1 expected total: 32 + 32 = 64
            act_win2[j] = 8'd3; // Window 2 expected total: 48 + 48 = 96
        end

        // =========================================================
        // CYCLE 3: Stop feeding data (Pipeline clearing)
        // =========================================================
        @(negedge clk);
        for (j = 0; j < 16; j = j + 1) begin
            w_arr[j] = 0; act_win0[j] = 0; act_win1[j] = 0; act_win2[j] = 0;
        end

        // Wait for the 5-cycle pipeline delay to finish
        @(negedge clk); 
        @(negedge clk);
        @(negedge clk);
        
        // Check Output of Chunk 1 (Should be 16, 32, 48)
        @(negedge clk);
        $display("--- First Depth Chunk Loaded ---");
        $display("Pixel 0: %d (Expected: 16)", pixel_0);
        $display("Pixel 1: %d (Expected: 32)", pixel_1);
        $display("Pixel 2: %d (Expected: 48)", pixel_2);

        // Check Output of Chunk 1 + Chunk 2 (Should be 32, 64, 96)
        @(negedge clk);
        $display("--- Second Depth Chunk Accumulated ---");
        $display("Pixel 0: %d (Expected: 32)", pixel_0);
        $display("Pixel 1: %d (Expected: 64)", pixel_1);
        $display("Pixel 2: %d (Expected: 96)", pixel_2);

        if (pixel_0 == 32 && pixel_1 == 64 && pixel_2 == 96)
            $display("SUCCESS: PE Temporal Accumulation Works Perfectly!");
        else
            $display("ERROR: Accumulation Failed.");

        #20 $finish;
    end
endmodule