`timescale 1ns / 1ps

module mac_unit_tb;
    parameter DATA_WIDTH=8;
    parameter ACC_WIDTH=24;
    
    reg clk,rst_n;
    reg signed [DATA_WIDTH-1:0] weight,activation;
    reg signed [ACC_WIDTH-1:0] acc_in;
    wire signed [ACC_WIDTH-1:0] acc_out;
    
    mac_unit #(
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .weigth(weight), // Keeping your port name spelling
        .activation(activation),
        .acc_in(acc_in),
        .acc_out(acc_out)
    );

    always #5 clk = ~clk;

    initial begin
        // Initialize Inputs
        clk=0;
        rst_n=0;
        weight=0;
        activation=0;
        acc_in=0;
        
        #20 rst_n=1;

        // --- Test Vector 1 (Positive Numbers) ---
        // Expected Math: 5 * 10 + 0 = 50
        @(negedge clk);
        weight = 8'd5;
        activation = 8'd10;
        acc_in = 24'd0;
        
        // Wait 3 clock cycles for pipeline
        @(negedge clk); 
        @(negedge clk);
        @(negedge clk);
        
        #1; // Small delay to evaluate after the clock edge
        if (acc_out == 24'd50)
            $display("PASS: Test 1 (Positive Numbers) - Result: %d", acc_out);
        else
            $display("FAIL: Test 1 - Expected 50, Got %d", acc_out);

        // --- Test Vector 2 (Negative weights/activations) ---
        // Expected Math: -4 * 12 + 50 = 2
        @(negedge clk);
        weight = -8'd4;
        activation = 8'd12;
        acc_in = 24'd50;
        
        // Wait 3 clock cycles for pipeline
        @(negedge clk);
        @(negedge clk);
        @(negedge clk);
        
        #1;
        if (acc_out == 24'd2)
            $display("PASS: Test 2 (Signed Numbers) - Result: %d", acc_out);
        else
            $display("FAIL: Test 2 - Expected 2, Got %d", acc_out);
            
        // Finish simulation
        #20 $finish;
    end  
endmodule