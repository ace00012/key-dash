#Michael Sears
.data

# Stores the character sprite, letter patterns, and title screen text
sprite: .byte 1,1,1,0,0,0,0
        .byte 1,0,1,1,1,1,1
        .byte 1,1,1,0,1,0,1

font:   .byte 2,5,7,5,5
        .byte 0,0,0,0,0
        .byte 3,4,4,4,3
        .byte 6,5,5,5,6
        .byte 7,4,6,4,7
        .byte 0,0,0,0,0
        .byte 0,0,0,0,0
        .byte 5,5,7,5,5
        .byte 0,0,0,0,0
        .byte 0,0,0,0,0
        .byte 0,0,0,0,0
        .byte 0,0,0,0,0
        .byte 0,0,0,0,0
        .byte 0,0,0,0,0
        .byte 2,5,5,5,2
        .byte 6,5,6,4,4
        .byte 0,0,0,0,0
        .byte 6,5,6,5,5
        .byte 3,4,2,1,6
        .byte 7,2,2,2,2
        .byte 0,0,0,0,0
        .byte 0,0,0,0,0
        .byte 0,0,0,0,0
        .byte 0,0,0,0,0
        .byte 0,0,0,0,0
        .byte 0,0,0,0,0

title:  .asciiz "DASH"
line1:  .asciiz "PRESS SPACE"
line2:  .asciiz "TO START"

.text
.globl draw_sprite, start_screen

# Displays the title screen and starts the program
start_screen:
    jal clear_screen

    # Title screen
    li $a0, 17
    li $a1, 2
    li $a2, 0x00FFD700
    li $a3, 2
    la $v1, title
    jal draw_text

    li $a0, 28
    li $a1, 14
    li $a2, 0x00FFD700
    jal draw_sprite

    li $a0, 10
    li $a1, 20
    li $a2, 0x00FFFFFF
    li $a3, 1
    la $v1, line1
    jal draw_text

    li $a0, 16
    li $a1, 26
    li $a2, 0x00FFFFFF
    li $a3, 1
    la $v1, line2
    jal draw_text
    
    # move buffer frame to display frame
    jal complete_frame

# Waits for the player to press the spacebar
wait_for_space:
    # play music. will check for spacebar press there
    jal theme_song_audio

    jal clear_screen

# Moves the character onto the screen from the left
    li $s0, -7

enter_loop:
    move $a0, $s0
    li $a1, 23
    li $a2, 0x00FFD700
    jal draw_sprite

    li $v0, 32
    li $a0, 40
    syscall
    
    # move buffer frame to display frame
    jal complete_frame

    beq $s0, 32, game_loop

    move $a0, $s0
    li $a1, 23
    li $a2, 0
    jal draw_sprite
    

    addi $s0, $s0, 1
    j enter_loop

# Checks the keyboard input to detect a spacebar press
check_space:
    li $t1, 0xffff0000
    lw $t0, 0($t1)
    beqz $t0, no_key

    li $t1, 0xffff0004
    lw $t2, 0($t1)
    li $t3, 32
    seq $v0, $t2, $t3
    jr $ra

no_key:
    move $v0, $zero
    jr $ra


# Clears the entire bitmap display
clear_screen:
    li $t0, 0x10008000
    li $t1, 2048

clear_loop:
    sw $zero, 0($t0)
    addi $t0, $t0, 4
    addi $t1, $t1, -1
    bgtz $t1, clear_loop
    jr $ra


# Draws the character using the stored sprite pattern
draw_sprite:
    la $t0, sprite
    li $t1, 0

sprite_row:
    li $t2, 0

sprite_col:
    lb $t3, 0($t0)
    addi $t0, $t0, 1
    beqz $t3, sprite_skip

    add $t4, $a0, $t2
    add $t5, $a1, $t1

    bltz $t4, sprite_skip
    bge $t4, 64, sprite_skip
    bltz $t5, sprite_skip
    bge $t5, 32, sprite_skip

    sll $t6, $t5, 6
    add $t6, $t6, $t4
    sll $t6, $t6, 2
    li $t7, 0x10008000
    add $t6, $t6, $t7
    sw $a2, 0($t6)

sprite_skip:
    addi $t2, $t2, 1
    blt $t2, 7, sprite_col

    addi $t1, $t1, 1
    blt $t1, 3, sprite_row

    jr $ra


# Draws a square of pixels at a given position and size
draw_block:
    li $t0, 0

block_row:
    li $t1, 0

block_col:
    add $t2, $a0, $t1
    add $t3, $a1, $t0

    bltz $t2, block_skip
    bge $t2, 64, block_skip
    bltz $t3, block_skip
    bge $t3, 32, block_skip

    sll $t4, $t3, 6
    add $t4, $t4, $t2
    sll $t4, $t4, 2
    li $t5, 0x10008000
    add $t4, $t4, $t5
    sw $a2, 0($t4)

block_skip:
    addi $t1, $t1, 1
    blt $t1, $a3, block_col

    addi $t0, $t0, 1
    blt $t0, $a3, block_row

    jr $ra


# Draws words on the screen using the font table
draw_text:
    addi $sp, $sp, -24
    sw $ra, 0($sp)
    sw $s0, 4($sp)
    sw $s1, 8($sp)
    sw $s2, 12($sp)
    sw $s3, 16($sp)
    sw $s4, 20($sp)

    move $s0, $a0
    move $s1, $a1
    move $s2, $a2
    move $s3, $a3
    move $s4, $v1

text_next:
    lb $t0, 0($s4)
    beqz $t0, text_done
    addi $s4, $s4, 1

    li $t1, 32
    beq $t0, $t1, text_advance

    addi $t0, $t0, -65
    sll $t1, $t0, 2
    add $t1, $t1, $t0

    la $t8, font
    add $t8, $t8, $t1
    li $t6, 0

letter_row:
    lb $t9, 0($t8)
    addi $t8, $t8, 1
    li $t7, 0

letter_col:
    li $t0, 2
    sub $t0, $t0, $t7
    srlv $t1, $t9, $t0
    andi $t1, $t1, 1
    beqz $t1, letter_skip

    mul $t2, $t7, $s3
    add $a0, $s0, $t2

    mul $t3, $t6, $s3
    add $a1, $s1, $t3

    move $a2, $s2
    move $a3, $s3
    jal draw_block

letter_skip:
    addi $t7, $t7, 1
    blt $t7, 3, letter_col

    addi $t6, $t6, 1
    blt $t6, 5, letter_row

text_advance:
    sll $t0, $s3, 2
    add $s0, $s0, $t0
    j text_next

text_done:
    lw $ra, 0($sp)
    lw $s0, 4($sp)
    lw $s1, 8($sp)
    lw $s2, 12($sp)
    lw $s3, 16($sp)
    lw $s4, 20($sp)
    addi $sp, $sp, 24
    jr $ra
