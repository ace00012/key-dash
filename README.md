## COMP3350-Project - Group 6
## About Key Dash:
- Our game Key Dash is an exhilarating twist on Geometry Dash and the Dino Game. Key Dash allows you to play as an autonomous key charged with dodging random and challenging objects that are being hurled at you in hopes of making it to the end of each level and “unlock” your real running potential.

![Gameplay Example Death](./project-demo.gif)

![Gameplay Example Transition](./project-demo-transition.gif)

## YouTube Link:
https://youtu.be/_8Pak2mjhzM?si=PTX6SPbyLiSMC_Bu

## Collaborators:
- Alyssandra built the backgrounds - used generative ai to pursue ambition of applying paralax animation to background objects
- Austin worked on the keyboard input functionality
- Brandt and Marcel designed the obstacles
- Drennen designed the key character and the start screen
- Ella made the death screen and the lock character
- Samantha made the music and audio

## How to Run:
1. In MARS, open `project-merge/mmio.asm`.

2. In **Settings**, make sure the following are checked:
   - [X] Assemble all files in directory
   - [X] Initialize Program Counter to global 'main' if defined
   - [X] Permit extended (pseudo) instructions and formats
  
3. In **Settings**, make sure the following is *not* checked:
   - [ ] Delayed Branching

4. **Tools >> Bitmap Display**, then set:
   - Unit Width: `8`, Unit Height: `8`
   - Display Width: `512`, Display Height: `256`
   - Base Address: `0x10000000 (global data)`
   - Click **Connect to MARS**
     
5. **Tools >> Keyboard and Display MMIO Simulator**, then click **Connect to MARS**.
   
6. Assemble, then run.
   
7. Click in the **keyboard box** at the bottom of the MMIO window to play by typing on your keyboard.

## Controls
| Key | Action |
|---|---|
| `W` or `Space` | Jump |
| `A` | Move left |
| `D` | Move right |
