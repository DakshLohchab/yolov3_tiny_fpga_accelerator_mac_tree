`timescale 1ns / 1ps
module leaky_relu_quantizer #(
    parameter DATA_WIDTH=8,
    parameter ACC_WIDTH=24
    )(
    input clk,rst_n,
    input signed [ACC_WIDTH-1:0] din,
    output reg signed [DATA_WIDTH-1:0] dout
    );
    wire signed [ACC_WIDTH-1:0] relu_out;
    assign relu_out = (din>0) ? din:(din>>>3);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dout<=0;
        end else begin 
            if (relu_out >24'sd127) begin
                dout <=8'sd127;
            end else if (relu_out < -24'sd128) begin
                dout <= -8'sd128;
            end
            else begin
                dout <= relu_out[DATA_WIDTH-1:0];
            end
        end
   end
endmodule
