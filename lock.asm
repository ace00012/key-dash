#Ella Cape
#512x256, unit 8x8 (64 x 32 grid), base 0x10040000 (heap)

.data
lockX:     .word 27
lockY:     .word 15
lockState: .word 0
lockStep:  .word 0
lockTimer: .word 0

.text

# TEST MAIN (delete when merging)
.globl main
main:
    jal test_clear
    jal lock_draw

    li $v0, 32
    li $a0, 1000
    syscall

    li $a0, 29
    li $a1, 16
    li $a2, 5
    li $a3, 5
    jal lock_check_hit

    li $s7, 30
test_frames:
    jal test_clear
    jal lock_draw
    li $v0, 32
    li $a0, 50
    syscall
    addi $s7,$s7, -1
    bgtz $s7, test_frames

    li $v0, 10
    syscall

test_clear:
    li $t0, 0x10040000
    li $t2, 2048
tc_loop:
    sw $zero, 0($t0)
    addi $t0,$t0, 4
    addi $t2,$t2, -1
    bnez $t2, tc_loop
    jr $ra

##DELETE ^^^^^^^^


lock_check_hit:        # checks if key touches lock ($a0=keyX, $a1=keyY, $a2=w, $a3=h)
    lw $t0, lockState
    bne $t0,$zero, lch_done

    lw $t2, lockX
    lw $t3, lockY

    addi $t4,$t2, 5
    bge $a0,$t4, lch_done
    add $t5, $a0,$a2
    ble $t5,$t2, lch_done

    addi $t4,$t3, -2
    add $t6, $a1,$a3
    ble $t6,$t4, lch_done

    addi $t4,$t3, 3
    bge $a1,$t4, lch_done

    li $t0, 1
    sw $t0, lockState
    sw $zero, lockStep
    sw $zero, lockTimer
lch_done:
    lw $t0, lockState
    li $t1, 2
    seq $v0, $t0,$t1
    jr $ra

lock_reset:
    sw $zero, lockState
    sw $zero, lockStep
    sw $zero, lockTimer
    jr $ra

lock_draw:
    addi $sp,$sp, -24
    sw $ra, 0($sp)
    sw $s0, 4($sp)
    sw $s1, 8($sp)
    sw $s2, 12($sp)
    sw $s3, 16($sp)
    sw $s4, 20($sp)

    lw $s0, lockX
    lw $s1, lockY
    lw $t0, lockState

    beq $t0,$zero, pose_closed
    li $t1, 2
    beq $t0,$t1, pose_open

    #$s2=shackle lift, $s3=right leg on/off, $s4=keyhole color
    lw $t2, lockStep
    li $s4, 0x00CC00
    li $s2, 0
    li $s3, 1
    beq $t2,$zero, anim_advance    #green hole shows
    li $s2, 1
    li $t3, 1
    beq $t2,$t3, anim_advance      #lock opens
    li $s3, 0

anim_advance:
    lw $t4, lockTimer
    addi $t4,$t4, 1
    li $t5, 4
    blt $t4,$t5, anim_store
    li $t4, 0
    addi $t2,$t2, 1
    sw $t2, lockStep
    li $t5, 3
    blt $t2,$t5, anim_store
    li $t6, 2
    sw $t6, lockState
anim_store:
    sw $t4, lockTimer
    j do_draw

pose_closed:
    li $s2, 0
    li $s3, 1
    li $s4, 0x000000
    j do_draw

pose_open:
    li $s2, 0
    li $s3, 0
    li $s4, 0x00CC00

do_draw:
    jal draw_lock_custom

    lw $ra, 0($sp)
    lw $s0, 4($sp)
    lw $s1, 8($sp)
    lw $s2, 12($sp)
    lw $s3, 16($sp)
    lw $s4, 20($sp)
    addi $sp,$sp, 24
    jr $ra

draw_lock_custom:
    addi $sp,$sp, -4
    sw $ra, 0($sp)

    # Gold Body
    move $a0,$s0
    move $a1,$s1
    li $a2, 5
    li $a3, 3
    li $t4, 0xFFD700
    jal draw_rect

    # Keyhole
    addi $a0,$s0, 2
    addi $a1,$s1, 1
    li $a2, 1
    li $a3, 1
    move $t4,$s4
    jal draw_rect

    # Silver Shackle
    li $t4, 0xC0C0C0

    addi $a0,$s0, 1
    sub $a1, $s1,$s2
    addi $a1,$a1, -1
    li $a2, 1
    li $a3, 1
    jal draw_rect

    addi $a0,$s0, 1
    sub $a1, $s1,$s2
    addi $a1,$a1, -2
    li $a2, 3
    li $a3, 1
    jal draw_rect

    beq $s3,$zero, skip_right_leg
    addi $a0,$s0, 3
    sub $a1, $s1,$s2
    addi $a1,$a1, -1
    li $a2, 1
    li $a3, 1
    jal draw_rect
skip_right_leg:

    lw $ra, 0($sp)
    addi $sp,$sp, 4
    jr $ra

draw_rect:
    addi $sp,$sp, -4
    sw $ra, 0($sp)
    li $t5, 0               
row_loop:
    beq $t5,$a3, end_rect  
    li $t6, 0               
col_loop:
    beq $t6,$a2, next_row  
    add $t7, $a0,$t6       
    add $t8, $a1,$t5       
    addi $sp,$sp, -16
    sw $a0, 0($sp)
    sw $a1, 4($sp)
    sw $a2, 8($sp)
    sw $t4, 12($sp)
    move $a0,$t7           
    move $a1,$t8           
    move $a2,$t4           
    jal draw_pixel
    lw $a0, 0($sp)
    lw $a1, 4($sp)
    lw $a2, 8($sp)
