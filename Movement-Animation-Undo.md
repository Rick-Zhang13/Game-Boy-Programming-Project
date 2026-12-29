# Tile Movement, Sliding Animation and Undo

## 1. Function call graph

![Movement, undo and rendering call graph](movement-calls.svg)

*Figure 1. ResetLevel1–4 groups four callers. Each slide redraws the source twice (CALL) and the destination once (JP).*

### 1.1 Function summary

| Function | Purpose | Key inputs | Result |
|---|---|---|---|
| `HandleMoveInput` | Detect a directional key press. | `current`, bits 4–7 | Jumps to `Animove` if a direction is present. |
| `Animove` | Coordinate a player move or reverse slide. | Direction in `current` | On success, saves the inverse direction, animates the slide and calls `IncMoves`. |
| `TryApplyMove` | Validate a move before changing the board. | Direction in `current` | Sets carry and swaps the cells on success. Otherwise clears carry and leaves the board unchanged. |
| `CheckMove` | Check the board boundaries. | `current`, `emptyIndex`, `boardSize`, `cellCount` | Sets carry for a valid move and returns B = source index, C = empty index. |
| `SwapTile` | Move the numbered tile into the empty cell. | B = source index, C = empty index | Updates `puzzle` and sets `emptyIndex` to B. Preserves BC. |
| `DrawPuzzle` | Draw the full board during VBlank. | `puzzle`, `boardSize`, `puzzleBase` | Writes four background tile IDs per cell. |
| `DrawPuzzleCell` | Locate and redraw one cell during VBlank. | B = cell index | Updates the cell’s 2 × 2 background block. Overwrites BC. |
| `DrawCellAtHL` | Write a 2 × 2 block to VRAM. | A = puzzle value, HL = top-left tile map address | Writes four tile IDs and preserves BC. |
| `AnimateTileSlide` | Move four sprites by 2 pixels per frame for eight frames. | B = source index, C = destination index, `current` = direction | Hides the sprites and redraws the destination on the background. |
| `UndoMove` | Reverse the last valid move if available. | `canUndo`, `undoDirection` | Restores the previous board, clears `canUndo` and calls `DecMoves`. |

## 2. Movement validation

`HandleMoveInput` masks the upper four bits of `current`. With no direction pressed, it returns immediately. Otherwise, `CheckMove` interprets the direction as the motion of the numbered tile. For example, pressing Right moves the tile immediately to the left of the empty cell into that cell.

Let P be the empty index and N the board width. Repeated subtraction gives the column P mod N. The horizontal checks prevent wrapping between rows, while the vertical checks keep the source index within the board.

| Input | Source index B | Required condition |
|---|---|---|
| Right | P − 1 | P mod N > 0 |
| Left | P + 1 | P mod N < N − 1 |
| Up | P + N | P < N² − N |
| Down | P − N | P ≥ N |

On success, `CheckMove` sets carry and returns the source in B and the old empty index in C. An invalid move clears carry and returns before any board, undo or counter update.

## 3. Tile swapping

`SwapTile` copies the number to C, clears B's cell and sets `emptyIndex` to B. Both indices survive the swap so the animation can reconstruct the original position.

Level 4 follows a shorter path. `GenerateRandomLevel4` calls `MakeRandomMove`, which uses `CheckMove` and `SwapTile` directly. It also calls `TryApplyMove` to return the empty cell to the bottom right and break a solved configuration. The shuffle therefore avoids animation, player move counting and undo recording.

## 4. Sliding animation

Each level reset calls `DrawPuzzle`. It waits for VBlank and traverses the board row by row. For a single-cell update, `DrawPuzzleCell` computes the background address as the tile map base plus `puzzleBase + 64 × row + 2 × column`. Both paths use `DrawCellAtHL` to write four consecutive tile IDs starting at `PUZZLE_TOP + 4 × value` into a 2 × 2 block.

During a slide, four 8 × 8 sprites form one 16 × 16 moving piece. The background holds the stationary pieces. During VBlank, the CPU writes the four hardware OAM entries directly. No DMA or WRAM sprite buffer is needed.

1. **Setup.** After the swap, B identifies the newly empty source and C holds the destination index. The routine redraws the source, reads the moved number from the destination and positions the sprites at the source. It redraws the same source again after writing the sprite coordinates. The saved BC pair preserves the original indices.
2. **Motion.** One loop updates all four sprites. D holds the signed displacement and E selects the coordinate. Right and Left change X by +2 and −2 pixels. Down and Up change Y by +2 and −2 pixels. Eight updates move the piece exactly 16 pixels. `.moveLoop` waits until LY < 144, then calls `WaitVBlank` for the next LY = 144. Each frame advances the piece by 2 pixels. The CPU then adjusts only the selected coordinate in each OAM entry. The loop never calls `readKeys`, so gameplay input is suspended during motion.
3. **Completion.** The routine sets all four OAM Y coordinates to zero, restores the destination index into B and jumps to `DrawPuzzleCell`. The destination background now displays the moved number.

## 5. Single-step undo

After a valid move, `Animove` saves the opposite direction in `undoDirection` and sets `canUndo`. For example, after Right, the gap is immediately to the left of the moved piece. A subsequent Left restores both cells. This requires only two bytes of history.

During play, pressing A calls `UndoMove`. If the flag is clear, the function returns. Otherwise it copies the saved direction into `current`, reuses `Animove` and clears the flag after the reverse slide. A second undo requires another valid move. `InitLevel` clears the flag on restart or level entry. On the solved screen, A advances the game.

**Counter limitation.** Normally, `DecMoves` cancels the increment performed by `Animove` during undo. At exactly 255 moves, that temporary increment sets `moveOverflow`. Since `DecMoves` returns immediately when this flag is set, undo can incorrectly change the display from 255 to 255+.

## 6. WRAM and cycle analysis

### 6.1 WRAM usage

| Purpose | Variables and allocated bytes | Bytes |
|---|---|---:|
| Movement | `current` (1), `boardSize` (1), `cellCount` (1), `puzzle` (16), `emptyIndex` (1) | 20 |
| Rendering and animation | `originX` (1), `originY` (1), `puzzleBase` (1) | 3 |
| Undo | `undoDirection` (1), `canUndo` (1) | 2 |
| Counting | `moveCount` (1), `moveOverflow` (1) | 2 |
| **Shared module subtotal** | | **27** |
| Other project state | `previous` (1), `currentLevel` (1), `level4StartBoard` (16), `randState` (1), `shuffleStepsLeft` (1) | 20 |
| **Project total** | **27 + 20** | **47** |

Static WRAM = **47 / 8192 = 0.57%**, excluding the stack. Direct OAM updates save 160 bytes of WRAM.

### 6.2 VRAM and OAM updates during VBlank

**VBlank = 10 × 456 / 4 = 1,140 M-cycles** at normal speed. Counts include internal calls and returns, excluding entry from the caller. Drawing starts after synchronization. N denotes board width and r the zero-based row.

#### 6.2.1 Background drawing

| Routine | Calculation in M-cycles | Result |
|---|---|---:|
| `DrawPuzzle` | 56 per cell + 29 per non-final row + 12 for the final row, including branch corrections | 56N² + 29N − 17 |
| `DrawPuzzleCell` | Setup 27 + row traversal 9r + exit test 4 + column calculation 5 + call 6 + drawing 24 + return 4 | 70 + 9r |
| `DrawCellAtHL` | Tile ID arithmetic 4 + four writes 8 + three increments 3 + address adjustment 5 + return 4 | 24 |

| Board | VRAM bytes written | Drawing cost | VBlank used |
|---|---:|---:|---:|
| 2 × 2 | 16 | 265 | 23.25% |
| 3 × 3 | 36 | 574 | 50.35% |
| 4 × 4 | 64 | 995 | 87.28% |

Full VBlank margin = 1,140 − 995 = **145 cycles**. Setup takes 23 cycles before the wait.

#### 6.2.2 Animation timing

| Phase | Calculation in M-cycles | Maximum | VBlank used |
|---|---|---:|---:|
| Setup through second source redraw | 300 + 36 × source row | 408 | 35.79% |
| Each of steps 1–7 | Axis selection 8–9 + four coordinate updates (4 × 11) + loop control 4 | 57 | 5.00% |
| Step 8 and cleanup | Coordinate update ≤53 + loop exit 3 + jump 4 + hide sprites 44 + restore and jump 8 + destination redraw ≤97 | 209 | 18.33% |

Each source row adds 9 + 18 + 9 cycles for two redraws and sprite positioning. Direction selection and loop setup take up to 31 more cycles before the first step waits. A horizontal step costs 57 cycles and a vertical step costs 56. Costs are per step, excluding polling. Each of the eight steps uses a separate VBlank.

### 6.3 CPU work outside VBlank

**Non-VBlank budget = 144 × 114 = 16,416 M-cycles per frame.** Parent totals include their callees.

For `CheckMove`, r is the original empty row. Setup costs 19 + (1 + 2 + 1 + 3)r = 19 + 7r.

| Input | Valid path | Invalid path |
|---|---:|---:|
| Right | 44 + 7r | 38 + 7r |
| Left | 48 + 7r | 42 + 7r |
| Up | 57 + 7r | 47 + 7r or 50 + 7r |
| Down | 53 + 7r | 46 + 7r |

Up requires r ≤ 2. Down from row 3 costs at most 53 + 21 = 74 cycles.

| Routine or operation | Calculation | M-cycles |
|---|---|---:|
| `HandleMoveInput` | No direction: 11. Direction: 12 + `Animove`, excluding slide body | ≤223 |
| `Animove` | Successful move excluding slide body: `TryApplyMove` + 70, 74, 78 or 79 for Right, Left, Up or Down | ≤211 |
| `TryApplyMove` | Valid: validation + 6 + 2 + 6 + 37 + 7. Invalid: validation + 11 | ≤132 |
| `SwapTile` | Address setup and stack operations 21 + data changes 12 + return 4 | 37 |
| `UndoMove` | Unavailable: 10. Available: 57 + `Animove`, excluding slide body | ≤268 |

Normal counting costs 22 cycles for `IncMoves` and 20 for `DecMoves`. First overflow adds 3 cycles to the increment.

- Move excluding slide body = 223 / 16,416 = **1.36%**.
- Undo excluding slide body = 268 / 16,416 = **1.63%**.

Static estimates exclude busy-wait polling. Actual timing depends on LY.
