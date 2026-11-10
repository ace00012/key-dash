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
col_night_sky: .word 0x000112255 #Dark navy sky
col_night_star: .word 0x00FFFFFF #White stars
col_night_grd: .word 0x000D0F0F #Dark ground neon accent
col_night_acc: .word 0x0000FF99 #Neon green grid line

#Sunrise colors
col_rise_sky0: .word 0x00FFAACC #Pale pink
col_rise_sky1: .word 0x009966FF #Soft purple
col_rise_sun: .word 0x00FFDD55 #Rising gold sun
col_rise_grd: .word 0x00331144 #Violet ground

.text
.globl main

main:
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
	lw $t0, scene_counter
	
	addiu $t1, $t0, 1
	li $t2, 4
	div $t1, $t2
	mfhi $t1
	sw $t1, scene_counter
	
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
	sw $t2, 0($s0) 	#paint pixels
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
	
	
	
	
	
	
	
	
	
