`timescale 1ns / 1ps

module systolic_array_tb;

    // --- Parameters ---
    parameter DATA_WIDTH = 8;
    parameter ACC_WIDTH = 24;
    parameter ND = 16;
    parameter XPAR = 3;
    parameter NF = 16; 

    // --- Signals ---
    reg clk;
    reg rst_n;
    reg acc_clear;
    reg [(NF*ND*DATA_WIDTH)-1:0] global_weight_bus;
    reg [(XPAR*ND*DATA_WIDTH)-1:0] global_activation_bus;
    
    wire [(NF*XPAR*ACC_WIDTH)-1:0] array_out_bus;

    // --- Waveform Probes (Watch the wave cascade) ---
    wire signed [ACC_WIDTH-1:0] pe0_pixel0 = array_out_bus[23:0];
    wire signed [ACC_WIDTH-1:0] pe1_pixel0 = array_out_bus[95:72];
    wire signed [ACC_WIDTH-1:0] pe2_pixel0 = array_out_bus[167:144];

    // --- 1D Arrays (Bypasses Vivado XSim memory corruption) ---
    // 16 filters * 16 channels = 256 total weights flattened into one line
    reg signed [DATA_WIDTH-1:0] w_arr [0:(NF*ND)-1]; 
    reg signed [DATA_WIDTH-1:0] act_win0 [0:ND-1];
    reg signed [DATA_WIDTH-1:0] act_win1 [0:ND-1];
    reg signed [DATA_WIDTH-1:0] act_win2 [0:ND-1];

    // --- Dynamic Bus Packing ---
    integer f, d;
    always @(*) begin
        // Pack all 256 weights into the 2048-bit global weight bus
        for (f = 0; f < NF; f = f + 1) begin
            for (d = 0; d < ND; d = d + 1) begin
                global_weight_bus[(f*ND*DATA_WIDTH) + (d*DATA_WIDTH) +: DATA_WIDTH] = w_arr[f*ND + d];
            end
        end
        
        // Pack the 3 image windows into the 384-bit activation bus
        for (d = 0; d < ND; d = d + 1) begin
            global_activation_bus[(d*DATA_WIDTH) +: DATA_WIDTH] = act_win0[d];
            global_activation_bus[(ND*DATA_WIDTH) + (d*DATA_WIDTH) +: DATA_WIDTH] = act_win1[d];
            global_activation_bus[(2*ND*DATA_WIDTH) + (d*DATA_WIDTH) +: DATA_WIDTH] = act_win2[d];
        end
    end

    // --- Instantiate the Array ---
    systolic_array #(
        .DATA_WIDTH(DATA_WIDTH), 
        .ACC_WIDTH(ACC_WIDTH), 
        .ND(ND), 
        .XPAR(XPAR), 
        .NF(NF)
    ) uut (
        .clk(clk), 
        .rst_n(rst_n), 
        .acc_clear(acc_clear),
        .global_weight_bus(global_weight_bus),
        .global_activation_bus(global_activation_bus),
        .array_out_bus(array_out_bus)
    );

    always #5 clk = ~clk; 

    integer i, j;
    initial begin
        // 1. Initialize
        clk = 0; rst_n = 0; acc_clear = 0;
        for(i=0; i<(NF*ND); i=i+1) w_arr[i] = 0;
        for(j=0; j<ND; j=j+1) begin act_win0[j]=0; act_win1[j]=0; act_win2[j]=0; end

        #20 rst_n = 1;

        // 2. Load 16 unique filters
        for(i=0; i<NF; i=i+1) begin
            for(j=0; j<ND; j=j+1) begin
                w_arr[i*ND + j] = i + 1; // PE0 gets 1s, PE1 gets 2s, etc.
            end
        end

        // 3. Fire ONE chunk of image data
        @(negedge clk);
        acc_clear = 1;
        for(j=0; j<ND; j=j+1) begin 
            act_win0[j] = 1; 
            act_win1[j] = 0; 
            act_win2[j] = 0; 
        end

        // 4. Stop feeding data (flush with zeros)
        @(negedge clk);
        acc_clear = 0;
        for(j=0; j<ND; j=j+1) act_win0[j] = 0; 

        // 5. Watch the wave cascade for 15 clock cycles
        for(i=0; i<15; i=i+1) begin
            @(negedge clk);
            $display("Time: %0t | PE 0: %d | PE 1: %d | PE 2: %d", $time, pe0_pixel0, pe1_pixel0, pe2_pixel0);
        end
        
        #20 $finish;
    end
endmodule