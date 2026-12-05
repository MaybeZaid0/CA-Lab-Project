`timescale 1ns / 1ps
module tb_ORI;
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
        for (i=0; i<16; i=i+1) rom[i] = 32'h00000013;
        rom[0] = 32'h812345B7; // lui x11, 0x81234
        rom[1] = 32'h3215E613; // ori x12, x11, 0x321
        rom[2] = 32'hFF066613; // ori x12, x12, -16
        rom[3] = 32'h0000006F; // jal x0, 0
        force dut.instruction = instruction;
        repeat (2) @(posedge clk);
        @(negedge clk); rst = 0;
        repeat (6) @(posedge clk);
        #1;
        if (dut.m6.regs[12] !== 32'hFFFFFFF1)
            $fatal(1, "ORI FAIL: x12=%h", dut.m6.regs[12]);
        $display("ORI PASS: after first ORI x12=81234321; after second ORI x12=%h",
                 dut.m6.regs[12]);
        $display("Expected: PC 4 -> x12=81234321; PC 8 -> x12=FFFFFFF1");
    end
endmodule
