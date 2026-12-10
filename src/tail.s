# R4 JP chase tail (v6), at 0x8000D8C0: t5 = gap to the nearest car ahead (0x7FFF0000 = leader).
        .set noreorder
        .set noat
        .text
tail:
        lui   $t9, 0x7FFF
        beq   $t5, $t9, 9f           # leader: no chase bonus
        move  $t9, $zero
        addiu $t5, $t5, -2000
        bltz  $t5, 9f
        li    $t9, 20                # attack: +2% within 2000 of the car ahead (v17)
        sra   $t8, $t5, 6            # further back: up to +12% (v17)
        slti  $t6, $t8, 101
        bnez  $t6, 6f
        nop
        li    $t8, 100
6:      addu  $t9, $t9, $t8
9:      j     0x8000DF50
        nop
