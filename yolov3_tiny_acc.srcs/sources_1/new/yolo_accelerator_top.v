`timescale 1ns / 1ps
module yolo_accelerator_top #(
    parameter DATA_WIDTH = 8,
    parameter ACC_WIDTH = 24,
    parameter ND = 16,
    parameter NF = 16,
    parameter XPAR = 3
    )(
    input clk,rst_n,axi_valid,axi_weight_valid,
    input [(ND*DATA_WIDTH)-1:0] axi_weight_data,axi_data,
    output out_valid,
    output [(NF*XPAR*DATA_WIDTH)-1:0] quantized_out_bus
    );
    wire ffu_valid;
    wire [(ND*NF*DATA_WIDTH)-1:0] global_weight_bus;
    wire fru_valid;
    wire [(XPAR*ND*DATA_WIDTH)-1:0] global_activation_bus;
    wire [(NF*XPAR*ACC_WIDTH)-1:0] array_out_bus;
    wire system_run = fru_valid & ffu_valid;
    
    filter_fetch_unit #(
    .DATA_WIDTH(DATA_WIDTH),
    .ND(ND),
    .NF(NF)
    )ffu_inst(
    .clk(clk),.rst_n(rst_n),.axi_weight_valid(axi_weight_valid),
    .axi_weight_data(axi_weight_data),.ffu_valid(ffu_valid),
    .global_weight_bus(global_weight_bus)
    );
    
    feature_map_read_unit #(
    .DATA_WIDTH(DATA_WIDTH),
    .ND(ND),
    .XPAR(XPAR)
    ) fru_inst(
    .clk(clk),.rst_n(rst_n),.axi_valid(axi_valid),
    .axi_data(axi_data),.fru_valid(fru_valid),
    .global_activation_bus(global_activation_bus)
    );
    
    systolic_array #(
    .DATA_WIDTH(DATA_WIDTH),
    .ACC_WIDTH(ACC_WIDTH),
    .ND(ND),.NF(NF),
    .XPAR(XPAR)
    ) array_inst(
    .clk(clk),.rst_n(rst_n),
    .acc_clear(system_run),
    .global_weight_bus(global_weight_bus),
    .global_activation_bus(global_activation_bus),
    .array_out_bus(array_out_bus)
    );
    
    yolo_activation_block #(
    .DATA_WIDTH(DATA_WIDTH),.ACC_WIDTH(ACC_WIDTH),
    .NF(NF),.XPAR(XPAR)
    ) act_inst(
    .clk(clk),.rst_n(rst_n),
    .array_out_bus(array_out_bus),
    .quantized_out_bus(quantized_out_bus)
    );
    // The Systolic Array takes 5 clock cycles to compute its math.
    // The Activation Block takes 1 clock cycle to apply the Leaky ReLU.
    // Total Pipeline Delay = 6 clock cycles.
    reg [5:0] valid_shift_reg;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            valid_shift_reg<=0;
        end else begin
            valid_shift_reg <= {valid_shift_reg[4:0],system_run};
       end
   end
   assign out_valid = valid_shift_reg[5];
endmodule
