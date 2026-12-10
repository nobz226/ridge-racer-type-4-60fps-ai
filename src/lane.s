# R4 JP v16 pack + lane racecraft at 0x801F0000 (written per frame by the cheat while racing).
# In: t2 = car+0x1F4, t9 = speed bonus so far, v1 = gap to nearest opponent behind
# (0x7FFF0000 = none), a1 = that opponent's car ptr, t5 = gap ahead - 2000. Out: j 0x8000DB20.
# Difficulty row from pass.s's prm (PRM, word 0x801F1000 selects: 0 normal, 1 easy, 2 hard).
# P) Race arc (v18): each class aims at an offset ahead of the player that moves from arc[start]
#    to arc[finish] over the race; bonus = (target - me)/32 clamped [-ARCNEG, ARCPOS]; no catch-up in the final 20%.
#    Ahead of the player by > 5000: - (lead-5000)/128, max LEADEASE (easy only).
# 0) Attack / 1) spread as before.
# 2) Blocking (never by cautious cars rank 6-7, never while braking, never onto a car alongside):
#    A) an opponent 300..700 behind that has started a pass on me: cover the lane it is heading for.
#    B) the player 300..700 behind, pulling out (0x80..0x180 across): by BLOCKP (0 never,
#       1 aggressive cars, 2 aggressive + steady), in a 1-in-8 time window per car.
        .set noreorder
        .set noat
        .text
lane:
        lui   $t8, 0x800B
        lw    $t8, -0x419C($t8)      # P1 progress
        lw    $t7, -0x70($t2)        # my progress
        lui   $at, 0x800B
        lh    $t6, -0x2CF8($at)      # game difficulty 0x800AD308: 1 easy, 2 normal, 3 hard
        subu  $t8, $t8, $t7          # g > 0: the player is ahead of me
        addiu $t6, $t6, -1           # prm row: 0 easy, 1 normal, 2 hard
        bgez  $t6, 62f
        nop
        li    $t6, 1
62:     sltiu $t4, $t6, 3
        bnez  $t4, 40f
        sll   $t6, $t6, 5
        li    $t6, 64
40:     lui   $at, %hi(PRM)
        addiu $at, $at, %lo(PRM)
        addu  $at, $at, $t6
        lhu   $t4, -0x10($t2)        # race arc: rank -> class (0 aggressive, 1 steady, 2 cautious)
        lui   $t6, 0x801F
        lw    $t6, 0x101C($t6)       # race phase 0..256 (from pass.s)
        andi  $t4, $t4, 0xF
        sltiu $t7, $t4, 3
        bnez  $t7, 41f
        move  $v0, $zero
        sltiu $t7, $t4, 6
        bnez  $t7, 41f
        li    $v0, 4
        li    $v0, 8
41:     lui   $a0, %hi(ARC)
        addiu $a0, $a0, %lo(ARC)
        addu  $a0, $a0, $v0
        lh    $t4, 0($a0)            # target offset ahead of the player at the start
        lh    $t7, 2($a0)            # ... at the finish
        nop
        subu  $t7, $t7, $t4
        mult  $t7, $t6
        mflo  $t7
        sra   $t7, $t7, 8
        addu  $t4, $t4, $t7          # target offset now
        lh    $t7, 24($at)           # ARCSHIFT: easy -1000, hard +1000
        nop
        addu  $t4, $t4, $t7
        addu  $t4, $t4, $t8          # err = g + offset: how far behind my target I am
        sra   $t4, $t4, 5            # bonus = err/32 (1/1024 units)
        lh    $t7, 20($at)           # ARCPOS
        nop
        slt   $v0, $t7, $t4
        beqz  $v0, 42f
        nop
        move  $t4, $t7
42:     lh    $t7, 22($at)           # ARCNEG
        nop
        addu  $v0, $t4, $t7
        bgez  $v0, 43f
        nop
        subu  $t4, $zero, $t7
43:     slti  $v0, $t6, 205          # final 20% of the race: no catch-up, only slowing
        bnez  $v0, 44f
        nop
        blez  $t4, 44f
        nop
        move  $t4, $zero
44:     lhu   $t7, -0x10($t2)        # tell pass.s whether I'm behind my arc target (raised cap)
        slt   $v0, $zero, $t4
        andi  $t7, $t7, 0xF
        lui   $t6, 0x801F
        addu  $t6, $t6, $t7
        sb    $v0, 0x1070($t6)
        addu  $t9, $t9, $t4
        bgtz  $t8, 13f               # the player is ahead of me: no leader easing
        nop
11:     subu  $t8, $zero, $t8        # my lead over the player
        lh    $t6, 30($at)           # EASESTART
        nop
        subu  $t8, $t8, $t6
        blez  $t8, 13f
        sra   $t8, $t8, 6            # ease = (lead - start)/64
        lh    $t6, 26($at)           # EASEMAX
        nop
        slt   $t4, $t6, $t8
        beqz  $t4, 14f
        nop
        move  $t8, $t6
14:     lh    $t6, 28($at)           # EASEN: only the top N race positions relax
        lw    $t7, -0x70($t2)        # my progress
        lui   $t4, 0x8010
        addiu $t4, $t4, 0x6F78       # opponent 0 (the player is behind me here)
        li    $v0, 7
17:     lw    $a0, 0x184($t4)
        addiu $v0, $v0, -1
        slt   $a0, $t7, $a0          # it is ahead of me
        subu  $t6, $t6, $a0
        bnez  $v0, 17b
        addiu $t4, $t4, 0x320
        blez  $t6, 13f               # not in the top N
        nop
        subu  $t9, $t9, $t8
13:     bgez  $t5, 0f                # t5 = gap ahead - 2000 (from chase tail)
        subu  $t8, $zero, $t5
        sra   $t8, $t8, 6            # closer = harder attack: up to +3% more at contact
        addu  $t9, $t9, $t8
0:      lui   $t8, 0x7FFF
        beq   $v1, $t8, 2f
        addiu $v1, $v1, -4000
        blez  $v1, 2f
        sra   $v1, $v1, 6
        slti  $t8, $v1, 51
        bnez  $t8, 1f
        nop
        li    $v1, 50
1:      subu  $t9, $t9, $v1
2:      lh    $t4, 0x44($t2)         # crashed?
        lh    $t5, 0x6A($t2)         # lane change active?
        lh    $t7, 0x38($t2)         # off the racing line already?
        or    $t4, $t4, $t5
        or    $t4, $t4, $t7
        bnez  $t4, 9f
        lhu   $t5, -0x10($t2)        # rank
        lui   $t6, 0x801F
        andi  $t5, $t5, 0xF
        addu  $t6, $t6, $t5
        lbu   $t6, 0x1010($t6)       # braking (from pass.s)
        sltiu $t7, $t5, 6            # cautious cars never block
        beqz  $t7, 9f
        nop
        bnez  $t6, 9f                # never block under braking
        nop
        beqz  $a1, 3f                # A) opponent behind that started a pass on me
        nop
        lw    $t8, 0x184($a1)
        lw    $t7, -0x70($t2)
        lh    $t4, 0x25E($a1)        # its lane-change flag
        subu  $t7, $t7, $t8          # its gap behind me
        beqz  $t4, 3f
        slti  $t4, $t7, 700
        beqz  $t4, 3f
        slti  $t4, $t7, 300
        bnez  $t4, 3f                # too close to move across safely
        lh    $t4, 0x172($a1)
        lh    $t7, -0x82($t2)        # my lateral
        nop
        subu  $t7, $t7, $t4
        bgez  $t7, 31f
        nop
        subu  $t7, $zero, $t7
31:     slti  $t7, $t7, 0x180        # already alongside: let it go
        beqz  $t7, 3f
        nop
        b     5f
        lh    $t8, 0x230($a1)        # cover the lane it is heading for
3:      lh    $t4, 12($at)           # B) the player: BLOCKP
        sltiu $t7, $t5, 3            # aggressive (rank 1-2)
        beqz  $t4, 9f
        addiu $t4, $t4, -1
        bnez  $t4, 32f               # 2: aggressive + steady
        nop
        beqz  $t7, 9f                # 1: aggressive only
        nop
32:     lui   $t6, 0x800A
        lw    $t6, 0x6178($t6)       # vblank
        sll   $t7, $t5, 5
        addu  $t7, $t7, $t5
        sll   $t4, $t5, 3
        addu  $t7, $t7, $t4          # rank*41 phase
        addu  $t6, $t6, $t7
        andi  $t7, $t6, 0xFF
        sltiu $t7, $t7, 32           # 1-in-8 window
        beqz  $t7, 9f
        lui   $t8, 0x800B
        lw    $t4, -0x419C($t8)      # P1 progress
        lw    $t7, -0x70($t2)
        nop
        subu  $t7, $t7, $t4          # player's gap behind me
        slti  $t4, $t7, 300
        bnez  $t4, 9f
        slti  $t4, $t7, 700
        beqz  $t4, 9f
        lh    $t8, -0x41AE($t8)      # P1 lateral (0x800ABE52)
        lh    $t7, -0x82($t2)
        nop
        subu  $t4, $t7, $t8
        bgez  $t4, 33f
        nop
        subu  $t4, $zero, $t4
33:     slti  $t7, $t4, 0x80         # still in my lane: nothing to cover
        bnez  $t7, 9f
        slti  $t7, $t4, 0x180        # pulling out but not alongside yet
        beqz  $t7, 9f
        nop
5:      nop                          # load delay (lh t8 in branch delay slot)
        slti  $t7, $t8, -0x220
        beqz  $t7, 6f
        nop
        li    $t8, -0x220
6:      slti  $t7, $t8, 0x221
        bnez  $t7, 7f
        nop
        li    $t8, 0x220
7:      lhu   $t7, 0x3C($t2)         # current target (racing line)
        li    $t4, 10
        sh    $t4, 0x38($t2)
        li    $t4, 1
        sh    $t4, 0x6A($t2)
        sw    $zero, 0x88($t2)
        sh    $t7, 0x3A($t2)
        sh    $t8, 0x3C($t2)
        subu  $t4, $t8, $t7
        sh    $t4, 0x6C($t2)
        li    $t4, 75
        sw    $t4, 0x40($t2)
9:      j     0x8000DB20
        nop
