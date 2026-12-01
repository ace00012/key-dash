.data
buffer_address:		.word 0x10008000	# $gp
display_address:	.word 0x10000000	# global data

.text
.globl complete_frame

# render background (solid color)
complete_frame:
	li $t0,0	# x counter
	li $t1,0	# y counter
	li $t3,64	# x limit
	li $t4,32	# y limit
	addi $t4,$t4,1
	
bg_render_xLoop:
	lw $t5,buffer_address
	lw $t6,display_address
	
	# add x position
	sll $t7,$t0,2
	add $t5,$t5,$t7
	add $t6,$t6,$t7
	
	# add y position
	mul $t8,$t1,256
	add $t5,$t5,$t8
	add $t6,$t6,$t8
	
	# paint pixel
	lw $a2,0($t5)
	sw $a2,0($t6)
	
	addi $t0,$t0,1			# increment x counter
	blt $t0,$t3,bg_render_xLoop	# repeat if x counter < x limit. otherwise, continue to y loop

bg_render_yLoop:
	li $t0,0			# reset x counter
	addi $t1,$t1,1			# increment y counter
	ble $t1,$t4,bg_render_xLoop	# another set of x loops if y counter < y limit. otherwise, return.
	jr $ra