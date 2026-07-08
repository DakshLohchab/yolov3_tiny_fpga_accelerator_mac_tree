`timescale 1ns / 1ps
module filter_fetch_unit #(
    parameter DATA_WIDTH =8,
    parameter ND = 16,
    parameter NF = 16
    )(
    input clk,rst_n,
    input axi_weight_valid,
    input [(ND*DATA_WIDTH)-1:0] axi_weight_data,
    output reg ffu_valid,
    output [(NF*ND*DATA_WIDTH)-1:0] global_weight_bus
    );
    reg [(ND*DATA_WIDTH)-1:0] weight_buffer [0:NF-1];
    reg [4:0] load_counter;
    integer i; 
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i=0;i<NF;i=i+1) begin 
                weight_buffer[i] <=0;
             end
            load_counter <=0;
            ffu_valid <=0;
        end else if (axi_weight_valid && !ffu_valid) begin
            weight_buffer[load_counter] <= axi_weight_data;
            if (load_counter==(NF-1))begin  
                ffu_valid<=1;
            end else begin
                load_counter <= load_counter+1;
            end
        end
    end
    genvar j;
    generate 
        for (j=0;j<NF;j=j+1)begin:flatten_weights
            assign global_weight_bus[((j+1)*ND*DATA_WIDTH)-1:j*DATA_WIDTH*ND]=weight_buffer[j];
         end
    endgenerate         
endmodule
