`timescale 1ns / 1ps
module pipelined_mac_tree_16#(
    parameter DATA_WIDTH = 8,
    parameter ACC_WIDTH = 24,
    parameter ND = 16
    )(
    input clk,rst_n,
    input [(ND*DATA_WIDTH)-1:0] weight_bus,activation_bus,
    output reg signed [ACC_WIDTH-1:0] partial_sum    
    );
    // Internal arrays to unpack the flattened buses for easy reading
    wire signed [DATA_WIDTH-1:0] w [0:ND-1];
    wire signed [DATA_WIDTH-1:0] a [0:ND-1];
    genvar i; 
    generate
        for (i=0;i<ND;i=i+1) begin:unpack
            assign w[i] = weight_bus[((i+1)*DATA_WIDTH)-1:i*DATA_WIDTH];
            assign a[i] = activation_bus[((i+1)*DATA_WIDTH)-1:i*DATA_WIDTH];
        end
    endgenerate
    (* use_dsp = "yes" *) reg signed [15:0] m [0:15];
    reg signed [16:0] add_lvl1[0:7];
    reg signed [17:0] add_lvl2[0:3];
    reg signed [18:0] add_lvl3[0:1];
    
    integer j;
    always @(posedge clk or negedge rst_n)begin
        if (!rst_n) begin
            for (j=0;j<16;j=j+1) m[j]<=0;
            for (j=0;j<8;j=j+1) add_lvl1[j]<=0;
            for (j=0;j<4;j=j+1) add_lvl2[j]<=0;
            for (j=0;j<2;j=j+1) add_lvl3[j]<=0;   
            partial_sum<=0;      
        end else begin
            for (j=0;j<16;j=j+1) begin
                m[j]<=w[j]*a[j];
                end
            for (j=0;j<8;j=j+1)begin 
                add_lvl1[j]<=m[2*j]+m[2*j+1];
            end
            for (j=0;j<4;j=j+1)begin 
                add_lvl2[j]<=add_lvl1[2*j]+add_lvl1[2*j+1];
            end
            for (j=0;j<2;j=j+1)begin 
                add_lvl3[j]<=add_lvl2[2*j]+add_lvl2[2*j+1];
            end
            partial_sum<=add_lvl3[0]+add_lvl3[1];     
            end        
       end  
endmodule
