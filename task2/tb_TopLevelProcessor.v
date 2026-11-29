`timescale 1ns / 1ps

module tb_TopLevelProcessor;

    reg         clk;
    reg         rst;
    wire [15:0] led;

    // Fast simulation mode: bypass 1 MHz divider and shorten 1 s delay to 2 iterations
    TopLevelProcessor #(
        .SIM_BYPASS_CLK_DIV(1),
        .SIM_FAST_DELAY(1)
    ) uut (
        .clk(clk),
        .rst(rst),
        .led(led)
    );

    always #5 clk = ~clk;

    integer cycle;
    reg [31:0] min_sp;
    reg [31:0] sp_val;
    reg [15:0] prev_led;
    reg [31:0] expected_fib [0:7];
    integer    i;
    integer    errors;

    initial begin
        expected_fib[0] = 32'd0;
        expected_fib[1] = 32'd1;
        expected_fib[2] = 32'd1;
        expected_fib[3] = 32'd2;
        expected_fib[4] = 32'd3;
        expected_fib[5] = 32'd5;
        expected_fib[6] = 32'd8;
        expected_fib[7] = 32'd13;

        clk      = 1'b0;
        rst      = 1'b1;
        cycle    = 0;
        min_sp   = 32'hFFFF_FFFF;
        prev_led = 16'h0000;
        errors   = 0;

        repeat (2) @(posedge clk);
        rst = 1'b0;

        // Run until halt loop (PC == 0x03C)
        while (cycle < 2000 && uut.pc !== 32'h0000003C) begin
            @(posedge clk);
            #1;
            cycle = cycle + 1;

            sp_val = uut.m6.regs[2];
            if (sp_val != 32'd0 && sp_val < min_sp) begin
                min_sp = sp_val;
            end

            if (led !== prev_led) begin
                $display("[Cycle %0d] LED updated: %0d (0x%04X)", cycle, led, led);
                prev_led = led;
            end
        end

        @(posedge clk);
        #1;

        $display("============================================================");
        $display(" Task 2 Fibonacci Series Simulation (%0d cycles)", cycle);
        $display("============================================================");
        $display(" Final LED      = 0x%04X (expected 0x010D: LD8 Done + 13)", led);
        $display(" x2 (sp) final  = 0x%08X (expected 0x00000200)", uut.m6.regs[2]);
        $display(" x2 (sp) min    = 0x%08X (expected 0x000001B8, 6 frames)", min_sp);
        for (i = 0; i < 8; i = i + 1) begin
            $display(" DataMem[%0d] (fib(%0d)) = %0d (expected %0d)", i, i, uut.m9.mem_array[i], expected_fib[i]);
            if (uut.m9.mem_array[i] !== expected_fib[i]) begin
                $display("FAIL: fib(%0d) mismatch!", i);
                errors = errors + 1;
            end
        end
        $display("============================================================");

        if (led            !== 16'h010D)     begin $display("FAIL: Final LED != 0x010D!"); errors = errors + 1; end
        if (uut.m6.regs[2] !== 32'h00000200) begin $display("FAIL: Stack pointer not restored!"); errors = errors + 1; end
        if (min_sp         !== 32'h000001B8) begin $display("FAIL: Unexpected min_sp!"); errors = errors + 1; end

        if (errors == 0)
            $display("ALL TASK 2 FIBONACCI CHECKS PASSED!");
        else
            $display("TASK 2 FAILED with %0d error(s).", errors);

        $finish;
    end

endmodule
