#Ella Cape
#512x256, unit 8x8 (64 x 32 grid), base 0x10040000 (heap)

# HOW TO USE FROM THE MAIN GAME LOOP:
#
#   Every frame, after the key has moved:
#       lw $a0, keyX            # key top-left X
#       lw $a1, keyY            # key top-left Y
#       li $a2, 5               # key width
#       li $a3, 5               # key height
#       jal lock_check_hit      # starts the unlock animation when touched
#                               # returns $v0 = 1 once the animation is
#                               # FINISHED (lock fully open), else 0
#
#   Every frame, when drawing (after clearing the screen):
#       jal lock_draw           # draws locked / animating / open lock.
#                               # MUST be called every frame - the
#                               # animation advances each time it's called.
#
#   When starting a new level:
#       jal lock_reset          # locks it again
#
# Unlock animation (3 steps, each lasts ANIM_FRAMES calls of lock_draw):
#   1. keyhole flashes green
#   2. shackle pops up
#   3. shackle pops up and the right leg disconnects
#   then it stays OPEN.
#
# Lock layout (5 wide x 5 tall), lockX/lockY = top-left of the BODY:
#       .###.     <- shackle top   (lockY - 2)
#       .#.#.     <- shackle legs  (lockY - 1)
#       GGGGG     <- body          (lockY .. lockY + 2)
#       GGKGG
#       GGGGG
# The shackle rises 1 more unit during the animation, so keep lockY >= 3.
# To sit on the ground: lockY = groundY - 3.
#
# NOTE: lock_draw / draw_rect / draw_pixel use $t0-$t8 and $a0-$a3.
# =========================================================
.data
lockX:     .word 64
lockY:     .word 23
lockState: .word -1             # -1 = inactive, 0 = locked, 1 = unlocking (animating), 2 = open
lockStep:  .word 0              # which animation step (0..2)
lockTimer: .word 0              # frames spent on the current step
lockStopX: .word 58

.text
.globl lock_check_hit, lock_draw, lock_reset, lock_update, lock_spawn



# =========================================================
# LOCK CODE
# =========================================================

# ---------------------------------------------------------
# lock_check_hit
# in:  $a0 = key X, $a1 = key Y, $a2 = key width, $a3 = key height
# out: $v0 = 1 if lock is fully open (animation done), else 0
# If the key touches a locked lock, the unlock animation starts.
# ---------------------------------------------------------
lock_check_hit:
    lw $t0, lockState
    bne $t0, $zero, lch_done        # already unlocking / open

    lw $t2, lockX                   # lock left
    lw $t3, lockY

    addi $t4, $t2, 5                # lock right
    bge $a0, $t4, lch_done          # key is right of lock
    add $t5, $a0, $a2               # key right
    ble $t5, $t2, lch_done          # key is left of lock

    addi $t4, $t3, -2               # lock top (top of shackle)
    add $t6, $a1, $a3               # key bottom
    ble $t6, $t4, lch_done          # key is above lock

    addi $t4, $t3, 3                # lock bottom
    bge $a1, $t4, lch_done          # key is below lock

    li $t0, 1                       # TOUCHED -> start unlock animation
    sw $t0, lockState
    sw $zero, lockStep
    sw $zero, lockTimer
lch_done:
    lw $t0, lockState
    li $t1, 2
    seq $v0, $t0, $t1              # $v0 = 1 only when fully open
    jr $ra

# ---------------------------------------------------------
# lock_reset: relock for a new level
# ---------------------------------------------------------
lock_reset:
    li $t0, 64
    sw $t0, lockX
    li $t0, 23
    sw $t0, lockY
    li $t0, -1
    sw $t0, lockState
    sw $zero, lockStep
    sw $zero, lockTimer
    jr $ra

# ---------------------------------------------------------
# lock_draw: draws the lock for the current state and advances
# the unlock animation. Call once per frame.
# ---------------------------------------------------------
lock_draw:
    lw $t0, lockState
    bltz $t0, lock_draw_return
    addi $sp, $sp, -24
    sw $ra, 0($sp)
    sw $s0, 4($sp)
    sw $s1, 8($sp)
    sw $s2, 12($sp)
    sw $s3, 16($sp)
    sw $s4, 20($sp)

    lw $s0, lockX
    lw $s1, lockY

    # Parameters for draw_lock_custom:
    #   $s2 = how many units the shackle is raised
    #   $s3 = 1 if the right leg of the shackle is drawn, 0 if not
    #   $s4 = keyhole color
    beq $t0, $zero, pose_closed
    li $t1, 2
    beq $t0, $t1, pose_open

    # ---- state 1: unlocking animation ----
    lw $t2, lockStep
    li $s4, 0x00CC00                # green keyhole during animation
    li $s2, 0
    li $s3, 1
    beq $t2, $zero, anim_advance    # step 0: keyhole flash
    li $s2, 1
    li $t3, 1
    beq $t2, $t3, anim_advance      # step 1: shackle pops up
    li $s3, 0                       # step 2: popped up + right leg off

anim_advance:
    lw $t4, lockTimer
    addi $t4, $t4, 1
    li $t5, 4                       # ANIM_FRAMES: frames per step (speed)
    blt $t4, $t5, anim_store
    li $t4, 0                       # move to next step
    addi $t2, $t2, 1
    sw $t2, lockStep
    li $t5, 3                       # 3 steps total
    blt $t2, $t5, anim_store
    li $t6, 2                       # animation done -> fully open
    sw $t6, lockState
anim_store:
    sw $t4, lockTimer
    j do_draw

pose_closed:
    li $s2, 0
    li $s3, 1
    li $s4, 0x000000                # black keyhole
    j do_draw

pose_open:
    li $s2, 0
    li $s3, 0
    li $s4, 0x00CC00                # green keyhole

do_draw:
    jal draw_lock_custom

    lw $ra, 0($sp)
    lw $s0, 4($sp)
    lw $s1, 8($sp)
    lw $s2, 12($sp)
    lw $s3, 16($sp)
    lw $s4, 20($sp)
    addi $sp, $sp, 24
    jr $ra

# =========================================================
# draw_lock_custom
#   $s0 = body left X, $s1 = body top Y
#   $s2 = shackle raise (units), $s3 = draw right leg? (1/0)
#   $s4 = keyhole color
# =========================================================
draw_lock_custom:
    addi $sp, $sp, -4
    sw $ra, 0($sp)

    # Gold Body (5 x 3)
    move $a0, $s0
    move $a1, $s1
    li $a2, 5
    li $a3, 3
    li $t4, 0xFFD700
    jal draw_rect

    # Keyhole (1 x 1)
    addi $a0, $s0, 2
    addi $a1, $s1, 1
    li $a2, 1
    li $a3, 1
    move $t4, $s4
    jal draw_rect

    # Silver Shackle
    li $t4, 0xC0C0C0

    addi $a0, $s0, 1        # Left Leg
    sub $a1, $s1, $s2
    addi $a1, $a1, -1
    li $a2, 1
    li $a3, 1
    jal draw_rect

    addi $a0, $s0, 1        # Top Bar
    sub $a1, $s1, $s2
    addi $a1, $a1, -2
    li $a2, 3
    li $a3, 1
    jal draw_rect

    beq $s3, $zero, skip_right_leg
    addi $a0, $s0, 3        # Right Leg
    sub $a1, $s1, $s2
    addi $a1, $a1, -1
    li $a2, 1
    li $a3, 1
    jal draw_rect
skip_right_leg:

    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

lock_draw_return:
    jr $ra
    
lock_update:
    lw $t0, lockState
    bnez $t0, lock_update_return # If lock state is not 0, do not move lock
    
    lw $t0, lockX
    lw $t1, lockStopX
    ble $t0, $t1, lock_update_return # If lockX is at or less than stopping X position, return
    subiu $t0, $t0, 1
    sw $t0, lockX
    
lock_update_return:
    jr $ra

lock_spawn:
    lw $t0, lockState
    bne $t0, -1, lock_spawn_return # if lockState is not -1, return
    sw $zero, lockState # Set lockState to 0 (locked)
    
lock_spawn_return:
    jr $ra