`timescale 1ns / 1ps

module instructionMemory #(
    parameter OPERAND_LENGTH = 31,
    parameter SIM_FAST_DELAY = 0
)(
    input  wire [OPERAND_LENGTH:0] instAddress,
    output reg  [31:0]             instruction
);

    always @(*) begin
        case (instAddress)
            32'h000: instruction = 32'h10000137; // lui  sp, 0x10000
            32'h004: instruction = 32'hFFFF02B7; // input_waiting: lui t0, 0xFFFF0
            32'h008: instruction = 32'h0002A383; // lw   t2, 0(t0)
            32'h00C: instruction = 32'hFE038CE3; // beq  t2, x0, input_waiting
            32'h010: instruction = 32'h0072A223; // sw   t2, 4(t0)
            32'h014: instruction = 32'hFFC10113; // addi sp, sp, -4
            32'h018: instruction = 32'h00712023; // sw   t2, 0(sp)
            32'h01C: instruction = 32'h00C000EF; // jal  ra, countdown
            32'h020: instruction = 32'h00410113; // addi sp, sp, 4
            32'h024: instruction = 32'hFE1FF06F; // jal  x0, input_waiting
            32'h028: instruction = 32'hFF810113; // countdown: addi sp, sp, -8
            32'h02C: instruction = 32'h00112223; // sw   ra, 4(sp)
            32'h030: instruction = 32'h00812023; // sw   s0, 0(sp)
            32'h034: instruction = 32'h00812403; // lw   s0, 8(sp)
            32'h038: instruction = 32'h02805263; // count_loop: bge x0, s0, end_countdown
            32'h03C: instruction = 32'hFFFF02B7; // lui  t0, 0xFFFF0
            32'h040: instruction = 32'h0082A223; // sw   s0, 4(t0)
            32'h044: instruction = SIM_FAST_DELAY ? 32'h00000E37 : 32'h0003DE37; // lui t3, 0x0003D (0 in sim)
            32'h048: instruction = SIM_FAST_DELAY ? 32'h004E6E13 : 32'h090E6E13; // ori t3, t3, 0x090 (4 in sim)
            32'h04C: instruction = 32'hFFFE0E13; // delay: addi t3, t3, -1
            32'h050: instruction = 32'hFE0E1EE3; // bne  t3, x0, delay
            32'h054: instruction = 32'hFFF40413; // addi s0, s0, -1
            32'h058: instruction = 32'hFE1FF06F; // jal  x0, count_loop
            32'h05C: instruction = 32'hFFFF02B7; // end_countdown: lui t0, 0xFFFF0
            32'h060: instruction = 32'h0002A223; // sw   x0, 4(t0)
            32'h064: instruction = 32'h00012403; // lw   s0, 0(sp)
            32'h068: instruction = 32'h00412083; // lw   ra, 4(sp)
            32'h06C: instruction = 32'h00810113; // addi sp, sp, 8
            32'h070: instruction = 32'h00008067; // jalr x0, ra, 0
            default: instruction = 32'h00000013; // NOP
        endcase
    end

endmodule
