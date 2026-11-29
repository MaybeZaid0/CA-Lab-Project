# ==============================================================================
# Task 2 (2a & 2b): Recursive Fibonacci Series on Single-Cycle RISC-V Processor
#
# Three New Instructions Implemented & Used:
#   1. LUI (U-type)  - Load Upper Immediate (MMIO base 0xFFFF0000 & delay count)
#   2. ORI (I-type)  - Bitwise OR Immediate (init sp, loop bound, delay, done tag)
#   3. BLT (B-type)  - Signed Branch if Less Than (series loop & fib base case)
#
# Stack Usage:
#   sp (x2) initialized to 0x200. Recursive fib(n) pushes/pops 12-byte stack
#   frames saving ra (x1), s0 (x8), and s1 (x9) across up to 6 nested calls.
#
# Observable LED Output on Basys 3 (1.0 s per term @ 1 MHz):
#   0 -> 1 -> 1 -> 2 -> 3 -> 5 -> 8 -> 13 -> 0x010D (LD8 Done + 13, steady)
#   Also stores [0, 1, 1, 2, 3, 5, 8, 13] in DataMemory[0..7].
# ==============================================================================

main:
    lui  s5, 0xFFFF0          # s5 = 0xFFFF0000 (MMIO LED base)        [NEW: LUI]
    ori  sp, x0, 0x200        # sp = 512 (stack pointer)               [NEW: ORI]
    addi s2, x0, 0            # s2 = loop index i = 0
    ori  s3, x0, 8            # s3 = 8 (compute fib(0)..fib(7))        [NEW: ORI]
    addi s6, x0, 0            # s6 = DataMemory store offset (0, 4, 8, ...)

fib_series_loop:
    add  a0, s2, x0           # a0 = i
    jal  ra, fib              # a0 = fib(i) (recursive, uses stack)
    sw   a0, 0(s6)            # Store fib(i) in DataMemory[i]
    sw   a0, 4(s5)            # Display fib(i) on Basys 3 LEDs
    jal  ra, delay_1s         # Hold on LEDs for 1.0 s @ 1 MHz

    addi s6, s6, 4            # Next word address in DataMemory
    addi s2, s2, 1            # i = i + 1
    blt  s2, s3, fib_series_loop # Continue while i < 8                [NEW: BLT]

    # Mark series complete: set LD8 = 1 alongside final fib(7) = 13 (0x010D)
    ori  s4, a0, 0x100        # s4 = 0x0100 | 13 = 0x010D              [NEW: ORI]
    sw   s4, 4(s5)            # Display 0x010D steadily on LEDs

halt:
    beq  x0, x0, halt         # Hold until BTNC reset is pressed

# ------------------------------------------------------------------------------
# fib(a0): recursive Fibonacci using 12-byte stack frames
#   if (n < 2) return n;
#   return fib(n - 1) + fib(n - 2);
# ------------------------------------------------------------------------------
fib:
    addi t3, x0, 2            # t3 = 2
    blt  a0, t3, fib_base     # if (n < 2) return n                    [NEW: BLT]

    # Prologue: allocate 12-byte stack frame and save ra, s0, s1
    addi sp, sp, -12
    sw   ra, 8(sp)
    sw   s0, 4(sp)
    sw   s1, 0(sp)

    add  s0, a0, x0           # s0 = n
    addi a0, s0, -1           # a0 = n - 1
    jal  ra, fib              # a0 = fib(n - 1)
    add  s1, a0, x0           # s1 = fib(n - 1)

    addi a0, s0, -2           # a0 = n - 2
    jal  ra, fib              # a0 = fib(n - 2)
    add  a0, s1, a0           # a0 = fib(n - 1) + fib(n - 2)

    # Epilogue: restore s1, s0, ra and deallocate stack frame
    lw   s1, 0(sp)
    lw   s0, 4(sp)
    lw   ra, 8(sp)
    addi sp, sp, 12

fib_base:
    jalr x0, ra, 0            # return

# ------------------------------------------------------------------------------
# delay_1s: ~1.0 second assembly delay at 1 MHz (500,000 * 2 cycles = 1.0 s)
#   0x0007A120 = 500,000 (replaced with 2 iterations when SIM_FAST_DELAY = 1)
# ------------------------------------------------------------------------------
delay_1s:
    lui  t4, 0x0007A          # t4 = 0x0007A000                        [NEW: LUI]
    ori  t4, t4, 0x120        # t4 = 0x0007A120 = 500,000              [NEW: ORI]
delay_loop:
    addi t4, t4, -1
    bne  t4, x0, delay_loop
    jalr x0, ra, 0            # return
