`timescale 1ns / 1ps
module tb_JAL;
    reg clk = 0;
    reg rst = 1;
    wire [15:0] led;
    TopLevelProcessor #(.SIM_BYPASS_CLK_DIV(1), .SIM_FAST_DELAY(1))
        dut (.clk(clk), .rst(rst), .sw(16'b0), .led(led));
    always #5 clk = ~clk;

    reg [31:0] rom [0:15];
    wire [31:0] pc = dut.pc;
    wire [31:0] instruction = rom[pc[5:2]];
    wire [31:0] pc_next = dut.pc_next;
    wire [31:0] write_data = dut.writeData;

    integer i;
    initial begin
        for (i=0; i<16; i=i+1) rom[i] = 32'h00000013;
        rom[0] = 32'h010007EF; // jal x15,+16
        rom[4] = 32'h0000006F; // jal x0,0 at PC 16
        force dut.instruction = instruction;
        repeat (2) @(posedge clk);
        @(negedge clk); rst = 0;
        repeat (4) @(posedge clk);
        #1;
        if (dut.m6.regs[15] !== 32'd4 || pc !== 32'd16)
            $fatal(1, "JAL FAIL: x15=%h PC=%h", dut.m6.regs[15], pc);
        $display("JAL PASS: PC 0 -> 16; x15 (return address) = %0d",
                 dut.m6.regs[15]);
    end
endmodule
