## COMP3350-Project - Group 6
## About Key Dash:
- Our game Key Dash is an exhilarating twist on Geometry Dash and the Dino Game. Key Dash allows you to play as an autonomous key charged with dodging random and challenging objects that are being hurled at you in hopes of making it to the end to “unlock” your real running potential. Its new features of being able to dash forward and backward at will, the new and formidable objects, and its unique one-of–kind ending give it that fresh and exciting energy that will keep you coming back!

## Collaborators:
- Alyssandra built the backgrounds - used generative ai to pursue ambition of applying paralax animation to background objects
- Austin worked on the keyboard input functionality
- Brandt and Marcel designed the obstacles
- Drennen designed the key character and the start screen
- Ella made the death screen and the lock character
- Samantha made the music and audio

## How to Run:
1. Open the **project-merge** folder in MARS

2. In **Settings**, make sure the following are checked:
   - [X] Assemble all files in directory
   - [X] Initialize Program Counter to global 'main' if defined
   - [X] Permit extended (pseudo) instructions and formats

3. **Tools >> Bitmap Display**, then set:
   - Unit Width: `8`, Unit Height: `8`
   - Display Width: `512`, Display Height: `512`
   - Base Address: `Global data (0x10000000)`
   - Click **Connect to MARS**
     
4. **Tools > Keyboard and Display MMIO Simulator**, then click **Connect to MARS**.
   
5. Assemble, then run
   
6. Click in the **keyboard box** at the bottom of the MMIO window to play by typing on your keyboard.

## Controls
| Key | Action |
|---|---|
| `W` or `Space` | Jump |
| `A` | Move left |
| `D` | Move right |
