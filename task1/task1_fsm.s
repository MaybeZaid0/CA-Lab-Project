# ==============================================================================
# Task 1: Lab 10 FSM Code for FPGA Demo (1 MHz Processor Clock)
#
# Memory-Mapped I/O:
#   0xFFFF0000 -> Switches (lw)
#   0xFFFF0004 -> LEDs     (sw)
#
# Behavior:
#   1. Polls switches at 0xFFFF0000 until a non-zero value is set.
#   2. Displays the switch value on LEDs (0xFFFF0004).
#   3. Pushes the value onto the stack and calls countdown().
#   4. countdown() decrements from N down to 1, displaying each value on LEDs
#      with an assembly delay loop (~0.5 s per step at 1 MHz: 250,000 * 2 us).
#   5. Clears LEDs to 0, restores stack/registers, and waits for next input.
# ==============================================================================

main:
    lui  sp, 0x10000          # sp = 0x10000000 (maps to top of 2 KB DataMemory)

input_waiting:
    lui  t0, 0xFFFF0          # t0 = 0xFFFF0000 (MMIO base address)
    lw   t2, 0(t0)            # Read physical switches
    beq  t2, x0, input_waiting # Loop while switches == 0

    sw   t2, 4(t0)            # Show initial switch value on LEDs

    # Push argument onto stack and call countdown
    addi sp, sp, -4
    sw   t2, 0(sp)
    jal  ra, countdown
    addi sp, sp, 4            # Clean up caller argument from stack

    jal  x0, input_waiting    # Return to waiting state

countdown:
    # Prologue: save ra and s0 on stack
    addi sp, sp, -8
    sw   ra, 4(sp)
    sw   s0, 0(sp)

    # Load initial count argument from stack
    lw   s0, 8(sp)

count_loop:
    bge  x0, s0, end_countdown # blez s0, end_countdown (if s0 <= 0, finish)

    lui  t0, 0xFFFF0          # Update LEDs with current count
    sw   s0, 4(t0)

    # Assembly delay loop: 250,000 iterations * 2 cycles @ 1 MHz = 0.5 seconds
    # (0x0003D090 = 250,000; in simulation image, replaced with 4)
    lui  t3, 0x0003D          # t3 = 0x0003D000
    ori  t3, t3, 0x090        # t3 = 0x0003D090 = 250,000
delay:
    addi t3, t3, -1
    bne  t3, x0, delay

    addi s0, s0, -1           # Decrement counter
    jal  x0, count_loop

end_countdown:
    lui  t0, 0xFFFF0          # Clear LEDs when countdown finishes
    sw   x0, 4(t0)

    # Epilogue: restore s0, ra, and stack pointer
    lw   s0, 0(sp)
    lw   ra, 4(sp)
    addi sp, sp, 8
    jalr x0, ra, 0            # ret
