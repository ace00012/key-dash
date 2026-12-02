#=====================================================================================================================
# Background File (4 Scenes)
# MARS BitMap Display Settings:
# 	- Display Width: 512
#	- Display Height: 256
# 	- Unit Width: 8
# 	- Unit Height: 8
#	- Base Address for Display: 0x10008000 ($gp)
# Generative AI was used in the Paralax logic, which included scroll_offset, bob_table, and Update_Background, and
# 	embedded in draw_### to call the function
#==================================================================================================================

.data
scene_counter: .word 0 #Tracks which scene to draw (0: Day, 1: Sunset, 2: Night, 3: Sunrise)
survival_timer: .word 0 #ccount frames/ticks survived (for death screen)
scroll_offset: .word 0 #shift background object across columns for each render
scroll_timer:    .word 0 #frames since last background movement
scroll_interval: .word 4 #number of frames between each background movement
game_over_flag: .word 0 #set to non-zero with game-over logic when player dies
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

#Sunset colors
col_set_sky0: .word 0x00FF3366 #Top sunset pink
col_set_sky1: .word 0x00FF7733 #Bottom sunset orange
col_set_sun: .word 0x00FF4500 #Deep orange sun
col_set_ground: .word 0x00221133 #Purple silhouette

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
.globl draw_daytime, draw_sunset, draw_nighttime, draw_sunrise, update_background

#---------------------------------------------------------------------
# SCENE 0 : DAYTIME
#---------------------------------------------------------------------	
draw_daytime:
	li $t0, 0	#current row y = 0		
	la $s0, 0x10008000 #base address
	
	#compute the bob offset for the clouds to move between -2 to 2 in $s1 for paralax effect
	lw $t7, scroll_offset #store value of scroll_offset to t7
	andi $t8, $t7, 7 #choose an index between 0 to 7 with bit AND
	sll $t8, $t8, 2 #conver the indext into a byte offset, which multiplies index by 4
	la $t9, bob_table #get the bob_table's starting address
	addu $t9, $t9, $t8 #find the selected entry
	lw $s1, 0($t9) #load the actual value in s1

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
	li $t3, 3 #cloud's starting row vertical boundaries, 3 + bob value
	addu $t3, $t3, $s1 #add calculated bob value to t3
	li $t4, 4 #cloud's ending row for vertical boundaries, 4 + bob value
	addu $t4, $t4, $s1 #add calculated bob value to t4
	blt $t0, $t3, day_paint
	bgt $t0, $t4, day_paint
	addu $t5, $t1, $t7
	andi $t5, $t5, 63
	
	blt $t5, 8, day_cloud2
	bgt $t5, 16, day_cloud2
	lw $t2, col_white
	j day_paint
day_cloud2:
	blt $t5, 32, day_paint
	bgt $t5, 40, day_paint
	lw $t2, col_white
	j day_paint

	
day_ground_area:
	lw $t2, col_day_ground
	

	blt $t0, 24, day_paint
	bgt $t0, 25, day_paint
	j day_paint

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
	la $s0, 0x10008000

#compute the bob offset for the clouds to move between -2 to 2 in $s1 for paralax effect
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
	blt $t1, 16, set_bird_check
	bgt $t1, 22, set_bird_check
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
	bgt $t5, 12, set_bird2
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
	la $s0, 0x10008000

#compute the bob offset for the clouds to move between -2 to 2 in $s1 for paralax effect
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
	li $t3, 11
	subu $t3, $t3, $s1
	bne $t0, $t3, night_star_check
	beq $t5, 38, night_firefly_color
	j night_star_check
night_firefly_color:
	bgt $t0, 12, night_paint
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
	la $s0, 0x10008000

#compute the bob offset for the clouds to move between -2 to 2 in $s1 for paralax effect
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
	bgt $t5, 26, rise_mtn_check
	lw $t2, col_bird
	j rise_paint
	
rise_mtn_check:
#distant mountains in lower half of sky
	blt $t0, 15, rise_paint
	subu $t3, $t1, 34
	abs $t3, $t3
	subu $t4, $t0, 19
	ble $t3, $t4, rise_mtn_color
	#peak 2
	blt $t0, 20, rise_paint
	subu $t3, $t1, 50
	abs $t3, $t3
	subu $t4, $t0, 20
	ble $t3, $t4, rise_mtn_color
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
#Update Background Parallax
#---------------------------
update_background:
	lw $t0, scroll_timer #load value of scroll_timer to t0
	addiu $t0, $t0, 1 #add 1 to the value of scroll_timer in t0
	sw $t0, scroll_timer # increment scroll timer and return to memory
	
	lw $t1, scroll_interval
	blt $t0, $t1, update_background_return # if timer < interval, return
	sw $zero, scroll_timer # reset scroll timer
	
	lw $t0,scroll_offset
	addiu $t0,$t0,1
	bne $t0,64,update_scroll_offset 
	li $t0,0 # if $t0 = 64, reset to 0
	
update_scroll_offset:
	sw $t0, scroll_offset

update_background_return:
	jr $ra
#---------------------------
#Exit Program
#---------------------------
exit_program:
	jr $ra	
