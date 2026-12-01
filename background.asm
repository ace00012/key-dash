#=============================================================
# Background File (4 Scenes)
# MARS BitMap Display Settings:
# 	- Display Width: 512
#	- Display Height: 256
# 	- Unit Width: 8
# 	- Unit Height: 8
#	- Base Address for Display: 0x1001000 (static data)
#==============================================================

.data
scene_counter: .word 0 #Tracks which scene to draw (0: Day, 1: Sunset, 2: Night, 3: Sunrise)
survival_timer: .word 0 #ccount frames/ticks survived (for death screen)
scroll_offset: .word 0 #shift background object across columns for each render

# Color Pallette Definition (RBG24)
#Object colors
col_white: .word 0x00FFFFFF
col_bird: .word 0x00111111
col_firefly: .word 0x00ADFF2F

#Daytime colors
col_day_sky_hi: .word 0x004488FF
col_day_sky_lo: .word 0x0088CCFF
col_day_sun: .word 0x00FFFF00
col_day_ground: .word 0x00112255
col_day_bush: .word 0x00228B22

#Sunset colors
col_set_sky0: .word 0x00FF3366 #Top sunset pink
col_set_sky1: .word 0x00FF7733 #Bottom sunset orange
col_set_sun: .word 0x00FF4500 #Deep orange sun
col_set_ground: .word 0x00221133 #Purple silhouette
col_set_cactus: .word 0x002E6F40

#Nighttime colors
col_night_sky: .word 0x00050515 #Dark navy sky
col_night_star: .word 0x00FFFFFF #White stars
col_night_grd: .word 0x000D0F0F #Dark ground neon accent
col_night_acc: .word 0x0000FF99 #Neon green grid line

#Sunrise colors
col_rise_sky0: .word 0x00FFAACC #Pale pink
col_rise_sky1: .word 0x009966FF #Soft purple
col_rise_sun: .word 0x00FFDD55 #Rising gold sun
col_rise_mtn: .word 0x00553377 #mountain color
col_rise_grd: .word 0x00331144 #Violet ground

bob_table: .word -2, -1, 0, 1, 2, 1, 0, -1
.text
.globl main

main:
	#Survival timer
	la $t8, survival_timer
	lw $t9, 0($t8)
	addiu $t9, $t9, 1 #increment the timer
	sw $t9, 0($t8) #save it back to memory
	
	#scroll offset
	la $t8, scroll_offset
	lw $t9, 0($t8)
	addiu $t9, $t9, 1  #shift the objects to the right/left
	andi $t9, $t9, 63 #wrap at 64 columns
	sw $t9, 0($t8)

	lw	$t0, scene_counter #current scene index
	#scene counter logic
	addiu $t1, $t0, 1
	li $t2, 4
	div $t1, $t2
	mfhi $t1 	#t1 will equal scene_counter + 1 % 4
	sw $t1, scene_counter #save counter for next run
	
	beq $t0, 0, draw_daytime
	beq $t0, 1, draw_sunset
	beq $t0, 2, draw_nighttime
	beq $t0, 3, draw_sunrise
	
	j draw_daytime

#-----TEMPORARY INPUT TRAP FOR TESTING ------#
check_keyboard:
	lui $t8, 0xffff #mmio control base address for keyboard
	lw $t9, 0($t8)	#load control register
	andi $t9, $t9, 1 #check if ready bit is set (key pressed)
	beqz $t9, check_keyboard #if no key pressed, loop and wait
	
	lw $t7, 4($t8) #read ascii value of key pressed
#-------------------------------------------
#always advance the survival_timer and the scroll_offset per step
	la $t8, survival_timer
	lw $t9, 0($t8)
	addiu $t9, $t9, 1
	sw $t9, 0($t8)
	
	la $t8, scroll_offset
	lw $t9, 0($t8)
	addiu $t9, $t9, 2
	andi $t9, $t9, 63
	sw $t9, 0($t8)
#if c or C is typed in testing, redraw current scene with new scroll_offset
	li $t6, 100 #if c is typed
	beq $t7, $t6, redraw_current
	li $t6, 68 #if C is typed, just to accont for both for testing
	beq $t7, $t6, redraw_current
	
	#advance scene_counter
	lw $t0, scene_counter
	addiu $t1, $t0, 1
	li $t2, 4
	div $t1, $t2
	mfhi $t1
	sw $t1, scene_counter
	j dispatch_scene
	
redraw_current:
	lw $t0, scene_counter
	addi $t0, $t0, -1
	bgez $t0, dispatch_scene
	li $t0, 3

dispatch_scene:	
	beq $t0, 0, draw_daytime
	beq $t0, 1, draw_sunset
	beq $t0, 2, draw_nighttime
	beq $t0, 3, draw_sunrise
	j draw_daytime

#---------------------------------------------------------------------
# SCENE 0 : DAYTIME
#---------------------------------------------------------------------	
draw_daytime:
	li $t0, 0	#current row y = 0		
	la $s0, 0x10010200 #base address
	
	#compute the bob offset for the clouds to move between -2 to 2 in $s1 for paralax effect
	lw $t7, scroll_offset
	andi $t8, $t7, 7
	sll $t8, $t8, 2
	la $t9, bob_table
	addu $t9, $t9, $t8
	lw $s1, 0($t9)

day_row_loop:
	li $t1, 0
	
day_col_loop:
	#Ground is rows 26-31, sky is rows 0-25
	bge $t0, 26, day_ground_area
	
	#gradient where top half of sky is light blue and lower half is dark blue
	blt $t0, 13, day_sky_top
	lw $t2, col_day_sky_lo
	j day_cloud_check
day_sky_top:
	lw $t2, col_day_sky_hi
	
day_sun_check:
	blt $t0, 4, day_cloud_check
	bgt $t0, 7, day_cloud_check
	blt $t1, 48, day_cloud_check
	bgt $t1, 52, day_cloud_check
	lw $t2, col_day_sun
	j day_paint

day_cloud_check:
	addu $t5, $t1, $t7
	andi $t5, $t5, 63
	li $t3, 3
	addu $t3, $t3, $s1
	li $t4, 4
	addu $t4, $t4, $s1
	blt $t0, $t3, day_paint
	bgt $t0, $t4, day_paint
	
	blt $t5, 10, day_cloud2
	bgt $t5, 17, day_cloud2
	lw $t2, col_white
	j day_paint
day_cloud2:
	blt $t5, 34, day_paint
	bgt $t5, 41, day_paint
	lw $t2, col_white
	j day_paint
	

	
cloud_check_2:
	blt $t1, 38, day_sun_check
	bgt $t1, 44, day_sun_check
	lw $t2, col_night_star
	j day_paint
	
day_ground_area:
	lw $t2, col_day_ground
	
	#bushes should sit right on top of the ground around 24 or 25
	blt $t0, 24, day_paint
	bgt $t0, 25, day_paint
	blt $t1, 8, day_bush2
	bgt $t1, 13, day_bush2
	lw $t2, col_day_bush
	j day_paint
	
day_bush2:
	blt $t1, 42, day_paint
	bgt $t1, 47, day_paint
	lw $t2, day_paint

day_paint:
	sw $t2, 0($s0) 	 #paint pixels
	addiu $s0, $s0, 4	#move to next word address
	addiu $t1, $t1, 1	#increment forward on x axis
	blt $t1, 64, day_col_loop 	#64 columns wide
	
	addiu $t0, $t0, 1 	#increment forward on y axis
	blt $t0, 32, day_row_loop 	#32 rows high
	j exit_program
	
#------------------------------------------------------------------------
# SCENE 1: SUNSET
#---------------------------------------------------------------------------
draw_sunset:
	li $t0, 0
	la $s0, 0x10010200
	
	lw $t7, scroll_offset
	andi $t8, $t7, 7
	sll $t8, $t8, 2
	la $t9, bob_table
	addu $t9, $t9, $t8
	lw $s1, 0($t9)
	
set_row_loop:
	li $t1, 0
set_col_loop:
	bge $t0, 26, set_ground_area
	
	#gradient where top half of sky is pink and lower half is orange
	blt $t0, 13, set_sky_top
	lw $t2, col_set_sky1
	j set_sun_check
	
set_sky_top:
	lw $t2, col_set_sky0

set_sun_check:
	blt $t0, 18, set_bird_check
	bgt $t0, 23, set_bird_check
	blt $t1, 28, set_bird_check
	bgt $t1, 34, set_bird_check
	lw $t2, col_set_sun
	j set_paint
	
set_bird_check:
	#have the birds bob up and down in top half of scene
	li $t3, 5
	addu $t3, $t3, $s1
	bne $t0, $t3, set_paint
	addu $t5, $t1, $t7
	andi $t5, $t5, 63
	
	#bird 1 wrapped at 10-11
	blt $t5, 10, set_bird2
	bgt $t5, 11, set_bird2
	lw $t2, col_bird
	j set_paint
	
set_bird2:
	blt $t5, 38, set_paint
	bgt $t5, 39, set_paint
	lw $t2, col_bird
	j set_paint
	
set_ground_area:
	lw $t2, col_set_ground
	#set location for painting cactus
	bne $t1, 14, set_cactus1_arms
	bge $t0, 22, set_cactus_color
	
set_cactus1_arms:
	bne $t0, 23, set_cactus1_rarm
	bge $t1, 13, set_cactus_color 
set_cactus1_rarm:
	bne $t0, 24, set_cactus2
	beq $t1, 15, set_cactus_color
	
set_cactus2:
	bne $t1, 46, set_cactus2_arm
	bge $t0, 23, set_cactus_color
set_cactus2_arm:
	bne $t0, 24, set_paint
	beq $t1, 45, set_cactus_color
	j set_paint

set_cactus_color: 
	lw $t2, col_set_cactus
set_paint:
	sw $t2, 0($s0)
	addiu $s0, $s0, 4
	addiu $t1, $t1, 1
	blt $t1, 64, set_col_loop
	
	addiu $t0, $t0, 1
	blt $t0, 32, set_row_loop
	j exit_program
	
#------------------------------------------------------------------------	
#SCENE 2: NIGHTTIME
#--------------------------------------------------------------------------	
draw_nighttime:
	li $t0, 0
	la $s0, 0x10010200
	
	lw $t7, scroll_offset
	andi $t8, $t7, 7
	sll $t8, $t8, 2
	la $t9, bob_table
	addu $t9, $t9, $t8
	lw $s1, 0($t9)
	
night_row_loop:
	li $t1, 0
night_col_loop:
	bge $t0, 26, night_ground_area
	lw $t2, col_night_sky
	#place stars based on coordinates
	blt $t0, 3, night_firefly_check
	bgt $t0, 6, night_firefly_check
	blt $t1, 50, night_firefly_check
	bgt $t1, 54, night_firefly_check
	lw $t2, col_night_star #paint stars
	j night_paint

night_firefly_check:
	addu $t5, $t1, $t7
	andi $t5, $t5, 63
	li $t3, 8
	addu $t3, $t3, $s1
	bne $t0, $t3, night_firefly2
	beq $t5, 16, night_firefly_color
	
night_firefly2:
	li $t3, 12
	subu $t3, $t3, $s1
	bne $t0, $t3, night_star_check
	beq $t5, 42, night_firefly_color
	j night_star_check
night_firefly_color:
	bgt $t0, 12, night_paint
	mul $t3, $t1, 17
	mul $t4, $t0, 31
	xor $t3, $t3, $t4
	addu $t3, $t3, $t1
	rem $t3, $t3, 23
	bnez $t3, night_paint
	lw $t2, col_night_star
	j night_paint
night_star_check:
	bgt $t0, 12, night_paint
	mul $t3, $t1, 17
	mul $t4, $t0, 31
	xor $t3, $t3, $t4
	addu $t3, $t3, $t1
	rem $t3, $t3, 23
	bnez $t3, night_paint
	lw $t2, col_night_star
	j night_paint
night_ground_area:
	lw $t2, col_night_grd
	bne $t0, 26, night_paint
	lw $t2, col_night_acc
	
night_paint:
	sw $t2, 0($s0)
	addiu $s0, $s0, 4
	addiu $t1, $t1, 1
	blt $t1, 64, night_col_loop
	
	addiu $t0, $t0, 1
	blt $t0, 32, night_row_loop
	j exit_program

#----------------------------------------------------------------------------
#SCENE 3: SUNRISE
#--------------------------------------------------------------------------
draw_sunrise:
	li $t0, 0
	la $s0, 0x10010200
	
	lw $t7, scroll_offset
	andi $t8, $t7, 7
	sll $t8, $t8, 2
	la $t9, bob_table
	addu $t9, $t9, $t8
	lw $s1, 0($t9)
rise_row_loop:
	li $t1, 0
rise_col_loop:
	bge $t0, 26, rise_ground_area
	blt $t0, 13, rise_sky_top
	lw $t2, col_rise_sky1
	j rise_sun_check
rise_sky_top:
	lw $t2, col_rise_sky0	
rise_sun_check:
	#rising sun in center left (y: 20 to 25, x: 15 to 21)
	blt $t0, 19, rise_bird_check
	bgt $t0, 24, rise_bird_check
	blt $t1, 15, rise_bird_check
	bgt $t1, 21, rise_bird_check
	lw $t2, col_rise_sun
	j rise_paint

rise_bird_check:
	li $t3, 4
	addu $t3, $t3, $s1
	bne $t0, $t3, rise_mtn_check
	addu $t5, $t1, $t7
	andi $t5, $t5, 63
	blt $t5, 24, rise_mtn_check
	bgt $t5, 25, rise_mtn_check
	lw $t2, col_bird
	j rise_paint
	
rise_mtn_check:
#distant mountains in lower half of sky
	blt $t0, 15, rise_paint
	subu $t3, $t1, 12
	abs $t3, $t3
	li $t4, 26
	subu $t4, $t4, $t3
	bge $t0, $t4, rise_mtn_color
	#peak 2
	subu $t3, $t1, 44
	abs $t3, $t3
	li $t4, 26
	subu $t4, $t4, $t3
	bge $t0, $t4, rise_mtn_color
	j rise_paint
	
rise_mtn_color:
	lw $t2, col_rise_mtn
	j rise_paint
	
rise_ground_area:
	lw $t2, col_rise_grd
rise_paint:
	sw $t2, 0($s0)
	addiu $s0, $s0, 4
	addiu $t1, $t1, 1
	blt $t1,64, rise_col_loop
	
	addiu $t0, $t0, 1
	blt $t0, 32, rise_row_loop
	j exit_program
	
#---------------------------
#Exit Program
#---------------------------
exit_program:
	j check_keyboard
	
	
	
	
	
	
	
	
	
