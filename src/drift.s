# R4 JP chase cam: aim at a blend of the car's heading and its direction of travel.
# Replaces "jal 0x80026264" (angle diff a0=cam yaw, a1=car yaw) at 0x80034374.
        .set noreorder
        .set noat
        .text
        .globl dcam
        .equ  SLOTS, 0x8000DB00          # per car: prev x, prev z, valid
dcam:   lui   $t9,0x800b
        addiu $t0,$t9,-0x4320           # 800ABCE0 (P1)
        la    $t8,SLOTS
        beq   $s2,$t0,1f
        addiu $t0,$t9,-0x4000           # 800AC000 (P2)
        bne   $s2,$t0,go
        nop
        addiu $t8,$t8,12
1:      lw    $t0,0x10($s2)             # x
        lw    $t1,0x18($s2)             # z
        lw    $t2,0($t8)
        lw    $t3,4($t8)
        lw    $t4,8($t8)
        sw    $t0,0($t8)
        sw    $t1,4($t8)
        addiu $t5,$zero,1
        sw    $t5,8($t8)
        beqz  $t4,go
        subu  $t0,$t0,$t2               # dx
        subu  $t1,$t1,$t3               # dz
        bgez  $t0,2f                    # ax
        move  $t2,$t0
        subu  $t2,$zero,$t0
2:      bgez  $t1,3f                    # az
        move  $t3,$t1
        subu  $t3,$zero,$t1
3:      addu  $t4,$t2,$t3               # too slow or a jump: plain heading
        sltiu $t5,$t4,48
        bnez  $t5,go
        sltiu $t5,$t4,0x1000
        beqz  $t5,go
        sltu  $t5,$t2,$t3               # ax < az ?
        beqz  $t5,4f
        nop
        sll   $t6,$t2,12                # r = ax/az
        div   $zero,$t6,$t3
        mflo  $t6
        b     5f
        move  $t7,$zero
4:      sll   $t6,$t3,12                # r = az/ax
        div   $zero,$t6,$t2
        mflo  $t6
        addiu $t7,$zero,1
5:      addiu $t5,$zero,4096            # atan(r) ~ r/8 + 178*r*(1-r)
        subu  $t5,$t5,$t6
        mult  $t5,$t6
        mflo  $t5
        sra   $t5,$t5,12
        addiu $t4,$zero,178
        mult  $t5,$t4
        mflo  $t5
        sra   $t5,$t5,12
        sra   $t4,$t6,3
        addu  $t5,$t5,$t4               # 0..512
        beqz  $t7,6f
        nop
        addiu $t4,$zero,1024
        subu  $t5,$t4,$t5
6:      bgez  $t1,7f                    # z < 0
        nop
        addiu $t4,$zero,2048
        subu  $t5,$t4,$t5
7:      bgez  $t0,8f                    # x < 0
        nop
        subu  $t5,$zero,$t5
8:      subu  $t5,$t5,$a1               # slip = wrap12(travel - heading)
        sll   $t5,$t5,20
        sra   $t5,$t5,20
        addiu $t4,$zero,0x300           # clamp +-67 deg
        slt   $t6,$t4,$t5
        beqz  $t6,9f
        nop
        move  $t5,$t4
9:      subu  $t4,$zero,$t4
        slt   $t6,$t5,$t4
        beqz  $t6,10f
        nop
        move  $t5,$t4
10:     sra   $t4,$t5,1                 # target = heading + 1/2 slip
        subu  $t5,$t5,$t4
        addu  $a1,$a1,$t5
        lui   $t4,0x801F                # half slip for the drift height routine (P1 0x801F1020, P2 +12)
        andi  $t6,$t8,0xFF
        addu  $t4,$t4,$t6
        sw    $t5,0x1020($t4)
go:     j     0x80026264
        nop
