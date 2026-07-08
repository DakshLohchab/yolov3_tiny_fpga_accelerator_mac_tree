`timescale 1ns / 1ps
module yolo_activation_block #(
    parameter DATA_WIDTH =8,
    parameter ACC_WIDTH = 24,
    parameter NF = 16,
    parameter XPAR = 3
    )(
    input clk,rst_n,
    input [(NF*XPAR*ACC_WIDTH)-1:0] array_out_bus,
    output [(NF*XPAR*DATA_WIDTH)-1:0] quantized_out_bus
    );
    localparam TOTAL_PIXELS = NF*XPAR;
    genvar i; 
    generate 
        for (i=0;i<TOTAL_PIXELS;i=i+1) begin
            wire signed [ACC_WIDTH-1:0] current_raw_pixel;
            assign current_raw_pixel = array_out_bus[((i+1)*ACC_WIDTH)-1:i*ACC_WIDTH];
            leaky_relu_quantizer #(
                .ACC_WIDTH(ACC_WIDTH),
                .DATA_WIDTH(DATA_WIDTH)
            ) lr_inst (
                .clk(clk),
                .rst_n(rst_n),
                .din(current_raw_pixel),
                .dout(quantized_out_bus[((i+1)*DATA_WIDTH)-1 : i*DATA_WIDTH])
            );
        end 
   endgenerate
            
endmodule
