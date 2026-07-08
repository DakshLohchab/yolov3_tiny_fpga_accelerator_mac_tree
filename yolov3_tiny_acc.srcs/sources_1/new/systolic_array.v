`timescale 1ns / 1ps
module systolic_array#(
    parameter DATA_WIDTH=8,
    parameter ACC_WIDTH=24,
    parameter ND=16,
    parameter XPAR=3,
    parameter NF=16
    )(
    input clk,rst_n,acc_clear,
    input [(NF*ND*DATA_WIDTH)-1:0] global_weight_bus,
    input [(XPAR*ND*DATA_WIDTH)-1:0] global_activation_bus,
    output [(NF*XPAR*ACC_WIDTH)-1:0] array_out_bus
    );
    
    wire [(XPAR*ND*DATA_WIDTH)-1:0] systolic_data_link [0:NF];
    wire systolic_clear_link [0:NF]; 
    
    assign systolic_data_link[0] = global_activation_bus;
    assign systolic_clear_link[0] = acc_clear;
    
    genvar i;
    generate 
        for (i=0;i<NF;i=i+1) begin :pe_array
            wire [(ND*DATA_WIDTH)-1:0] current_pe_weight;
            assign current_pe_weight = global_weight_bus[((i+1)*ND*DATA_WIDTH)-1:i*ND*DATA_WIDTH];
            
            processing_element #(
            .DATA_WIDTH(DATA_WIDTH),.ACC_WIDTH(ACC_WIDTH),.ND(ND),.XPAR(XPAR)
            ) pe_inst (
            .clk(clk),.rst_n(rst_n),
            .weight_bus(current_pe_weight),
            .activation_bus(systolic_data_link[i]),
            .activation_bus_out(systolic_data_link[i+1]),
            .acc_clear(systolic_clear_link[i]),     
            .acc_clear_out(systolic_clear_link[i+1]), 
            .pe_out_bus(array_out_bus[((i+1)*XPAR*ACC_WIDTH)-1:i*XPAR*ACC_WIDTH])
            );
        end
    endgenerate
endmodule