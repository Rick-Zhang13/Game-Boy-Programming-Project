# Level 4 Random Layout Generation

**Report contribution — Level 4 random generator (RandomByte, 300-attempt revision)**

This document describes the final Level 4 generator. The seeded LFSR has been replaced by `RandomByte`, and the shuffle now performs exactly 300 random-direction attempts instead of 200 accepted legal moves. Results from earlier implementations are quoted only for comparison.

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
- `HL = shuffleStepsLeft`, so `[HL]` is the low byte of the remaining attempt count and `L` is the low byte of that address (`$CD` in this build).

The attempt counter is now 16-bit: `shuffleStepsLeft` is its low byte and `shuffleStepsLeftHi` its high byte. `NextRandomDirection` still reads only the low byte through `[HL]`. `RandomByte` returns

`rDIV XOR B XOR L XOR [HL]`.

The `AND 3` instruction keeps the low two bits; 0 = up, 1 = down, 2 = left, 3 = right. `rDIV` increments once every 256 T-cycles. The read in `ld a,[rDIV]` occurs inside a 16-T instruction, so the low eight bits of the internal 16-bit divider decide when the visible value changes. Thus the direction sequence depends on the exact divider phase when the generator is called. No seed variable and no persistent PRNG state are stored in WRAM.

### Algorithm

1. **Initial board.** Set `boardSize = 4` and `cellCount = 16`; copy the fixed `level3` layout (16 bytes) to `puzzle`; set `emptyIndex = 15`.

2. **Make exactly 300 random-direction attempts.** Set the 16-bit attempt counter to 300 (`$012C`): `shuffleStepsLeft = $2C`, `shuffleStepsLeftHi = 1`. Each call to `MakeRandomMove` draws one direction from `NextRandomDirection` and tests it with `CheckMove`. If the move is legal, `SwapTile` applies it. If the move is illegal, the board is left unchanged and **no retry is made**; the attempt is simply discarded. Every iteration decrements the 16-bit counter, and the loop stops after exactly 300 attempts. On average 224.0 of those 300 attempts are legal (range 210–236).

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
| **Current RandomByte, 300 direction attempts** | **65,536 DIV phases** | **215** | **300 attempts (mean 224.0 accepted)** | **240,477 T** |

The current 300-attempt version produces 215 distinct final layouts, compared with 26 for the previous 200-accepted-move RandomByte version and 80 for the old seeded LFSR. It also reduces the mean cost from 320,635 T to 240,477 T (−25%) because it no longer repeats an illegal direction until it becomes legal. It is still about 35% slower than the old LFSR method (240,477 T versus 177,555 T), but it provides more layout variety than that method.

A random-swap alternative was considered but not implemented. For a 4×4 puzzle with the blank at index 15, a layout is solvable iff the tile permutation has even inversion parity; swapping two numbered tiles flips parity, so a random-swap implementation would need an explicit parity correction. Such a method would still use the same DIV-phase random source and could not have more than 65,536 distinct outcomes without added entropy.

## 5.1 Limitations of the Level 4 Generator

- **Limited variety, though much improved.** Enumerating all 65,536 initial DIV phases gives **215 distinct final layouts** (previous RandomByte version: 26; old LFSR: 80). The distribution is much flatter than before: the most frequent layouts occur in 1,024 phases each (1.56% each); 182 of the 215 layouts occur in 256 phases (0.39%) each. Still, only 215 of the 15!/2 solvable boards with the blank at 15 are reachable.

- **Dependence on the DIV phase; no reproducible seed.** The direction sequence depends on the exact phase of the free-running 16-bit divider at the call, including its hidden low eight bits. There is no seed value that can be stored to regenerate a particular layout. Reaching the same result requires replaying the same cycle alignment (or saving the layout/emulator state). The 65,536-phase enumeration is an upper bound: a particular play path may visit only a subset of phases.

- **Direction sampling is still biased.** Across all phases, 37.0% of the 300 attempts are up, 28.2% down, 18.8% left and 15.9% right. Legality rates are 58.1% (up), 78.2% (down), 81.4% (left) and 99.0% (right). On average only **224.0 of 300 attempts are legal** (range 210–236), so 76 attempts (25.3%) are discarded on average. Accepted moves are 29.5% down, 28.8% up, 21.1% right and 20.5% left. The no-retry rule thus makes the shuffle cheaper than the previous retry version, but the accepted moves remain somewhat direction-biased.

- **Generation time.** Across all 65,536 phases the cost is 237,500–242,076 T-cycles (mean **240,477 T**, median 240,504 T), i.e. 56.6–57.7 ms (mean **57.3 ms**), or 3.38–3.45 frame periods (mean 3.42). That is about 25% less than the previous RandomByte version (320,635 T, 76.4 ms) but still about 35% more than the old LFSR version (177,555 T, 42.3 ms). The generator runs only once when Level 4 is entered, so this is a one-time pause rather than a per-frame cost.

- **Deterministic final correction.** The blank-forcing stage and the solved-board fallback are deterministic. The fallback was never triggered in the 65,536-phase enumeration; if it were reached, it would add 2,784 T-cycles.

## 8.2 CPU Cycle Cost of Level 4 Generation

This section contributes the cycle cost of `GenerateRandomLevel4` to the estimate required by Section 8. It accesses only WRAM (`puzzle`, `emptyIndex`, `shuffleStepsLeft`, `shuffleStepsLeftHi`, `level4StartBoard`, etc.) and does not access VRAM or OAM. It therefore consumes no VBlank update budget and belongs to CPU work outside VBlank.

### Method

All values are in T-cycles (one T-cycle is one CPU clock; the DMG clock is 4,194,304 Hz; one frame is 70,224 T-cycles). The previous enumeration over 255 LFSR seeds no longer applies. With `RandomByte`, the random source is the 16-bit internal divider; the generator is deterministic once the divider phase at function entry is fixed.

All 65,536 initial DIV phases were enumerated with an instruction-level timing model. The model includes the 300-attempt loop, its 16-bit counter, boundary no-ops, the variable number of comparisons in `CheckSolved`, and the conditional fallback. The model’s `rDIV` read is 12 T-cycles after the beginning of `ld a,[rDIV]`; it was checked against PyBoy runs at different phases and reproduced both the final board and the exact total cycle count in every sampled case.

### Cost summary

| Component | T-cycles (min–max; mean) |
|---|---:|
| Setup (copy Level 3, set dimensions and counters) | 840 |
| 300 random-direction attempts (attempt bodies and 16-bit loop control) | 231,752–235,920; 234,402.7 |
| Force blank to bottom-right (loop overhead and 10 `TryApplyMove` calls) | 4,060–4,792; 4,385.7 |
| `CheckSolved` and branch | 112–152; 112.3 |
| Copy layout to `level4StartBoard` | 736 |
| **Total** | **237,500–242,076; 240,476.7** |

The means and ranges are over all 65,536 DIV phases. The total range is obtained by summing each phase’s components and then taking the minimum/maximum; it is not the sum of the component extrema. No phase produced a solved board, so the solved-board fallback contributes zero. If triggered, it would add 2,784 T-cycles.

`CheckSolved` is not always 112 T: 65,024 phases cost 112 T and 512 phases cost 152 T (when a leading tile matches the solved board). High-byte initialization raises setup from 816 to 840 T; the 16-bit loop control is included in the shuffle cost above.

### Worked breakdown

- `RandomByte` body: 16 + 4 + 4 + 8 + 16 = **48 T**.
- `NextRandomDirection`: 16 + 4 + 12 + 24 + 48 + 8 + 16 = **128 T**; including its `CALL` from `MakeRandomMove` this is **152 T**.
- Setup: copy 720 + board flags/blank 72 + attempt-counter initialization (low byte 24, high byte 24) = **840 T**. Removing the old seed block and adding the high byte of the 16-bit counter gives 840 T.
- Attempt bodies: 300 attempts average **198,438.688 T** in total. The 16-bit counter decrement/branch control adds exactly **35,964 T** over the 300 iterations. Together: 198,438.688 + 35,964 = **234,402.688 T**.
- Accepted legal moves average **224.0** (range 210–236); the other **76.0 attempts** (25.3%) are illegal and are simply discarded under the no-retry rule.
- Forced phase: fixed loop overhead 1,000 + 10 `TryApplyMove` bodies (mean 3,385.719) = **4,385.719 T**.
- Check phase: mean **112.313 T** (65,024 phases at 112 T and 512 phases at 152 T).
- Backup copy: **736 T**.

The fixed contribution is 840 + 35,964 + 736 = **37,540 T**. The data-dependent mean contribution is 198,438.688 (attempt bodies) + 4,385.719 (forced-phase bodies) + 112.313 (`CheckSolved` and branch) = **202,936.719 T**. Hence

**37,540 + 202,936.719 = 240,476.719 T**,

which rounds to the tabulated mean of 240,477 T.

### Result

The mean cost is **240,477 T-cycles**, or **57.3 ms** at 4,194,304 Hz; the per-phase range is **237,500–242,076 T**, or **56.6–57.7 ms** (3.38–3.45 frames). The median is 240,504 T. Because the generator is called once when Level 4 is entered, this is a one-time cost, not a per-frame cost.

The new mean is 25% below the previous 200-accepted-move RandomByte version (320,635 T = 76.4 ms), and 35% above the old seeded LFSR version (177,555 T = 42.3 ms). The cost is also much more consistent than before (the whole range spans only 1.9% of the mean, versus 53% for the previous version). The model was checked against PyBoy runs at multiple DIV phases and matched both the final board and the total cycle count exactly.

### Two-level flow (summary)

**Level 1 — main flow (mean T-cycles):**

`Setup 840` → `300 direction attempts 234,402.7` → `Force blank 4,385.7` → `CheckSolved 112.3` → `Backup 736`.

Mean total: 840 + 234,402.688 + 4,385.719 + 112.313 + 736 = **240,476.719 T**.

**Level 2 — subflow arithmetic:**

| Stage | Level-2 calculation |
|---|---|
| 1 Setup | 720 + 72 + 24 + 24 = 840 T |
| 2 300 attempts | 198,438.688 attempt bodies + 35,964 counter control = 234,402.688 T |
| 3 Force blank | 1,000 + 3,385.719 = 4,385.719 T |
| 4 CheckSolved | 112 or 152 T; mean 112.313 T |
| 5 Backup | 24 + 696 + 16 = 736 T |

Ranges are per phase.

## Additional notes

- The current design uses a 16-bit attempt counter: `shuffleStepsLeft` (low byte) plus the new `shuffleStepsLeftHi` (high byte). This is necessary because 300 does not fit in one byte; `ld a,300` would truncate to 44.
- Removing `randState` and adding `shuffleStepsLeftHi` returns total WRAM usage to **207 B** (160 B shadow OAM + 47 B variables).
- `RandomByte` does not store a persistent PRNG state. The old seed code (`rDIV XOR moveCount`) is gone.
- `moveCount` is no longer used as a random seed; it remains only as the player’s move counter.
- All 215 reachable layouts are valid: blank at index 15, all numbers 0–15 present exactly once, even inversion parity, and not solved. The solved-board fallback was never triggered.

## Appendix A — distribution of the 215 reachable layouts

The table gives the number of distinct layouts that occur for each number of initial DIV phases. The phase counts are over all 65,536 phases; they are not a claim of equal likelihood during normal play.

| DIV phases per layout | Number of layouts | Share of all phases |
|---:|---:|---:|
| 256 | 182 | 71.09% |
| 512 | 27 | 21.09% |
| 768 | 4 | 4.69% |
| 1,024 | 2 | 3.12% |
| **Total** | **215** | **100%** |

The ten most frequent layouts are listed below (indices 0–15; 0 is the blank).

| # | Final layout (indices 0–15) | DIV phases | Share of enumerated phases |
|---:|---|---:|---:|
| 1 | `6 11 12 4 15 14 7 5 3 2 1 13 10 8 9 0` | 1,024 | 1.56% |
| 2 | `15 14 7 11 10 3 8 4 12 1 13 9 2 6 5 0` | 1,024 | 1.56% |
| 3 | `3 11 14 12 13 8 4 7 10 6 1 9 15 2 5 0` | 768 | 1.17% |
| 4 | `10 12 13 14 11 15 7 9 8 4 2 5 3 6 1 0` | 768 | 1.17% |
| 5 | `12 14 7 13 8 3 11 10 15 2 9 5 6 4 1 0` | 768 | 1.17% |
| 6 | `10 14 7 13 8 3 12 11 15 2 9 5 6 4 1 0` | 768 | 1.17% |
| 7 | `10 7 13 14 8 3 12 11 15 2 9 5 6 4 1 0` | 512 | 0.78% |
| 8 | `4 14 10 15 8 2 11 12 7 1 13 9 6 3 5 0` | 512 | 0.78% |
| 9 | `4 14 3 15 8 2 11 12 10 1 13 9 6 7 5 0` | 512 | 0.78% |
| 10 | `8 10 12 15 13 11 9 14 3 2 7 5 6 4 1 0` | 512 | 0.78% |
| | **Top 10 layouts** | **7,168** | **10.94%** |

## Appendix B — comparison data used above

| Quantity | Old seeded LFSR | Previous RandomByte (200 accepted) | Current RandomByte (300 attempts) |
|---|---:|---:|---:|
| Random input space | 255 nonzero seeds | 65,536 DIV phases | 65,536 DIV phases |
| Distinct final layouts | 80 | 26 | 215 |
| Random direction work | 257–270 draws (mean 263.5) | 271–574 attempts (mean 511.1) | 300 attempts fixed |
| Accepted legal moves | 200 fixed | 200 fixed | 210–236 (mean 224.0) |
| Mean total T-cycles | 177,555 | 320,635 | 240,477 |
| Range of total T-cycles | 175,244–180,328 | 184,216–354,092 | 237,500–242,076 |
| Mean time | 42.3 ms | 76.4 ms | 57.3 ms |

The earlier continue-until-corner LFSR rule produced 52 distinct layouts and required a mean of 34.8 additional accepted moves after the first 200; it is not used in the current code.
