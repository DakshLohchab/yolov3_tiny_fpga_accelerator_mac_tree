`timescale 1ns / 1ps
module processing_element #(
    parameter DATA_WIDTH = 8,
    parameter ACC_WIDTH = 24,
    parameter ND = 16,
    parameter XPAR = 3
    )(
    input clk,rst_n,acc_clear,
    input [(ND*DATA_WIDTH)-1:0] weight_bus,
    input [(XPAR*ND*DATA_WIDTH)-1:0] activation_bus,
    output [(XPAR*ACC_WIDTH)-1:0] pe_out_bus,
    output reg [(XPAR*ND*DATA_WIDTH)-1:0] activation_bus_out,
    output reg acc_clear_out 
    );
    
    reg [4:0] acc_clear_delay;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) acc_clear_delay<=0;
        else acc_clear_delay <= {acc_clear_delay[3:0],acc_clear};
    end
    wire synch_acc_clear = acc_clear_delay[4];
    
    wire signed [ACC_WIDTH-1:0] tree_out [0:XPAR-1];
    reg signed [ACC_WIDTH-1:0] temporal_acc [0:XPAR-1];
    
    genvar i; 
    generate 
        for (i=0;i<XPAR;i=i+1) begin
            wire [(ND*DATA_WIDTH)-1:0] current_act_window;
            assign current_act_window = activation_bus[((i+1)*ND*DATA_WIDTH)-1:i*ND*DATA_WIDTH];
            pipelined_mac_tree_16 #(
                .DATA_WIDTH(DATA_WIDTH),.ACC_WIDTH(ACC_WIDTH),.ND(ND)) mac_tree_inst(
                .clk(clk),.rst_n(rst_n),.weight_bus(weight_bus),.activation_bus(current_act_window),
                .partial_sum(tree_out[i])
            );
            always @(posedge clk or negedge rst_n) begin
                if (!rst_n) begin
                    temporal_acc[i]<=0;
                end else begin  
                    if (synch_acc_clear) begin
                        temporal_acc[i]<=tree_out[i];
                    end else begin
                        temporal_acc[i]<=temporal_acc[i]+tree_out[i];
                    end
                end
            end 
            assign pe_out_bus[((i+1)*ACC_WIDTH)-1:i*ACC_WIDTH] = temporal_acc[i];
        end
   endgenerate
   
   always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            activation_bus_out <= 0;
            acc_clear_out <= 0;
        end else begin
            activation_bus_out <= activation_bus;
            acc_clear_out <= acc_clear; 
        end
    end
endmodule