`timescale 1ns / 1ps
module tb_JALR;
    reg clk = 0;
    reg rst = 1;
    wire [15:0] led;
    TopLevelProcessor #(.SIM_BYPASS_CLK_DIV(1), .SIM_FAST_DELAY(1))
        dut (.clk(clk), .rst(rst), .sw(16'b0), .led(led));
    always #5 clk = ~clk;

    reg [31:0] rom [0:15];
    wire [31:0] pc = dut.pc;
    wire [31:0] instruction = rom[pc[5:2]];
    wire [31:0] alu_result = dut.ALUResult;
    wire [31:0] jalr_target = dut.jalr_target;
    wire [31:0] pc_next = dut.pc_next;
    wire [31:0] write_data = dut.writeData;

    integer i;
    initial begin
        for (i=0; i<16; i=i+1) rom[i] = 32'h00000013;
        rom[0] = 32'h00F00893; // addi x17,x0,15
        rom[1] = 32'hFFE88967; // jalr x18,-2(x17): (15-2)&~1 = 12
        rom[3] = 32'h0000006F; // jal x0,0 at PC 12
        force dut.instruction = instruction;
        repeat (2) @(posedge clk);
        @(negedge clk); rst = 0;
        repeat (5) @(posedge clk);
        #1;
        if (dut.m6.regs[17] !== 32'd15 ||
            dut.m6.regs[18] !== 32'd8 || pc !== 32'd12)
            $fatal(1, "JALR FAIL: x17=%h x18=%h PC=%h",
                   dut.m6.regs[17], dut.m6.regs[18], pc);
        $display("JALR PASS: target PC=12; x18 (return address)=8");
    end
endmodule
