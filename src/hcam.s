# R4 JP drift camera height, at 0x801F1100, called by "jal" replacing "addiu v0,zero,-0x110"
# at 0x80034408 (chase cam height). s2 = car. Returns v0 = height (-272 = default, less = lower).
# The drift cam (0x8000D900) leaves the half slip angle at 0x801F1020 (P1) / 0x801F102C (P2) each
# tick; this consumes it and eases the lowering L (x16 at +8) towards |half slip|/4 (max 72):
# down over ~16 ticks, back up over ~32.
        .set noreorder
        .set noat
        .text
hcam:   lui   $t0, 0x800B
        addiu $t1, $t0, -0x4320      # P1
        lui   $t2, 0x801F
        beq   $s2, $t1, 1f
        addiu $t1, $t0, -0x4000      # P2
        bne   $s2, $t1, 8f
        nop
        addiu $t2, $t2, 12
1:      lw    $t3, 0x1020($t2)       # half slip this tick
        sw    $zero, 0x1020($t2)
        bgez  $t3, 2f
        lw    $t4, 0x1028($t2)       # L x16
        subu  $t3, $zero, $t3
2:      sra   $t3, $t3, 2            # target = |half slip| / 4
        slti  $t5, $t3, 73
        bnez  $t5, 3f
        nop
        li    $t3, 72
3:      sll   $t3, $t3, 4
        subu  $t5, $t3, $t4          # target - L
        bgtz  $t5, 4f                # lowering: /16
        sra   $t6, $t5, 4
        sra   $t6, $t5, 5            # rising back: /32
        bnez  $t6, 4f
        nop
        bltz  $t5, 4f                # tail end: one step at a time
        li    $t6, -1
        move  $t6, $zero
4:      bnez  $t6, 5f
        nop
        blez  $t5, 5f                # tail end going down
        nop
        li    $t6, 1
5:      addu  $t4, $t4, $t6
        sw    $t4, 0x1028($t2)
        sra   $t4, $t4, 4
        jr    $ra
        addiu $v0, $t4, -0x110
8:      jr    $ra
        li    $v0, -0x110
