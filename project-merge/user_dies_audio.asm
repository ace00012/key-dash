# Samantha Brix
# service 31 and 33 require 4 parameters: pitch ($a0), duration in milliseconds ($a1), instrument ($a2), and volume ($a3)
.data


.text
.globl user_death_audio

user_death_audio:

	# Initial death sound

	li $a0, 53 	# Load pitch F, pitch: 53
	li $a1, 200	# load 200 milliseconds, duration
	li $a2, 19	# load organ 19 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	
	li $a0, 48 	# Load pitch C, pitch: 48
	li $a1, 300	# load 300 milliseconds, duration
	li $a2, 19	# load organ 19 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	
	
	# Tune that plays after initial death sound
	
	li $a0, 50 	# Load pitch D, pitch: 50
	li $a1, 200	# load 200 milliseconds, duration
	li $a2, 19	# load organ 19 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	
	li $a0, 48 	# Load pitch C, pitch: 48
	li $a1, 65	# load 65 milliseconds, duration
	li $a2, 19	# load organ 19 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	# D C A# A G F

	# added pause between fast notes to stop glitchy audio
	li $v0, 32
	li $a0, 10
	syscall
	
	li $a0, 46 	# Load pitch A#, pitch: 46
	li $a1, 65	# load 65 milliseconds, duration
	li $a2, 19	# load organ 19 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	
	# added pause between fast notes to stop glitchy audio
	li $v0, 32
	li $a0, 10
	syscall
	
	li $a0, 45 	# Load pitch A, pitch: 45
	li $a1, 85	# load 85 milliseconds, duration
	li $a2, 19	# load organ 19 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded

	# added pause between fast notes to stop glitchy audio
	li $v0, 32
	li $a0, 10
	syscall
	
	li $a0, 43 	# Load pitch G, pitch: 43
	li $a1, 200	# load 200 milliseconds, duration
	li $a2, 19	# load organ 19 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	
	li $a0, 41 	# Load pitch F, pitch: 41
	li $a1, 200	# load 200 milliseconds, duration
	li $a2, 19	# load organ 19 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded

	jr $ra