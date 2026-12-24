
# Snake Game (8086 Assembly)

A classic Snake game written in 8086 Assembly Language for the **EMU8086** microprocessor emulator.

## Features
- **80×25 Color Text Mode** UI with a 74×19 bordered arena via BIOS video interrupts (`INT 10h`)
- **Non-blocking Controls:** `W/A/S/D` movement with 180° reversal blocking, `P` to pause, `Q` to quit
- **Procedural Spawning:** 16-bit Linear Feedback Shift Register (LFSR) PRNG seeded from system time (`INT 21h AH=2Ch`)
- **Gameplay Progression:** Normal food (`*`) and blinking bonus food (`$`), scaling stages with randomly generated obstacles (`X`), 3 difficulty levels, and increasing speed
- **State & Scoring:** 3 lives with respawn countdown, persistent session high score, and star rating calculation

## Low-Level Concepts Applied
- Stack frames (`BP`/`SP`) for passing parameters to procedures (`printNumber`)
- Bitwise operations (`AND`, `OR`, `NOT`, `XOR`, `TEST`, `SHR`, `ROL`) for input normalization, direction bitmasks, pause toggling, and LFSR feedback
- Direct BIOS (`INT 10h`) and DOS (`INT 21h`) interrupt handling

## How to Run
1. Open [EMU8086](https://emu8086-microprocessor-emulator.en.softonic.com/).
2. Load `SNAKE.ASM`.
3. Click **Emulate** and then **Run**.

## Screenshots
| Welcome Screen | Gameplay |
| :---: | :---: |
| ![Welcome Screen](Screenshot/Welcome.png) | ![Gameplay](Screenshot/Gameplay.png) |

## Collaborators
- Atta ur Rehman

