# R4 JP v16 race rules, at 0x801F0400, called by "jal" at 0x80048FB8 inside the opponent speed
# function 0x80048E24 (s1 = car, s0 = car+0x1F4, speed<<8 at 0x4C(s0)).
# Difficulty: the game's 0x800AD308 (1 easy, 2 normal, 3 hard) selects a row of prm (at = row).
# Shared with lane.s: 0x801F1004 player's top speed this race, 0x801F1010+rank braking flag.
# Personality by table rank (car+0x1E4 & 0xF): 1-2 aggressive, 3-5 steady, 6-7 cautious.
# 0) Start (player progress < 20000): game's launch capped at START; no-ram 400.
# 1) Cap = max(CAPMIN, player top + CAPMARG) before and after all boosts (race-relative).
# 2) Braking (corner) flag; back cars (rank >= MISRANK) sometimes over-brake (-4/tick, 1/8 of the time).
# 3) Player floor: within PFRANGE behind the player, accelerate to player + PFLOOR (corners: -10).
# 4) Keep-up (within 3000: +5), straggler (>6000: +40), not while braking.
# 5) Slipstream (only if someone is within 2500 behind me): same lane, 300..900 behind, not braking: accelerate to its speed + SLIP; the
#    draft also counts towards the overtake edge.
# 6) Overtake: same lane within 1200, not braking, limit > its speed + EDGE(class) + EDGE adj:
#    pull out to a free side (600 / 0x180), hold 300.
# 7) Push alongside (>= 0x180): not the slower car -> >= its speed + PUSH(class) + PUSH adj.
# 8) No-ram: within 300 behind in my lane -> not faster than it.
        .set noreorder
        .set noat
        .text
pass:
        lui   $t0, 0x8010
        move  $a3, $zero             # 1 = race-start mode
        addiu $t0, $t0, 0x6F78       # opponent 0
        sltu  $t1, $s1, $t0
        bnez  $t1, 29f               # not an opponent
        lw    $t2, 0x184($s1)        # my progress
        lui   $at, 0x800B
        lh    $t1, -0x2CF8($at)      # game difficulty 0x800AD308: 1 easy, 2 normal, 3 hard
        nop
        addiu $t1, $t1, -1           # prm row: 0 easy, 1 normal, 2 hard
        bgez  $t1, 62f
        nop
        li    $t1, 1                 # unset: normal
62:     sltiu $t3, $t1, 3
        bnez  $t3, 40f
        sll   $t1, $t1, 5
        li    $t1, 64                # above hard: hard
40:     lui   $at, %hi(prm)
        addiu $at, $at, %lo(prm)
        addu  $at, $at, $t1          # at = difficulty row
        lui   $t1, 0x800B
        lw    $t1, -0x419C($t1)      # P1 progress
        lui   $t3, 0x800B
        lh    $t3, -0x4148($t3)      # P1 speed
        slti  $t1, $t1, 20000        # 1 = race start (ends for everyone together)
        bne   $s1, $t0, 41f          # opponent 0 keeps the player's top speed
        lui   $t4, 0x801F
        bnez  $t1, 42f               # start: reset it
        move  $t5, $zero
        lw    $t5, 0x1004($t4)
        nop
        slt   $t6, $t5, $t3
        beqz  $t6, 56f
        nop
        move  $t5, $t3
42:     sw    $t5, 0x1004($t4)
56:     lui   $t5, 0x800B            # race arc phase (0..256 over 2 laps) -> 0x801F101C
        lw    $t6, -0x419C($t5)      # P1 progress
        lw    $t7, -0x4194($t5)      # P1 distance into the lap (car+0x18C)
        bgez  $t6, 57f
        nop
        subu  $t7, $t7, $t6          # before the line: lap length = lap distance - progress
        sw    $t7, 0x100C($t4)
57:     lw    $t7, 0x100C($t4)       # lap length
        blez  $t6, 58f
        move  $t8, $zero
        sra   $t7, $t7, 7            # 2 laps / 256
        blez  $t7, 58f
        nop
        div   $zero, $t6, $t7
        mflo  $t8
        slti  $t9, $t8, 257
        bnez  $t9, 58f
        nop
        li    $t8, 256
58:     sw    $t8, 0x101C($t4)
41:     beqz  $t1, 1f
        lw    $t3, 0x4C($s0)
        lh    $t4, 8($at)            # start: the game's own launch, capped at START
        nop
        sll   $t4, $t4, 8
        slt   $t1, $t4, $t3
        beqz  $t1, 21f
        nop
        sw    $t4, 0x4C($s0)
21:     b     15f                    # find the car ahead for the no-ram rule
        li    $a3, 1
1:
        lh    $t4, 4($at)            # cap = max(CAPMIN, player's top speed this race + CAPMARG (+50 if behind my arc target))
        lh    $t5, 6($at)
        lui   $t6, 0x801F
        lw    $t6, 0x1004($t6)
        lhu   $t7, 0x1E4($s1)
        addu  $t5, $t5, $t6
        andi  $t7, $t7, 0xF
        lui   $t6, 0x801F
        addu  $t6, $t6, $t7
        lbu   $t6, 0x1070($t6)       # 1 = behind my race-arc target (from lane.s)
        nop
        beqz  $t6, 61f
        nop
        addiu $t5, $t5, 50
61:     slt   $t6, $t4, $t5
        beqz  $t6, 43f
        nop
        move  $t4, $t5
43:     sll   $t4, $t4, 8
        lw    $t3, 0x4C($s0)
        nop
        slt   $t1, $t4, $t3
        beqz  $t1, 25f
        nop
        sw    $t4, 0x4C($s0)
25:     lw    $t3, 0x4C($s0)         # this tick's speed (game's choice)
        lh    $t4, 0x1DA($s1)        # last tick's speed
        nop
        sra   $t3, $t3, 8
        addiu $t4, $t4, -1
        slt   $a2, $t3, $t4          # 1 = braking (corner): no boosts, no lane changes
        lhu   $t5, 0x1E4($s1)        # rank 1..7
        lui   $t6, 0x801F
        andi  $t5, $t5, 0xF
        addu  $t6, $t6, $t5
        sb    $a2, 0x1010($t6)       # braking flag for lane.s
        beqz  $a2, 26f
        lh    $t6, 14($at)           # MISRANK
        nop
        slt   $t6, $t5, $t6
        bnez  $t6, 26f
        lui   $t6, 0x800A
        lw    $t6, 0x6178($t6)       # vblank
        sll   $t7, $t5, 1
        addu  $t7, $t7, $t5
        srl   $t6, $t6, 7
        addu  $t6, $t6, $t7
        andi  $t6, $t6, 7
        bnez  $t6, 26f               # 1 window in 8 (~2 s): over-brake a little (driver error)
        lw    $t3, 0x4C($s0)
        nop
        addiu $t3, $t3, -0x400
        bgez  $t3, 44f
        nop
        move  $t3, $zero
44:     sw    $t3, 0x4C($s0)
26:     lh    $v1, 0($at)            # player floor: PFLOOR faster than the player,
        beqz  $a2, 27f
        nop
        li    $v1, -10               # in corners: level with the player (within 10)
27:     lui   $t9, 0x800B
        lw    $t9, -0x419C($t9)      # P1 progress
        lh    $t1, 2($at)            # PFRANGE
        subu  $t9, $t9, $t2          # player ahead of me by g
        blez  $t9, 15f
        slt   $t1, $t9, $t1
        beqz  $t1, 15f
        lui   $t1, 0x800B
        lh    $t1, -0x4148($t1)      # P1 speed
        lw    $t3, 0x4C($s0)
        addu  $t1, $t1, $v1
        sll   $t1, $t1, 8
        slt   $v0, $t3, $t1
        beqz  $v0, 15f
        addiu $t3, $t3, 0x800
        sw    $t3, 0x4C($s0)
15:     lui   $t5, 0x7FFF            # nearest gap ahead
        move  $t6, $zero             # its car ptr
        move  $t7, $t0
        li    $t8, 8
2:      lw    $t9, 0x184($t7)
        nop
        subu  $t9, $t9, $t2
        blez  $t9, 3f
        slt   $t1, $t9, $t5
        beqz  $t1, 3f
        nop
        move  $t5, $t9
        move  $t6, $t7
3:      addiu $t8, $t8, -1
        li    $t1, 1
        bne   $t8, $t1, 4f
        addiu $t7, $t7, 0x320
        lui   $t7, 0x800B
        addiu $t7, $t7, -0x4320      # P1 last
4:      bnez  $t8, 2b
        nop
        lh    $t1, 0x38($s0)         # overtaking (mode 10, long hold) with nobody within 1500 ahead: abort, come back
        li    $v0, 10
        bne   $t1, $v0, 60f
        lw    $t1, 0x40($s0)
        nop
        slti  $v0, $t1, 76
        bnez  $v0, 60f               # short hold = a block: leave it
        slti  $v0, $t5, 1500
        bnez  $v0, 60f
        li    $t1, 30
        sw    $t1, 0x40($s0)
60:     beqz  $t6, 30f
        slti  $t1, $t5, 3000
        bnez  $a3, 22f               # race start: no-ram rule only
        nop
        bnez  $a2, 16f               # braking: no floors (overtake moves still allowed)
        nop
        bnez  $t1, 20f
        slti  $t1, $t5, 6000
        bnez  $t1, 30f                # 3000..6000 behind: no floor
        nop
        lh    $t1, 0x1D8($t6)        # straggler (> 6000 behind the car ahead): close in hard
        lw    $t3, 0x4C($s0)
        addiu $t1, $t1, 20
        sll   $t1, $t1, 8
        slt   $v0, $t3, $t1
        beqz  $v0, 30f
        addiu $t3, $t3, 0x800
        b     30f
        sw    $t3, 0x4C($s0)
20:     lh    $t1, 0x1D8($t6)        # within 3000: keep up with it (+5), gently
        lw    $t3, 0x4C($s0)
        addiu $t1, $t1, 5
        sll   $t1, $t1, 8
        slt   $v0, $t3, $t1
        beqz  $v0, 16f
        addiu $t3, $t3, 0x300
        sw    $t3, 0x4C($s0)
16:     slti  $t1, $t5, 1200
        beqz  $t1, 30f
        nop
        lh    $t3, 0x172($t6)        # its lateral
        lh    $t4, 0x172($s1)        # my lateral
        nop
        subu  $t1, $t4, $t3
        bgez  $t1, 5f
        nop
        subu  $t1, $zero, $t1
5:      move  $t4, $t1               # |lateral diff|
        slti  $t1, $t4, 0x140
        beqz  $t1, 7f                # not in its lane
        nop
        bnez  $a2, 30f               # braking: no draft, no lane change
        nop
        move  $v0, $zero             # anyone (7 opponents + P1) within 2500 behind me?
        move  $t7, $t0
        li    $t8, 8
50:     lw    $t9, 0x184($t7)
        nop
        subu  $t9, $t2, $t9
        blez  $t9, 51f
        slti  $t1, $t9, 2500
        or    $v0, $v0, $t1
51:     addiu $t8, $t8, -1
        li    $t1, 1
        bne   $t8, $t1, 52f
        addiu $t7, $t7, 0x320
        lui   $t7, 0x800B
        addiu $t7, $t7, -0x4320
52:     bnez  $t8, 50b
        nop
        beqz  $v0, 45f               # nobody close behind: no draft (a front pair cannot escape)
        slti  $t1, $t5, 900          # slipstream: 300..900 behind in its lane
        beqz  $t1, 45f
        slti  $t1, $t5, 300
        bnez  $t1, 45f
        lh    $t1, 0x1D8($t6)
        lh    $v0, 16($at)           # SLIP
        lw    $t9, 0x4C($s0)
        addu  $t1, $t1, $v0
        sll   $t1, $t1, 8
        slt   $v0, $t9, $t1
        beqz  $v0, 45f
        addiu $t9, $t9, 0x300        # +3/tick until its speed + SLIP
        sw    $t9, 0x4C($s0)
45:     lhu   $t1, 0x1E4($s1)        # overtake edge by personality
        nop
        andi  $t1, $t1, 0xF
        sltiu $v0, $t1, 3
        bnez  $v0, 46f
        li    $v0, 5                 # aggressive
        sltiu $v0, $t1, 6
        bnez  $v0, 46f
        li    $v0, 10                # steady
        li    $v0, 18                # cautious
46:     lh    $t9, 10($at)           # difficulty edge adjust
        lh    $t1, 0x1D8($t6)        # its speed
        addu  $t9, $t9, $v0
        addu  $t9, $t9, $t1
        slti  $t1, $t5, 900          # drafting: the slipstream counts towards the edge
        beqz  $t1, 47f
        lh    $t1, 16($at)
        nop
        subu  $t9, $t9, $t1
47:     lh    $t1, 0x1DA($t6)        # it is braking into a corner and I'm not yet: out-brake (edge -6)
        lh    $v0, 0x1D8($t6)
        addiu $t1, $t1, -1
        slt   $t1, $v0, $t1
        beqz  $t1, 59f
        nop
        addiu $t9, $t9, -6
59:     lw    $v0, 0xF8($s0)         # my speed limit (potential)
        nop
        sra   $v0, $v0, 8
        slt   $v0, $t9, $v0
        beqz  $v0, 30f
        nop
        lh    $t1, 0x6A($s0)         # same lane: overtake move unless busy/crashed
        lh    $t9, 0x44($s0)
        nop
        or    $t1, $t1, $t9
        bnez  $t1, 30f
        li    $t9, -0x200
        bgtz  $t3, 6f                # it is right of centre -> pass on its left
        nop
        li    $t9, 0x200
6:      addu  $t9, $t9, $t3
        slti  $t1, $t9, -0x220
        beqz  $t1, 8f
        nop
        li    $t9, -0x220
8:      slti  $t1, $t9, 0x221
        bnez  $t1, 10f
        nop
        li    $t9, 0x220
10:     move  $t7, $t0               # target lane must be free: no car within 700 along
        li    $t8, 8                 # the track and 0x180 across of the target
33:     beq   $t7, $s1, 34f
        lw    $t1, 0x184($t7)
        nop
        subu  $t1, $t1, $t2
        bgez  $t1, 35f
        nop
        subu  $t1, $zero, $t1
35:     slti  $t1, $t1, 600
        beqz  $t1, 34f
        lh    $t1, 0x172($t7)
        nop
        subu  $t1, $t1, $t9
        bgez  $t1, 36f
        nop
        subu  $t1, $zero, $t1
36:     slti  $t1, $t1, 0x180
        bnez  $t1, 30f               # occupied: stay put
        nop
34:     addiu $t8, $t8, -1
        li    $t1, 1
        bne   $t8, $t1, 37f
        addiu $t7, $t7, 0x320
        lui   $t7, 0x800B
        addiu $t7, $t7, -0x4320
37:     bnez  $t8, 33b
        nop
        lui   $t7, 0x800A            # cooldown: at most one pass attempt per 4 s per car
        lw    $t7, 0x6178($t7)       # vblank
        lhu   $t8, 0x1E4($s1)
        lui   $v0, 0x801F
        andi  $t8, $t8, 0xF
        sll   $t8, $t8, 1
        addu  $v0, $v0, $t8
        lhu   $t8, 0x1040($v0)       # vblank of my last attempt
        andi  $t1, $t7, 0xFFFF
        subu  $t8, $t1, $t8
        andi  $t8, $t8, 0xFFFF
        sltiu $t8, $t8, 240
        bnez  $t8, 30f
        nop
        sh    $t1, 0x1040($v0)
        lhu   $t1, 0x3C($s0)         # current target (where it is heading now)
        li    $v0, 10
        sh    $v0, 0x38($s0)
        li    $v0, 1
        sh    $v0, 0x6A($s0)
        sw    $zero, 0x88($s0)
        sh    $t1, 0x3A($s0)
        sh    $t9, 0x3C($s0)
        subu  $v0, $t9, $t1
        sh    $v0, 0x6C($s0)
        li    $v0, 300
        b     30f
        sw    $v0, 0x40($s0)
7:      slti  $t1, $t4, 0x180        # push once mostly alongside (also in corners)
        bnez  $t1, 30f
        nop
        lh    $t1, 0x1D8($t6)        # its speed
        lw    $t3, 0x4C($s0)
        addiu $v0, $t1, -5
        sra   $t4, $t3, 8
        slt   $v0, $t4, $v0          # I'm the slower one (being passed): no push, let it clear
        bnez  $v0, 30f
        nop
        lhu   $t4, 0x1E4($s1)        # push margin by personality + difficulty adjust
        lh    $v0, 18($at)
        andi  $t4, $t4, 0xF
        sltiu $t9, $t4, 3
        bnez  $t9, 48f
        addiu $v0, $v0, 50           # aggressive
        sltiu $t9, $t4, 6
        bnez  $t9, 48f
        addiu $v0, $v0, -5           # steady 45
        addiu $v0, $v0, -10          # cautious 35
48:     addu  $t1, $t1, $v0
        sll   $t1, $t1, 8
        slt   $v0, $t3, $t1
        beqz  $v0, 30f
        nop
        sw    $t1, 0x4C($s0)
30:     beqz  $t6, 9f                # no ramming: within 500 behind a car in my lane and not
        slti  $t1, $t5, 300          # changing lane -> not faster than it
        beqz  $t1, 9f
        nop
        lh    $t1, 0x6A($s0)
        nop
        bnez  $t1, 9f
        lh    $t3, 0x172($t6)
        lh    $t4, 0x172($s1)
        nop
        subu  $t1, $t4, $t3
        bgez  $t1, 31f
        nop
        subu  $t1, $zero, $t1
31:     slti  $t1, $t1, 0x140
        beqz  $t1, 9f
        nop
        lh    $t1, 0x1D8($t6)
        lw    $t3, 0x4C($s0)
        bgez  $t1, 32f
        nop
        move  $t1, $zero
32:     sll   $t1, $t1, 8
        slt   $v0, $t1, $t3
        beqz  $v0, 9f
        nop
        sw    $t1, 0x4C($s0)
9:
        lh    $t4, 4($at)            # cap = max(CAPMIN, player's top speed this race + CAPMARG (+50 if behind my arc target))
        lh    $t5, 6($at)
        lui   $t6, 0x801F
        lw    $t6, 0x1004($t6)
        lhu   $t7, 0x1E4($s1)
        addu  $t5, $t5, $t6
        andi  $t7, $t7, 0xF
        lui   $t6, 0x801F
        addu  $t6, $t6, $t7
        lbu   $t6, 0x1070($t6)       # 1 = behind my race-arc target (from lane.s)
        nop
        beqz  $t6, 61f
        nop
        addiu $t5, $t5, 50
61:     slt   $t6, $t4, $t5
        beqz  $t6, 49f
        nop
        move  $t4, $t5
49:     sll   $t4, $t4, 8
        lw    $t3, 0x4C($s0)
        nop
        slt   $t1, $t4, $t3
        beqz  $t1, 29f
        nop
        sw    $t4, 0x4C($s0)
29:     jr    $ra
        nop
22:     slti  $t1, $t5, 400          # start: within 400 behind a car in my lane ->
        beqz  $t1, 9b                #        not faster than it (no ramming off the line)
        nop
        lh    $t3, 0x172($t6)
        lh    $t4, 0x172($s1)
        nop
        subu  $t1, $t4, $t3
        bgez  $t1, 23f
        nop
        subu  $t1, $zero, $t1
23:     slti  $t1, $t1, 0x140
        beqz  $t1, 9b
        nop
        lh    $t1, 0x1D8($t6)
        lw    $t3, 0x4C($s0)
        bgez  $t1, 24f
        nop
        move  $t1, $zero
24:     sll   $t1, $t1, 8
        slt   $v0, $t1, $t3
        beqz  $v0, 9b
        nop
        b     9b
        sw    $t1, 0x4C($s0)

        .align 2
# rows of 16 halfwords: PFLOOR PFRANGE CAPMIN CAPMARG START EDGEADJ BLOCKP MISRANK SLIP(0 = no draft) PUSHADJ ARCPOS ARCNEG ARCSHIFT
#   EASEMAX EASEN EASESTART: the top EASEN race positions, when more than EASESTART ahead of the player, ease off by (lead-start)/64, max EASEMAX
prm:    .half 10, 5000, 1250, 30, 1200, 0, 1, 6, 0, 0, 150, 100, 0, 100, 3, 1500         # 0 easy (= normal, leader easing: top 3 > 1500 ahead)
        .half 10, 5000, 1250, 30, 1200, 0, 1, 6, 0, 0, 150, 100, 0, 70, 1, 2500          # 1 normal
        .half 10, 5000, 1250, 30, 1200, 0, 1, 6, 0, 0, 150, 100, 0, 60, 1, 6000          # 2 hard (= normal, leader easing: 1st > 6000 ahead)
# race arc (v18, Pure-style): target offset ahead of the player at the start / at the finish, per class
arc:    .half 2500, 0                # aggressive (rank 1-2): ahead early, level with the player at the end
        .half 1000, -1000            # steady (3-5): pass the player early, slip back
        .half -500, -2500            # cautious (6-7): behind
