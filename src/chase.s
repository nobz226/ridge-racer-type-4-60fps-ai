# R4 JP opponent pack racing (v6): runs first from the 0x800497E0 hook ("j 0x8000DA60"),
# continues at 0x8000D8C0 (chase tail), 0x8000DF50 (spread penalty), then the pace routine at 0x8000DB20 with
# t9 = extra multiplier (1/1024 units). t2 = car+0x1F4. Uses t4..t9, v1, a1 (a1 = nearest opponent behind, 0 = none).
# Race progress is car+0x184. Ahead = nearest car ahead (7 opponents + P1);
# behind = nearest opponent behind (P1 not counted, so the field doesn't wait for the player).
        .set noreorder
        .set noat
        .text
chase:
        lw    $t4, -0x70($t2)        # my progress
        lui   $t5, 0x7FFF            # nearest gap ahead
        lui   $v1, 0x7FFF            # nearest gap behind
        move  $a1, $zero             # nearest opponent behind (car ptr)
        lui   $t6, 0x8010
        addiu $t6, $t6, 0x6F78       # opponent 0
        li    $t7, 8                 # 7 opponents + P1 (P1 when t7 == 1)
1:      lw    $t8, 0x184($t6)
        nop
        subu  $t8, $t8, $t4
        bltz  $t8, 7f
        slt   $t9, $t8, $t5
        beqz  $t8, 2f                # self
        nop
        beqz  $t9, 2f
        nop
        b     2f
        move  $t5, $t8
7:      li    $t9, 1
        beq   $t7, $t9, 2f           # P1 behind: ignore
        subu  $t8, $zero, $t8
        slt   $t9, $t8, $v1
        beqz  $t9, 2f
        nop
        move  $v1, $t8
        move  $a1, $t6
2:      addiu $t7, $t7, -1
        li    $t9, 1
        bne   $t7, $t9, 3f
        addiu $t6, $t6, 0x320
        lui   $t6, 0x800B
        addiu $t6, $t6, -0x4320      # P1 0x800ABCE0 last
3:      bnez  $t7, 1b
        nop
        j     0x8000D8C0             # -> chase tail
        nop
