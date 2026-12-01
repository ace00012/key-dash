#Ella Cape
#512x256, unit 8x8 (64 x 32 grid), base 0x10040000 (heap)

.data
lockX:     .word 64
lockY:     .word 23
lockState: .word -1             # -1 = inactive, 0 = locked, 1 = unlocking (animating), 2 = open
lockStep:  .word 0              #which animation step
lockTimer: .word 0              #frames spent on the current step
lockStopX: .word 58

.text
.globl lock_check_hit, lock_draw, lock_reset, lock_update, lock_spawn

# lock_check_hit
# in:  $a0 = key X, $a1 = key Y, $a2 = key width, $a3 = key height
# out: $v0 = 1 if lock is fully open (animation done), else 0
# If key touches lock, the unlock animation starts.

lock_check_hit:
    lw $t0, lockState
    bne $t0, $zero, lch_done        # already unlocking / open

    lw $t2, lockX                  
    lw $t3, lockY

    addi $t4, $t2, 5            
    bge $a0, $t4, lch_done         
    add $t5, $a0, $a2               
    ble $t5, $t2, lch_done          

    addi $t4, $t3, -2               
    add $t6, $a1, $a3               
    ble $t6, $t4, lch_done          

    addi $t4, $t3, 3              
    bge $a1, $t4, lch_done         

    li $t0, 1                       #start unlock animation
    sw $t0, lockState
    sw $zero, lockStep
    sw $zero, lockTimer
lch_done:
    lw $t0, lockState
    li $t1, 2
    seq $v0, $t0, $t1              #$v0 = 1 only when fully open
    jr $ra


#relock for a new level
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
#draws the lock for the current state and advances the unlock animation. Call once per frame.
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

    # Parameters:
    #   $s2 = num of units the shackle is raised
    #   $s3 = 1 if the right leg of the shackle is drawn, 0 if not
    #   $s4 = keyhole color
    beq $t0, $zero, pose_closed
    li $t1, 2
    beq $t0, $t1, pose_open

    #state 1: unlocking animation
    lw $t2, lockStep
    li $s4, 0x00CC00                # green keyhole during animation
    li $s2, 0
    li $s3, 1
    beq $t2, $zero, anim_advance    #keyhole flash
    li $s2, 1
    li $t3, 1
    beq $t2, $t3, anim_advance      #shackle pops up
    li $s3, 0                       

anim_advance:
    lw $t4, lockTimer
    addi $t4, $t4, 1
    li $t5, 4                       #frames per step (speed)
    blt $t4, $t5, anim_store
    li $t4, 0                       #move to next step
    addi $t2, $t2, 1
    sw $t2, lockStep
    li $t5, 3                       #3 steps total
    blt $t2, $t5, anim_store
    li $t6, 2                       #animation done, lock is fully open
    sw $t6, lockState
anim_store:
    sw $t4, lockTimer
    j do_draw

pose_closed:
    li $s2, 0
    li $s3, 1
    li $s4, 0x000000                #black keyhole
    j do_draw

pose_open:
    li $s2, 0
    li $s3, 0
    li $s4, 0x00CC00                #green keyhole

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

# draw_lock_custom
#$s0 = body left X 
#$s1 = body top Y
#$s2 = shackle raise (units)
#$s3 = draw right leg
#$s4 = keyhole color
draw_lock_custom:
    addi $sp, $sp, -4
    sw $ra, 0($sp)

    move $a0, $s0
    move $a1, $s1
    li $a2, 5
    li $a3, 3
    li $t4, 0xFFD700
    jal draw_rect

    addi $a0, $s0, 2
    addi $a1, $s1, 1
    li $a2, 1
    li $a3, 1
    move $t4, $s4
    jal draw_rect

    li $t4, 0xC0C0C0

    addi $a0, $s0, 1       
    sub $a1, $s1, $s2
    addi $a1, $a1, -1
    li $a2, 1
    li $a3, 1
    jal draw_rect

    addi $a0, $s0, 1       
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
