`timescale 1ns / 1ps

module immGen (
    input  wire [31:0] inst,
    output reg  [31:0] imm
);
    wire [6:0] opcode = inst[6:0];

    always @(*) begin
        case (opcode)
            // I-Type: Loads, I-Type ALU (ADDI, ORI), and JALR
            7'b0000011,
            7'b0010011,
            7'b1100111: begin
                imm = {{20{inst[31]}}, inst[31:20]};
            end

            // S-Type: Stores (SW, SH, SB)
            7'b0100011: begin
                imm = {{20{inst[31]}}, inst[31:25], inst[11:7]};
            end

            // B-Type: Branches (BEQ, BNE, BLT) - shifted left by 1 in branchAdder
            7'b1100011: begin
                imm = {{20{inst[31]}}, inst[31], inst[7], inst[30:25], inst[11:8]};
            end

            // U-Type: LUI (NEW INSTRUCTION)
            7'b0110111: begin
                imm = {inst[31:12], 12'b0};
            end

            // J-Type: JAL - shifted left by 1 in branchAdder
            7'b1101111: begin
                imm = {{12{inst[31]}}, inst[31], inst[19:12], inst[20], inst[30:21]};
            end

            default: begin
                imm = 32'd0;
            end
        endcase
    end
endmodule
