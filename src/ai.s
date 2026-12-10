# R4 JP opponent pace v3: post-processes the AI params that 0x800495E0 just blended.
# Entered from the chase routine at 0x8000DA60 (hooked at 0x800497E0) (orig "jr ra"); delay slot "sh v0,0x11a(t2)" already ran.
# Live regs from 495E0: t2 = car+0x1F4, t3 = this car's row-A table row, a2 = blend 0..0x400.
# 1) Compress the grid-order speed spread: extra = 3/4 of the gap between this car's base top
#    speed and the fastest row's, faded out as the rubber-band blend rises.
# 2) Per-car form wave -3%..+3% (period 2048 vblanks, per-car phase) so they pass each other.
# Scales power (0x2FC) and the speed limit (0x2EC) by (M + extra + chase)/1024.
        .set noreorder
        .set noat
        .text
ai:
        lui   $t1, 0x800B
        lw    $t1, -0x3688($t1)      # row table base (row 0 = fastest)
        lh    $t0, 0x1C($t3)         # this car's base top cap
        lh    $t1, 0x1C($t1)         # fastest base top cap
        move  $a3, $zero
        subu  $t1, $t1, $t0          # d
        blez  $t1, 3f
        nop
        blez  $t0, 3f
        sll   $v0, $t1, 1
        addu  $t1, $v0, $t1
        sll   $t1, $t1, 7            # d*384 (v17: 3/8 of the gap)
        div   $zero, $t1, $t0
        mflo  $t1                    # extra = 0.75*d/top (1/1024 units)
        li    $at, 0x400             # a2 is already 0..0x400 here
        subu  $v0, $at, $a2          # 1 - blend
        mult  $t1, $v0
        mflo  $a3
        sra   $a3, $a3, 10
3:      lhu   $t0, -0x10($t2)        # car+0x1E4 idx/flags
        lui   $t1, 0x800A
        lw    $t1, 0x6178($t1)       # vblank counter
        andi  $t0, $t0, 0xF
        li    $t3, 736
        mult  $t0, $t3
        mflo  $t0
        addu  $t1, $t1, $t0
        andi  $t1, $t1, 0x7FF
        slti  $t3, $t1, 204          # biorhythm (v18): a dip to -4% for 10% of a ~34 s cycle,
        bnez  $t3, 1f                # otherwise +3% (average +2.3%)
        li    $t3, 960
        li    $t3, 1030
1:
        addu  $t3, $t3, $a3          # + spread compression
        addu  $t3, $t3, $t9          # + chase (from 0x8000DA60)
        lhu   $v0, 0x108($t2)        # power (car+0x2FC)
        nop
        mult  $v0, $t3
        mflo  $v0
        srl   $v0, $v0, 10
        sh    $v0, 0x108($t2)
        lw    $v0, 0xF8($t2)         # speed limit (car+0x2EC, cap<<8): speed is clamped to it
        nop
        mult  $v0, $t3
        mflo  $v0
        sra   $v0, $v0, 10
        jr    $ra
        sw    $v0, 0xF8($t2)
