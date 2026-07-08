`timescale 1ns / 1ps
module feature_map_read_unit_tb;
    parameter DATA_WIDTH =8;
    parameter ND = 16;
    parameter XPAR = 3;
    
    reg clk,rst_n,axi_valid;
    reg [(ND*DATA_WIDTH)-1:0] axi_data;
    wire fru_valid;
    wire [(XPAR*ND*DATA_WIDTH)-1:0] global_activation_bus;
    
    feature_map_read_unit #(
        .DATA_WIDTH(DATA_WIDTH),.ND(ND),.XPAR(XPAR)) uut(
        .clk(clk),.rst_n(rst_n),
        .axi_valid(axi_valid),
        .axi_data(axi_data),
        .fru_valid(fru_valid),
        .global_activation_bus(global_activation_bus)
        );
    always #5 clk = ~clk;

    initial begin
        clk = 0;
        rst_n = 0;
        axi_valid = 0;
        axi_data = 0;

        #20 rst_n = 1;
        #10;
        @(negedge clk);
        axi_valid = 1; axi_data = 128'h1111_1111_1111_1111_1111_1111_1111_1111; // Chunk 1
        
        @(negedge clk);
        axi_valid = 1; axi_data = 128'h2222_2222_2222_2222_2222_2222_2222_2222; // Chunk 2
        
        @(negedge clk);
        axi_valid = 1; axi_data = 128'h3333_3333_3333_3333_3333_3333_3333_3333; // Chunk 3 (Pipeline FULL!)
        
        @(negedge clk);
        axi_valid = 1; axi_data = 128'h4444_4444_4444_4444_4444_4444_4444_4444; // Chunk 4 (Sliding window moves)

        // ==========================================
        // TEST 2: The Memory Stall
        // ==========================================
        // The DDR memory is busy and drops the valid signal.
        // We expect fru_valid to instantly drop to 0 to pause the Systolic Array.
        
        @(negedge clk);
        axi_valid = 0; axi_data = 128'h0; // STALL!
        
        @(negedge clk);
        axi_valid = 0; // Still stalled...

        // ==========================================
        // TEST 3: Memory Recovers
        // ==========================================
        // Memory wakes back up and sends the next chunk.
        // Because the pipeline was already filled, fru_valid should instantly go back to 1.
        
        @(negedge clk);
        axi_valid = 1; axi_data = 128'h5555_5555_5555_5555_5555_5555_5555_5555; // Chunk 5
        
        @(negedge clk);
        axi_valid = 0; axi_data = 128'h0; // Stop transmission

        #40 $finish;
    end
endmodule
