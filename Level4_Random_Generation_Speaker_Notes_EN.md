# Level 4 Random Generation

**Algorithm · limitations · CPU cost**

All counts below come from all 65,536 initial DIV phases.

## SUMMARY

Start from the Level 3 board, which is already solvable. For 255 attempts, choose a direction from the DIV-phase random byte and apply the move only if it is legal; invalid attempts are counted but not retried. Then force the blank into the bottom-right corner and, if the board happens to be solved, apply a fixed four-move cycle. Save the result so B restarts the same layout.

## ALGORITHM

### WHAT THE RESULT IS GUARANTEED TO BE

| SOLVABLE | BLANK AT (4,4) | NOT SOLVED | SAME ON B |
|---|---|---|---|
| every move is legal | forced to index 15 | fixed fallback | backup restored |

All 65,536 initial DIV phases produced a valid layout. Across them there are 192 distinct layouts; every one is solvable, has its blank at index 15, and is not solved.

### FUNCTION LOGIC DIAGRAM

![Function logic of GenerateRandomLevel4](function_logic_diagram.png)

*Figure 1. Function logic of `GenerateRandomLevel4`. The 255-attempt shuffle loop calls `MakeRandomMove`, which calls `NextRandomDirection` → `RandomByte` and `CheckMove`, then `SwapTile` when the move is legal. The deterministic tail forces the blank, checks for a solved board, and saves the backup.*

## LIMITATIONS

- **Limited variety.** Enumerating all 65,536 initial DIV phases produces **192 distinct final layouts**, far below the 15!/2 = 653,837,184,000 solvable boards with the blank at 15. The deterministic tail cannot add randomness; instead, it maps many different random intermediate states to the same final layouts.

- **Uneven distribution.** The phase-to-layout mapping is not uniform: the two most frequent layouts occur in 1,024 phases each (1.56% each), while 144 of the 192 layouts occur in only 256 phases (0.39%) each.

- **Generation time still has room for optimization.** A generation costs **193,320 T-cycles** on average — about **46.1 ms** or **2.75 frame periods** (range 44.7–46.8 ms; 2.67–2.79 frames). The 255-attempt shuffle loop accounts for 187,144.5 T (96.8% of the total), so this one-time pause is dominated by the shuffle. There is room to reduce it by lowering the per-attempt cost or the attempt count; it runs only once when Level 4 is entered, not every frame.

## CPU COST

The 46.1 ms figure and how it is derived.

### COST AT A GLANCE

| 193,320 | 46.1 ms | 21,020 | 172,300 |
|---:|---:|---:|---:|
| mean T-cycles per generation | ≈2.75 frames; range 44.7–46.8 ms | fixed overhead, T-cycles | mean variable bodies, T-cycles |

### HOW 193,320 T-CYCLES ARE BUILT

| Part | T-cycles |
|---|---:|
| Fixed overhead | 21,020 |
| Data-dependent bodies (mean) | 168,789 + 3,511 = 172,300 |
| Mean total per generation | 193,320 T ≈ 46.1 ms |
| Per-phase range | 187,568–196,096 T |

Fixed = 816 setup + 18,356 shuffle loop + 1,000 force loops + 112 CheckSolved/branch + 736 backup copy.

Variable = 255 MakeRandomMove bodies (mean 168,788.547 T) + 10 TryApplyMove bodies (mean 3,510.969 T). The shuffle-loop framework alone is 255 × (24 + 36) + 254 × 12 + 8 = 18,356 T. Examples: `NextRandomDirection` body = 128 T (152 T including its CALL); `RandomByte` body = 48 T; `CopyLevel` (16 B) = 672 T.

1 T-cycle = one CPU clock at 4,194,304 Hz; 1 frame = 70,224 T-cycles. All 65,536 initial DIV phases were enumerated. Five PyBoy runs at different phases matched the static model in both final board and total cycle count. The phase range is computed per phase, not by adding component minima.

### CPU CYCLE FLOW

Figure 2 expands the five Level-1 stages into their Level-2 cost subflows and shows the arithmetic under each stage.

![Two-level CPU-cycle flow for GenerateRandomLevel4](cpu_flow_diagram_255.png)

*Figure 2. Two-level CPU-cycle flow for `GenerateRandomLevel4`. T-cycles are means over all 65,536 DIV phases; the per-phase total range is 187,568–196,096 T-cycles.*
