# Level 4 Random Layout Generation

**Report contribution — Level 4 random generator (RandomByte, 255-attempt revision)**

This document describes the final Level 4 generator. The seeded LFSR has been replaced by `RandomByte`, and the shuffle now performs exactly 255 random-direction attempts. Results from earlier implementations (including the intermediate 300-attempt version) are quoted only for comparison.

## 4.2 Level 4 Initial Layout Generation

Level 4 is entered after Level 3 is solved and A is pressed in `SolvedLoop`. The code increments `currentLevel` to 4 and calls `GenerateRandomLevel4`; the resulting 16-byte layout is stored in `level4StartBoard`. `ResetLevel4` copies that backup into `puzzle` whenever Level 4 is initialized. Since B calls `InitLevel` and then `ResetLevel4`, pressing B restores the same layout. A new layout is generated only when Level 4 is entered again.

The required properties of the result are: a solvable 4×4 arrangement with tiles 1–15 and one blank, the blank at index 15 (bottom-right), and a board that is not already solved.

### Random direction generation after the revision

The generator no longer has a seed or a persistent 8-bit LFSR state. Every random direction attempt executes:

```asm
NextRandomDirection:
    ld a,[emptyIndex]
    ld b,a
    ld hl,shuffleStepsLeft
    call RandomByte
    and 3
    ret

RandomByte:
    ld a,[rDIV]
    xor b
    xor l
    xor [hl]
    ret
```

`NextRandomDirection` supplies the inputs used by `RandomByte`:

- `B = emptyIndex` (the current blank position, 0–15);
- `HL = shuffleStepsLeft`, so `[HL]` is the remaining attempt count (255 down to 1) and `L` is the low byte of that address (`$CD` in this build).

The attempt counter is 8-bit: `shuffleStepsLeft` alone holds the remaining attempts. `RandomByte` returns

`rDIV XOR B XOR L XOR [HL]`.

The `AND 3` instruction keeps the low two bits; 0 = up, 1 = down, 2 = left, 3 = right. `rDIV` increments once every 256 T-cycles. The read in `ld a,[rDIV]` occurs inside a 16-T instruction, so the low eight bits of the internal 16-bit divider decide when the visible value changes. Thus the direction sequence depends on the exact divider phase when the generator is called. No seed variable and no persistent PRNG state are stored in WRAM.

### Algorithm

1. **Initial board.** Set `boardSize = 4` and `cellCount = 16`; copy the fixed `level3` layout (16 bytes) to `puzzle`; set `emptyIndex = 15`.

2. **Make exactly 255 random-direction attempts.** Set `shuffleStepsLeft = 255`; each iteration calls `MakeRandomMove`, which draws one direction from `NextRandomDirection` and tests it with `CheckMove`. If the move is legal, `SwapTile` applies it. If the move is illegal, the board is left unchanged and **no retry is made**; the attempt is simply discarded. The 8-bit counter is decremented until it reaches 0 after 255 attempts. On average 204.8 of those 255 attempts are legal (range 193–215).

3. **Force the blank to index 15.** Five left-tile-movement attempts (mask `%00100000`) are made, then five up-tile-movement attempts (mask `%01000000`), using `TryApplyMove`. These move the blank right and then down. On a 4×4 board the blank can be at most three columns/rows from the target; five attempts per axis therefore leave `emptyIndex = 15`. Attempts at the boundary are no-ops.

4. **Avoid an already-solved board.** `CheckSolved` is called. If it reports solved, the fixed four legal moves Right, Down, Left, Up are applied through `TryApplyMove`. They cycle three tiles in the bottom-right 2×2 block, return the blank to index 15, and guarantee a non-solved board.

5. **Backup for restart.** Copy the 16 bytes of `puzzle` to `level4StartBoard`. `ResetLevel4` later restores it, so B restores the same layout.

All board-changing steps are legal sliding moves (or no-ops). Solvability is therefore preserved from the fixed solvable Level 3 layout. No parity correction step is needed.

### Comparison with previous placement methods

The following earlier results are included only for comparison; they are not the current implementation.

| Strategy | Random input space | Distinct final layouts | Random-move effort | Mean CPU cost |
|---|---:|---:|---:|---:|
| Previous seeded LFSR, force blank | 255 nonzero seeds | 80 | 257–270 draws (mean 263.5) | 177,555 T |
| Earlier LFSR, continue random-walk until blank=15 and unsolved | 255 nonzero seeds | 52 | 34.8 additional accepted moves after 200 (mean) | not measured |
| Previous RandomByte, 200 accepted legal moves | 65,536 DIV phases | 26 | 271–574 attempts (mean 511.1) | 320,635 T |
| Previous RandomByte, 300 direction attempts | 65,536 DIV phases | 215 | 300 attempts (mean 224.0 accepted) | 240,477 T |
| **Current RandomByte, 255 direction attempts** | **65,536 DIV phases** | **192** | **255 attempts (mean 204.8 accepted)** | **193,320 T** |

The current 255-attempt version produces 192 distinct final layouts. That is lower than the intermediate 300-attempt version (215), but far above the earlier 200-accepted-move RandomByte version (26) and the old seeded LFSR (80). Its mean cost is 193,320 T: 39.7% below the 200-accepted version and 19.6% below the 300-attempt version, but still 8.9% above the old LFSR method (177,555 T). The reduction to 255 removes the need for a second counter byte.

A random-swap alternative was considered but not implemented. For a 4×4 puzzle with the blank at index 15, a layout is solvable iff the tile permutation has even inversion parity; swapping two numbered tiles flips parity, so a random-swap implementation would need an explicit parity correction. Such a method would still use the same DIV-phase random source and could not have more than 65,536 distinct outcomes without added entropy.

## 5.1 Limitations of the Level 4 Generator

- **Limited variety, though much improved.** Enumerating all 65,536 initial DIV phases gives **192 distinct final layouts** (intermediate 300-attempt version: 215; earlier 200-accepted version: 26; old LFSR: 80). The distribution is much flatter than before: the two most frequent layouts occur in 1,024 phases each (1.56% each); 144 of the 192 layouts occur in 256 phases (0.39%) each. Still, only 192 of the 15!/2 solvable boards with the blank at 15 are reachable.

- **Dependence on the DIV phase; no reproducible seed.** The direction sequence depends on the exact phase of the free-running 16-bit divider at the call, including its hidden low eight bits. There is no seed value that can be stored to regenerate a particular layout. Reaching the same result requires replaying the same cycle alignment (or saving the layout/emulator state). The 65,536-phase enumeration is an upper bound: a particular play path may visit only a subset of phases.

- **Direction sampling is still biased.** Across all phases, 30.8% of the 255 attempts are up, 25.7% down, 21.3% left and 22.3% right. Legality rates are 67.8% (up), 82.5% (down), 88.3% (left) and 87.6% (right). On average only **204.8 of 255 attempts are legal** (range 193–215), so 50.2 attempts (19.7%) are discarded on average. Accepted moves are 26.4% down, 25.9% up, 24.3% right and 23.3% left, so the accepted moves are close to uniform. The no-retry rule makes the shuffle cheaper than the old retry version.

- **Generation time.** Across all 65,536 phases the cost is 187,568–196,096 T-cycles (mean **193,320 T**, median 193,464 T), i.e. 44.7–46.8 ms (mean **46.1 ms**), or 2.67–2.79 frame periods (mean 2.75). That is about 19.6% less than the intermediate 300-attempt version (240,477 T, 57.3 ms) and 39.7% less than the earlier 200-accepted version (320,635 T, 76.4 ms), but still about 8.9% more than the old LFSR version (177,555 T, 42.3 ms). The generator runs only once when Level 4 is entered, so this is a one-time pause rather than a per-frame cost.

- **Deterministic final correction.** The blank-forcing stage and the solved-board fallback are deterministic. The fallback was never triggered in the 65,536-phase enumeration; if it were reached, it would add 2,784 T-cycles.

## 8.2 CPU Cycle Cost of Level 4 Generation

This section contributes the cycle cost of `GenerateRandomLevel4` to the estimate required by Section 8. It accesses only WRAM (`puzzle`, `emptyIndex`, `shuffleStepsLeft`, `level4StartBoard`, etc.) and does not access VRAM or OAM. It therefore consumes no VBlank update budget and belongs to CPU work outside VBlank.

### Method

All values are in T-cycles (one T-cycle is one CPU clock; the DMG clock is 4,194,304 Hz; one frame is 70,224 T-cycles). The old 255-seed LFSR enumeration no longer applies. With `RandomByte`, the random source is the 16-bit internal divider; the generator is deterministic once the divider phase at function entry is fixed.

All 65,536 initial DIV phases were enumerated with an instruction-level timing model. The model includes the 255-attempt loop, its 8-bit counter, boundary no-ops, the `CheckSolved` comparison loop, and the conditional fallback. The model’s `rDIV` read is 12 T-cycles after the beginning of `ld a,[rDIV]`; it was checked against PyBoy runs at different phases and reproduced both the final board and the exact total cycle count in every sampled case.

### Cost summary

| Component | T-cycles (min–max; mean) |
|---|---:|
| Setup (copy Level 3, set dimensions and counters) | 816 |
| 255 random-direction attempts (attempt bodies and 8-bit loop control) | 181,704–189,948; 187,144.5 |
| Force blank to bottom-right (loop overhead and 10 `TryApplyMove` calls) | 4,120–4,792; 4,511.0 |
| `CheckSolved` and branch | 112 |
| Copy layout to `level4StartBoard` | 736 |
| **Total** | **187,568–196,096; 193,319.5** |

The means and ranges are over all 65,536 DIV phases. The total range is obtained by summing each phase’s components and then taking the minimum/maximum; it is not the sum of the component extrema. No phase produced a solved board, so the solved-board fallback contributes zero. If triggered, it would add 2,784 T-cycles.

`CheckSolved` costs exactly 112 T in all 65,536 phases (its comparison loop costs 76 T). Setup is back to 816 T because the high-byte counter initialization is no longer needed.

### Worked breakdown

- `RandomByte` body: 16 + 4 + 4 + 8 + 16 = **48 T**.
- `NextRandomDirection`: 16 + 4 + 12 + 24 + 48 + 8 + 16 = **128 T**; including its `CALL` from `MakeRandomMove` this is **152 T**.
- Setup: copy 720 + board flags/blank 72 + attempt-counter initialization 24 = **816 T**.
- Attempt bodies: 255 attempts average **174,908.547 T** in total. The 8-bit counter control adds exactly **12,236 T** (255 x 36 plus 254 x 12 plus 8) over the loop. Together: 174,908.547 + 12,236 = **187,144.547 T**.
- Accepted legal moves average **204.8** (range 193–215); the other **50.2 attempts** (19.7%) are illegal and are simply discarded under the no-retry rule.
- Forced phase: fixed loop overhead 1,000 + 10 `TryApplyMove` bodies (mean 3,510.969) = **4,510.969 T**.
- Check phase: **112 T** (body 76, call 24, branch 12).
- Backup copy: **736 T**.

The phase-independent contribution is 816 + 12,236 + 1,000 + 736 = **14,788 T**. The remaining mean contribution is 174,908.547 (attempt bodies) + 3,510.969 (forced-phase bodies) + 112 (`CheckSolved` and branch) = **178,531.516 T**. Hence

**14,788 + 178,531.516 = 193,319.516 T**,

which rounds to the tabulated mean of 193,320 T.

### Result

The mean cost is **193,320 T-cycles**, or **46.1 ms** at 4,194,304 Hz; the per-phase range is **187,568–196,096 T**, or **44.7–46.8 ms** (2.67–2.79 frames). The median is 193,464 T. Because the generator is called once when Level 4 is entered, this is a one-time cost, not a per-frame cost.

The new mean is 39.7% below the earlier 200-accepted-move RandomByte version (320,635 T = 76.4 ms) and 19.6% below the intermediate 300-attempt version (240,477 T = 57.3 ms), but still 8.9% above the old seeded LFSR version (177,555 T = 42.3 ms). The whole range spans 4.4% of the mean, versus 53% for the earlier 200-accepted-move version and 1.9% for the intermediate 300-attempt version. The model was checked against PyBoy runs at multiple DIV phases and matched both the final board and the total cycle count exactly.

### Two-level flow (summary)

**Level 1 — main flow (mean T-cycles):**

`Setup 816` → `255 direction attempts 187,144.5` → `Force blank 4,511.0` → `CheckSolved 112` → `Backup 736`.

Mean total: 816 + 187,144.547 + 4,510.969 + 112 + 736 = **193,319.516 T**.

**Level 2 — subflow arithmetic:**

| Stage | Level-2 calculation |
|---|---|
| 1 Setup | 720 + 72 + 24 = 816 T |
| 2 255 attempts | 174,908.547 attempt bodies + 12,236 counter control = 187,144.547 T |
| 3 Force blank | 1,000 + 3,510.969 = 4,510.969 T |
| 4 CheckSolved | 112 T (body 76 T) |
| 5 Backup | 24 + 696 + 16 = 736 T |

Ranges are per phase.

## Additional notes

- The current design uses a single-byte attempt counter: `shuffleStepsLeft` is loaded with 255 and counts down to 0. No high-byte variable is needed.
- With `shuffleStepsLeftHi` removed, the game's WRAM variables total **46 B**. The latest `main` writes OAM directly, so the old 160 B shadow-OAM buffer is no longer allocated.
- `RandomByte` does not store a persistent PRNG state. The old seed code (`rDIV XOR moveCount`) is gone.
- `moveCount` is no longer used as a random seed; it remains only as the player’s move counter.
- All 192 reachable layouts are valid: blank at index 15, all numbers 0–15 present exactly once, even inversion parity, and not solved. The solved-board fallback was never triggered.

## Appendix A — distribution of the 192 reachable layouts

The table gives the number of distinct layouts that occur for each number of initial DIV phases. The phase counts are over all 65,536 phases; they are not a claim of equal likelihood during normal play.

| DIV phases per layout | Number of layouts | Share of all phases |
|---:|---:|---:|
| 256 | 144 | 56.25% |
| 512 | 34 | 26.56% |
| 768 | 12 | 14.06% |
| 1,024 | 2 | 3.12% |
| **Total** | **192** | **100%** |

The ten most frequent layouts are listed below (indices 0–15; 0 is the blank).

| # | Final layout (indices 0–15) | DIV phases | Share of enumerated phases |
|---:|---|---:|---:|
| 1 | `2 7 12 6 1 15 3 9 13 10 8 11 5 4 14 0` | 1,024 | 1.56% |
| 2 | `9 4 7 12 2 14 6 3 5 13 11 8 1 10 15 0` | 1,024 | 1.56% |
| 3 | `2 15 6 7 1 10 3 12 9 11 8 14 13 5 4 0` | 768 | 1.17% |
| 4 | `9 4 7 12 2 10 6 3 5 13 11 8 1 15 14 0` | 768 | 1.17% |
| 5 | `9 4 7 12 2 10 6 3 5 11 8 14 1 13 15 0` | 768 | 1.17% |
| 6 | `9 4 7 12 2 10 6 3 1 5 11 8 13 15 14 0` | 768 | 1.17% |
| 7 | `9 4 7 11 2 10 6 3 13 15 8 14 5 1 12 0` | 768 | 1.17% |
| 8 | `3 13 9 6 2 8 7 4 10 15 11 14 5 1 12 0` | 768 | 1.17% |
| 9 | `2 15 7 6 1 12 3 8 5 11 9 14 10 13 4 0` | 768 | 1.17% |
| 10 | `2 3 10 4 1 8 15 5 9 13 6 11 7 12 14 0` | 768 | 1.17% |
| | **Top 10 layouts** | **8,192** | **12.50%** |

## Appendix B — comparison data used above

| Quantity | Old seeded LFSR | RandomByte (200 accepted) | RandomByte (300 attempts) | Current RandomByte (255 attempts) |
|---|---:|---:|---:|---:|
| Random input space | 255 nonzero seeds | 65,536 DIV phases | 65,536 DIV phases | 65,536 DIV phases |
| Distinct final layouts | 80 | 26 | 215 | 192 |
| Random direction work | 257–270 draws (mean 263.5) | 271–574 attempts (mean 511.1) | 300 attempts fixed | 255 attempts fixed |
| Accepted legal moves | 200 fixed | 200 fixed | 210–236 (mean 224.0) | 193–215 (mean 204.8) |
| Mean total T-cycles | 177,555 | 320,635 | 240,477 | 193,320 |
| Range of total T-cycles | 175,244–180,328 | 184,216–354,092 | 237,500–242,076 | 187,568–196,096 |
| Mean time | 42.3 ms | 76.4 ms | 57.3 ms | 46.1 ms |

The earlier continue-until-corner LFSR rule produced 52 distinct layouts and required a mean of 34.8 additional accepted moves after the first 200; it is not used in the current code.
