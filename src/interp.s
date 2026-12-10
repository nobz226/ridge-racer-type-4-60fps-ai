# R4 (SLPS-01800) true 60fps interpolation core, on top of AEONG_AEONG's draw paths.
# Logic iteration: at the camera builder (0x8006E078) every car, the camera and the
# GTE zoom are set to the midpoint of the last two ticks; the handler draws that;
# restore at handler return. Extra iteration (patch draw path): exact current tick.
# Data: PREV D300.., SAVE D600.. (AEONG's delta arrays, unused now), vars D2E0..D2FC.
        .set noreorder
        .set noat
        .text
        .equ  PREV, -0x2d00             # 8000D300 off t9=0x80010000
        .equ  SAVE, -0x2a00             # 8000D600
        .equ  APPLIED, -0x2d10          # D2F0
        .equ  VALID, -0x2d0c            # D2F4
        .equ  PMODE, -0x2d08            # D2F8
        .equ  SAVEH, -0x2d14            # D2EC
        .equ  PREVH, -0x2d18            # D2E8

        .globl apply
# entered by "j apply" at 8006E078 (delay slot "lui a0,0x1f80" done). t-regs only.
apply:  lui   $t9,0x8001
        lw    $t0,-0x2ffc($t9)          # D004 != 0: extra iteration
        lw    $t1,APPLIED($t9)
        bnez  $t0,adone
        lw    $t2,VALID($t9)
        bnez  $t1,adone
        lw    $t1,-0x2fec($t9)          # D014 mode
        beqz  $t2,adone
        lw    $t2,PMODE($t9)
        beqz  $t1,adone
        addiu $t3,$t1,-3                # VS split screen: not handled
        beqz  $t3,adone
        nop
        bne   $t1,$t2,adone
        lui   $t3,0x800b
        lw    $t3,-0x3c3c($t3)
        addiu $t4,$zero,0x180
        bne   $t3,$t4,adone
        lui   $t3,0x800f
        lb    $t3,0x4a48($t3)           # paused
        nop
        bnez  $t3,adone
        lui   $t3,0x8010
        lw    $t3,-0xb70($t3)           # race phase 1..3
        nop
        addiu $t3,$t3,-1
        sltiu $t3,$t3,3
        beqz  $t3,adone
        nop
        move  $t8,$zero                 # array index (bytes)
        la    $t7,groups
gloop:  lw    $t6,0($t7)                # base
        lw    $t5,4($t7)                # field table
        beqz  $t6,gend
        move  $t3,$t8
        move  $t4,$zero                 # pass 1: group snaps if any field jumped
p1:     lw    $t0,0($t5)
        lw    $t1,4($t5)
        bltz  $t0,p1e
        addu  $t2,$t6,$t0
        lw    $t2,0($t2)
        addu  $at,$t9,$t3
        lw    $t0,PREV($at)
        nop
        subu  $t2,$t2,$t0
        bgez  $t1,1f
        sll   $t1,$t1,1
        sll   $t2,$t2,20                # 12-bit angle: wrap
        sra   $t2,$t2,20
1:      srl   $t1,$t1,1                 # snap limit
        bgez  $t2,2f
        nop
        subu  $t2,$zero,$t2
2:      sltu  $t2,$t1,$t2
        or    $t4,$t4,$t2
        addiu $t3,$t3,4
        b     p1
        addiu $t5,$t5,8
p1e:    lw    $t5,4($t7)                # pass 2: save cur, write midpoint
        move  $t3,$t8
p2:     lw    $t0,0($t5)
        lw    $t1,4($t5)
        bltz  $t0,p2e
        addu  $v1,$t6,$t0               # (v1 is free at function entry)
        lw    $t2,0($v1)
        addu  $at,$t9,$t3
        sw    $t2,SAVE($at)
        bnez  $t4,3f
        lw    $t0,PREV($at)
        nop
        subu  $t2,$t2,$t0
        bgez  $t1,4f
        nop
        sll   $t2,$t2,20
        sra   $t2,$t2,20
4:      sra   $t2,$t2,1
        addu  $t2,$t0,$t2
        sw    $t2,0($v1)
3:      addiu $t3,$t3,4
        b     p2
        addiu $t5,$t5,8
p2e:    move  $t8,$t3
        b     gloop
        addiu $t7,$t7,8
gend:   cfc2  $t0,$26                   # zoom (TV cameras)
        lw    $t1,PREVH($t9)
        andi  $t0,$t0,0xffff
        sw    $t0,SAVEH($t9)
        beqz  $t1,5f
        subu  $t2,$t0,$t1
        move  $t3,$t0                   # max(cur,prev)/4
        sltu  $t4,$t0,$t1
        beqz  $t4,6f
        nop
        move  $t3,$t1
6:      srl   $t3,$t3,2
        bgez  $t2,7f
        move  $t4,$t2
        subu  $t4,$zero,$t2
7:      sltu  $t4,$t3,$t4
        bnez  $t4,5f
        sra   $t2,$t2,1
        addu  $t1,$t1,$t2
        ctc2  $t1,$26
5:      addiu $t0,$zero,1
        sw    $t0,APPLIED($t9)
adone:  j     0x8006E080
        addiu $sp,$sp,-0x40

        .globl restore
# called by "jal restore" at C240 after the race handler returned (real iteration)
restore:
        lui   $t9,0x8001
        lw    $t0,APPLIED($t9)
        nop
        beqz  $t0,cap
        sw    $zero,APPLIED($t9)
        la    $t7,groups
        move  $t3,$zero
r1:     lw    $t6,0($t7)
        lw    $t5,4($t7)
        beqz  $t6,r3
        nop
r2:     lw    $t0,0($t5)
        addu  $at,$t9,$t3
        bltz  $t0,r2e
        addu  $t1,$t6,$t0
        lw    $t2,SAVE($at)
        addiu $t3,$t3,4
        sw    $t2,0($t1)
        b     r2
        addiu $t5,$t5,8
r2e:    b     r1
        addiu $t7,$t7,8
r3:     lw    $t0,SAVEH($t9)
        nop
        ctc2  $t0,$26
cap:    lui   $t0,0x800b
        lw    $t0,-0x3c3c($t0)
        addiu $t1,$zero,0x180
        beq   $t0,$t1,c0
        nop
        sw    $zero,VALID($t9)
        jr    $ra
        sw    $zero,-0x2ff8($t9)        # D008 = 0
c0:     la    $t7,groups                # remember this tick for the next one
        move  $t3,$zero
c1:     lw    $t6,0($t7)
        lw    $t5,4($t7)
        beqz  $t6,c3
        nop
c2:     lw    $t0,0($t5)
        addu  $at,$t9,$t3
        bltz  $t0,c2e
        addu  $t1,$t6,$t0
        lw    $t2,0($t1)
        addiu $t3,$t3,4
        sw    $t2,PREV($at)
        b     c2
        addiu $t5,$t5,8
c2e:    b     c1
        addiu $t7,$t7,8
c3:     cfc2  $t0,$26
        lw    $t1,-0x2fec($t9)          # D014
        andi  $t0,$t0,0xffff
        sw    $t0,PREVH($t9)
        sw    $t1,PMODE($t9)
        sw    $t1,-0x2ff0($t9)          # D010 = mode (patch scheduler gate)
        addiu $t2,$zero,1
        sw    $t2,VALID($t9)
        jr    $ra
        sw    $t2,-0x2ff8($t9)          # D008 = 1

        .equ  cartab, 0x8000D250
        .align 3
groups: .word 0x800ABCE0, cartab, 0x800AC000, cartab
        .word 0x80106F78, cartab, 0x80107298, cartab, 0x801075B8, cartab, 0x801078D8, cartab
        .word 0x80107BF8, cartab, 0x80107F18, cartab, 0x80108238, cartab, 0x80108558, cartab
        .word 0x1F800000, camtab, 0, 0
camtab: .word 0x08,0x1000, 0x0C,0x1000, 0x10,0x1000
        .word 0x18,0x80000200, 0x1C,0x80000200, 0x20,0x80000200
        .word -1,0
