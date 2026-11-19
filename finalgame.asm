###############################################################
# DASH  -  COMP 3350 group project (all modules merged in one file)
#
# MARS SETUP (Tools > Bitmap Display):
#     Unit width in pixels  : 8
#     Unit height in pixels : 8
#     Display width         : 512
#     Display height        : 256
#     Base address          : $gp  (0x10008000)
#   Then click "Connect to MARS", assemble (F3) and run (F5).
#   Also open Tools > Keyboard and Display MMIO Simulator and
#   click "Connect to MARS" so the game can read the keyboard.
#   Type in the KEYBOARD box at the bottom of that window.
#
# CONTROLS:   W or SPACE = jump     A = left     D = right
#
# HOW THE GAME WORKS:
#   You are the key. Obstacles slide in from the right: jump over
#   the ones on the ground, stay low under the floating ones.
#   After the last obstacle of a level a lock slides in from the
#   right. Touch it to unlock it, which starts the next level
#   (new background, faster, more obstacles). Touch an obstacle
#   and you die; press SPACE on the death screen to play again.
#
# WHO WROTE WHAT (original modules, now merged):
#   Start_Key.asm      title screen, key sprite, text drawing
#   background.asm     day / sunset / night / sunrise scenes
#   obstacles8x8.asm   spike, block, hanging spike, ball shapes
#   Editable Objects   saw
#   lock.asm           lock + unlock animation   (Ella Cape)
#   deathscreen.asm    game over screen + survival timer
#   *_audio.asm        jump, death and theme sounds (Samantha Brix)
#   mmio/              keyboard input
#
# Changes made while merging (so the pieces work together):
#   * ONE display base (0x10008000 = $gp), 64 x 32 units.
#     The old files used 0x10008000, 0x10010000, 0x10010200 and
#     DISPLAY_BASE, so they could never have shown on one display.
#   * ONE main, ONE draw_rect / draw_pixel (now with clipping).
#   * Background is painted once per level into bg_buffer, then
#     copied to the screen every frame (so things can move
#     without leaving trails).
#   * jump_audio uses the non-blocking MIDI syscall (31) so the
#     game does not freeze on every jump, and no longer exits.
#   * user_death_audio no longer ends the program.
#   * theme_song_audio plays the intro of the theme once on the
#     title screen. The original endless version is still in the
#     file as theme_song_full (never called, since MARS cannot
#     play music in the background while the game runs).
#   * Fixed typo'd colour 0x000112255 in the night sky.
###############################################################

.eqv DISPLAY_BASE   0x10008000
.eqv SCREEN_W       64
.eqv SCREEN_H       32
.eqv GROUND_Y       26          # first ground row (matches background)
.eqv OBS_BASE_Y     21          # GROUND_Y - 5 : top row of a 5x5 obstacle on the ground
.eqv KEY_W          7
.eqv KEY_H          3
.eqv KEY_START_X    10
.eqv KEY_GROUND_Y   23          # GROUND_Y - KEY_H
.eqv KEY_COLOR      0x00FFD700
.eqv MAX_OBS        4
.eqv LOCK_Y         23          # GROUND_Y - 3 (lock body sits on the ground)
.eqv LOCK_STOP_X    50
.eqv PATTERN_LEN    10
.eqv JUMP_LEN       20

# obstacle colours
.eqv C_SILVER       0x00C0C0C0
.eqv C_RED          0x00E02020
.eqv C_YELLOW       0x00FFD000
.eqv C_MAGENTA      0x00FF00FF
.eqv C_GREY         0x00999999
.eqv C_LGREY        0x00CCCCCC
.eqv C_PURPLE       0x009900FF
.eqv C_GREEN        0x0000FF00

.data
# ---------------- title screen data (Start_Key) ----------------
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
.align 2                       # strings above end on an odd address; realign for the words below

# ---------------- death screen data ----------------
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


# ---------------- lock data ----------------
lockX:     .word 27
lockY:     .word 15
lockState: .word 0              # 0 = locked, 1 = unlocking (animating), 2 = open
lockStep:  .word 0              # which animation step (0..2)
lockTimer: .word 0              # frames spent on the current step

# ---------------- background colours ----------------
# Color Pallette Definition (RBG24)
#Daytime colors
col_day_sky: .word 0x0088CCFF
col_day_sun: .word 0x00FFFF00
col_day_ground: .word 0x00112255

#Sunset colors
col_set_sky0: .word 0x00FF3366 #Top sunset pink
col_set_sky1: .word 0x00FF7733 #Bottom sunset orange
col_set_sun: .word 0x00FF4500 #Deep orange sun
col_set_ground: .word 0x00221133 #Purple silhouette

#Nighttime colors
col_night_sky: .word 0x00112255 #Dark navy sky
col_night_star: .word 0x00FFFFFF #White stars
col_night_grd: .word 0x000D0F0F #Dark ground neon accent
col_night_acc: .word 0x0000FF99 #Neon green grid line

#Sunrise colors
col_rise_sky0: .word 0x00FFAACC #Pale pink
col_rise_sky1: .word 0x009966FF #Soft purple
col_rise_sun: .word 0x00FFDD55 #Rising gold sun
col_rise_grd: .word 0x00331144 #Violet ground


# ---------------- game state ----------------
keyX:            .word 10
keyY:            .word 23
jumpIdx:         .word -1       # -1 = on ground, else index into jump_table
level:           .word 0
frameDelay:      .word 55       # ms per frame (smaller = faster)
obsLeft:         .word 0        # obstacles still to spawn this level
spawnCountdown:  .word 20
patternIdx:      .word 0
phase:           .word 0        # 0 = obstacles, 1 = lock has appeared

# four obstacle slots (x = -100 means the slot is empty)
obX:     .word -100,-100,-100,-100
obType:  .word 0,0,0,0
obH:     .word 0,0,0,0

# height above the ground for each frame of a jump
jump_table: .word 1,3,5,6,7,8,8,9,9,9,9,9,8,8,7,6,5,3,1,0

# obstacle order: (type, height above ground)
# types: 0 spike, 1 block, 2 hanging spike, 3 ball, 4 saw
# height 0 = jump over it, height 4 = floating, stay low
pattern:
    .word 0,0,  1,0,  4,4,  3,0,  2,4,  4,0,  0,0,  2,4,  1,0,  3,4

sprite_table: .word spike_sprite, block_sprite, hang_sprite, ball_sprite, saw_sprite

# ---------------- 5x5 obstacle sprites (0 = transparent) ----------------
spike_sprite:
    .word 0,0,C_MAGENTA,0,0
    .word 0,C_MAGENTA,C_MAGENTA,C_MAGENTA,0
    .word 0,C_MAGENTA,C_MAGENTA,C_MAGENTA,0
    .word C_MAGENTA,C_MAGENTA,C_MAGENTA,C_MAGENTA,C_MAGENTA
    .word C_MAGENTA,C_MAGENTA,C_MAGENTA,C_MAGENTA,C_MAGENTA
block_sprite:
    .word C_LGREY,C_LGREY,C_LGREY,C_LGREY,C_LGREY
    .word C_LGREY,C_GREY,C_GREY,C_GREY,C_LGREY
    .word C_LGREY,C_GREY,C_GREY,C_GREY,C_LGREY
    .word C_LGREY,C_GREY,C_GREY,C_GREY,C_LGREY
    .word C_LGREY,C_LGREY,C_LGREY,C_LGREY,C_LGREY
hang_sprite:
    .word C_PURPLE,C_PURPLE,C_PURPLE,C_PURPLE,C_PURPLE
    .word C_PURPLE,C_PURPLE,C_PURPLE,C_PURPLE,C_PURPLE
    .word 0,C_PURPLE,C_PURPLE,C_PURPLE,0
    .word 0,C_PURPLE,C_PURPLE,C_PURPLE,0
    .word 0,0,C_PURPLE,0,0
ball_sprite:
    .word 0,C_GREEN,C_GREEN,C_GREEN,0
    .word C_GREEN,C_GREEN,C_GREEN,C_GREEN,C_GREEN
    .word C_GREEN,C_GREEN,C_GREEN,C_GREEN,C_GREEN
    .word C_GREEN,C_GREEN,C_GREEN,C_GREEN,C_GREEN
    .word 0,C_GREEN,C_GREEN,C_GREEN,0
saw_sprite:
    .word C_SILVER,0,0,0,C_SILVER
    .word 0,C_RED,0,C_RED,0
    .word 0,0,C_YELLOW,0,0
    .word 0,C_RED,0,C_RED,0
    .word C_SILVER,0,0,0,C_SILVER

# ---------------- title text ----------------
# (title / line1 / line2 are defined above in the Start_Key data)

# ---------------- background buffer (64 x 32 words) ----------------
.align 2
bg_buffer: .space 8192

.text
.globl main
###############################################################
# MAIN: title screen -> walk-in -> game loop -> death screen
###############################################################
main:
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

    jal theme_song_audio            # intro tune (a key pressed meanwhile is remembered)

wait_for_space:
    jal check_space
    beqz $v0, wait_for_space

    # set up level 0 and show the key walking in from the left
    jal init_game
    li $s0, -7
walk_in:
    jal blit_background
    move $a0, $s0
    li $a1, KEY_GROUND_Y
    li $a2, KEY_COLOR
    jal draw_sprite
    li $v0, 32
    li $a0, 40
    syscall
    addi $s0, $s0, 1
    ble $s0, KEY_START_X, walk_in

    jal start_timer                 # survival timer starts now

###############################################################
# GAME LOOP (one pass = one frame)
###############################################################
game_loop:
    lw $a0, frameDelay
    li $v0, 32
    syscall

    jal handle_input
    jal update_jump
    jal update_obstacles
    jal check_collisions
    bnez $v0, player_dead
    jal update_lock_phase

    lw $t0, phase
    beqz $t0, gl_render             # lock not on screen yet
    lw $a0, keyX
    lw $a1, keyY
    li $a2, KEY_W
    li $a3, KEY_H
    jal lock_check_hit              # $v0 = 1 once the lock is fully open
    bnez $v0, level_complete

gl_render:
    jal render_frame
    j game_loop

###############################################################
# LEVEL COMPLETE: show the open lock, then start the next level
###############################################################
level_complete:
    jal render_frame
    li $v0, 32
    li $a0, 700
    syscall
    lw $t0, level
    addi $t0, $t0, 1
    sw $t0, level
    jal init_level
    j game_loop

###############################################################
# PLAYER DIED
###############################################################
player_dead:
    jal render_frame                # show the frame where the hit happened
    jal user_death_audio
    jal death_screen
    jal draw_dead_text
    jal show_time
    li $v0, 32
    li $a0, 1000
    syscall
    jal flush_key
wait_restart:
    jal check_space
    beqz $v0, wait_restart
    j main

###############################################################
# GAME SETUP
###############################################################
# init_game: new game from level 0
init_game:
    sw $zero, level
    sw $zero, patternIdx
    j init_level                    # tail call, returns to our caller

# init_level: (re)sets everything for the level stored in 'level'
init_level:
    addi $sp, $sp, -4
    sw $ra, 0($sp)

    lw $t0, level

    addi $t1, $t0, 5                # obstacles this level = 5 + level (max 12)
    li $t2, 12
    ble $t1, $t2, il_count_ok
    move $t1, $t2
il_count_ok:
    sw $t1, obsLeft
    li $t1, 20
    sw $t1, spawnCountdown

    sll $t1, $t0, 2                 # frame delay = 55 - 4*level (min 25 ms)
    li $t2, 55
    sub $t2, $t2, $t1
    li $t3, 25
    bge $t2, $t3, il_delay_ok
    move $t2, $t3
il_delay_ok:
    sw $t2, frameDelay

    la $t1, obX                     # empty all obstacle slots
    li $t3, MAX_OBS
    li $t4, -100
il_clear:
    sw $t4, 0($t1)
    addi $t1, $t1, 4
    addi $t3, $t3, -1
    bgtz $t3, il_clear

    sw $zero, phase
    li $t1, SCREEN_W                # lock waits just off the right edge
    sw $t1, lockX
    li $t1, LOCK_Y
    sw $t1, lockY
    jal lock_reset

    li $t1, KEY_START_X
    sw $t1, keyX
    li $t1, KEY_GROUND_Y
    sw $t1, keyY
    li $t1, -1
    sw $t1, jumpIdx

    lw $t0, level                   # scene = level mod 4
    andi $a0, $t0, 3
    jal build_background

    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

###############################################################
# INPUT  (MMIO keyboard)   W / SPACE jump, A left, D right
###############################################################
handle_input:
    li $t0, 0xffff0000
    lw $t1, 0($t0)
    andi $t1, $t1, 1
    beqz $t1, hi_done               # no key waiting
    lw $t2, 4($t0)                  # read key (also clears the ready bit)
    lw $t5, lockState
    bnez $t5, hi_done               # lock is unlocking / open: ignore the keyboard

    li $t3, 0x77                    # w
    beq $t2, $t3, hi_jump
    li $t3, 0x57                    # W
    beq $t2, $t3, hi_jump
    li $t3, 32                      # space
    beq $t2, $t3, hi_jump
    li $t3, 0x61                    # a
    beq $t2, $t3, hi_left
    li $t3, 0x41                    # A
    beq $t2, $t3, hi_left
    li $t3, 0x64                    # d
    beq $t2, $t3, hi_right
    li $t3, 0x44                    # D
    beq $t2, $t3, hi_right
hi_done:
    jr $ra

hi_jump:
    lw $t4, jumpIdx
    bgez $t4, hi_done               # already in the air
    sw $zero, jumpIdx               # start the jump arc
    addi $sp, $sp, -4
    sw $ra, 0($sp)
    jal jump_audio
    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

hi_left:
    lw $t4, keyX
    addi $t4, $t4, -3
    bgez $t4, hi_left_ok
    li $t4, 0
hi_left_ok:
    sw $t4, keyX
    jr $ra

hi_right:
    lw $t4, keyX
    addi $t4, $t4, 3
    li $t5, 57                      # SCREEN_W - KEY_W
    ble $t4, $t5, hi_right_ok
    move $t4, $t5
hi_right_ok:
    sw $t4, keyX
    jr $ra

# flush_key: throw away any key waiting in the MMIO buffer
flush_key:
    li $t0, 0xffff0000
    lw $t1, 0($t0)
    andi $t1, $t1, 1
    beqz $t1, fk_done
    lw $t2, 4($t0)
fk_done:
    jr $ra

###############################################################
# PHYSICS
###############################################################
# update_jump: moves the key along jump_table while jumpIdx >= 0
update_jump:
    lw $t0, jumpIdx
    bltz $t0, uj_ground
    la $t1, jump_table
    sll $t2, $t0, 2
    add $t1, $t1, $t2
    lw $t3, 0($t1)                  # height above ground this frame
    li $t4, KEY_GROUND_Y
    sub $t4, $t4, $t3
    sw $t4, keyY
    addi $t0, $t0, 1
    li $t5, JUMP_LEN
    blt $t0, $t5, uj_store
    li $t0, -1                      # arc finished, back on the ground
uj_store:
    sw $t0, jumpIdx
    jr $ra
uj_ground:
    li $t4, KEY_GROUND_Y
    sw $t4, keyY
    jr $ra

###############################################################
# OBSTACLES
###############################################################
# update_obstacles: scroll everything 1 unit left, spawn new ones
update_obstacles:
    addi $sp, $sp, -4
    sw $ra, 0($sp)

    la $t0, obX
    li $t1, MAX_OBS
uo_scroll:
    lw $t2, 0($t0)
    ble $t2, -50, uo_next           # empty slot
    addi $t2, $t2, -1
    bge $t2, -5, uo_store
    li $t2, -100                    # fully off the left edge: free the slot
uo_store:
    sw $t2, 0($t0)
uo_next:
    addi $t0, $t0, 4
    addi $t1, $t1, -1
    bgtz $t1, uo_scroll

    lw $t0, obsLeft
    blez $t0, uo_done               # nothing left to spawn
    lw $t1, spawnCountdown
    addi $t1, $t1, -1
    sw $t1, spawnCountdown
    bgtz $t1, uo_done
    jal spawn_obstacle
uo_done:
    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

# spawn_obstacle: put the next pattern entry in a free slot at the right edge
spawn_obstacle:
    la $t0, obX
    li $t1, 0
so_find:
    lw $t2, 0($t0)
    ble $t2, -50, so_found
    addi $t0, $t0, 4
    addi $t1, $t1, 1
    blt $t1, MAX_OBS, so_find
    li $t3, 1                       # no free slot: try again next frame
    sw $t3, spawnCountdown
    jr $ra
so_found:
    li $t2, SCREEN_W
    sw $t2, 0($t0)

    lw $t3, patternIdx
    li $t4, PATTERN_LEN
    div $t3, $t4
    mfhi $t5                        # index = patternIdx mod PATTERN_LEN
    addi $t3, $t3, 1
    sw $t3, patternIdx
    sll $t5, $t5, 3                 # 8 bytes per entry
    la $t6, pattern
    add $t6, $t6, $t5
    lw $t7, 0($t6)                  # type
    lw $t8, 4($t6)                  # height

    sll $t4, $t1, 2                 # slot offset
    la $t9, obType
    add $t9, $t9, $t4
    sw $t7, 0($t9)
    la $t9, obH
    add $t9, $t9, $t4
    sw $t8, 0($t9)

    lw $t3, obsLeft
    addi $t3, $t3, -1
    sw $t3, obsLeft

    lw $t3, level                   # gap = 34 - 2*level frames (min 26)
    sll $t3, $t3, 1
    li $t4, 34
    sub $t4, $t4, $t3
    li $t5, 26
    bge $t4, $t5, so_gap_ok
    move $t4, $t5
so_gap_ok:
    sw $t4, spawnCountdown
    jr $ra

# check_collisions: $v0 = 1 if the key touches any obstacle
# (obstacle box is trimmed by 1 on the left/right to be forgiving)
check_collisions:
    lw $t0, keyX
    lw $t1, keyY
    la $t2, obX
    la $t3, obH
    li $t4, 0
cc_loop:
    sll $t5, $t4, 2
    add $t6, $t2, $t5
    lw $t7, 0($t6)                  # obstacle x
    ble $t7, -50, cc_next           # empty slot
    addi $t8, $t7, 4                # key left  < obstacle x + 4 ?
    bge $t0, $t8, cc_next
    addi $t8, $t0, KEY_W            # key right > obstacle x + 1 ?
    addi $t9, $t7, 1
    ble $t8, $t9, cc_next
    add $t6, $t3, $t5
    lw $t6, 0($t6)                  # obstacle height above ground
    li $t8, OBS_BASE_Y
    sub $t8, $t8, $t6               # obstacle top row
    addi $t9, $t8, 5                # key top < obstacle bottom ?
    bge $t1, $t9, cc_next
    addi $t9, $t1, KEY_H            # key bottom > obstacle top ?
    ble $t9, $t8, cc_next
    li $v0, 1
    jr $ra
cc_next:
    addi $t4, $t4, 1
    blt $t4, MAX_OBS, cc_loop
    li $v0, 0
    jr $ra

# update_lock_phase: once every obstacle is gone, slide the lock in
update_lock_phase:
    lw $t0, phase
    bnez $t0, ulp_slide
    lw $t1, obsLeft
    bnez $t1, ulp_done              # still obstacles to spawn
    la $t2, obX
    li $t3, MAX_OBS
ulp_scan:
    lw $t4, 0($t2)
    bgt $t4, -50, ulp_done          # an obstacle is still on screen
    addi $t2, $t2, 4
    addi $t3, $t3, -1
    bgtz $t3, ulp_scan
    li $t0, 1
    sw $t0, phase
    jr $ra
ulp_slide:
    lw $t1, lockState
    bnez $t1, ulp_done              # unlocking: stop moving
    lw $t2, lockX
    ble $t2, LOCK_STOP_X, ulp_done
    addi $t2, $t2, -1
    sw $t2, lockX
ulp_done:
    jr $ra

###############################################################
# RENDERING
###############################################################
# render_frame: background copy, obstacles, lock, key
render_frame:
    addi $sp, $sp, -12
    sw $ra, 0($sp)
    sw $s0, 4($sp)
    sw $s1, 8($sp)

    jal blit_background

    li $s0, 0
rf_loop:
    sll $t0, $s0, 2
    la $t1, obX
    add $t1, $t1, $t0
    lw $a0, 0($t1)
    ble $a0, -50, rf_next
    la $t1, obH
    add $t1, $t1, $t0
    lw $t2, 0($t1)
    li $a1, OBS_BASE_Y
    sub $a1, $a1, $t2
    la $t1, obType
    add $t1, $t1, $t0
    lw $t2, 0($t1)
    sll $t2, $t2, 2
    la $t3, sprite_table
    add $t3, $t3, $t2
    lw $a2, 0($t3)
    jal draw_sprite5
rf_next:
    addi $s0, $s0, 1
    blt $s0, MAX_OBS, rf_loop

    lw $a0, keyX
    lw $a1, keyY
    li $a2, KEY_COLOR
    jal draw_sprite                 # the key (7 x 3 sprite from the title screen)

    jal lock_draw                   # drawn last so the unlock animation is never hidden;
                                    # must run every frame (it advances the animation)

    lw $ra, 0($sp)
    lw $s0, 4($sp)
    lw $s1, 8($sp)
    addi $sp, $sp, 12
    jr $ra

# blit_background: copy bg_buffer to the display
blit_background:
    la $t0, bg_buffer
    li $t1, DISPLAY_BASE
    li $t2, 2048
bb_loop:
    lw $t3, 0($t0)
    sw $t3, 0($t1)
    addi $t0, $t0, 4
    addi $t1, $t1, 4
    addi $t2, $t2, -1
    bgtz $t2, bb_loop
    jr $ra

# draw_sprite5: $a0 = x, $a1 = top y, $a2 = pointer to 5x5 word sprite
draw_sprite5:
    li $t2, 0
d5_row:
    li $t3, 0
d5_col:
    lw $t4, 0($a2)
    addi $a2, $a2, 4
    beqz $t4, d5_skip
    add $t5, $a0, $t3
    add $t6, $a1, $t2
    bltz $t5, d5_skip
    bge $t5, SCREEN_W, d5_skip
    bltz $t6, d5_skip
    bge $t6, SCREEN_H, d5_skip
    sll $t7, $t6, 6
    add $t7, $t7, $t5
    sll $t7, $t7, 2
    li $t8, DISPLAY_BASE
    add $t7, $t7, $t8
    sw $t4, 0($t7)
d5_skip:
    addi $t3, $t3, 1
    blt $t3, 5, d5_col
    addi $t2, $t2, 1
    blt $t2, 5, d5_row
    jr $ra

# build_background: $a0 = scene (0 day, 1 sunset, 2 night, 3 sunrise)
# paints into bg_buffer (the scene routines end with jr $ra)
build_background:
    la $t9, bg_buffer
    beq $a0, 1, draw_sunset
    beq $a0, 2, draw_nighttime
    beq $a0, 3, draw_sunrise
    j draw_daytime

###############################################################
# SHARED DRAWING  (used by lock, death screen)
###############################################################
# draw_rect: $a0 = x, $a1 = y, $a2 = width, $a3 = height, $t4 = colour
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

# draw_pixel: $a0 = x, $a1 = y, $a2 = colour (off-screen pixels are ignored)
draw_pixel:
    bltz $a0, dp_out
    bge $a0, SCREEN_W, dp_out
    bltz $a1, dp_out
    bge $a1, SCREEN_H, dp_out
    li $t0, DISPLAY_BASE
    li $t1, SCREEN_W
    mul $t2, $a1, $t1
    add $t2, $t2, $a0
    sll $t2, $t2, 2
    add $t0, $t0, $t2
    sw $a2, 0($t0)
dp_out:
    jr $ra

###############################################################
# TITLE SCREEN helpers (check_space, clear_screen, draw_sprite,
# draw_block, draw_text)
###############################################################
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


###############################################################
# BACKGROUND SCENES (painted into bg_buffer)
###############################################################
#---------------------------------------------------------------------
# SCENE 0 : DAYTIME
#---------------------------------------------------------------------	
draw_daytime:
	li $t0, 0	#current row y = 0		
	

day_row_loop:
	li $t1, 0
	
day_col_loop:
	#Ground is rows 26-31, sky is rows 0-25
	bge $t0, 26, day_ground_color
	#Sky has the sun exist between rows 0-8, sky is 0-25
	lw $t2, col_day_sky
	#Checks sun is in bounds *(y:5 to 8, x:48 to 52)
	blt $t0, 5, day_paint
	bgt $t0, 8, day_paint
	blt $t1, 48, day_paint
	bgt $t1, 52, day_paint
	lw $t2, col_day_sun #override with sun color
	j day_paint
	
day_ground_color:
	lw $t2, col_day_ground
	
day_paint:
	sw $t2, 0($t9) 	#paint pixels
	addiu $t9, $t9, 4	#move to next word address
	addiu $t1, $t1, 1	#increment forward on x axis
	blt $t1, 64, day_col_loop 	#64 columns wide
	
	addiu $t0, $t0, 1 	#increment forward on y axis
	blt $t0, 32, day_row_loop 	#32 rows high
	jr $ra
	
#------------------------------------------------------------------------
# SCENE 1: SUNSET
#---------------------------------------------------------------------------
draw_sunset:
	li $t0, 0
	
	
set_row_loop:
	li $t1, 0
set_col_loop:
	bge $t0, 26, set_ground_color
	
	#gradient where top half of sky is pink and lower half is orange
	blt $t0, 13, set_sky_top
	lw $t2, col_set_sky1
	j set_sun_check
set_sky_top:
	lw $t2, col_set_sky0
set_sun_check:
	blt $t0, 18, set_paint
	bgt $t0, 23, set_paint
	blt $t1, 28, set_paint
	bgt $t1, 34, set_paint
	lw $t2, col_set_sun
	j set_paint
set_ground_color:
	lw $t2, col_set_ground
	
set_paint:
	sw $t2, 0($t9)
	addiu $t9, $t9, 4
	addiu $t1, $t1, 1
	blt $t1, 64, set_col_loop
	
	addiu $t0, $t0, 1
	blt $t0, 32, set_row_loop
	jr $ra
	
#------------------------------------------------------------------------	
#SCENE 2: NIGHTTIME
#--------------------------------------------------------------------------	
draw_nighttime:
	li $t0, 0
	
	
night_row_loop:
	li $t1, 0
night_col_loop:
	bge $t0, 26, night_ground_color
	lw $t2, col_night_sky
	#place stars based on coordinates
	andi $t3, $t0, 3
	bnez $t3, night_paint
	andi $t3, $t1, 7
	bnez $t3, night_paint
	lw $t2, col_night_star #paint stars
	j night_paint
	
night_ground_color:
	lw $t2, col_night_grd
	#add top edge of ground to be neon
	bne $t0, 26, night_paint
	lw $t2, col_night_acc
	
night_paint:
	sw $t2, 0($t9)
	addiu $t9, $t9, 4
	addiu $t1, $t1, 1
	blt $t1, 64, night_col_loop
	
	addiu $t0, $t0, 1
	blt $t0, 32, night_row_loop
	jr $ra

#----------------------------------------------------------------------------
#SCENE 3: SUNRISE
#--------------------------------------------------------------------------
draw_sunrise:
	li $t0, 0
	
	
rise_row_loop:
	li $t1, 0
rise_col_loop:
	bge $t0, 26, rise_ground_color
	blt $t0, 13, rise_sky_top
	lw $t2, col_rise_sky1
	j rise_sun_check
rise_sky_top:
	lw $t2, col_rise_sky0	
rise_sun_check:
	#rising sun in center left (y: 20 to 25, x: 15 to 21)
	blt $t0, 20, rise_paint
	bgt $t0, 25, rise_paint
	blt $t1, 15, rise_paint
	bgt $t1, 21, rise_paint
	lw $t2, col_rise_sun
	j rise_paint
	
rise_ground_color:
	lw $t2, col_rise_grd
rise_paint:
	sw $t2, 0($t9)
	addiu $t9, $t9, 4
	addiu $t1, $t1, 1
	blt $t1,64, rise_col_loop
	
	addiu $t0, $t0, 1
	blt $t0, 32, rise_row_loop
	jr $ra
	

###############################################################
# LOCK  (Ella Cape)
###############################################################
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
    sw $zero, lockState
    sw $zero, lockStep
    sw $zero, lockTimer
    jr $ra

# ---------------------------------------------------------
# lock_draw: draws the lock for the current state and advances
# the unlock animation. Call once per frame.
# ---------------------------------------------------------
lock_draw:
    addi $sp, $sp, -24
    sw $ra, 0($sp)
    sw $s0, 4($sp)
    sw $s1, 8($sp)
    sw $s2, 12($sp)
    sw $s3, 16($sp)
    sw $s4, 20($sp)

    lw $s0, lockX
    lw $s1, lockY
    lw $t0, lockState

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


###############################################################
# DEATH SCREEN + TIMER
###############################################################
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
    li $t0, DISPLAY_BASE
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

###############################################################
# AUDIO  (Samantha Brix)
###############################################################
# jump_audio: short brass blip. Service 31 does not wait, so the game keeps running.
jump_audio:
    li $a0, 85
    li $a1, 150
    li $a2, 33
    li $a3, 100
    li $v0, 31
    syscall
    jr $ra

user_death_audio:

	# Initial death sound

	li $a0, 53 	# Load pitch F, pitch: 53
	li $a1, 200	# load 200 milliseconds, duration
	li $a2, 19	# load brass 57 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	
	li $a0, 48 	# Load pitch C, pitch: 48
	li $a1, 300	# load 300 milliseconds, duration
	li $a2, 19	# load brass 57 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	
	
	# Tune that plays after initial death sound
	
	li $a0, 50 	# Load pitch D, pitch: 50
	li $a1, 200	# load 200 milliseconds, duration
	li $a2, 19	# load brass 57 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	
	li $a0, 48 	# Load pitch C, pitch: 48
	li $a1, 65	# load 65 milliseconds, duration
	li $a2, 19	# load brass 57 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	# D C A# A G F
	
	li $a0, 46 	# Load pitch A#, pitch: 46
	li $a1, 65	# load 65 milliseconds, duration
	li $a2, 19	# load brass 57 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	
	li $a0, 45 	# Load pitch A, pitch: 45
	li $a1, 85	# load 85 milliseconds, duration
	li $a2, 19	# load brass 57 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	
	li $a0, 43 	# Load pitch G, pitch: 43
	li $a1, 200	# load 200 milliseconds, duration
	li $a2, 19	# load brass 57 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	
	li $a0, 41 	# Load pitch F, pitch: 41
	li $a1, 200	# load 200 milliseconds, duration
	li $a2, 19	# load brass 57 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	
	jr $ra


# theme_song_audio: plays the intro of the theme once (title screen only)
theme_song_audio:
    addi $sp, $sp, -16
    sw $ra, 0($sp)
    sw $s0, 4($sp)
    sw $s1, 8($sp)
    sw $s2, 12($sp)

    li $a0, 67                      # silent warm-up so the instruments do not lag
    li $a1, 1
    li $a3, 0
    li $v0, 31
    li $a2, 9
    syscall
    li $v0, 32
    li $a0, 500
    syscall

    li $s0, 0                       # harmony only, no long low notes
    li $s2, 0                       # ending tune off
    jal verse1
    jal verse1_harmony

    lw $ra, 0($sp)
    lw $s0, 4($sp)
    lw $s1, 8($sp)
    lw $s2, 12($sp)
    addi $sp, $sp, 16
    jr $ra

# ----- original full theme (endless loop, kept for reference, never called) -----
# Samantha Brix
# service 31 and 33 require 4 parameters: pitch ($a0), duration in milliseconds ($a1), instrument ($a2), and volume ($a3)
.data

.text
.global main

theme_song_audio_full:

	li $a0, 67	# warm up every instrument silently so doesn't lag
	li $a1, 1	
	li $a3, 0	# volume 0 = silent

	li $v0, 31
	li $a2, 9	# melody / harmony instrument
	syscall

	li $v0, 31
	li $a2, 9	# low notes instrument
	syscall

	li $v0, 31
	li $a2, 9	# high tune instrument
	syscall

	li $v0, 32	# sleep
	li $a0, 500	
	syscall

	li $s0, 0 	# set $s0 equal to 0 to indicate harmony only, no long low notes
	li $s2, 0 	# ending tune off for now
	jal verse1
loop_again:
	li $s0, 0 	# set $s0 equal to 0 to indicate harmony only, no long low notes
	li $s2, 0 
	jal verse1
	jal verse1_harmony
	
	li $s0, 1	# set $s0 to 1 to indicate harmony and long low notes
	li $s1, 2	# number of times to play it
low_loop:
	jal verse1_harmony
	addi $s1, $s1, -1 	# count down so the correct amount of times can be played
	bne $s1, $zero, low_loop	# keep playing until it reaches 0
	
low_done:
	li $s0, 0	# no long low notes in this section
	li $s2, 1	# turn on the ending tune for low notes
	jal verse1
	jal verse1_harmony
	li $s2, 0	# turn ending tune for low notes back off

	jal high_add_on
	jal high_add_on
	jal high_add_on_hoctave
	jal high_add_on_loctave
	jal high_add_on_hoctave
	jal high_add_on_loctave
	jal transition
	
	
	j loop_again

	li, $v0, 10	# syscall 10 exits the program
	syscall
	
	verse1:
		beq $s2, $zero, skip_low_end1	# only during the end section
		li $v0, 31	# pitch F
		li $a0, 77
		li $a1, 280	# 2 beats
		li $a2, 9
		li $a3, 127
		syscall
	skip_low_end1:
		
		li $a0, 67	# Load pitch G, pitch: 41
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
	
		li $a0, 67	# Load pitch G, pitch: 41
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
		
		li $a0, 69	# Load pitch A, pitch: 41
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
	
		li $a0, 69	# Load pitch A, pitch: 41
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
		
		beq $s2, $zero, skip_low_end2	# next note of the low ending
		li $v0, 31	#  pitch E
		li $a0, 76
		li $a1, 280
		li $a2, 9
		li $a3, 127
		syscall
	skip_low_end2:
		
		li $a0, 67	# Load pitch G, pitch: 41
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
	
		li $a0, 67	# Load pitch G, pitch: 41
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
		
		li $a0, 71	# Load pitch B, pitch: 41
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
	
		li $a0, 71	# Load pitch B, pitch: 41
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
		
		jr $ra
	
	verse1_harmony:
			
		beq $s2, $zero, skip_low_end3	# third note of low notes ending
		li $v0, 31	# pitch D
		li $a0, 74
		li $a1, 280
		li $a2, 9
		li $a3, 127
		syscall
	skip_low_end3:
			
		beq $s0, $zero, skip_low1
		li $v0, 31	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 460	# load 200 milliseconds, duration, 3 beats
		li $a2, 9	# load synth effects 96 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
	skip_low1:
	
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 41
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 41
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 41
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 41
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play harmony note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note A
		li $a0, 69	# Load pitch A, pitch: 69
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
		
		syscall
		
		li $v0, 31	# service 31 to play harmony note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note A
		li $a0, 69	# Load pitch A, pitch: 69
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
		
		syscall
		
		beq $s2, $zero, skip_low_end4	# fourth note of low ending tune
		li $v0, 31	# pitch C
		li $a0, 72
		li $a1, 280
		li $a2, 9
		li $a3, 127
		syscall
	skip_low_end4:
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 74
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 74
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		beq $s0, $zero, skip_low3
		li $v0, 31	# service 33 to play melody note B
		li $a0, 69	# Load pitch A, pitch: 71
		li $a1, 180	# load 200 milliseconds, duration, 1 beat
		li $a2, 9	# load synth effects 96 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
	skip_low3:
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		bne $s2, $zero, harmony_done 	# long low note section has finished so immediately go into high tune
		
		beq $s0, $zero, skip_low4
		li $v0, 31	# service 33 to play melody note B
		li $a0, 71	# Load pitch AB, pitch: 71
		li $a1, 320	# load 280 milliseconds, duration
		li $a2, 9	# load synth effects 96 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
	skip_low4:
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 74
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 31	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 74
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play harmony note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note A
		li $a0, 69	# Load pitch A, pitch: 69
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
		
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play harmony note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note A
		li $a0, 69	# Load pitch A, pitch: 69
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
		
		syscall 	# play the note loaded
		
		beq $s0, $zero, skip_low6
		li $v0, 31	# low A, 8th note
		li $a0, 69
		li $a1, 110
		li $a2, 9
		li $a3, 127
		syscall
	skip_low6:
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 74
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
		
		syscall		# play the note loaded
	
		beq $s0, $zero, skip_low7
		li $v0, 31	# low G, 3 beats (repeat)
		li $a0, 67
		li $a1, 250	# make shorter so when repeats, it's same
		li $a2, 9
		li $a3, 127
		syscall
	skip_low7:
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 74
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	harmony_done:
		jr $ra
	low_add_on2:
		li $v0, 33	# service 33 to play melody note F
		li $a0, 65	# Load pitch F, pitch: 65
		li $a1, 280	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded	
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 280	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 280	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded	
		
		li $v0, 33	# service 33 to play melody note C
		li $a0, 60	# Load pitch C, pitch: 60
		li $a1, 280	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded		
	
	
	high_add_on:
		li $v0, 33	# service 33 to play melody note C
		li $a0, 60	# Load pitch C, pitch: 60
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
		
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note 
		li $a0, 65	# Load pitch F, pitch: 65
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		jr $ra
	high_add_on_hoctave:
	
		li $v0, 31	# service 31 to play octave note C
		li $a0, 72	# Load pitch C, pitch: 60
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note C
		li $a0, 60	# Load pitch C, pitch: 60
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note G
		li $a0, 79	# Load pitch G, pitch: 67
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
		
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
		
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note E
		li $a0, 76	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note E
		li $a0, 76	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note 
		li $a0, 77	# Load pitch F, pitch: 65
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note 
		li $a0, 65	# Load pitch F, pitch: 65
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note E
		li $a0, 76	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
	
		jr $ra
	high_add_on_loctave:
	
		li $v0, 31	# service 31 to play octave note C
		li $a0, 48	# Load pitch C, pitch: 60
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note C
		li $a0, 60	# Load pitch C, pitch: 60
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note G
		li $a0, 55	# Load pitch G, pitch: 67
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
		
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
		
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note E
		li $a0, 52	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 50	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note E
		li $a0, 52	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note 
		li $a0, 53	# Load pitch F, pitch: 65
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note 
		li $a0, 65	# Load pitch F, pitch: 65
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note E
		li $a0, 52	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 50	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
	
		jr $ra
		
	transition:
		li $v0, 31	# service 33 to play melody note D
		li $a0, 69	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 57	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 71	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 55	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 50	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 72	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 66	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 71	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 65	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 72	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 54	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 72	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 55	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 72	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 57	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 72	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 59	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 72	# Load pitch D, pitch: 62
		li $a1, 420	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 60	# Load pitch D, pitch: 62
		li $a1, 420	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 69	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 57	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 71	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 55	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 50	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 72	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 66	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 71	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 65	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 54	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 55	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 57	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 59	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 62
		li $a1, 420	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 60	# Load pitch D, pitch: 62
		li $a1, 420	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 69	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 57	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 71	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 55	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 50	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 72	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 66	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 71	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 65	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 79	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 54	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 79	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 55	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 79	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 57	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 79	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 59	# Load pitch D, pitch: 62
		li $a1, 100	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 33 to play melody note D
		li $a0, 79	# Load pitch D, pitch: 62
		li $a1, 420	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 60	# Load pitch D, pitch: 62
		li $a1, 420	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 79	# Load pitch D, pitch: 62
		li $a1, 140	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 77	# Load pitch D, pitch: 62
		li $a1, 140	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 76	# Load pitch D, pitch: 62
		li $a1, 140	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 62
		li $a1, 140	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 72	# Load pitch D, pitch: 62
		li $a1, 140	# load 200 milliseconds, duration
		li $a2, 9	# load brass 57 in for instrument
		li $a3, 127	# load volume 100
	
		syscall		# play the note loaded
		
		jr $ra
	

