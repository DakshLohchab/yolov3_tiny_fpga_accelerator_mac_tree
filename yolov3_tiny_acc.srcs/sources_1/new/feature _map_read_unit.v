`timescale 1ns / 1ps
module feature_map_read_unit #(
    parameter DATA_WIDTH = 8,
    parameter ND = 16,
    parameter XPAR = 3    
    )(
    input clk,rst_n,axi_valid,
    input [(ND*DATA_WIDTH)-1:0] axi_data,
    output reg fru_valid,
    output [(XPAR*ND*DATA_WIDTH)-1:0] global_activation_bus
    );
    reg [(ND*DATA_WIDTH)-1:0] shift_reg [0:XPAR-1];
    reg [1:0] fill_count;
    integer i; 
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0;i<XPAR;i = i+1) begin
                shift_reg[i] <=0;
            end
            fill_count <=0;
            fru_valid <=0;
       end else if (axi_valid) begin
            shift_reg[0] <=axi_data;
            shift_reg[1] <= shift_reg[0];
            shift_reg[2] <= shift_reg[1];
            
            if (fill_count <2'd2) begin
                fill_count<=fill_count+1;
                fru_valid<=0;
            end else begin
                fru_valid <=1;
                end
       end else begin
            fru_valid <=0;
       end
  end  
  assign global_activation_bus = {shift_reg[2],shift_reg[1],shift_reg[0]};             
endmodule
