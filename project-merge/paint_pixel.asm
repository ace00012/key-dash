.data
base_address:	.word 0x10008000	# global pointer memory address
bg_sizeX:	.word 64		# width of background in pixels
bg_sizeY:	.word 32		# height of background in pixels



.text


.globl paint_pixel

# $a0: x position
# $a1: y position
# $a2: color
paint_pixel:
	lw $t0,base_address
	lw $t1,bg_sizeX
	lw $t2,bg_sizeY
	sll $t1,$t1,2
	
	# add a couple rows to base_address
	add $t0,$t0,$t1
	
	# add x position
	sll $t3,$a0,2
	add $t0,$t0,$t3
	
	# add y position
	mult $t1,$a1
	mflo $t4
	add $t0,$t0,$t4
	
	# paint pixel
	sw $a2,0($t0)
	
	jr $ra
