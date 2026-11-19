# Marcel Burque
# Important: do not put any other data before the frameBuffer
# Also: the Bitmap Display tool must be connected to MARS and set to
#   display width in pixels: 512
#   display height in pixels: 256
#   base address for display: 0x10008000 ($gp)
.data 0x10008000
imageBuffer: .space 0x2000 # allocate space for 64 x 32 x 4 (each pixel is stored with a word)
# colors
red: .word 0x00FF0000
orange: .word 0x00FF9900
yellow: .word 0x00FFFF00
green: .word 0x0000FF00
aqua: .word 0x0000FFFF
blue: .word 0x000000FF
magenta: .word 0x00FF00FF
purple: .word 0x009900FF
white: .word 0x00FFFFFF
black: .word 0x00000000
gray: .word 0x00999999 
grey: .word 0x00999999 # account for both spellings 
lightgray: .word 0x00CCCCCC 
lightgrey: .word 0x00CCCCCC # account for both spellings 

.word 
.text
.globl main
main:
	lw $s0, magenta
	li $a0,64
	li $a1,5
	li $a2,5
	li $a3,5
	jal rectangle

# example of how to loop
#------------------------------------------------------------
loop:
	lw $s0, magenta
	jal rectangle # draw triangle
	
	move $t0, $a0 # temp save $a0 
	li $v0, 32
	li $a0, 50 
	syscall # pause system for $a0 milliseconds
	move $a0, $t0 # restore $a0
	
	lw $s0, black
	jal rectangle # erase triangle

	addiu $a0, $a0, -1 # move triangle to the left
	bgt $a0, -5, loop # if $a0 > -4, continue loop
#-----------------------------------------------------------
	# Triangle; reuses $a1 and $a3 from previous call
	li $a0, -2
	li $a2, 10
	lw $s0, grey
	# invoke the procedure:
	jal triangle
	
	# Upside down triangle
	li $a0, 61
	li $a2, 17
	lw $s0, purple
	# invoke the procedure: 
	jal UDtriangle
	#
	# Circle
	li $a0, 21
	li $a1, 3
	li $a2, 21
	lw $s0, green
	# invoke the procedure: 
	jal circle
	
	# Lock
	#li $a0, 45
	#li $a1, 7
	#jal lock

	# Exit after returning
	li $v0,10
	syscall
# ---------------------------------------------------
# procedure: rectangle
# $a0 is x1 (i.e., left edge; must be within the display)
# $a1 is width (must be nonnegative and within the display)
# $a2 is y1 (i.e., top edge, increasing down; must be within the display)
# $a3 is height (must be nonnegative and within the display)
# $s0 is color
# ---------------------------------------------------
rectangle:
	addi $sp,$sp,-16 # make room for 4 registers
	sw $a3, 12($sp) # save argument registers
	sw $a2, 8($sp) 
	sw $a1, 4($sp) 
	sw $a0, 0($sp) 
	
	ble $a1, $zero, rectangleReturn # zero width: draw nothing
	ble $a3, $zero, rectangleReturn # zero height: draw nothing
	
	addu $t0, $a0, $a1 # $t0 = x1 + width
	ble $t0, $zero, rectangleReturn # if x1 + width <= 0, shape is offscreen; draw nothing
	bge $a0, 64, rectangleReturn # if x1 >= 64, shape is offscreen; draw nothing

	move $t5,$a0 # $t5 saves original x1
	
	la $t1,imageBuffer
	add $a1,$a1,$a0 # x2=width+x1
	add $a3,$a3,$a2 # y2=height+y1
	sll $a0,$a0,2 # scale x1 value to bytes (4 bytes per pixel)
	sll $a1,$a1,2 # scale x2 value to bytes (4 bytes per pixel)
	sll $a2,$a2,8 # scale y1 value to bytes (64*4 bytes per display row)
	sll $a3,$a3,8 # scale y2 value to bytes (64*4 bytes per display row)
	
	addu $t2,$a2,$t1 # row starting address(base + y1_scaled)
	addu $a2,$t2,$a0 # first row pixel starting address(base + y1_scaled +X1_scaled)
	
	addu $a3,$a3,$t1 # ending row address (base + y2_scaled)
	addu $a3,$a3,$a0 # last row ending pixell addresss(base + y2_scaled +x2_scaled)
	
	addu $t2,$t2,$a1 # and compute the ending address for first rectangle row (base + y1_scaled + x2_scaled)
	li $t4,0x100 # offset per display row in bytes. 0x100 = 256 = 64*4
	
rectangleYloop:
	
	move $t3, $a2 # pointer to current pixel to start X loops; start at top-left corner
	move $t0, $t5 # save x value
	
rectangleXloop:
	
	blt $t0, $zero, skipRectanglePixel # if x < 0, do not draw the pixel
	bge $t0, 64, skipRectanglePixel # if x >= 64, do not draw the pixel

	sw $s0,($t3) # paint this pixel	
	
skipRectanglePixel:
	addiu $t3,$t3,4 # increment byte address
	addiu $t0,$t0,1 # increment x
	bne $t3,$t2,rectangleXloop # keep going if not past the right edge of the rectangle
	
	# continue Y loop for each row
	# advance one row (left-edge pointer)
	addu $a2, $a2, $t4 # row starting address + offset per display row
	# advance one row (right-edge pointer)
	addu $t2, $t2, $t4 # row ending address + offset per display row
	bne $a2,$a3,rectangleYloop # keep going if not exceeding the bottom of the rectangle
	
# return from the rectangle procedure
rectangleReturn:
	lw $a0, 0($sp) # restore registers
	lw $a1, 4($sp)
	lw $a2, 8($sp)
	lw $a3, 12($sp)
	addi $sp,$sp,16 # pop back 4 stack pointers
	jr $ra
	
# ---------------------------------------------------
# procedure: triangle
# $a0 is x1 (i.e., left edge; must be within the display)
# $a1 is width (must be nonnegative and within the display)
# $a2 is y1 (i.e., top edge, increasing down; must be within the display)
# $a3 is height (must be nonnegative and within the display)
# $s0 is color
# ---------------------------------------------------
triangle:
	addi $sp,$sp,-16 # make room for 4 registers
	sw $a3, 12($sp) # save argument registers
	sw $a2, 8($sp) 
	sw $a1, 4($sp) 
	sw $a0, 0($sp)
	
	ble $a1, $zero, triangleReturn # zero or negative width: draw nothing
	ble $a3, $zero, triangleReturn # zero or negative height: draw nothing
	
	addu $t0, $a0, $a1 # $t0 = x1 + width
	ble $t0, $zero, triangleReturn # if x1 + width <= 0, shape is offscreen; draw nothing
	bge $a0, 64, triangleReturn # if x1 >= 64, shape is offscreen; draw nothing

	
	move $t0,$a0 # $t0 saves original x1
	move $t7,$a1 # original width
	move $t8,$a3 # original height
	
	la $t1,imageBuffer
	add $a1,$a1,$a0 # x2=width+x1
	add $a3,$a3,$a2 # y2=height+y1; will start from bottom row and draw to top
	sll $a0,$a0,2 # scale x1 value to bytes (4 bytes per pixel)
	sll $a1,$a1,2 # scale x2 value to bytes (4 bytes per pixel)
	sll $a2,$a2,8 # scale y1 value to bytes (64*4 bytes per display row)
	sll $a3,$a3,8 # scale y2 value to bytes (64*4 bytes per display row)
	
	addu $a2,$a2,$t1
	addu $a2,$a2,$a0 # $a2 = first row starting address
	
	addu $a3,$a3,$t1
	addu $a3,$a3,$a0 # $a3 = one row past bottom left row address
	
	li $t4,0x100 # offset per display row in bytes. 0x100 = 256 = 64*4
	
	# row counter (r) = 0
	move $t9,$zero
	
triangleYloop:
# edgeOffset = ((height-1-r) * (width-1)) / (2*(height-1))
#
# top row: large offset; narrow row
# bottom row: offset = 0; full width

	addiu $t5,$t8,-1 # $t5 = height - 1
	beq $t5,$zero,triangleOneRow # if height == 1, skip rest of calculations to avoid division by zero
	
	subu $t6,$t5,$t9 # $t6 = height - 1 - r
	addiu $t2,$t7,-1 # $t2 = width - 1
	
	mul $t6,$t6,$t2 # numerator
	
	sll $t2,$t5,1 # denominator = 2*(height-1)
	div $t6,$t6,$t2 # $t6 = offset in pixels
	
	j triangleOffsetDone
	
	triangleOneRow:
	move $t6,$zero
	
	triangleOffsetDone:
	
	sra $t0,$a0,2 # left edge x
	addu $t0,$t0,$t6 # current x
	# convert offset from pixels to bytes
	sll $t6,$t6,2

# current row starting address:
# rowStart = y1 + r*rowSize
# currentLeft  = rowStart + offset
# currentRight = rowStart + widthInBytes - offset

	mul $t3,$t9,$t4 # $t3 = r * offset per display row in bytes

	addu  $t2,$a2,$t3 # $t2 = rowStart

	addu  $t3,$t2,$t6 # $t3 = current row starting address
	
	subu  $t5,$a1,$a0 # $t5 = width in bytes
	addu  $t2,$t2,$t5 # $t2 = rowStart + widthInBytes
	subu  $t2,$t2,$t6 # $t2 = current row ending address 
	
triangleXloop:

	blt $t0,$zero,skipTrianglePixel # if x < 0, do not draw the pixel
	bge $t0,64,skipTrianglePixel # if x >= 64, do not draw the pixel
	
	sw $s0,($t3) # paint this pixel
	
skipTrianglePixel:

	addiu $t3,$t3,4 # increment byte address
	addiu $t0,$t0,1 # increment x
	
	bne $t3,$t2,triangleXloop # keep going if not past the right edge of the triangle
	
	# advance one row
	addiu $t9,$t9,1
	blt $t9, $t8, triangleYloop # keep going if row counter is less than the height of the triangle
	
# return from the triangle procedure
triangleReturn:
	lw $a0, 0($sp) # restore registers
	lw $a1, 4($sp)
	lw $a2, 8($sp)
	lw $a3, 12($sp)
	addi $sp,$sp,16 # pop back 4 stack pointers
	jr $ra
	
# ---------------------------------------------------0
# procedure: upside down triangle
# $a0 is x1 (i.e., left edge; must be within the display)
# $a1 is width (must be nonnegative and within the display)
# $a2 is y1 (i.e., top edge, increasing down; must be within the display)
# $a3 is height (must be nonnegative and within the display)
# $s0 is color
# ---------------------------------------------------
UDtriangle:
	addi $sp,$sp,-16 # make room for 4 registers
	sw $a3, 12($sp) # save argument registers
	sw $a2, 8($sp) 
	sw $a1, 4($sp) 
	sw $a0, 0($sp)
	
	ble $a1, $zero, UDtriangleReturn # zero or negative width: draw nothing
	ble $a3, $zero, UDtriangleReturn # zero or negative height: draw nothing
	
	addu $t0, $a0, $a1 # $t0 = x1 + width
	ble $t0, $zero, UDtriangleReturn # if x1 + width <= 0, shape is offscreen; draw nothing
	bge $a0, 64, UDtriangleReturn # if x1 >= 64, shape is offscreen; draw nothing
	
	move $t7,$a1 # original width
	move $t8,$a3 # original height
	
	la $t1,imageBuffer
	add $a1,$a1,$a0 # x2=width+x1
	add $a3,$a3,$a2 # y2=height+y1; will start from bottom row and draw to top
	sll $a0,$a0,2 # scale x1 value to bytes (4 bytes per pixel)
	sll $a1,$a1,2 # scale x2 value to bytes (4 bytes per pixel)
	sll $a2,$a2,8 # scale y1 value to bytes (64*4 bytes per display row)
	sll $a3,$a3,8 # scale y2 value to bytes (64*4 bytes per display row)
	
	addu $a2,$a2,$t1
	addu $a2,$a2,$a0 # $a2 = first row starting address
	
	addu $a3,$a3,$t1
	addu $a3,$a3,$a0 # $a3 = one row past bottom left row address
	
	li $t4,0x100 # offset per display row in bytes. 0x100 = 256 = 64*4
	
	# row counter (r) = 0
	move $t9,$zero
	
UDtriangleYloop:
# edgeOffset = r(width-1) / (2*(height-1))
#
# top row: offset = 0; full width
# bottom row: large offset; narrow row

	addiu $t5,$t8,-1 # $t5 = height - 1
	beq $t5,$zero,UDtriangleOneRow # if height == 1, skip rest of calculations to avoid division by zero
	
	addiu $t2,$t7,-1 # $t2 = width - 1
	
	mul $t6,$t9,$t2 # numerator
	
	sll $t2,$t5,1 # denominator = 2*(height-1)
	div $t6,$t6,$t2 # $t6 = offset in pixels
	
	j UDtriangleOffsetDone
	
	UDtriangleOneRow:
	move $t6,$zero
	
	UDtriangleOffsetDone:
	
	sra $t0,$a0,2 # left edge x
	addu $t0,$t0,$t6 # current x
	# convert offset from pixels to bytes
	sll $t6,$t6,2

# current row starting address:
# rowStart = y1 + r*rowSize
# currentLeft  = rowStart + offset
# currentRight = rowStart + widthInBytes - offset

	mul $t3,$t9,$t4 # $t3 = r * offset per display row in bytes

	addu  $t2,$a2,$t3 # $t2 = rowStart

	addu  $t3,$t2,$t6 # $t3 = current row starting address
	
	subu  $t5,$a1,$a0 # $t5 = width in bytes
	addu  $t2,$t2,$t5 # $t2 = rowStart + widthInBytes
	subu  $t2,$t2,$t6 # $t2 = current row ending address 
	
UDtriangleXloop:

	blt $t0,$zero,skipUDTrianglePixel # if x < 0, do not draw the pixel
	bge $t0,64,skipUDTrianglePixel # if x >= 64, do not draw the pixel
	
	sw $s0,($t3) # paint this pixel
	
skipUDTrianglePixel:
	
	addiu $t3,$t3,4 # increment byte address
	addiu $t0,$t0,1 # increment x
	
	bne $t3,$t2,UDtriangleXloop # keep going if not past the right edge of the triangle
	
	# advance one row
	addiu $t9,$t9,1
	blt $t9, $t8, UDtriangleYloop # keep going if row counter is less than the height of the triangle
	
# return from the UStriangle procedure
UDtriangleReturn:
	lw $a0, 0($sp) # restore registers
	lw $a1, 4($sp)
	lw $a2, 8($sp)
	lw $a3, 12($sp)
	addi $sp,$sp,16 # pop back 4 stack pointers
	jr $ra
	
# ---------------------------------------------------
# procedure: circle
# $a0 is x1 (i.e., left edge of bounding sqaure; must be within the display)
# $a1 is radius (must be nonnegative and within the display)
# $a2 is y1 (i.e., top edge of bounding sqaure, increasing down; must be within the display)
# $s0 is color
# currently does not have gradient active
# based on (x-h)^2 + (y-k)^2 <= r^2
# ---------------------------------------------------
circle:

	addi $sp,$sp,-24 # make room for 6 registers
	sw $s2, 20($sp) # save $s2 on stack; needed extra register
	sw $s1, 16($sp) # save $s1 on stack; needed extra register
	sw $a3, 12($sp) # save argument registers
	sw $a2, 8($sp) 
	sw $a1, 4($sp) 
	sw $a0, 0($sp)
	
	ble $a1,$zero,circleReturn # zero or negative radius: draw nothing
	
	mul $t7,$a1,$a1 # radius squared
	
	move $t2, $a0 # $t2 = x - radius
	bge $t2, 64, circleReturn # if x1 >= 64, shape is offscreen, draw nothing
	addu $t3, $a0, $a1 # x2 = x
	addu $t3, $t3, $a1 # x2 = x + radius
	blt $t3, $zero, circleReturn # if x2 < 0, shape is offscreen, draw nothing
	move $t4, $a2 # y1 = y - radius
	addu $t5, $a2, $a1 # y2 = y
	addu $t5, $t5, $a1 # y2 = y + radius
	
	move $s2, $t2 # $s2 saves original x1
	
	la $t1,imageBuffer
	sll $a0,$a0,2 # scale x value to bytes (4 bytes per pixel)
	sll $a2,$a2,8 # scale y value to bytes (64*4 bytes per display row)
	sll $t2,$t2,2 # scale x1 value to bytes
	sll $t3,$t3,2 # scale x2 value to bytes
	sll $t4,$t4,8 # scale y1 value to bytes
	sll $t5,$t5,8 # scale y2 value to bytes
	
	addu $t6,$a0,$a2 # $t6 = x + y (center)
	addu $t6,$t6,$t1 # $t6 = center starting address
	
	addu $t8,$t1,$t4
	addu $t8,$t8,$t2 # $t8 = imageBuffer + y1 + x1; top left of bounding square
	addu $t9,$t1,$t5 
	addu $t9,$t9,$t2 # $t9 = imageBuffer + y2 + x1; bottom left of bounding square
	
	li $t4,0x100 # offset per display row in bytes. 0x100 = 256 = 64*4
	subu $a3,$t3,$t2 # $a3 = width
	
circleYloop:

	move $t3,$t8 # $t3 = current row starting address
	addu $t5,$t8,$a3 # $t5 = current row ending address
	
	move $t0, $s2 # save x value
	
circleXloop:

	# Calculate (x-h)^2
	subu $s1,$t3,$t8 # $s1 = current pixel starting address - current row starting address
	srl $s1,$s1,2 # $s1 /= 4; unscale $s1 for calculation
	subu $s1,$s1,$a1 # $s1 = x - h
	mul $s1,$s1,$s1 # $s1 = (x-h)^2
	
	# Calculate (y-k)^2
	subu $t2,$t8,$t9 # $t2 = current row starting address - bottom left row starting address 
	div $t2,$t2,$t4 # $t2 /= 256; unscale $t2 for calculation
	addu $t2,$t2,$a1 # $t2 = y - k
	mul $t2,$t2,$t2 # $t2 = (y-k)^2
	
	addu $s1,$s1,$t2 # $s1 = (x-h)^2 + (y-k)^2
	
	bgt $s1,$t7,circleSkipDraw # do not draw pixel if $s1 > r^2
	
	blt $t0, $zero, circleSkipDraw # if x < 0, do not draw the pixel
	bge $t0, 64, circleSkipDraw # if x >= 64, do not draw the pixel
	
	sw $s0,($t3) # draw this pixel
	
circleSkipDraw:

	addiu $t3,$t3,4 # increment byte address
	addiu $t0, $t0, 1 # increment x
	bleu $t3,$t5,circleXloop # keep going if $t3 is less than or equal to (y + radius)
	
	# advance one row
	addu $t8, $t8, $t4
	bleu $t8, $t9, circleYloop # keep going if $t8 is less than or equal to bottom row address
	
# return from the circle procedure
circleReturn:
	lw $a0, 0($sp) # restore registers
	lw $a1, 4($sp)
	lw $a2, 8($sp)
	lw $a3, 12($sp)
	lw $s1, 16($sp) # restore $s1
	lw $s2, 20($sp) # restore $s2
	addi $sp,$sp,24 # pop back 6 stack pointers
	jr $ra

# ---------------------------------------------------
# procedure: lock
# $a0 is x1 (i.e., left of outer part of lock)
# $a1 is y1 (i.e., top of outer part of lock
# lock height and width is set
# ---------------------------------------------------
lock:
	addi $sp,$sp,-16 # make room for 4 registers
	sw $a3, 12($sp) # save argument registers
	sw $a2, 8($sp) 
	sw $a1, 4($sp) 
	sw $a0, 0($sp)
	
	move $a2, $a1 # $a2 is y1 in rectangle and triangle procedures
	
	# Lock
	lw $s0, lightgray # outer part of lock
	
	#li $a0, 
	li $a1, 11
	#li $a2
	li $a3, 11
	jal rectangle # background of lock
	
	addi $a0, $a0, 1
	li $a1, 1
	addi $a2, $a2, -4
	li $a3, 4
	jal rectangle # left shackle
	
	addi $a0, $a0, 8
	jal rectangle # right shackle
	
	addi $a0, $a0, -7
	li $a1, 7
	li $a3, 1
	jal rectangle # connect shackles
	
	lw $s0, gray # inner part of lock
	
	addi $a0, $a0, 1
	li $a1, 5
	addi $a2, $a2, 6
	li $a3, 3
	jal rectangle # side rectangle; top part of lock
	
	addi $a0, $a0, 1
	li $a1, 3
	addi $a2, $a2, -1
	li $a3, 6
	jal rectangle # lock body; extends to top and bottom
	
	addi $a0, $a0, -2
	li $a1, 7
	addi $a2, $a2, 4
	li $a3, 5
	jal triangle # bottom part of lock
	
	lw $a0, 0($sp) # restore registers
	lw $a1, 4($sp)
	lw $a2, 8($sp)
	lw $a3, 12($sp)
	addi $sp,$sp,16 # pop back 4 stack pointers
	jr $ra
