# comp3350-project

Audio functions to call:
- user_death_audio (play when the user dies)
- jump_audio (play when user jumps)

## Key Dash:
- Our game Key Dash is an exhilarating twist on Geometry Dash and the Dino Game. Key Dash allows you to play as an autonomous key charged with dodging random and challenging objects that are being hurled at you in hopes of making it to the end to “unlock” your real running potential. Its new features of being able to dash forward and backward at will, the new and formidable objects, and its unique one-of–kind ending give it that fresh and exciting energy that will keep you coming back!

##Collaborators:
- Alyssandra built the backgrounds
- Austin worked on the keyboard input functionality
- Brandt and Marcel designed the obstacles
- Drennen designed the key character and the start screen
- Ella made the death screen and the lock character
- Samantha made the music and audio

## How to Run:
- Open file (files) in MARS
- **Tools >> Bitmap Display**, then set:
  - Unit Width: `8` , Unit Height: `8`
  - Display Width: `512`, Display Height: `512`
  - Base Address: `$gp (0x10008000)`
  - Click **Connect to MARS**
- **Tools > Keyboard and Display MMIO Simulator**, then click **Connect to MARS**.
- Assemble, then run
- Click in the **keyboard box** at the bottom of the MMIO window to play by typing on your keyboard.

##Controls
| Key | Action |
|---|---|
| `W` or `Space` | Jump |
| `A` | Move left |
| `D` | Move right |
