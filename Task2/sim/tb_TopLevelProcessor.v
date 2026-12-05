`timescale 1ns / 1ps

module tb_TopLevelProcessor;

    reg clk;
    reg rst;
    reg  [15:0] sw;
    wire [15:0] led;

    TopLevelProcessor #(
        .SIM_BYPASS_CLK_DIV(1),
        .SIM_FAST_DELAY(1)
    ) uut (
        .clk(clk),
        .rst(rst),
        .sw(sw),
        .led(led)
    );

    wire [31:0] wb_pc           = uut.pc;
    wire [31:0] wb_instruction  = uut.instruction;
    wire [31:0] wb_alu_result   = uut.ALUResult;
    wire wb_branch_taken = uut.branch_taken;
    wire [31:0] reg_ra          = uut.m6.regs[1];
    wire [31:0] reg_sp          = uut.m6.regs[2];
    wire [31:0] reg_a0          = uut.m6.regs[10];

    always #5 clk = ~clk;

    integer cycle;
    reg [15:0] prev_led;
    reg [15:0] exp_case1 [0:2]; // Distinct LED changes for sw=3 (1,1,2 -> 0): 1 -> 2 -> 0
    reg [15:0] exp_case2 [0:9]; // Distinct LED changes for sw=12 clamped to 10 (1,1,2,3,5,8,13,21,34,55 -> 0)
    integer    idx;
    integer    i;
    integer    errors;

    initial begin
        // Case 1 (sw = 3): sequence is 1, 1, 2 -> 0 (LED transitions: 1 -> 2 -> 0)
        exp_case1[0] = 16'd1;
        exp_case1[1] = 16'd2;
        exp_case1[2] = 16'd0;

        // Case 2 (sw = 12, clamped to 10): sequence is 1,1,2,3,5,8,13,21,34,55 -> 0
        exp_case2[0] = 16'd1;
        exp_case2[1] = 16'd2;
        exp_case2[2] = 16'd3;
        exp_case2[3] = 16'd5;
        exp_case2[4] = 16'd8;
        exp_case2[5] = 16'd13;
        exp_case2[6] = 16'd21;
        exp_case2[7] = 16'd34;
        exp_case2[8] = 16'd55;
        exp_case2[9] = 16'd0;

        clk      = 1'b0;
        rst      = 1'b1;
        sw       = 16'd0;
        prev_led = 16'd0;
        cycle    = 0;
        errors   = 0;

        repeat (2) @(posedge clk);
        rst = 1'b0;

        // --- TEST 1: sw = 0 stays idle ---
        repeat (10) begin
            @(posedge clk); #1; cycle = cycle + 1;
            if (led !== 16'd0) begin
                $display("FAIL: LED != 0 while sw == 0!");
                errors = errors + 1;
            end
        end

        // --- TEST 2: sw = 3 -> DataMem[0..2] = [1, 1, 2], LED: 1 -> 2 -> 0 ---
        $display("\n--- TEST 2: sw = 3 (expect [1, 1, 2] -> 0) ---");
        sw  = 16'd3;
        idx = 0;
        while (cycle < 1000 && idx < 3) begin
            @(posedge clk); #1; cycle = cycle + 1;
            if (led !== prev_led) begin
                $display("[Cycle %0d] LED: %0d -> %0d", cycle, prev_led, led);
                if (led !== exp_case1[idx]) begin
                    $display("FAIL: Case 1 step %0d expected %0d, got %0d!", idx, exp_case1[idx], led);
                    errors = errors + 1;
                end
                idx = idx + 1;
                prev_led = led;
                if (idx == 1) sw = 16'd0;
            end
        end
        if (uut.m9.mem_array[0] !== 32'd1 || uut.m9.mem_array[1] !== 32'd1 || uut.m9.mem_array[2] !== 32'd2) begin
            $display("FAIL: Case 1 DataMem[0..2] != [1, 1, 2]!");
            errors = errors + 1;
        end

        repeat (6) begin @(posedge clk); #1; cycle = cycle + 1; end

        // --- TEST 3: sw = 12 (clamped to 10) -> [1,1,2,3,5,8,13,21,34,55] -> 0 ---
        $display("\n--- TEST 3: sw = 12 (clamped to 10: expect [1,1,2,3,5,8,13,21,34,55] -> 0) ---");
        sw  = 16'd12;
        idx = 0;
        while (cycle < 25000 && idx < 10) begin
            @(posedge clk); #1; cycle = cycle + 1;
            if (led !== prev_led) begin
                $display("[Cycle %0d] LED: %0d -> %0d", cycle, prev_led, led);
                if (led !== exp_case2[idx]) begin
                    $display("FAIL: Case 2 step %0d expected %0d, got %0d!", idx, exp_case2[idx], led);
                    errors = errors + 1;
                end
                idx = idx + 1;
                prev_led = led;
                if (idx == 1) sw = 16'd0;
            end
        end
        if (uut.m9.mem_array[0] !== 32'd1 || uut.m9.mem_array[1] !== 32'd1 || uut.m9.mem_array[9] !== 32'd55) begin
            $display("FAIL: Case 2 DataMem mismatch!");
            errors = errors + 1;
        end
        if (uut.m6.regs[2] !== 32'h00000200) begin
            $display("FAIL: sp not restored to 0x200!");
            errors = errors + 1;
        end

        $display("\n============================================================");
        if (errors == 0)
            $display("ALL TESTS PASSED! DataMem[0..9] = 1,1,2,3,5,8,13,21,34,55 (sp=0x%08X)", uut.m6.regs[2]);
        else
            $display("FAILED with %0d error(s).", errors);
        $display("============================================================");

        $finish;
    end

endmodule