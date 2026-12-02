#Ella Cape
.data
start_time: .word 0

digit_font:
    .word 7,5,5,5,7
    .word 2,6,2,2,7
    .word 7,1,7,4,7
    .word 7,1,7,1,7
    .word 5,5,7,1,1
    .word 7,4,7,1,7
    .word 7,4,7,5,7
    .word 7,1,1,1,1
    .word 7,5,7,5,7
    .word 7,5,7,1,7
    .word 7,2,2,2,2
    .word 7,2,2,2,7
    .word 5,7,7,5,5
    .word 7,4,7,4,7
    .word 0,2,0,2,0

.text
.globl main 				#can be deleted

main: 					#lines 24-36 can be deleted if we already have a main (except for jal start_timer if we dont have one)
    # Put this line where the game starts to save start time
    jal start_timer			#dont delete this yet maybe

    #delete these when real game is added
    # They wait 3000 ms so the screen shows TIME: 003 for now
    li $v0, 32
    li $a0, 3000
    syscall

    # Put this line where player hits an obstacle to show the death screen
    j game_over

game_over:				#delete if obstacles.asm has the transtion from game to gameover screen
    jal death_screen
    jal draw_dead_text
    jal show_time

    li $v0, 10
    syscall

start_timer:
    li $v0, 30
    syscall
    la $t0, start_time
    sw $a0, 0($t0)
    jr $ra

draw_dead_text:
    addi $sp, $sp, -4
    sw $ra, 0($sp)

    li $t4, 0x000000
    li $a0, 19
    li $a1, 12
    li $a2, 4
    li $a3, 7
    jal draw_rect
    li $a0, 25
    li $a1, 12
    li $a2, 4
    li $a3, 7
    jal draw_rect
    li $a0, 31
    li $a1, 12
    li $a2, 4
    li $a3, 7
    jal draw_rect
    li $a0, 37
    li $a1, 12
    li $a2, 4
    li $a3, 7
    jal draw_rect

    li $t4, 0xFF0000
    li $a0, 20
    li $a1, 13
    li $a2, 2
    li $a3, 5
    jal draw_rect
    li $a0, 27
    li $a1, 13
    li $a2, 2
    li $a3, 2
    jal draw_rect
    li $a0, 27
    li $a1, 16
    li $a2, 2
    li $a3, 2
    jal draw_rect
    li $a0, 32
    li $a1, 13
    li $a2, 2
    li $a3, 2
    jal draw_rect
    li $a0, 32
    li $a1, 16
    li $a2, 2
    li $a3, 3
    jal draw_rect
    li $a0, 38
    li $a1, 13
    li $a2, 2
    li $a3, 5
    jal draw_rect

    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

show_time:
    addi $sp, $sp, -8
    sw $ra, 0($sp)
    sw $s0, 4($sp)

    li $a0, 10
    li $a1, 16
    li $a2, 22
    jal draw_digit
    li $a0, 11
    li $a1, 20
    li $a2, 22
    jal draw_digit
    li $a0, 12
    li $a1, 24
    li $a2, 22
    jal draw_digit
    li $a0, 13
    li $a1, 28
    li $a2, 22
    jal draw_digit
    li $a0, 14
    li $a1, 32
    li $a2, 22
    jal draw_digit

    li $v0, 30
    syscall
    la $t0, start_time
    lw $t1, 0($t0)
    subu $t2, $a0, $t1
    li $t3, 1000
    divu $t2, $t3
    mflo $s0
    li $t3, 999
    ble $s0, $t3, time_ok
    move $s0, $t3
time_ok:
    li $t3, 100
    div $s0, $t3
    mflo $a0
    mfhi $s0
    li $a1, 37
    li $a2, 22
    jal draw_digit

    li $t3, 10
    div $s0, $t3
    mflo $a0
    mfhi $s0
    li $a1, 41
    li $a2, 22
    jal draw_digit

    move $a0, $s0
    li $a1, 45
    li $a2, 22
    jal draw_digit

    lw $ra, 0($sp)
    lw $s0, 4($sp)
    addi $sp, $sp, 8
    jr $ra

draw_digit:
    addi $sp, $sp, -24
    sw $ra, 0($sp)
    sw $s0, 4($sp)
    sw $s1, 8($sp)
    sw $s2, 12($sp)
    sw $s3, 16($sp)
    sw $s4, 20($sp)

    la $s0, digit_font
    li $t0, 20
    mul $t0, $a0, $t0
    add $s0, $s0, $t0
    move $s1, $a1
    move $s2, $a2
    li $s3, 0
dd_row:
    beq $s3, 5, dd_done
    lw $t9, 0($s0)
    li $s4, 0
dd_col:
    beq $s4, 3, dd_next_row
    li $t0, 2
    sub $t0, $t0, $s4
    srlv $t1, $t9, $t0
    andi $t1, $t1, 1
    beq $t1, $zero, dd_skip
    add $a0, $s1, $s4
    add $a1, $s2, $s3
    li $a2, 0xFFFFFF
    jal draw_pixel
dd_skip:
    addi $s4, $s4, 1
    j dd_col
dd_next_row:
    addi $s0, $s0, 4
    addi $s3, $s3, 1
    j dd_row
dd_done:
    lw $ra, 0($sp)
    lw $s0, 4($sp)
    lw $s1, 8($sp)
    lw $s2, 12($sp)
    lw $s3, 16($sp)
    lw $s4, 20($sp)
    addi $sp, $sp, 24
    jr $ra

death_screen:
    li $t0, 0x10040000
    li $t1, 0xFF0000
    li $t2, 2048
fill_loop:
    beq $t2, $zero, end_fill
    sw $t1, 0($t0)
    addi $t0, $t0, 4
    addi $t2, $t2, -1
    j fill_loop
end_fill:
    jr $ra

draw_rect:
    addi $sp, $sp, -4
    sw $ra, 0($sp)

    li $t5, 0
row_loop:
    beq $t5, $a3, end_rect
    li $t6, 0
col_loop:
    beq $t6, $a2, next_row

    add $t7, $a0, $t6
    add $t8, $a1, $t5

    addi $sp, $sp, -16
    sw $a0, 0($sp)
    sw $a1, 4($sp)
    sw $a2, 8($sp)
    sw $t4, 12($sp)

    move $a0, $t7
    move $a1, $t8
    move $a2, $t4
    jal draw_pixel

    lw $a0, 0($sp)
    lw $a1, 4($sp)
    lw $a2, 8($sp)
    lw $t4, 12($sp)
    addi $sp, $sp, 16

    addi $t6, $t6, 1
    j col_loop

next_row:
    addi $t5, $t5, 1
    j row_loop

end_rect:
    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

draw_pixel:
    li $t0, 0x10040000
    li $t1, 64
    mul $t2, $a1, $t1
    add $t2, $t2, $a0
    sll $t2, $t2, 2
    add $t0, $t0, $t2
    sw $a2, 0($t0)
    jr $ra

clear_screen:
    li $t0, 0x10040000
    li $t1, 0x000000
    li $t2, 2048
clear_loop:
    beq $t2, $zero, end_clear
    sw $t1, 0($t0)
    addi $t0, $t0, 4
    addi $t2, $t2, -1
    j clear_loop
end_clear:
    jr $ra
