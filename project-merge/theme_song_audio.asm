# Samantha Brix
# service 31 and 33 require 4 parameters: pitch ($a0), duration in milliseconds ($a1), instrument ($a2), and volume ($a3)
.data

.text
.globl theme_song_audio

theme_song_audio:
	move $t8,$ra	# move return address to unused register
	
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
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
	
loop_again:
	li $s0, 0 	# set $s0 equal to 0 to indicate harmony only, no long low notes
	li $s2, 0 
	jal verse1
	jal verse1_harmony
	
	li $s0, 1	# set $s0 to 1 to indicate harmony and long low notes
	li $s1, 2	# number of times to play it
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
low_loop:
	jal verse1_harmony
	addi $s1, $s1, -1 	# count down so the correct amount of times can be played
	bne $s1, $zero, low_loop	# keep playing until it reaches 0
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
	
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
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
	
	verse1:
		beq $s2, $zero, skip_low_end1	# only during the end section
		li $v0, 31	# pitch F
		li $a0, 77 # Load pitch F, pitch: 77
		li $a1, 280 # 2 beats, load 280 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127 # load volume 127
		syscall
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
	skip_low_end1:
		
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
	
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
		
		li $a0, 69	# Load pitch A, pitch: 69
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
	
		li $a0, 69	# Load pitch A, pitch: 69
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
		
		beq $s2, $zero, skip_low_end2	# next note of the low ending
		li $v0, 31	#  pitch E
		li $a0, 76 # Load pitch E, pitch: 76
		li $a1, 280 # load 280 milliseconds, duration 
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127	# load volume 127
		syscall
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
	skip_low_end2:
		
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
	
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
		
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
	
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
		syscall		# play the note loaded
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
		
		jr $ra
	
	verse1_harmony:
			
		beq $s2, $zero, skip_low_end3	# third note of low notes ending
		li $v0, 31	# pitch D
		li $a0, 74 # Load pitch D, pitch: 74
		li $a1, 280 # load 280 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127 # load volume 127
		syscall
	skip_low_end3:
			
		beq $s0, $zero, skip_low1
		li $v0, 31	# service 31 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 460	# load 460 milliseconds, duration, 3 beats
		li $a2, 9	# load schromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127	# load volume 127
	
		syscall		# play the note loaded
	skip_low1:
	
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play harmony note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note A
		li $a0, 69	# Load pitch A, pitch: 69
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
		
		syscall
		
		li $v0, 31	# service 31 to play harmony note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note A
		li $a0, 69	# Load pitch A, pitch: 69
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
		
		syscall
		
		beq $s2, $zero, skip_low_end4	# fourth note of low ending tune
		li $v0, 31	# pitch C
		li $a0, 72 # Load pitch C, pitch: 72
		li $a1, 280 # load 280 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
		syscall
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
	skip_low_end4:
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		beq $s0, $zero, skip_low3
		li $v0, 31	# service 31 to play melody note B
		li $a0, 69	# Load pitch A, pitch: 69
		li $a1, 180	# load 180 milliseconds, duration, 1 beat
		li $a2, 9	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
	skip_low3:
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		bne $s2, $zero, harmony_done 	# long low note section has finished so immediately go into high tune
		
		beq $s0, $zero, skip_low4
		li $v0, 31	# service 31 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 320	# load 320 milliseconds, duration
		li $a2, 9	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
	skip_low4:
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play harmony note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note A
		li $a0, 69	# Load pitch A, pitch: 69
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
		
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play harmony note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note A
		li $a0, 69	# load pitch A, pitch: 69
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
		
		syscall 	# play the note loaded
		
		beq $s0, $zero, skip_low6
		li $v0, 31	# low A, 8th note
		li $a0, 69  # load pitch A, pitch: 69
		li $a1, 110 # load 110 milliseconds, duration
		li $a2, 9   # load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
		syscall
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
	skip_low6:
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
		
		syscall		# play the note loaded
	
		beq $s0, $zero, skip_low7
		li $v0, 31	# low G, 3 beats (repeat)
		li $a0, 67  # Load pitch G, pitch: 67
		li $a1, 250	# make shorter so when repeats, it's same, load 250 milliseconds, duration
		li $a2, 9   # load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
		syscall
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
	skip_low7:
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
		
		li $v0, 31	# service syscall 31 to play harmony on following note
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
		li $v0, 33	# service 33 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 70	# load 70 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 100	# load volume 100
	
		syscall		# play the note loaded
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
	harmony_done:
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
		jr $ra
	low_add_on2:
		li $v0, 33	# service 33 to play melody note F
		li $a0, 65	# Load pitch F, pitch: 65
		li $a1, 280 # load 280 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded	
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 280 # load 280 milliseconds, duration	
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 280 # load 280 milliseconds, duration	
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded	
		
		li $v0, 33	# service 33 to play melody note C
		li $a0, 60	# Load pitch C, pitch: 60
		li $a1, 280 # load 280 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127	
	
		syscall		# play the note loaded	
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #	
	
	
	high_add_on:
		li $v0, 33	# service 33 to play melody note C
		li $a0, 60	# Load pitch C, pitch: 60
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
		
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note 
		li $a0, 65	# Load pitch F, pitch: 65
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
		
		jr $ra
	high_add_on_hoctave:
	
		li $v0, 31	# service 31 to play octave note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note C
		li $a0, 60	# Load pitch C, pitch: 60
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note G
		li $a0, 79	# Load pitch G, pitch: 79
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
		
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
		
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note E
		li $a0, 76	# Load pitch E, pitch: 76
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note E
		li $a0, 76	# Load pitch E, pitch: 76
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note 
		li $a0, 77	# Load pitch F, pitch: 77
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note 
		li $a0, 65	# Load pitch F, pitch: 65
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note E
		li $a0, 76	# Load pitch E, pitch: 76
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
	
		jr $ra
	high_add_on_loctave:
	
		li $v0, 31	# service 31 to play octave note C
		li $a0, 48	# Load pitch C, pitch: 48
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note C
		li $a0, 60	# Load pitch C, pitch: 60
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note G
		li $a0, 55	# Load pitch G, pitch: 55
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
		
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note G
		li $a0, 67	# Load pitch G, pitch: 67
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
		
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note E
		li $a0, 52	# Load pitch E, pitch: 52
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note D
		li $a0, 50	# Load pitch D, pitch: 50
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note E
		li $a0, 52	# Load pitch E, pitch: 52
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note 
		li $a0, 53	# Load pitch F, pitch: 53
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
		
		li $v0, 33	# service 33 to play melody note 
		li $a0, 65	# Load pitch F, pitch: 65
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note E
		li $a0, 52	# Load pitch E, pitch: 52
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 64	# Load pitch E, pitch: 64
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note D
		li $a0, 50	# Load pitch D, pitch: 50
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
	
		jr $ra
		
	transition:
		li $v0, 31	# service 31 to play melody note A
		li $a0, 69	# Load pitch A, pitch: 69
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note A
		li $a0, 57	# Load pitch A, pitch: 57
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note G
		li $a0, 55	# Load pitch G, pitch: 55
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
		
		li $v0, 31	# service 31 to play melody note D
		li $a0, 50	# Load pitch D, pitch: 62
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 66	# Load pitch F#, pitch: 66
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 65	# Load pitch F, pitch: 65
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note F#
		li $a0, 54	# Load pitch F#, pitch: 54
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note G
		li $a0, 55	# Load pitch G, pitch: 55
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
		
		li $v0, 33	# service 33 to play melody note A
		li $a0, 57	# Load pitch A, pitch: 57
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note B
		li $a0, 59	# Load pitch B, pitch: 59
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 420	# load 420 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note C
		li $a0, 60	# Load pitch C, pitch: 60
		li $a1, 420	# load 420 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note A
		li $a0, 69	# Load pitch A, pitch: 69
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note A
		li $a0, 57	# Load pitch A, pitch: 69
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 55	# Load pitch G, pitch: 55
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note D
		li $a0, 50	# Load pitch D, pitch: 50
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note C
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
		
		li $v0, 33	# service 33 to play melody note F#
		li $a0, 66	# Load pitch F#, pitch: 66
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 65	# Load pitch F, pitch: 65
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note F#
		li $a0, 54	# Load pitch F#, pitch: 66
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 55	# Load pitch D, pitch: 67
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 57	# Load pitch A, pitch: 57
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 59	# Load pitch D, pitch: 59
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 420	# load 420 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
		
		li $v0, 33	# service 33 to play melody note C
		li $a0, 60	# Load pitch C, pitch: 60
		li $a1, 420	# load 420 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note A
		li $a0, 69	# Load pitch A, pitch: 69
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note A
		li $a0, 57	# Load pitch A, pitch: 69
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note G
		li $a0, 55	# Load pitch G, pitch: 67
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note D
		li $a0, 50	# Load pitch D, pitch: 62
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 62	# Load pitch D, pitch: 62
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note D
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 66	# Load pitch F#, pitch: 66
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note B
		li $a0, 71	# Load pitch B, pitch: 71
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note F
		li $a0, 65	# Load pitch F, pitch: 65
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note G
		li $a0, 79	# Load pitch G, pitch: 79
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note F#
		li $a0, 54	# Load pitch F#, pitch: 54
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note G
		li $a0, 79	# Load pitch G, pitch: 79
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note G
		li $a0, 55	# Load pitch G, pitch: 55
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note G
		li $a0, 79	# Load pitch G, pitch: 79
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note A
		li $a0, 57	# Load pitch A, pitch: 57
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note G
		li $a0, 79	# Load pitch G, pitch: 79
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note B
		li $a0, 59	# Load pitch B, pitch: 59
		li $a1, 100	# load 100 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 31	# service 31 to play melody note G
		li $a0, 79	# Load pitch G, pitch: 79
		li $a1, 420	# load 420 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note C
		li $a0, 60	# Load pitch C, pitch: 60
		li $a1, 420	# load 420 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note G
		li $a0, 79	# Load pitch G, pitch: 79
		li $a1, 140	# load 140 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note F
		li $a0, 77	# Load pitch F, pitch: 77
		li $a1, 140	# load 140 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note E
		li $a0, 76	# Load pitch E, pitch: 76
		li $a1, 140	# load 140 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 74	# Load pitch D, pitch: 74
		li $a1, 140	# load 140 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
		
		li $v0, 33	# service 33 to play melody note D
		li $a0, 72	# Load pitch C, pitch: 72
		li $a1, 140	# load 140 milliseconds, duration
		li $a2, 9 	# load chromatic percussion 9 in for instrument
		li $a3, 127 # load volume 127
	
		syscall		# play the note loaded
	
	# CHECK SPACE #
	move $t7,$ra
	jal check_space
	move $ra,$t7
	# CHECK SPACE #
		
		jr $ra
	

# Checks the keyboard input to detect a spacebar press
check_space:
	lw $t5,0xffff0000		# Load receiver control register
	andi $t5,$t5,0x0001		# Check ready bit 
	beqz $t5,check_space_return	# if ready bit is 0, no key is pressed
	
	lw $t5,0xFFFF0004
	beq $t5,32,return_to_game	# end music if spacebar pressed
check_space_return:
	jr $ra				# return to music otherwise

return_to_game:
	move $ra, $t8		# restore return address
	jr $ra
