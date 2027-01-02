# Tile Movement, Sliding Animation and Undo

## 1. Function call graph

![Movement, undo and rendering call graph](movement-calls.svg)

*Figure 1. Movement, rendering and undo calls. ResetLevel1–4 groups four callers.*

### 1.1 Function summary

| Function           | Input                                                              | Behavior                                                         | Output                                                                           |
| ------------------ | ------------------------------------------------------------------ | ---------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| `HandleMoveInput`  | current = key mask.                                                | Dispatch bits 4-7.                                               | Z = 1 if no direction, otherwise jump to Animove.                                |
| `Animove`          | current = direction mask.                                          | Check validness, update movement inf and prepare animation move. | On success, update puzzle, undoDirection, canUndo and move count.                |
| `TryApplyMove`     | current = direction mask.                                          | See validness and swap.                                          | Success: carry = 1, B = source index, C = destination index. Failure: carry = 0. |
| `CheckMove`        | current, emptyIndex, boardSize, cellCount.                         | Check bounds that validness.                                     | Valid: carry = 1, B = source index, C = empty index. Invalid: carry = 0.         |
| `SwapTile`         | B = source index, C = empty index.                                 | Move puzzle[B] to puzzle[C].                                     | puzzle[B] = 0, emptyIndex = B, BC unchanged.                                     |
| `DrawPuzzle`       | puzzle, boardSize, puzzleBase.                                     | Draw the board and cells.                                        | TILEMAP1 updated, B = C = 0.                                                     |
| `DrawPuzzleCell`   | B = cell index.                                                    | Redraw one cell during VBlank.                                   | B = cell value, C = board width, HL = bottom-right tile address.                 |
| `DrawCellAtHL`     | A = cell value, HL = top-left tile address.                        | Write a 2x2 block.                                               | A = last tile ID, HL = bottom-right tile address, DE = 31, BC unchanged.         |
| `AnimateTileSlide` | B = source index, C = destination index, current = direction mask. | Slide four sprites.                                              | Destination redrawn, sprites hidden, B = cell value, C = board width.            |
| `UndoMove`         | canUndo, undoDirection.                                            | Replay the inverse move if allowed.                              | On success, restore the board and clear canUndo.                                 |
| `IncMoves`         | moveCount, moveOverflow.                                           | Count a valid move.                                              | At most 255 moves stored, moveOverflow = 1 above 255.                            |
| `DecMoves`         | moveCount, moveOverflow.                                           | Dec the stepcount during undo.                                   | Subtract one from moveCount only if moveOverflow = 0.                            |

## 2. Movement validation

During play, the A button takes priority over movement. Direction keys specify tile motion, with priority Right, Left, Up, Down. For empty index P and board width N, repeated subtraction gives the column P mod N. The checks below prevent row wrapping and out-of-bounds access.

| Input | Source index B | Valid condition |
| ----- | -------------- | --------------- |
| Right | P − 1          | P mod N > 0     |
| Left  | P + 1          | P mod N < N − 1 |
| Up    | P + N          | P < N² − N      |
| Down  | P − N          | P ≥ N           |

An invalid move returns carry = 0 and leaves the board, undo history and count unchanged.

## 3. Tile swapping

`SwapTile` copies the value from `puzzle[B]` to `puzzle[C]`, clears the source and sets `emptyIndex` to B. Both indices survive the swap so the animation can reconstruct the original position.

Level 4 reuses validation and swapping without animation, counting or undo recording.

## 4. Sliding animation

1. **Calculate the starting position.** `AnimateTileSlide` uses source index B to calculate the screen coordinates and reads the tile value from `puzzle[C]` after the swap.
2. **Switch from background to sprites.** The routine writes four 8 × 8 sprite entries to OAM at the starting position, then clears the source cell on the background. Both updates occur in the same VBlank, so the tile stays visible.
3. **Slide the tile.** `.moveLoop` updates the X or Y coordinate of all four sprites by 2 pixels per frame for 8 frames. It waits for `LY < 144` before the next `LY = 144` to prevent two steps in one frame. Input is ignored during the slide.
4. **Return to the background.** `.finish` hides the four sprites and uses `DrawPuzzleCell` to draw the tile on the background at destination C.

## 5. Single-step undo

A replays the saved reverse direction. `UndoMove` then clears `canUndo` and calls `DecMoves` to offset the move count increment. A valid move enables undo again. Restarting or changing levels clears the history.

## 6. WRAM and cycle analysis

### 6.1 WRAM usage

| Purpose                    | Variables and allocated bytes                                                                        |  Bytes |
| -------------------------- | ---------------------------------------------------------------------------------------------------- | -----: |
| Movement                   | `current` (1), `boardSize` (1), `cellCount` (1), `puzzle` (16), `emptyIndex` (1)                     |     20 |
| Rendering and animation    | `originX` (1), `originY` (1), `puzzleBase` (1)                                                       |      3 |
| Undo                       | `undoDirection` (1), `canUndo` (1)                                                                   |      2 |
| Counting                   | `moveCount` (1), `moveOverflow` (1)                                                                  |      2 |
| **Shared module subtotal** |                                                                                                      | **27** |
| Other project state        | `previous` (1), `currentLevel` (1), `level4StartBoard` (16), `randState` (1), `shuffleStepsLeft` (1) |     20 |
| **Project total**          | **27 + 20**                                                                                          | **47** |

Static WRAM = **47 / 8192 = 0.57%**, excluding the stack. Direct OAM updates save 160 bytes of WRAM.

### 6.2 VRAM and OAM work during VBlank

VBlank lasts 10 × 456 = **4,560 T-cycles**. Each row shows one VBlank on a 4 × 4 board, excluding waits.

| Phase | Worst-case calculation (T-cycles) | T-cycles | VBlank used |
|---|---:|---:|---:|
| Board edges and setup | 112 × 4 + 204 | 652 | 14.30% |
| Draw 16 cells | 224 × 16 + 116 × 4 − 68 | 3,980 | 87.28% |
| Slide setup | 736 + 88 × 3 + 116 | 1,116 | 24.47% |
| Steps 1–7, each | 36 + 4 × 44 + 16 | 228 | 5.00% |
| Step 8, hide sprites and redraw | 240 + 176 + 32 + 388 | 836 | 18.33% |

### 6.3 CPU work outside VBlank

Outside VBlank, each frame has 144 × 456 = **65,664 T-cycles**. Estimates cover movement logic with normal counting, excluding animation and waits.

| Action | Worst-case calculation (T-cycles) | T-cycles | Budget used |
|---|---:|---:|---:|
| Move | 824 (`Animove`) + 32 | 856 | 1.30% |
| Undo | 824 (`Animove`) + 144 + 80 (`DecMoves`) | 1,048 | 1.60% |

During a slide, the CPU spends most of the visible period polling LY.
