`timescale 1ns / 1ps

module TopLevelProcessor #(
    parameter SIM_BYPASS_CLK_DIV = 0,
    parameter SIM_FAST_DELAY     = 0
)(
    input  wire        clk,
    input  wire        rst,
    input  wire [15:0] sw,
    output wire [15:0] led
);
    wire slow_clk;
    wire proc_clk;

    // -------------------------------------------------------------------------
    // Reset debouncer & synchronizer for Basys 3 pushbutton (BTNC)
    // -------------------------------------------------------------------------
    reg        rst_ff1 = 1'b0, rst_ff2 = 1'b0;
    reg [19:0] rst_db_cnt = 20'd0;
    reg        rst_db = 1'b0;
    reg        rst_proc_ff1 = 1'b0, rst_proc_ff2 = 1'b0;
    wire       rst_clean;

    always @(posedge clk) begin
        rst_ff1 <= rst;
        rst_ff2 <= rst_ff1;

        if (rst_ff2 == rst_db) begin
            rst_db_cnt <= 20'd0;
        end else if (rst_db_cnt == 20'd999_999) begin
            rst_db     <= rst_ff2;
            rst_db_cnt <= 20'd0;
        end else begin
            rst_db_cnt <= rst_db_cnt + 1'b1;
        end
    end

    always @(posedge proc_clk) begin
        rst_proc_ff1 <= rst_db;
        rst_proc_ff2 <= rst_proc_ff1;
    end

    assign rst_clean = SIM_BYPASS_CLK_DIV ? rst : rst_proc_ff2;

    wire [31:0] pc;
    wire [31:0] pc_next;
    wire [31:0] pc_next_seq;
    wire [31:0] branch_target;
    wire [31:0] jalr_target;
    wire [31:0] pc_branch_or_seq;
    wire [31:0] instruction;

    wire       RegWrite, MemRead, MemWrite, ALUSrc, MemtoReg, Branch, Jump, Jalr;
    wire [2:0] ALUOp;
    wire [3:0] ALUControl;
    reg        branch_taken;
    wire       PCSrc;

    wire [31:0] imm;
    wire [31:0] readData1;
    wire [31:0] readData2;
    wire [31:0] ALUB;
    wire [31:0] ALUResult;
    wire        Zero;

    // Memory & Memory-Mapped I/O (MMIO)
    //   0xFFFF_0000 -> Switches (read)
    //   0xFFFF_0004 -> LEDs     (write / read-back)
    //   All others  -> DataMemory (512 x 32-bit words, word-aligned)
    wire        is_mmio     = (ALUResult[31:16] == 16'hFFFF);
    wire        is_sw_addr  = (ALUResult == 32'hFFFF_0000);
    wire        is_led_addr = (ALUResult == 32'hFFFF_0004);
    wire        ram_re      = MemRead  & ~is_mmio;
    wire        ram_we      = MemWrite & ~is_mmio;
    wire        led_we      = MemWrite & is_led_addr;

    wire [31:0] ram_read_data;
    reg  [15:0] led_reg = 16'b0;
    wire [31:0] mem_read_data;
    wire [31:0] alu_or_mem_data;
    wire [31:0] writeData;

    // 1 MHz processor clock divider (100 MHz -> 1 MHz on Basys 3)
    clock_divider u_clk_div (
        .clk_in(clk),
        .rst(rst_clean),
        .clk_out(slow_clk)
    );

    assign proc_clk = SIM_BYPASS_CLK_DIV ? clk : slow_clk;

    ProgramCounter m0 (
        .clk(proc_clk),
        .rst(rst_clean),
        .pc_next(pc_next),
        .pc(pc)
    );

    pcAdder m1 (
        .pc(pc),
        .pc_next_seq(pc_next_seq)
    );

    instructionMemory #(
        .SIM_FAST_DELAY(SIM_FAST_DELAY)
    ) m2 (
        .instAddress(pc),
        .instruction(instruction)
    );

    main_control m3 (
        .opcode(instruction[6:0]),
        .RegWrite(RegWrite),
        .ALUOp(ALUOp),
        .MemRead(MemRead),
        .MemWrite(MemWrite),
        .ALUSrc(ALUSrc),
        .MemtoReg(MemtoReg),
        .Branch(Branch),
        .Jump(Jump),
        .Jalr(Jalr)
    );

    alu_control m4 (
        .ALUOp(ALUOp),
        .funct3(instruction[14:12]),
        .funct7(instruction[31:25]),
        .ALUControl(ALUControl)
    );

    immGen m5 (
        .inst(instruction),
        .imm(imm)
    );

    registerfile m6 (
        .clk(proc_clk),
        .rst(rst_clean),
        .rs1(instruction[19:15]),
        .rs2(instruction[24:20]),
        .rd(instruction[11:7]),
        .writeData(writeData),
        .we(RegWrite),
        .readData1(readData1),
        .readData2(readData2)
    );

    mux2 m7 (
        .in0(readData2),
        .in1(imm),
        .sel(ALUSrc),
        .out(ALUB)
    );

    alu m8 (
        .A(readData1),
        .B(ALUB),
        .ALUControl(ALUControl),
        .ALUResult(ALUResult),
        .Zero(Zero)
    );

    DataMemory m9 (
        .clk(proc_clk),
        .MemRead(ram_re),
        .MemWrite(ram_we),
        .address(ALUResult[10:2]),
        .write_data(readData2),
        .read_data(ram_read_data)
    );

    // Latched MMIO LED register (0xFFFF_0004, synchronous reset)
    always @(posedge proc_clk) begin
        if (rst_clean)
            led_reg <= 16'b0;
        else if (led_we)
            led_reg <= readData2[15:0];
    end

    assign mem_read_data = is_sw_addr  ? {16'b0, sw} :
                           is_led_addr ? {16'b0, led_reg} :
                                         ram_read_data;

    mux2 m10 (
        .in0(ALUResult),
        .in1(mem_read_data),
        .sel(MemtoReg),
        .out(alu_or_mem_data)
    );

    mux2 m10_link (
        .in0(alu_or_mem_data),
        .in1(pc_next_seq),
        .sel(Jump | Jalr),
        .out(writeData)
    );

    branchAdder m11 (
        .pc(pc),
        .imm(imm),
        .branch_target(branch_target)
    );

    always @(*) begin
        case (instruction[14:12])
            3'b000:  branch_taken = Zero;          // BEQ
            3'b001:  branch_taken = ~Zero;         // BNE
            3'b100:  branch_taken = ALUResult[0];  // BLT (signed <)
            3'b101:  branch_taken = ~ALUResult[0]; // BGE (signed >=)
            default: branch_taken = 1'b0;
        endcase
    end

    assign PCSrc = (Branch & branch_taken) | Jump;
    assign jalr_target = {ALUResult[31:1], 1'b0};

    mux2 m12 (
        .in0(pc_next_seq),
        .in1(branch_target),
        .sel(PCSrc),
        .out(pc_branch_or_seq)
    );

    mux2 m12_jalr (
        .in0(pc_branch_or_seq),
        .in1(jalr_target),
        .sel(Jalr),
        .out(pc_next)
    );

    assign led = led_reg;

endmodule
