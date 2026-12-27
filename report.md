# Game Boy Programming Project

This project implements a sliding puzzle game for the Nintendo Game Boy using assembly language. The game consists of four levels with increasing board sizes and supports animated tile movements, single-step undo, level restarting, and random generation of solvable puzzles.

## Part 1. Game Finite State Machine

### 1.1 Overview

All four levels share a finite state machine (FSM) with five states. The current state determines how the game responds to a button press. The variable `currentLevel` selects the puzzle and determines whether solving it leads to another level or the final results screen.

The `readKeys` routine compares each button’s current and previous states to detect new presses. Holding down a direction therefore moves a tile only once. The player must release the button and press it again to repeat the move.

### 1.2 States and Transitions

| State | Assembly label | Behaviour |
| --- | --- | --- |
| Title | `TitleLoop` | The game starts on the title screen. Pressing **START** sets the level to 1 and enters Level Initialization. |
| Level Initialization | `InitLevel` | The game clears the puzzle area, disables undo, and loads the starting board for the selected level. It then enters Playing automatically. |
| Playing | `PlayingLoop` | The **D-pad** slides a tile into the empty space. **A** undoes only the most recent move. After an undo, the player must make another valid move before using **A** again. **B** restarts the current level via Level Initialization. **START** returns to Title. When `CheckSolved` finds the tiles in ascending order with the empty space at the bottom right, the game enters Level Solved. |
| Level Solved | `SolvedLoop` | The game displays “SOLVED”. After levels 1–3, **A** increments `currentLevel` and returns to Level Initialization. After level 4, **A** opens Game Completed. **B** restarts the current level via Level Initialization. **START** returns to Title. |
| Game Completed | `EndLoop` | The game displays the total move count. **START** returns to Title. |

### 1.3 FSM Diagram

Read the main sequence from top to bottom. Each arrow follows the form `event [condition] / action`, with unused parts omitted. For example, `A [Level < 4] / Level++` means that pressing **A** after solving one of the first three puzzles increments the level number before the next board is loaded.

![Five-state game diagram with the main sequence down the centre, returns to Title on the left, and level resets and progression on the right.](docs/FSM-v2.png)

*Figure 1. Finite state machine for the sliding puzzle game.*
