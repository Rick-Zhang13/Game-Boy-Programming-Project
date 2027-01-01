# Tile Movement, Sliding Animation and Undo

## 1. Function call graph

![Movement, undo and rendering call graph](movement-calls.svg)

*Figure 1. Movement, rendering and undo calls. ResetLevel1–4 groups four callers.*

### 1.1 Function summary

| Function | Inputs | Behavior and result |
|---|---|---|
| `HandleMoveInput` | `current` | Dispatches direction bits 4–7 to `Animove`. |
| `Animove` | `current` | On success, records the inverse direction, animates and counts the move. |
| `TryApplyMove` | `current` | Swaps only valid moves and returns carry on success. |
| `CheckMove` | Direction, empty index, board dimensions | On success, sets carry and returns B = source, C = empty index. |
| `SwapTile` | B = source, C = empty index | Updates both cells and `emptyIndex`. Preserves BC. |
| `DrawPuzzle` | `puzzle`, `boardSize`, `puzzleBase` | Draws edges, waits for VBlank, then draws all cells. |
| `DrawPuzzleCell` | B = cell index | Computes the map address and redraws one cell. Overwrites BC. |
| `DrawCellAtHL` | A = value, HL = map address | Writes tile IDs at offsets 0, 1, 32 and 33. Preserves BC. |
| `AnimateTileSlide` | B = source, C = destination, `current` | Slides four sprites from B to C and restores the background. |
| `UndoMove` | `canUndo`, `undoDirection` | Replays the inverse move once and calls `DecMoves`. |
| `IncMoves` | `moveCount`, `moveOverflow` | Increments up to 255, then flags overflow. |
| `DecMoves` | `moveCount`, `moveOverflow` | Decrements unless overflow is set. |

## 2. Movement validation

During play, A takes priority over movement. Direction keys specify tile motion, with priority Right, Left, Up, Down. For empty index P and board width N, repeated subtraction gives the column P mod N. The checks below prevent row wrapping and out-of-bounds access.

| Input | Source index B | Required condition |
|---|---|---|
| Right | P − 1 | P mod N > 0 |
| Left | P + 1 | P mod N < N − 1 |
| Up | P + N | P < N² − N |
| Down | P − N | P ≥ N |

An invalid move clears carry and leaves the board, undo history and count unchanged.

## 3. Tile swapping

`SwapTile` copies the number to C, clears B's cell and sets `emptyIndex` to B. Both indices survive the swap so the animation can reconstruct the original position.

Level 4 reuses validation and swapping without animation, counting or undo recording.

## 4. Sliding animation

**Background.** Each 2 × 2 block starts at `TILEMAP1 + puzzleBase + 64 × row + 2 × column`. Its four consecutive tile IDs start at `PUZZLE_TOP + 4 × value`.

**Sprite setup.** Four 8 × 8 sprites form a 16 × 16 piece. During VBlank, the code unrolled by `REPT 2` writes two rows directly to OAM, preserving attribute bytes. The source is redrawn before and after setup. The first sprite uses `PUZZLE_TOP + 4 × puzzle[C]` at the following coordinates.

- X = originX + 16 × (B mod N)
- Y = originY + 16 × floor(B / N)

**Frame synchronization.** A horizontal step takes 228 T-cycles, less than one 456-T-cycle scanline. Calling `WaitVBlank` again while LY still equals 144 could allow two steps in one frame. To advance exactly 2 pixels per frame, `.moveLoop` first waits for `LY < 144`, then calls `WaitVBlank` for the next `LY = 144`.

**Motion and completion.** D holds the displacement (±2 pixels) and E selects X or Y. The loop skips input polling during all eight steps. After 16 pixels, it hides the sprites by clearing their Y coordinates, restores BC and copies C into B for the destination redraw.

## 5. Single-step undo

Two bytes store the reverse direction and availability flag. During play, A reuses `Animove` with the saved direction if undo is available, then clears `canUndo`. Only a new valid move re-enables undo. Restarting or changing levels clears the history. After solving a level, A advances the game.

**Counter limitation.** At exactly 255 moves, the temporary increment during undo sets `moveOverflow`. This prevents `DecMoves` from cancelling the increment, so the display can incorrectly show 255+.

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

### 6.2 Timing units and frame budget

At normal speed, one T-cycle is one CPU clock at 4,194,304 Hz. **1 M-cycle = 4 T-cycles**. For example, a 24 M-cycle cell draw costs 96 T-cycles. Time in milliseconds = T-cycles × 1,000 / 4,194,304.

| Interval | Calculation | T-cycles | M-cycles |
|---|---|---:|---:|
| One scanline | 456 clocks | 456 | 114 |
| VBlank | 10 × 456 | 4,560 | 1,140 |
| Outside VBlank | 144 × 456 | 65,664 | 16,416 |
| Full frame | 154 × 456 | 70,224 | 17,556 |

All formulas below use M-cycles. Static costs include nested calls and returns but exclude the caller’s entry instruction. Waiting for LY is excluded. Do not add a child routine again to its parent total.

### 6.3 VRAM and OAM work during VBlank

#### Background drawing

Let N be board width and r the zero-based cell row. Each cell occupies two tile columns and two map rows. The map stride is 32 bytes.

| Routine                  | Calculation (M-cycles)                                                   |        M-cycles |          T-cycles |
| ------------------------ | ------------------------------------------------------------------------ | --------------: | ----------------: |
| `DrawCellAtHL`           | ID calculation 4 + writes 8 + increments 3 + address change 5 + return 4 |              24 |                96 |
| `DrawPuzzleCell`         | 27 + 9r + 4 + 5 + 6 + 24 + 4                                             |         70 + 9r |         280 + 36r |
| `DrawBoardEdges`         | 19 + (14N − 1) + 3 + (14N − 1) + 4                                       |        28N + 24 |         112N + 96 |
| `DrawPuzzle` before wait | Edge call 6 + edge routine + setup 23                                    |        28N + 53 |        112N + 212 |
| `DrawPuzzle` after wait  | 56N² + 29(N − 1) + 12                                                    | 56N² + 29N − 17 | 224N² + 116N − 68 |

The level reset synchronizes before drawing the level number and calling `DrawPuzzle`. The edge routine writes 4N + 1 bytes before the internal wait. The cell pass writes 4N² bytes after it. Each phase has its own budget.

| Board | Before wait (M / T) | After wait (M / T) | Cell pass / VBlank | Combined work (M / T) |
|---|---:|---:|---:|---:|
| 2 × 2 | 109 / 436 | 265 / 1,060 | 23.25% | 374 / 1,496 |
| 3 × 3 | 137 / 548 | 574 / 2,296 | 50.35% | 711 / 2,844 |
| 4 × 4 | 165 / 660 | 995 / 3,980 | 87.28% | 1,160 / 4,640 |

The 4 × 4 cell pass leaves 1,140 − 995 = **145 M-cycles (580 T-cycles)** of a full VBlank. The combined total spans two synchronization intervals.

#### Sliding animation

Let s and d be the source and destination rows. Each sprite row costs 12 + 14 + 4 = 30 M-cycles. The two unrolled rows cost 60. Each coordinate update costs 11 per sprite.

| Phase | Calculation (M-cycles) | Max M | Max T | VBlank used |
|---|---|---:|---:|---:|
| Setup through second source redraw | 267 + (9 + 18 + 9)s | 375 | 1,500 | 32.89% |
| Setup including direction and step count | 267 + 36s + 19/24/29/31 for Right/Left/Up/Down | 406 | 1,624 | 35.61% |
| Steps 1–7, each | Axis 8 or 9 + 4 × 11 + loop control 4 | 57 | 228 | 5.00% |
| Step 8 including cleanup | 52 or 53 + 3 + 4 + 44 + 8 + 70 + 9d | 209 | 836 | 18.33% |

The second setup row includes the first. A horizontal step costs 57 M (228 T) and a vertical step costs 56 M (224 T). Eight fresh VBlanks advance the piece 8 × 2 = 16 pixels in about 8 × 70,224 / 4,194,304 = **0.134 s** from placement to completion.

### 6.4 CPU work outside VBlank

For `CheckMove`, r is the original empty row. Setup and repeated subtraction cost 19 + (1 + 2 + 1 + 3)r = 19 + 7r M-cycles.

| Direction | Valid M | Valid T | Invalid M | Invalid T |
|---|---:|---:|---:|---:|
| Right | 44 + 7r | 176 + 28r | 38 + 7r | 152 + 28r |
| Left | 48 + 7r | 192 + 28r | 42 + 7r | 168 + 28r |
| Up | 57 + 7r | 228 + 28r | (47 or 50) + 7r | (188 or 200) + 28r |
| Down | 53 + 7r | 212 + 28r | 46 + 7r | 184 + 28r |

For invalid Up, the two comparisons distinguish the first cell in the last row from the remaining cells. Valid Up requires r ≤ 2. Down from row 3 costs 53 + 21 = 74 M (296 T).

| Routine | Calculation or paths (M-cycles) | M | T |
|---|---|---:|---:|
| `SwapTile` | Addresses 21 + changes 12 + return 4 | 37 | 148 |
| `TryApplyMove` | Valid: CheckMove + 58. Invalid: CheckMove + 11 | ≤132 | ≤528 |
| `Animove` | Valid: TryApplyMove + 70/74/73/77 for Right/Left/Up/Down | ≤209 | ≤836 |
| `HandleMoveInput` | No direction: 11. Direction: 12 + Animove | ≤221 | ≤884 |
| `UndoMove` | Unavailable: 10. Available: 57 + Animove | ≤266 | ≤1,064 |
| `IncMoves` | Normal / first overflow / already overflowed | 22 / 25 / 10 | 88 / 100 / 40 |
| `DecMoves` | Normal / overflow flag set | 20 / 10 | 80 / 40 |

Movement and undo totals use normal counting and exclude the slide body. The reverse-direction selection costs 10, 14, 13 or 17 M-cycles. Up falls through to the common store after loading the reverse direction. Down uses the default path. First overflow adds 3 M-cycles to a normal move.

- Normal move: 884 / 65,664 = **1.35%** of one non-VBlank budget.
- Available undo: 1,064 / 65,664 = **1.62%**.

These ratios compare useful logic with the available budget. Actual execution can overlap VBlank, and the CPU remains active during polling. Exact phase timing requires an emulator trace.
