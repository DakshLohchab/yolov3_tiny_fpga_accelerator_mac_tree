`timescale 1ns / 1ps

module filter_fetch_unit_tb;

    // --- Parameters ---
    parameter DATA_WIDTH = 8;
    parameter ND = 16;
    parameter NF = 16;

    // --- Inputs ---
    reg clk;
    reg rst_n;
    reg axi_weight_valid;
    reg [(ND*DATA_WIDTH)-1:0] axi_weight_data; // 128-bit chunk

    // --- Outputs ---
    wire ffu_valid;
    wire [(NF*ND*DATA_WIDTH)-1:0] global_weight_bus; // 2048-bit massive bus

    // --- Instantiate the FFU ---
    filter_fetch_unit #(
        .DATA_WIDTH(DATA_WIDTH),
        .ND(ND),
        .NF(NF)
    ) uut (
        .clk(clk),
        .rst_n(rst_n),
        .axi_weight_valid(axi_weight_valid),
        .axi_weight_data(axi_weight_data),
        .ffu_valid(ffu_valid),
        .global_weight_bus(global_weight_bus)
    );

    // 100 MHz Clock Generation
    always #5 clk = ~clk;

    integer i;
    initial begin
        // 1. Initialize Inputs
        clk = 0;
        rst_n = 0;
        axi_weight_valid = 0;
        axi_weight_data = 0;

        #20 rst_n = 1;
        #10;

        // ==========================================
        // TEST 1: Normal 16-Cycle Load
        // ==========================================
        // We will feed 16 distinct 128-bit chunks to the FFU.
        for (i = 0; i < NF; i = i + 1) begin
            @(negedge clk);
            axi_weight_valid = 1;
            
            // This copies the value of (i+1) exactly 16 times to fill 128 bits.
            // Result: Chunk 0 = 010101..., Chunk 1 = 020202..., Chunk 15 = 101010...
            axi_weight_data = { 16{i[7:0] + 8'h01} }; 
        end
        
        // ==========================================
        // TEST 2: The Lock-Out Test
        // ==========================================
        // Stop sending valid data for a cycle
        @(negedge clk);
        axi_weight_valid = 0;
        axi_weight_data = 0;
        
        // Try to sneak a 17th chunk into the buffer!
        // Because ffu_valid should be 1 now, the FFU MUST ignore this.
        @(negedge clk);
        axi_weight_valid = 1;
        axi_weight_data = 128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF;
        
        // Stop the memory entirely
        @(negedge clk);
        axi_weight_valid = 0;

        // Wait a few cycles to observe the locked bus
        #50;
        $finish;
    end
endmodule