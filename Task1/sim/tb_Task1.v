`timescale 1ns / 1ps

module tb_Task1;

    reg         clk;
    reg         rst;
    reg  [15:0] sw;
    wire [15:0] led;

    // Use fast simulation delay (4) and bypass 1 MHz divider
    TopLevelProcessor #(
        .SIM_BYPASS_CLK_DIV(1),
        .SIM_FAST_DELAY(1)
    ) uut (
        .clk(clk),
        .rst(rst),
        .sw(sw),
        .led(led)
    );

    always #5 clk = ~clk;

    integer cycle;
    reg [15:0] prev_led;
    integer seq_idx;
    reg [15:0] expected_seq [0:5];
    integer errors;

    initial begin
        // Expected LED transitions after setting sw = 5: 5 -> 4 -> 3 -> 2 -> 1 -> 0
        expected_seq[0] = 16'd5;
        expected_seq[1] = 16'd4;
        expected_seq[2] = 16'd3;
        expected_seq[3] = 16'd2;
        expected_seq[4] = 16'd1;
        expected_seq[5] = 16'd0;

        clk      = 1'b0;
        rst      = 1'b1;
        sw       = 16'd0;
        prev_led = 16'd0;
        seq_idx  = 0;
        errors   = 0;
        cycle    = 0;

        // Release reset with switches = 0 (processor should stay in input_waiting)
        repeat (2) @(posedge clk);
        rst = 1'b0;

        repeat (10) begin
            @(posedge clk); #1; cycle = cycle + 1;
            if (led !== 16'd0) begin
                $display("FAIL: LED changed to %0d while sw==0!", led);
                errors = errors + 1;
            end
        end

        // Apply switch input = 5, then clear switches once countdown starts
        $display("[Cycle %0d] Setting sw = 5", cycle);
        sw = 16'd5;

        while (cycle < 300 && seq_idx < 6) begin
            @(posedge clk); #1; cycle = cycle + 1;
            if (led !== prev_led) begin
                $display("[Cycle %0d] LED changed: %0d -> %0d (sp=0x%08X)", cycle, prev_led, led, uut.m6.regs[2]);
                if (led !== expected_seq[seq_idx]) begin
                    $display("FAIL: Expected LED=%0d, got %0d!", expected_seq[seq_idx], led);
                    errors = errors + 1;
                end
                seq_idx  = seq_idx + 1;
                prev_led = led;
                // Release switches after FSM latches the initial value 5
                if (seq_idx == 1) sw = 16'd0;
            end
        end

        // Give a few cycles for countdown to return to input_waiting and restore sp
        repeat (10) begin
            @(posedge clk); #1; cycle = cycle + 1;
        end

        $display("============================================================");
        $display(" Task 1 FSM Simulation Summary");
        $display("============================================================");
        $display(" Observed LED transitions : %0d / 6 (5->4->3->2->1->0)", seq_idx);
        $display(" Final LED                : %0d (expected 0)", led);
        $display(" Final sp (x2)            : 0x%08X (expected 0x10000000)", uut.m6.regs[2]);
        $display("============================================================");

        if (seq_idx !== 6) begin
            $display("FAIL: Did not observe complete 5->4->3->2->1->0 sequence!");
            errors = errors + 1;
        end
        if (uut.m6.regs[2] !== 32'h10000000) begin
            $display("FAIL: Stack pointer not restored to 0x10000000!");
            errors = errors + 1;
        end

        if (errors == 0)
            $display("ALL TASK 1 FSM CHECKS PASSED!");
        else
            $display("TASK 1 FAILED with %0d error(s).", errors);

        $finish;
    end

endmodule
