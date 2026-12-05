`timescale 1ns / 1ps
module tb_BEQ;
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
    wire zero = dut.Zero;
    wire branch_taken = dut.branch_taken;
    wire [31:0] branch_target = dut.branch_target;
    wire [31:0] pc_next = dut.pc_next;

    integer i;
    initial begin
        for (i=0; i<16; i=i+1) rom[i] = 32'h00000013;
        rom[0] = 32'hFF800093; // addi x1,x0,-8
        rom[1] = 32'h00300113; // addi x2,x0,3
        rom[2] = 32'h00108463; // beq x1,x1,+8 (TAKEN: 8 -> 16)
        rom[3] = 32'h00000013; // skipped at PC 12
        rom[4] = 32'h00208463; // beq x1,x2,+8 (NOT taken: 16 -> 20)
        rom[5] = 32'h0000006F; // jal x0,0 (hold at PC 20)
        force dut.instruction = instruction;
        repeat (2) @(posedge clk);
        @(negedge clk); rst = 0;
        repeat (8) @(posedge clk);
        #1;
        if (pc !== 32'd20)
            $fatal(1, "BEQ FAIL: expected PC 20, got %0d", pc);
        $display("BEQ PASS: taken branch 8 -> 16; not-taken branch 16 -> 20");
    end
endmodule
