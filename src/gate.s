# R4 JP v7 gate at 0x8000DF50 (after chase tail): run the pack/lane code at 0x801F0000 only
# if it is present (first word matches), else go straight to the pace routine at 0x8000DB20.
        .set noreorder
        .set noat
        .text
gate:
        lui   $t8, 0x801F
        lw    $t8, 0($t8)
        lui   $t6, (FIRST >> 16) & 0xFFFF
        ori   $t6, $t6, FIRST & 0xFFFF
        bne   $t8, $t6, 1f
        nop
        j     0x801F0000
        nop
1:      j     0x8000DB20
        nop
