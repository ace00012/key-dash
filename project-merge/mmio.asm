.data
white:		.word 0xffffff
gold:		.word 0xffdd00
bg_color:	.word 0xff8800		# orange
transmitter:	.word 0xffff000c	# transmitter memory address
bg_sizeX:	.word 64		# width of background in pixels
bg_sizeY:	.word 29		# height of background in pixels
game_delay:	.word 20		# how long the game pauses between frames
obstacles:	.space 120		# memory space for up to 5 obstacles (shape, x position, width, y position, height, color)
spawn_timer:	.word 0			# number of frames since last obstacle
spawn_interval:	.word 40		# number of frames between obstacle spawns
level_start_time:.word 0		# time spent on the current background/level
level_duration: .word 30000 		# level duration in milliseconds
background_state:.word 0		# determine background_state: 0 = daytime, 1 = sunset, 2 = nighttime, 3 = sunrise
difficulty_change: .word 5		# how much closer obstacles should be generated after each level

playerX:      .word 32
playerY:      .word 23
velocityX:    .word 0
velocityY:    .word 0
player_width:  .word 7
player_height: .word 3
groundY:      .word 26
gravity:      .word 1
jump_force:    .word -6
is_grounded:   .word 1
difficulty:	.word 1

.text
.globl main, game_loop


main:
	j start_screen	# display the start screen

game_loop:
	jal start_timer # only reset global timer on death
	sw $zero,background_state # always start in daytime 
	li $t0,31
	sw $t0,difficulty

level_loop:
	jal reset_player
	jal reset_obstacles
	jal lock_reset
	sw $zero, 0xFFFF0004 # reset input after start screen; prevents player from immediately jumping
	jal reset_level_timer # reset every background change

mmio:
	# Check input
	jal input_check
	
	# Load velocities
	lw $t2,velocityX
	lw $t3,velocityY
	
	# add results of input_check to velocity
	add $t2,$t2,$v0
	add $t3,$t3,$v1
	
	# Save new velocities
	sw $t2,velocityX
	sw $t3,velocityY
	
	# update position
	jal update_pos
	
	# update obstacles
	jal update_obstacles
	
	# check level time
	jal check_level_time
	bnez $v0, spawn_lock # if $v0 != 0, level time is finished; do not generate more obstacles
	
	# Generate obstacles
	jal generate_obstacles
	j update_lock # skip spawn_lock if not done generating obstacles
	
spawn_lock:
	jal lock_spawn
update_lock:
	jal lock_update
	
	# check for obstacle collision
	jal check_collision
	beq $v0,1,game_over
	
	# Check for lock collision
	lw $a0, playerX
	lw $a1, playerY
	lw $a2, player_width
	lw $a3, player_height
	jal lock_check_hit
	bnez $v0, next_level
	
# render background
draw_background:
	jal update_background
	
	lw $t0,background_state
	beq $t0,0,render_daytime
	beq $t0,1,render_sunset
	beq $t0,2,render_nighttime
	
	jal draw_sunrise # $t0 = 3
	j draw_foreground

render_daytime:
	jal draw_daytime
	j draw_foreground

render_sunset:
	jal draw_sunset
	j draw_foreground
	
render_nighttime:
	jal draw_nighttime
	# automatically will go to draw_foreground
		
draw_foreground:
	# now render character (must be after background render)
	lw $a0,playerX
	lw $a1,playerY
	lw $a2,gold
	
	jal draw_sprite
	
	# now render obstacles (must be after background render)
	jal draw_obstacles
	
	# now render lock (must be after background render)
	jal lock_draw
	
	# sleep for a moment
	li $v0,32
	lw $a0,game_delay
	syscall
	
	# move $gp buffer frame to display frame
	jal complete_frame
	
	# repeat input loop
	j mmio



# add obstacle to memory
# inputs:
# $a0: shape
# $a1: x position
# $a2: width
# $a3: y position
# $s0: height
# $s1: color
add_obstacle:
	# iterate through obstacle memory space until empty space found. otherwise, do not add obstacle
	la $t0,obstacles	# obstacles memory space starting address
	li $t1,0		# current space. go up to 4
find_obstacle_space_loop:
	# $t2 = $t1 * 24
	mul $t2,$t1,24
	
	add $t3,$t0,$t2		# starting memory address of current obstacle space
	lw $t4,0($t3)		# load shape type. if 0, space is available
	beqz $t4,find_loop_success
	addi $t1,$t1,1		# increment space
	blt $t1,5,find_obstacle_space_loop	# continue looping if not at end
find_loop_fail:
	jr $ra			# empty space not found, return without adding obstacle
find_loop_success:
	# $t3 = starting memory address of available space
	sw $a0,0($t3)
	sw $a1,4($t3)
	sw $a2,8($t3)
	sw $a3,12($t3)
	sw $s0,16($t3)
	sw $s1,20($t3)
	jr $ra			# obstacle added to memory, now return



# draw obstacles
draw_obstacles:
	# iterate through obstacle memory space and draw each obstacle in used space.
	la $t0,obstacles	# obstacles memory space starting address
	li $t1,0		# current space. go up to 4
draw_obstacle_space_loop:
	# $t2 = $t1 * 24
	mul $t2,$t1,24
	
	add $t3,$t0,$t2				# starting memory address of current obstacle space
	lw $t4,0($t3)				# load shape type. if not 0, space is being used
	addi $t1,$t1,1				# increment space
	bnez $t4,draw_loop_success		# draw shape if space is used
	blt $t1,5,draw_obstacle_space_loop	# continue looping if not at end
	
	jr $ra					# all obstacles drawn, return
draw_loop_success:
	lw $a0,4($t3)	# x1
	lw $a1,8($t3)	# width
	lw $a2,12($t3)	# y1
	lw $a3,16($t3)	# height
	lw $s0,20($t3)	# color
	# parameters loaded, draw shape
	move $t6,$ra	# save return address
	subiu $sp,$sp,24
	sw $t0,0($sp)
	sw $t1,4($sp)
	sw $t2,8($sp)
	sw $t3,12($sp)
	sw $t4,16($sp)
	sw $ra,20($sp)
	la $ra,draw_return
	jr $t4
	draw_return:
	lw $t0,0($sp)
	lw $t1,4($sp)
	lw $t2,8($sp)
	lw $t3,12($sp)
	lw $t4,16($sp)
	lw $ra,20($sp)
	addiu $sp,$sp,24
	j draw_obstacle_space_loop

# update obstacles to move to the left
update_obstacles:
	la $t0,obstacles
	li $t1,0

update_obstacles_loop:
	bge $t1,5,update_obstacles_return

	mul $t2,$t1,24
	add $t3,$t0,$t2
    
	lw $t4,0($t3)
	beqz $t4, update_obstacles_next # skip to next obstacle if address is 0
    
	lw $t5,4($t3) # Load current X position
	addi $t5,$t5,-1 # Move one unit left
	sw $t5,4($t3) # Store updated X position
    
	lw $t6,8($t3) # Load obstacle width
	add $t7,$t5,$t6 # Calculate right boundary
    
	# Remove obstacle if completely off-screen
	bgtz $t7,update_obstacles_next
	sw $zero,0($t3) # sets obstacle address to 0
    
update_obstacles_next:
	addi $t1,$t1,1 # increment $t1
	j update_obstacles_loop

update_obstacles_return:
	jr $ra
    
# generate new obstacles
generate_obstacles:
	# Increment timer
	lw $t0,spawn_timer
	addiu $t0,$t0,1
	sw $t0,spawn_timer

	# Check spawn interval
	lw $t1,spawn_interval
	blt $t0,$t1,generate_obstacles_return # if timer < interval, return & do not make obstacle

	# Reset timer
	sw $zero, spawn_timer
    
	# Generate random integer for new interval
	li $v0,42
	li $a0,0
	lw $a1,difficulty # range is 0-30
	syscall # stores random interger in $a0
	
	addi $a0,$a0,20
    	
	sw $a0, spawn_interval # set new spawn interval

	# Save return address and saved registers
	subiu $sp,$sp,12
	sw $ra,0($sp)
	sw $s0,4($sp)
	sw $s1,8($sp)
    
	# Generate random integer for obstacle shape
	li $v0,42
	li $a0,0
	li $a1,2 # range is 0-1
	syscall # $a0 holds 0 or 1
    
	beqz $a0,spawn_rectangle # if $a0 <= 0, ouse a rectangle
	j spawn_triangle # else, use a triangle
    
spawn_rectangle:
	la $t0,rectangle
	j spawn_setup
spawn_triangle:
	la $t0,triangle

spawn_setup:
	li $a2,5
	li $a3,21
	li $s0,5
	
	# random integer for color
	li $v0,42
	li $a0,0
	li $a1,0xffffff	# can be any color hex. value
	syscall		# $a0 holds color hex.
	move $s1,$a0	# move color hex. to color argument
	move $a0,$t0	# load in shape argument from temp. register
	li $a1,64	# load in obstacle x position

	jal add_obstacle
    
	# Restore registers
	lw $ra,0($sp)
	lw $s0,4($sp)
	lw $s1,8($sp)
	addiu $sp,$sp,12
    
generate_obstacles_return:
	jr $ra

# resets obstacles after death
reset_obstacles:
	# iterate through obstacle memory space and trdry each obstacle
	la $t0,obstacles	# obstacles memory space starting address
	li $t1,0		# current space. go up to 4
reset_obstacles_loop:
	bge $t1,5,reset_obstacles_return
	mul $t2,$t1,24
	
	add $t3,$t0,$t2				# starting memory address of current obstacle space
	sw $zero,0($t3)				# reset shape address
	
	addi $t1,$t1,1				# increment space
	j reset_obstacles_loop

reset_obstacles_return:
	sw $zero,spawn_timer # reset spawn timer
	li $t0,40
	sw $t0,spawn_interval # reset spawn interval
	jr $ra

# returns: $v0 = vel x to be added, $v1 = vel y to be added
input_check:
	lw $t5,0xFFFF0000 # Load receiver control register
	andi $t5,$t5,0x0001 # Check ready bit 
	beqz $t5,input_none # if ready bit is 0, no key is pressed
	
	lw $t5,0xFFFF0004
	
	# return if not jumping
	li $v0,1
	li $t4,0x77	# lowercase w
	li $t6,0x61	# lowercase a
	li $t7,32	# space
	li $t8,0x64	# lowercase d
	beq $t5,$t4,input_up
	beq $t5,$t6,input_A
	beq $t5,$t7,input_up
	beq $t5,$t8,input_D

input_none:
	# no inputs made, pass gravity
	li $v0,0
	lw $v1,gravity
	j input_exit

input_up:
	lw $t4,is_grounded
	beqz $t4,input_none # cannot jump if in air
	sw $zero,is_grounded # if in air, set is_grounded to 0
	
	# play jump sound
	move $t8,$ra
	jal jump_audio
	move $ra,$t8
	
	li $v0,0
	lw $v1,jump_force
	j input_exit
input_A:
	lw $t0,playerX
	subiu $t0,$t0,3 # move left
	sw $t0,playerX
	li $v0,0
	lw $v1,gravity
	j input_exit
input_D:
	lw $t0,playerX
	addiu $t0,$t0,3 # move right
	sw $t0,playerX
	li $v0,0
	lw $v1,gravity
	j input_exit

input_exit:
	# return
	jr $ra



# render character (single pixel @ character position)
update_char_render:
	# paint white pixel in character's position
	move $a0,$t0
	move $a1,$t1
	lw $a2,white
	
	subiu $sp,$sp,24
	sw $t0,0($sp)
	sw $t1,4($sp)
	sw $t2,8($sp)
	sw $t3,12($sp)
	sw $t4,16($sp)
	sw $ra,20($sp)
	jal paint_pixel
	lw $t0,0($sp)
	lw $t1,4($sp)
	lw $t2,8($sp)
	lw $t3,12($sp)
	lw $t4,16($sp)
	lw $ra,20($sp)
	addiu $sp,$sp,24
	
	jr $ra


# updates position based on velocity. velocity is negated if hitting background border
update_pos:
	# Load current player position and velocity
	lw $t0,playerX
	lw $t1,playerY
	lw $t2,velocityX
	lw $t3,velocityY
	
	# calculate potential x & y positions
	add $t4,$t0,$t2		# $t4 = potential x position
	add $t5,$t1,$t3		# $t5 = potential y position
	lw $t6,bg_sizeX
	lw $t8,player_width
	subu $t6,$t6,$t8 # maximum x value that player can go right to
	lw $t7,groundY
	lw $t8,player_height
	subu $t7,$t7,$t8 # maximum Y value that player can go down to
	
	# if x < 0, set position & velocity x to 0
	blt $t4,0,upb1
	
	# if x >= bg_sizeX, set position x to bg_sizeX-1 and velocity x to 0
	bge $t4,$t6,upb2
	
	# else, update position normally
	move $t0,$t4
	j update_posY

upb1:
	li $t0,0 # Set x position to 0
	li $t2,0 # Set velocity x to 0
	j update_posY

upb2:
	move $t0, $t6 # Set x position to maximum x
	li $t2,0 # Set velocity x to 0
	j update_posY

update_posY:
	# if y < 0, set position & velocity y to 0
	blt $t5,0,upb3
	
	# if y > ground - player_height, set position y to ground - player_height and velocity y to 0; also set is_grounded to 1
	bge $t5,$t7,upb4
	
	# else, update position normally
	move $t1,$t5
	j update_pos_return

upb3:
	li $t1,0 # Set Y position to 0
	li $t3,0 # Set velocity y to 0
	j update_pos_return

upb4:
	move $t1,$t7 # Set Y position to maximum Y(set player on ground)
	li $t3,0 # Set velocity y to 0
	li $t8,1
    	sw $t8,is_grounded # set is_grounded to 1
	j update_pos_return
	
update_pos_return:
	sw $t0,playerX
	sw $t1,playerY
	sw $t2,velocityX
	sw $t3,velocityY
	jr $ra

reset_player:
	li $t0,32
	sw $t0,playerX # resets X position to 32
	
	lw $t0,groundY
	lw $t1,player_height
	subu $t0,$t0,$t1
	sw $t0,playerY # resets Y position to groundY - player_height
	
	sw $zero,velocityX # reset velocity x
	sw $zero,velocityY # reset velocity y
	li $t0,1
	sw $t0,is_grounded # set player to be Grounded
	
	jr $ra
	
# check if any obstacle has collided with the player
check_collision:
	la $t0,obstacles
	li $t1,0

check_collision_loop:
	bge $t1,5,no_collision # checked all 5 possible obstacles & no collision

	mul $t2,$t1,24
	addu $t3,$t0,$t2
	
	lw $t4,0($t3) # load shape address of object
	beqz $t4,check_collision_next # if no shape address, no obstacle; skip to next
	
	# Calculate player boundaries
	lw $t4,playerX # $t4 = left boundary
	lw $t5,player_width
	addu $t5,$t4,$t5 # $t5 = right boundary
	
	lw $t6,playerY # $t6 = top boundary
	lw $t7,player_height
	addu $t7,$t6,$t7 # $t7 = bottom boundary
	
	# Calculate obstacle horizontal boundaries
	lw $t8,4($t3) # $t8 = obstacle left boundary
	lw $t9,8($t3) # $t9 = obstacle width
	addu $t9,$t8,$t9 # $t9 = obstacle right boundary
	
	ble $t5,$t8,check_collision_next # if player right boundary <= obstacle left boundary, no collision
	bge $t4,$t9,check_collision_next # if player left boundary >= obstacle right boundary, no collision
	
	# Calculate obstacle vertical boundaries
	lw $t8,12($t3) # $t8 = obstacle top boundary
	lw $t9,16($t3) # $t9 = obstacle height
	addu $t9,$t8,$t9 # $t9 = obstacle bottom boundary
	
	ble $t7,$t8,check_collision_next # if player bottom boundary <= obstacle top boundary, no collision
	bge $t6,$t9,check_collision_next # if player top boundary >= obstacle bottom boundary, no collision
	
	# if nome of previous conditions met, there must be a collision
	li $v0,1 # 1 = collision detected
	jr $ra
	
check_collision_next:
	addiu $t1,$t1,1
	j check_collision_loop

no_collision:
	li $v0,0 # 0 = no collision detected
	jr $ra

# Find elapsed time in current level
check_level_time:
	li $v0,30
	syscall # $a0 = current system time
	lw $t0,level_start_time # elapsed time since level start
	subu $t1,$a0,$t0 # Elapsed time in milliseconds of level
	
	lw $t2,level_duration
	sgeu $v0,$t1,$t2 # if elapsed level time >= level duration, $v0 = 1

	jr $ra

reset_level_timer:
	li $v0,30
	syscall # $a0 = current system time
	sw $a0,level_start_time 
	jr $ra

next_level:
	lw $t0,background_state
	addiu $t0,$t0,1
	bne $t0,4,next_level_difficulty
	li $t0,0
next_level_difficulty:
	# increase difficulty if possible
	lw $t1,difficulty
	lw $t2,difficulty_change
	ble $t1,$t2,next_level_return
	sub $t1,$t1,$t2
	sw $t1,difficulty
	
next_level_return:
	sw $t0,background_state
	j level_loop
