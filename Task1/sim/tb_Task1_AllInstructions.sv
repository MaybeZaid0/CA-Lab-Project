`timescale 1ns / 1ps

// Standalone simulation top for the Task 1 processor.
module tb_Task1_AllInstructions;
    reg clk = 0;
    reg rst = 1;
    wire [15:0] led;

    TopLevelProcessor #(.SIM_BYPASS_CLK_DIV(1), .SIM_FAST_DELAY(1))
        dut (.clk(clk), .rst(rst), .sw(16'b0), .led(led));

    always #5 clk = ~clk;

    localparam LAST_PC = 196;
    localparam SLOTS = LAST_PC / 4 + 1;
    reg [31:0] rom [0:SLOTS-1];
    string asm_text [0:SLOTS-1];
    integer next_pc [0:SLOTS-1];
    integer dest [0:SLOTS-1];
    reg [31:0] result [0:SLOTS-1];
    bit present [0:SLOTS-1];
    bit visited [0:SLOTS-1];
    reg [31:0] expected_regs [0:31];

    // Index the simulation ROM with the processor's real byte-addressed PC.
    wire [31:0] pc = dut.pc;
    wire [31:0] test_instruction = rom[pc[7:2]];

    // One row per instruction. rd = -1 means there is no register result.
    task automatic row(input integer address, input reg [31:0] code,
                       input string assembly, input integer expected_next_pc,
                       input integer rd, input reg [31:0] value);
        integer slot;
        begin
            slot = address / 4;
            rom[slot] = code;
            asm_text[slot] = assembly;
            next_pc[slot] = expected_next_pc;
            dest[slot] = rd;
            result[slot] = value;
            present[slot] = 1;
        end
    endtask

    integer i, slot, old_pc, executed;
    initial begin
        for (i = 0; i < SLOTS; i = i + 1)
            rom[i] = 32'h00000013; // NOP in skipped slots
        for (i = 0; i < 32; i = i + 1)
            expected_regs[i] = 0;

        //  PC    machine word    assembly                     next PC   rd   result
        row(  0, 32'hFF800093, "addi x1,x0,-8",                 4,  1, 32'hFFFFFFF8);
        row(  4, 32'h00300113, "addi x2,x0,3",                  8,  2, 3);
        row(  8, 32'h002101B3, "add x3,x2,x2",                 12,  3, 6);
        row( 12, 32'h40110233, "sub x4,x2,x1",                 16,  4, 11);
        row( 16, 32'h001272B3, "and x5,x4,x1",                 20,  5, 8);
        row( 20, 32'h0040E333, "or x6,x1,x4",                  24,  6, 32'hFFFFFFFB);
        row( 24, 32'h001243B3, "xor x7,x4,x1",                 28,  7, 32'hFFFFFFF3);
        row( 28, 32'h02300413, "addi x8,x0,35",                32,  8, 35);
        row( 32, 32'h008114B3, "sll x9,x2,x8",                 36,  9, 24);
        row( 36, 32'h0080D533, "srl x10,x1,x8",                40, 10, 32'h1FFFFFFF);
        row( 40, 32'h812345B7, "lui x11,0x81234",              44, 11, 32'h81234000);
        row( 44, 32'h3215E613, "ori x12,x11,0x321",            48, 12, 32'h81234321);
        row( 48, 32'hFF066613, "ori x12,x12,-16",              52, 12, 32'hFFFFFFF1);
        row( 52, 32'h04000693, "addi x13,x0,64",               56, 13, 64);
        row( 56, 32'hFEC6AE23, "sw x12,-4(x13)",               60, -1, 0);
        row( 60, 32'hFFC6A703, "lw x14,-4(x13)",               64, 14, 32'hFFFFFFF1);
        row( 64, 32'h00700013, "addi x0,x0,7",                 68,  0, 0);

        row( 68, 32'h00108463, "beq x1,x1,+8",                 76, -1, 0);
        row( 76, 32'h00208463, "beq x1,x2,+8",                 80, -1, 0);
        row( 80, 32'h00109463, "bne x1,x1,+8",                 84, -1, 0);
        row( 84, 32'h00209463, "bne x1,x2,+8",                 92, -1, 0);
        row( 92, 32'h0020C463, "blt x1,x2,+8",                100, -1, 0);
        row(100, 32'h00114463, "blt x2,x1,+8",                104, -1, 0);
        row(104, 32'h00214463, "blt x2,x2,+8",                108, -1, 0);

        // JAL saves 112. JALR computes 115 - 2 = 113, clears bit 0, and returns to 112.
        row(108, 32'h010007EF, "jal x15,+16",                 124, 15, 112);
        row(112, 32'h00500813, "addi x16,x0,5",               116, 16, 5);
        row(116, 32'h0180006F, "jal x0,+24",                  140,  0, 0);
        row(124, 32'h00378893, "addi x17,x15,3",              128, 17, 115);
        row(128, 32'hFFE88967, "jalr x18,-2(x17)",            112, 18, 132);
        row(140, 32'h00C009EF, "jal x19,+12",                 152, 19, 144);
        row(144, 32'h00700A13, "addi x20,x0,7",               148, 20, 7);
        row(148, 32'h00C0006F, "jal x0,+12",                  160,  0, 0);
        row(152, 32'hFF9FFAEF, "jal x21,-8",                  144, 21, 156);

        row(160, 32'h00000663, "beq x0,x0,+12",               172, -1, 0);
        row(164, 32'h00D00B13, "addi x22,x0,13",              168, 22, 13);
        row(168, 32'h0080006F, "jal x0,+8",                   176,  0, 0);
        row(172, 32'hFE20CCE3, "blt x1,x2,-8",                164, -1, 0);

        row(176, 32'h0020D463, "bge x1,x2,+8",                180, -1, 0);
        row(180, 32'h00215463, "bge x2,x2,+8",                188, -1, 0);
        row(188, 32'h00115463, "bge x2,x1,+8",                196, -1, 0);

        force dut.instruction = test_instruction;
        repeat (2) @(posedge clk);
        @(negedge clk);
        if (pc !== 32'd0)
            $fatal(1, "Reset failed: expected PC 0, got %h", pc);
        rst = 0;
        executed = 0;

        while (pc !== LAST_PC) begin
            if ((^pc === 1'bx) || pc >= LAST_PC || pc[1:0] != 0)
                $fatal(1, "Invalid instruction address %h", pc);

            old_pc = pc;
            slot = old_pc / 4;
            if (!present[slot] || visited[slot])
                $fatal(1, "Unexpected instruction path at PC %0d", old_pc);
            visited[slot] = 1;

            if (dut.ram_we !== (old_pc == 56))
                $fatal(1, "PC %0d (%s): incorrect RAM write enable", old_pc, asm_text[slot]);

            @(posedge clk);
            #1; // Sample after the PC, register file and RAM have updated.
            if (pc !== next_pc[slot])
                $fatal(1, "PC %0d (%s): expected next PC %0d, got %h",
                       old_pc, asm_text[slot], next_pc[slot], pc);

            if (dest[slot] >= 0)
                expected_regs[dest[slot]] = result[slot];
            for (i = 0; i < 32; i = i + 1)
                if (dut.m6.regs[i] !== expected_regs[i])
                    $fatal(1, "PC %0d (%s): x%0d expected %h, got %h",
                           old_pc, asm_text[slot], i, expected_regs[i], dut.m6.regs[i]);

            // Byte address 64 - 4 = 60 maps to RAM word 15.
            if (old_pc == 56 && dut.m9.mem_array[15] !== 32'hFFFFFFF1)
                $fatal(1, "SW at PC 56: RAM[15] expected FFFFFFF1, got %h", dut.m9.mem_array[15]);

            executed = executed + 1;
            $display("PASS  PC %3d  %-20s -> PC %0d", old_pc, asm_text[slot], pc);
        end

        for (i = 0; i < SLOTS; i = i + 1)
            if (present[i] && !visited[i])
                $fatal(1, "Missed instruction at PC %0d: %s", 4*i, asm_text[i]);

        $display("ALL TESTS PASSED: %0d instruction steps, 18 unique instructions.",
                 executed);
        $finish;
    end

    initial #2000 $fatal(1, "Simulation timed out at PC %h", pc);
endmodule
