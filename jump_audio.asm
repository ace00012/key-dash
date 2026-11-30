# Samantha Brix
# service 31 and 33 require 4 parameters: pitch ($a0), duration in milliseconds ($a1), instrument ($a2), and volume ($a3)
.data


.text
.global main

jump_audio:



	li $a0, 85	# Load pitch C#, pitch: 85
	li $a1, 200	# load 200 milliseconds, duration
	li $a2, 33	# load brass 33 in for instrument
	li $a3, 100	# load volume 100
	
	li, $v0, 33	# syscall 33 will generate the tone then sleep for tone's duration
	
	syscall		# play the note loaded
	
	
	
	li, $v0, 10	# syscall 10 exits the program
	syscall
