`timescale 1ns / 1ps
module tb_LUI;
    reg clk = 0;
    reg rst = 1;
    wire [15:0] led;
    TopLevelProcessor #(.SIM_BYPASS_CLK_DIV(1), .SIM_FAST_DELAY(1))
        dut (.clk(clk), .rst(rst), .sw(16'b0), .led(led));
    always #5 clk = ~clk;

    reg [31:0] rom [0:15];
    wire [31:0] pc = dut.pc;
    wire [31:0] instruction = rom[pc[5:2]];
    wire [31:0] imm = dut.imm;
    wire [31:0] alu_result = dut.ALUResult;
    wire [31:0] write_data = dut.writeData;

    integer i;
    initial begin
        for (i=0; i<16; i=i+1) rom[i] = 32'h00000013; // NOP
        rom[0] = 32'h812345B7; // lui x11, 0x81234
        rom[1] = 32'h0000006F; // jal x0, 0 (hold here)
        force dut.instruction = instruction;
        repeat (2) @(posedge clk);
        @(negedge clk); rst = 0;
        repeat (4) @(posedge clk);
        #1;
        if (dut.m6.regs[11] !== 32'h81234000)
            $fatal(1, "LUI FAIL: x11=%h", dut.m6.regs[11]);
        $display("LUI PASS: x11 = %h", dut.m6.regs[11]);
        $display("Expected: PC 0 executes LUI; x11=81234000; next PC=4");
    end
endmodule
