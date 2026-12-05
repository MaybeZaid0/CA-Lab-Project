`timescale 1ns / 1ps

module main_control (
    input  wire [6:0] opcode,
    output reg        RegWrite,
    output reg  [2:0] ALUOp,
    output reg        MemRead,
    output reg        MemWrite,
    output reg        ALUSrc,
    output reg        MemtoReg,
    output reg        Branch,
    output reg        Jump,
    output reg        Jalr
);

    always @(*) begin
        RegWrite = 1'b0;
        ALUOp    = 3'b000;
        MemRead  = 1'b0;
        MemWrite = 1'b0;
        ALUSrc   = 1'b0;
        MemtoReg = 1'b0;
        Branch   = 1'b0;
        Jump     = 1'b0;
        Jalr     = 1'b0;

        case (opcode)
            7'b0110011: begin // R-Type (ADD, SUB, SLL, SRL, AND, OR, XOR)
                RegWrite = 1'b1;
                ALUOp    = 3'b010;
                ALUSrc   = 1'b0;
            end
            7'b0010011: begin // I-Type ALU (ADDI, ORI [NEW])
                RegWrite = 1'b1;
                ALUOp    = 3'b011;
                ALUSrc   = 1'b1;
            end
            7'b0000011: begin // I-Type Load (LW)
                RegWrite = 1'b1;
                ALUOp    = 3'b000;
                MemRead  = 1'b1;
                ALUSrc   = 1'b1;
                MemtoReg = 1'b1;
            end
            7'b0100011: begin // S-Type Store (SW)
                ALUOp    = 3'b000;
                MemWrite = 1'b1;
                ALUSrc   = 1'b1;
            end
            7'b1100011: begin // B-Type Branch (BEQ, BNE, BLT [NEW])
                ALUOp    = 3'b001;
                Branch   = 1'b1;
            end
            7'b0110111: begin // U-Type LUI [NEW]
                RegWrite = 1'b1;
                ALUOp    = 3'b100; // PASS B (immediate)
                ALUSrc   = 1'b1;
            end
            7'b1101111: begin // J-Type JAL (base stack/subroutine support)
                RegWrite = 1'b1;
                Jump     = 1'b1;
            end
            7'b1100111: begin // I-Type JALR (base stack/subroutine support)
                RegWrite = 1'b1;
                ALUOp    = 3'b000; // ADD rs1 + imm
                ALUSrc   = 1'b1;
                Jalr     = 1'b1;
            end
            default: begin
            end
        endcase
    end
endmodule
