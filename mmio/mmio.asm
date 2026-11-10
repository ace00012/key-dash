.data
white:		.word 0xffffff
bg_color:	.word 0xff8800		# orange
transmitter:	.word 0xffff000c	# transmitter memory address
bg_sizeX:	.word 64		# width of background in pixels
bg_sizeY:	.word 32		# height of background in pixels



.text



mmio_main:
	li $t0,32	# pos x
	li $t1,16	# pos y
	li $t2,0	# vel x
	li $t3,0	# vel y



mmio:
	subiu $sp,$sp,32
	sw $t0,0($sp)
	sw $t1,4($sp)
	sw $t2,8($sp)
	sw $t3,12($sp)
	sw $t4,16($sp)
	sw $t5,20($sp)
	sw $t6,24($sp)
	sw $t7,28($sp)
	jal input_check
	lw $t0,0($sp)
	lw $t1,4($sp)
	lw $t2,8($sp)
	lw $t3,12($sp)
	lw $t4,16($sp)
	lw $t5,20($sp)
	lw $t6,24($sp)
	lw $t7,28($sp)
	addiu $sp,$sp,32
	
	# add results of input_check to velocity
	add $t2,$t2,$v0
	add $t3,$t3,$v1
	
	# update position
	jal update_pos
	
	# render background
	subiu $sp,$sp,16
	sw $t0,0($sp)
	sw $t1,4($sp)
	sw $t2,8($sp)
	sw $t3,12($sp)
	jal update_bg_render
	lw $t0,0($sp)
	lw $t1,4($sp)
	lw $t2,8($sp)
	lw $t3,12($sp)
	addiu $sp,$sp,16
	
	# now render character (must be after background render)
	jal update_char_render
	
	# sleep for a moment
	li $v0,32
	li $a0,20
	syscall
	
	# repeat input loop
	j mmio



# returns: $v0 = vel x to be added, $v1 = vel y to be added
input_check:
	lw $t5,0xFFFF0004
	# return if not jumping
	li $v0,1
	li $t4,0x77	# lowercase w
	li $t6,0x61	# lowercase a
	li $t7,0x73	# lowercase s
	li $t8,0x64	# lowercase d
	beq $t5,$t4,input_W
	beq $t5,$t6,input_A
	beq $t5,$t7,input_S
	beq $t5,$t8,input_D

input_none:
	# no inputs made, pass gravity
	li $v0,0
	li $v1,1
	j input_exit
	

input_W:
	bne $t3,0,input_none	# cannot jump if in air
	li $v0,0
	li $v1,-5
	j input_exit
input_A:
	li $v0,-3
	li $v1,0
	j input_exit
input_S:
	li $v0,0
	li $v1,5
	j input_exit
input_D:
	li $v0,3
	li $v1,0
	j input_exit

input_exit:
	# reset input
	sw $zero,0xFFFF0004
	# return
	jr $ra



# render background (solid color)
update_bg_render:
	li $t0,0	# x counter
	li $t1,0	# y counter
	lw $t3,bg_sizeX	# x limit
	lw $t4,bg_sizeY	# y limit
	addi $t4,$t4,1
	lw $a2,bg_color	# load bg_color as paint_pixel's color argument
	
bg_render_xLoop:
	move $a0,$t0
	move $a1,$t1
	
	subiu $sp,$sp,20
	sw $t0,0($sp)
	sw $t1,4($sp)
	sw $t3,8($sp)
	sw $t4,12($sp)
	sw $ra,16($sp)
	jal paint_pixel
	lw $t0,0($sp)
	lw $t1,4($sp)
	lw $t3,8($sp)
	lw $t4,12($sp)
	lw $ra,16($sp)
	addiu $sp,$sp,20
	
	addi $t0,$t0,1			# increment x counter
	blt $t0,$t3,bg_render_xLoop	# repeat if x counter < x limit. otherwise, continue to y loop

bg_render_yLoop:
	li $t0,0			# reset x counter
	addi $t1,$t1,1			# increment y counter
	ble $t1,$t4,bg_render_xLoop	# another set of x loops if y counter < y limit. otherwise, return.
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
	# calculate potential x & y positions
	add $t4,$t0,$t2		# $t4 = potential x position
	add $t5,$t1,$t3		# $t5 = potential y position
	lw $t6,bg_sizeX
	lw $t7,bg_sizeY
	
	# if x < 0, set position & velocity x to 0
	blt $t4,0,upb1
	
	# if x >= bg_sizeX, set position x to bg_sizeX-1 and velocity x to 0
	bge $t4,$t6,upb2
	
	# else, update position normally
	move $t0,$t4
	j update_posY

upb1:
	li $t0,0
	li $t2,0
	j update_posY

upb2:
	subi $t0,$t6,1	# x position = bg_sizeX - 1
	li $t2,0
	j update_posY

update_posY:
	# if y < 0, set position & velocity y to 0
	blt $t5,0,upb3
	
	# if y > bg_sizeY, set position y to bg_sizeY and velocity y to 0
	bge $t5,$t7,upb4
	
	# else, update position normally
	move $t1,$t5
	jr $ra

upb3:
	li $t1,0
	li $t3,0
	jr $ra

upb4:
	subi $t1,$t7,1
	li $t3,0
	jr $ra
