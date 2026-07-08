`timescale 1ns / 1ps
module mac_unit#(
parameter DATA_WIDTH = 8, parameter ACC_WIDTH = 24
    )(
    input clk,rst_n,
    input signed [DATA_WIDTH-1:0] weigth,
    input signed [DATA_WIDTH-1:0] activation,
    input signed [ACC_WIDTH-1:0] acc_in,
    output reg signed [ACC_WIDTH-1:0] acc_out
    );
    reg signed [DATA_WIDTH-1:0] weigth_reg;
    reg signed [DATA_WIDTH-1:0] activation_reg;
    reg signed [(2*DATA_WIDTH)-1:0] mult_result;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            weigth_reg <=0;
            activation_reg<=0;
            mult_result<=0;
            acc_out<=0;
            end
        else begin
            weigth_reg <= weigth;
            activation_reg <= activation;
            mult_result <= weigth*activation;
            acc_out <= mult_result+acc_in;
            end
       end
endmodule
