`timescale 1ns / 1ps

module instructionMemory #(
    parameter OPERAND_LENGTH = 31,
    parameter SIM_FAST_DELAY = 0
)(
    input  wire [OPERAND_LENGTH:0] instAddress,
    output reg  [31:0] instruction
);

    always @(*) begin
        case (instAddress)
            32'h000: instruction = 32'hFFFF0AB7; // lui  s5, 0xFFFF0
            32'h004: instruction = 32'h20006113; // ori  sp, x0, 0x200
            32'h008: instruction = 32'h000AA983; // lw   s3, 0(s5)
            32'h00C: instruction = 32'hFE098EE3; // beq  s3, x0, wait_switches
            32'h010: instruction = 32'h00A06293; // ori  t0, x0, 10
            32'h014: instruction = 32'h0132C463; // blt  t0, s3, clamp_10
            32'h018: instruction = 32'h0080006F; // jal  x0, start_series
            32'h01C: instruction = 32'h00A06993; // ori  s3, x0, 10
            32'h020: instruction = 32'h00000913; // addi s2, x0, 0
            32'h024: instruction = 32'h00000B13; // addi s6, x0, 0
            32'h028: instruction = 32'h00190513; // addi a0, s2, 1
            32'h02C: instruction = 32'h024000EF; // jal  ra, fib
            32'h030: instruction = 32'h00AB2023; // sw   a0, 0(s6)
            32'h034: instruction = 32'h00AAA223; // sw   a0, 4(s5)
            32'h038: instruction = 32'h060000EF; // jal  ra, delay_1s
            32'h03C: instruction = 32'h004B0B13; // addi s6, s6, 4
            32'h040: instruction = 32'h00190913; // addi s2, s2, 1
            32'h044: instruction = 32'hFF3942E3; // blt  s2, s3, fib_series_loop
            32'h048: instruction = 32'h000AA223; // sw   x0, 4(s5)
            32'h04C: instruction = 32'hFBDFF06F; // jal  x0, wait_switches
            32'h050: instruction = 32'h00200E13; // addi t3, x0, 2
            32'h054: instruction = 32'h05C54063; // blt  a0, t3, fib_base
            32'h058: instruction = 32'hFF410113; // addi sp, sp, -12
            32'h05C: instruction = 32'h00112423; // sw ra, 8(sp)
            32'h060: instruction = 32'h00812223; // sw s0, 4(sp)
            32'h064: instruction = 32'h00912023; // sw s1, 0(sp)
            32'h068: instruction = 32'h00050433; // add  s0, a0, x0
            32'h06C: instruction = 32'hFFF40513; // addi a0, s0, -1
            32'h070: instruction = 32'hFE1FF0EF; // jal  ra, fib
            32'h074: instruction = 32'h000504B3; // add  s1, a0, x0
            32'h078: instruction = 32'hFFE40513; // addi a0, s0, -2
            32'h07C: instruction = 32'hFD5FF0EF; // jal  ra, fib
            32'h080: instruction = 32'h00A48533; // add  a0, s1, a0
            32'h084: instruction = 32'h00012483; // lw s1, 0(sp)
            32'h088: instruction = 32'h00412403; // lw s0, 4(sp)
            32'h08C: instruction = 32'h00812083; // lw ra, 8(sp)
            32'h090: instruction = 32'h00C10113; // addi sp, sp, 12
            32'h094: instruction = 32'h00008067; // jalr x0, ra, 0
            32'h098: instruction = SIM_FAST_DELAY ? 32'h00000EB7 : 32'h0007AEB7; // lui  t4, 0x0007A
            32'h09C: instruction = SIM_FAST_DELAY ? 32'h002EEE93 : 32'h120EEE93; // ori  t4, t4, 0x120
            32'h0A0: instruction = 32'hFFFE8E93; // addi t4, t4, -1
            32'h0A4: instruction = 32'hFE0E9EE3; // bne  t4, x0, delay_loop
            32'h0A8: instruction = 32'h00008067; // jalr x0, ra, 0
            default: instruction = 32'h00000013; // NOP
        endcase
    end

endmodule