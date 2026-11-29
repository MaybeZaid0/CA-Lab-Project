`timescale 1ns / 1ps

module alu_control (
    input  wire [2:0] ALUOp,
    input  wire [2:0] funct3,
    input  wire [6:0] funct7,
    output reg  [3:0] ALUControl
);

    always @(*) begin
        ALUControl = 4'b0000;

        case (ALUOp)
            3'b000: ALUControl = 4'b0010; // Load / Store / JALR -> ADD

            3'b001: begin // Branch instructions
                case (funct3)
                    3'b000:  ALUControl = 4'b0110; // BEQ -> SUB
                    3'b001:  ALUControl = 4'b0110; // BNE -> SUB
                    3'b100:  ALUControl = 4'b0111; // BLT -> SLT (signed <)
                    3'b101:  ALUControl = 4'b0111; // BGE -> SLT (signed >= is ~SLT)
                    default: ALUControl = 4'b0110;
                endcase
            end

            3'b011: begin // I-Type ALU instructions
                case (funct3)
                    3'b000:  ALUControl = 4'b0010; // ADDI -> ADD
                    3'b110:  ALUControl = 4'b0001; // ORI  -> OR
                    default: ALUControl = 4'b0010;
                endcase
            end

            3'b100: ALUControl = 4'b1010; // LUI -> PASS B (immediate)

            3'b010: begin // R-Type ALU instructions
                case (funct3)
                    3'b000: begin
                        if (funct7 == 7'b0000000)      ALUControl = 4'b0010; // ADD
                        else if (funct7 == 7'b0100000) ALUControl = 4'b0110; // SUB
                    end
                    3'b001:  ALUControl = 4'b0100; // SLL
                    3'b101:  ALUControl = 4'b0101; // SRL
                    3'b111:  ALUControl = 4'b0000; // AND
                    3'b110:  ALUControl = 4'b0001; // OR
                    3'b100:  ALUControl = 4'b0011; // XOR
                    default: ALUControl = 4'b0000;
                endcase
            end

            default: ALUControl = 4'b0000;
        endcase
    end
endmodule
