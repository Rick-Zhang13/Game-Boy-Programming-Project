INCLUDE "hardware.inc"

; ==============================
; Constants
; ==============================

; --- Title screen ---
DEF TITLE1_POSITION EQU TILEMAP0 + 7 * 32 + 6
DEF TITLE1_LENGTH EQU 7

DEF TITLE2_POSITION EQU TILEMAP0 + 9 * 32 + 6
DEF TITLE2_LENGTH EQU 6

DEF PRESS_START_POSITION EQU TILEMAP0 + 13 * 32 + 4
DEF PRESS_START_LENGTH EQU 12

; --- End screen ---
; The last two rows wrap to the blank rows at the top of the title screen.
DEF END_SCROLL_Y EQU 16 * 8
DEF END_MAP EQU TILEMAP0 + 32 * (END_SCROLL_Y / 8)

DEF ALL_CLEAR_POSITION EQU END_MAP + 4 * 32 + 2
DEF ALL_CLEAR_LENGTH EQU 16

DEF SUMMARY_MOVES_POSITION EQU END_MAP + 8 * 32 + 4
DEF SUMMARY_MOVES_LENGTH EQU 11

DEF RETURN_TITLE_POSITION EQU END_MAP + 14 * 32 + 3
DEF RETURN_TITLE_LENGTH EQU 14

; --- Game screen ---
DEF SOLVED_POSITION EQU TILEMAP1 + 3 * 32 + 7
DEF SOLVED_LENGTH EQU 6

; --- Level positions ---
; The visible screen is 20 x 18 tiles. Each puzzle piece occupies 2 x 2 tiles.
DEF LEVEL1_X EQU 10 - 2
DEF LEVEL1_Y EQU 9 - 2
DEF LEVEL2_X EQU 10 - 3
DEF LEVEL2_Y EQU 9 - 3
DEF LEVEL3_X EQU 10 - 4
DEF LEVEL3_Y EQU 9 - 4

; --- Board edges ---
DEF EDGE_TILE EQUS "((BoardEdges - Tiles) / 8)" ; Defer evaluation until both tile labels are known.

; --- movement, puzzle rendering, animation and undo ---
DEF RIGHT_BIT           EQU %00010000
DEF LEFT_BIT            EQU %00100000
DEF UP_BIT              EQU %01000000
DEF DOWN_BIT            EQU %10000000

DEF PUZZLE_TOP          EQU 38
DEF CELL_SIZE_PX        EQU 2 * TILE_WIDTH
DEF SLIDE_STEP_DISTANCE EQU 2
DEF SLIDE_STEPS         EQU CELL_SIZE_PX / SLIDE_STEP_DISTANCE
DEF SLIDE_AXIS_CHOOSE_Y EQU 0
DEF SLIDE_AXIS_CHOOSE_X EQU 1

; ==============================
; Character mapping
; ==============================

CHARMAP " ",0
CHARMAP "+",11
CHARMAP "A",12
CHARMAP "B",13
CHARMAP "C",14
CHARMAP "D",15
CHARMAP "E",16
CHARMAP "F",17
CHARMAP "G",18
CHARMAP "H",19
CHARMAP "I",20
CHARMAP "J",21
CHARMAP "K",22
CHARMAP "L",23
CHARMAP "M",24
CHARMAP "N",25
CHARMAP "O",26
CHARMAP "P",27
CHARMAP "Q",28
CHARMAP "R",29
CHARMAP "S",30
CHARMAP "T",31
CHARMAP "U",32
CHARMAP "V",33
CHARMAP "W",34
CHARMAP "X",35
CHARMAP "Y",36
CHARMAP "Z",37

SECTION "Header", ROM0[$100]
    jp EntryPoint

    ds $150 - @, 0

EntryPoint:;background1 for the title , background2 for the game
    call WaitVBlank
    ld a, 0
    ld [rLCDC], a
    ld [rSCX], a
    ld [rSCY], a
    ld [moveCount],a
    ld[moveOverflow],a
    ld a,%11111100 ; black and white palette
    ld [rOBP0], a

    call CopyTilesToVRAM
    ld hl, STARTOF(OAM)
    call   ResetOAM
    ld hl, TILEMAP0
    call ResetBackground
    call InitTitleAndEndScreens
    ld hl, TILEMAP1
    call ResetBackground
    call InitializeGame
    

; LCD on, enable object layer and background layer
    ld a, LCDC_ON | LCDC_OBJ_ON | LCDC_BG_ON | LCDC_BLOCK01
    ld [rLCDC], a
    
TitleLoop:
    call readKeys
    ld a,c
    bit  3,a
    jr nz,.ChangeToLevel1
    call WaitVBlank
    jr TitleLoop
    
.ChangeToLevel1:
    ld a,1
    ld [currentLevel],a
    call WaitVBlank
    call SwitchBackground
    
InitLevel:
    call WaitVBlank
    call ClearPuzzleArea
    ld a,0
    ld [canUndo],a

    ld a, [currentLevel]
    cp 1
    jr z, .level1
    cp 2
    jr z, .level2
    cp 3
    jr z, .level3
    jr .level4

.level1:
    call ResetLevel1
    jr PlayingLoop

.level2:
    call ResetLevel2
    jr PlayingLoop

.level3:
    call ResetLevel3
    jr PlayingLoop

.level4:
    call ResetLevel4
    jr PlayingLoop

PlayingLoop:
    call readKeys
    ld a,c
    bit 3,a
    jp nz, ReturnToTitle
    
    ld a,c
    bit 1,a
    jp nz, InitLevel

    ; Handle undo and movement as mutually exclusive actions.
    bit 0,a
    jr z,.move
    call UndoMove
    jr .checkSolved
.move:
    call HandleMoveInput

.checkSolved:
    call CheckSolved
    jp z, .ChangeToSolved
    call WaitVBlank
    jr PlayingLoop

.ChangeToSolved:; put the "Solved" message to the screen and turned to the solved loop
    call WaitVBlank
    ld hl,SOLVED_POSITION
    ld de,line_SOLVED
    ld b,SOLVED_LENGTH
    call CopyLineToBackground
    jr SolvedLoop
  

SolvedLoop:
    call readKeys
    ld a,c
    bit 3,a
    jp nz,ReturnToTitle
    
    ld a,c
    bit 0,a
    jr nz,.nextLevel
    
    ld a,c
    bit 1,a
    jr nz,InitLevel
    
    call WaitVBlank
    jr SolvedLoop

.nextLevel:
    ld a,[currentLevel]
    inc a
    ld [currentLevel],a
    cp 4
    call z,GenerateRandomLevel4
    cp 5
    jr z,.ChangeToEnd
    jp InitLevel

.ChangeToEnd:;draw the summary moves, cahnge to the title screen, and change the scroll y to the end screen
    call DrawSummaryMoves
    ld a, END_SCROLL_Y
    ld [rSCY],a
    call SwitchBackground
    jp EndLoop
   
EndLoop:
    call readKeys
    ld a,c
    bit 3,a
    jp nz,.ChangeToTitle
    call WaitVBlank
    jr EndLoop

.ChangeToTitle:
    call WaitVBlank
    ld a, 0
    ld [moveCount],a
    ld [moveOverflow],a
    ld [rSCY],a
    jp TitleLoop

ReturnToTitle:;change to the title screen, and reset the move count and overflow count
  ld a,0
  ld [moveCount],a
  ld [moveOverflow],a
  call WaitVBlank
  call SwitchBackground
  call ClearPuzzleArea
  jp TitleLoop

SECTION "Functions", ROM0

; --- Screen initialization and move summary ---

InitTitleAndEndScreens:
    ld hl, TILEMAP0
    call ResetBackground

    ; Title screen
    ld hl, TITLE1_POSITION
    ld de, title1
    ld b, TITLE1_LENGTH
    call CopyLineToBackground

    ld hl, TITLE2_POSITION
    ld de, title2
    ld b, TITLE2_LENGTH
    call CopyLineToBackground

    ld hl, PRESS_START_POSITION
    ld de, line_PRESS_START
    ld b, PRESS_START_LENGTH
    call CopyLineToBackground

    ; End screen
    ld hl, ALL_CLEAR_POSITION
    ld de, line_ALL_CLEAR
    ld b, ALL_CLEAR_LENGTH
    call CopyLineToBackground

    ld hl, SUMMARY_MOVES_POSITION
    ld de, line_SUMMARY_MOVES
    ld b, SUMMARY_MOVES_LENGTH
    call CopyLineToBackground

    ld hl, RETURN_TITLE_POSITION
    ld de, line_RETURN_TITLE
    ld b, RETURN_TITLE_LENGTH
    call CopyLineToBackground
    ret

InitializeGame:
    ld hl,TILEMAP1
    ld de,line_LEVEL
    ld b,5
    call CopyLineToBackground
    ret

DrawSummaryMoves:
    ; B, C and D hold the tile IDs for hundreds, tens and ones.
    ld a,[moveCount]
    ld bc,0
.hundreds:
    cp 100
    jr c,.tens
    sub 100
    inc b
    jr .hundreds
.tens:
    cp 10
    jr c,.ones
    sub 10
    inc c
    jr .tens
.ones:
    ; Always show three digits. Tile 10 represents zero and tile 0 is blank.
    and a
    jr nz,.saveOnes
    ld a,10
.saveOnes:
    ld d,a
    ld a,b
    and a
    jr nz,.checkTens
    ld b,10
.checkTens:
    ld a,c
    and a
    jr nz,.draw
    ld c,10
.draw:
    ; Overwrite all four tiles to clear the previous count and plus sign.
    call WaitVBlank
    ld hl,END_MAP + 10 * 32 + 8
    ld a,b
    ld [hl+],a
    ld a,c
    ld [hl+],a
    ld a,d
    ld [hl+],a
    ld a,[moveOverflow]
    and a
    jr z,.suffix
    ld a,11
.suffix:
    ld [hl],a
    ret

; --- Level setup and puzzle state ---

ResetLevel1:;back to the start of level1 except the background
    ld a,1
    ld [currentLevel],a
    add a
    ld [boardSize],a
    add a
    ld [cellCount],a
    ld a,3
    ld [emptyIndex],a
    ld a,8 + LEVEL1_X * 8
    ld [originX],a
    ld a,16 + LEVEL1_Y * 8
    ld [originY],a
    ld hl,puzzle
    ld de,level1
    call CopyLevel

    ld hl,TILEMAP1 + 5
    call WaitVBlank
    ld [hl],1
    ld a,LEVEL1_Y * 32 + LEVEL1_X
    ld [puzzleBase],a

    call DrawPuzzle
    ret

ResetLevel2:
    ld a,2
    ld [currentLevel],a
    ld a,3
    ld [boardSize],a
    ld a,9
    ld [cellCount],a
    ld a,8
    ld [emptyIndex],a
    ld a,8 + LEVEL2_X * 8
    ld [originX],a
    ld a,16 + LEVEL2_Y * 8
    ld [originY],a
    ld hl,puzzle
    ld de,level2
    call CopyLevel

    ld hl,TILEMAP1 + 5
    call WaitVBlank
    ld [hl],2
    ld a,LEVEL2_Y * 32 + LEVEL2_X
    ld [puzzleBase],a

    call DrawPuzzle
    ret

ResetLevel3:
    ld a,3
    ld [currentLevel],a

    ld a,4
    ld [boardSize],a
    
    ld a,16
    ld [cellCount],a
    ld a,15
    ld [emptyIndex],a
    ld a,8 + LEVEL3_X * 8
    ld [originX],a
    ld a,16 + LEVEL3_Y * 8
    ld [originY],a
    ld hl,puzzle
    ld de,level3
    call CopyLevel

    ld hl,TILEMAP1 + 5
    call WaitVBlank
    ld [hl],3
    ld a,LEVEL3_Y * 32 + LEVEL3_X
    ld [puzzleBase],a

    call DrawPuzzle
    ret
    
ResetLevel4:
  ld a,4
    ld [currentLevel],a
    ld [boardSize],a
    
    ld a,16
    ld [cellCount],a
    ld a,15
    ld [emptyIndex],a
    ld a,8 + LEVEL3_X * 8
    ld [originX],a
    ld a,16 + LEVEL3_Y * 8
    ld [originY],a
    ld hl,puzzle
    ld de,level4StartBoard
    call CopyLevel

    ld hl,TILEMAP1 + 5
    call WaitVBlank
    ld [hl],4
    ld a,LEVEL3_Y * 32 + LEVEL3_X
    ld [puzzleBase],a

    call DrawPuzzle
    ret

CopyLevel:;hl :location of puzzle or Previous puzzle, de :start of this level

    ld a,[cellCount] 
    ld b,a
.loop:
    ld a,[de]
    inc de
    ld [hl+],a
    dec b
    jr nz,.loop
    ret

CheckSolved:;z if Solved, nz if not Solved 
  ld a,[cellCount]
  dec a
  ld b,a
  ld hl,puzzle
  ld c,1
.loop:
  ld a,[hl+]
  cp a,c
  ret nz
  inc c
  dec b
  jr nz,.loop
  ret

; --- Puzzle cleanup and board edges ---

ClearPuzzleArea:
    call ClearSolved
    ; Clear the largest board area, including all smaller boards.
    ld hl,TILEMAP1 + LEVEL3_Y * 32 + LEVEL3_X
    ld de,32-9
    ld a,0
    ld b,9
    ld c,9
.clearTiles:
    ld [hl+],a
    dec b
    jr nz,.clearTiles
    add hl,de
    ld b,9
    dec c
    jr nz,.clearTiles
    ret

; Call during VBlank. Tile 0 is a space.
ClearSolved:
    ld hl,SOLVED_POSITION
    ld b,6
    ld a,0
.clearText:
    ld [hl+],a
    dec b
    jr nz,.clearText
    ret

DrawBoardEdges: ; Cells share their top and left strokes. Finish the right and bottom.
    ld a,[puzzleBase]
    ld l,a
    ld h,HIGH(TILEMAP1)
    ld a,[boardSize]
    ld b,a
    ld c,a
    add a,a
    add a,l
    ld l,a
    ld de,32
.right:
    ld [hl],EDGE_TILE
    add hl,de
    ld [hl],EDGE_TILE + 1
    add hl,de
    dec b
    jr nz,.right
    ld [hl],EDGE_TILE + 4
.bottom:
    dec hl
    ld [hl],EDGE_TILE + 3
    dec hl
    ld [hl],EDGE_TILE + 2
    dec c
    jr nz,.bottom
    ret

; --- Level 4 generation ---

GenerateRandomLevel4:
    ; Set the board size to 4x4 before calling CheckMove.
    ld a,4
    ld [boardSize],a
    ld a,16
    ld [cellCount],a

    ; 1) Start with the initial layout for level 3.
    ld hl,puzzle
    ld de,level3
    call CopyLevel

    ; 2) The blank starts in the bottom-right corner (index 15).
    ld a,15
    ld [emptyIndex],a

    ; 3) Mix DIV with the move count and use a nonzero fallback seed.
    ld a,[rDIV]
    ld b,a
    ld a,[moveCount]
    xor b
    or a
    jr nz,.seed_ok
    ld a,$5A
.seed_ok
    ld [randState],a

    ; 4) Shuffle the board with 200 random moves.
    ld a,200
    ld [shuffleStepsLeft],a
.shuffle
    call MakeRandomMove
    ld a,[shuffleStepsLeft]
    dec a
    ld [shuffleStepsLeft],a
    jr nz,.shuffle

    ; 5) Move the blank to the bottom-right corner.
    ;    Each button indicates the direction the numbered tile moves.
    ;    Press Left to move the blank right and Up to move it down.
    ld a,5
    ld [shuffleStepsLeft],a
.force_right
    ld a,%00100000          ; Left slides the tile on the right into the blank.
    ld [current],a
    call TryApplyMove
    ld a,[shuffleStepsLeft]
    dec a
    ld [shuffleStepsLeft],a
    jr nz,.force_right

    ld a,5
    ld [shuffleStepsLeft],a
.force_down
    ld a,%01000000          ; Up slides the tile below into the blank.
    ld [current],a
    call TryApplyMove
    ld a,[shuffleStepsLeft]
    dec a
    ld [shuffleStepsLeft],a
    jr nz,.force_down

    ; 6) If the board is solved, cycle the corner tiles with four moves.
    ;    Right, Down, Left, Up leaves the board unsolved with the blank at index 15.
    call CheckSolved
    jr nz,.done
    ld a,%00010000          ; Right
    ld [current],a
    call TryApplyMove
    ld a,%10000000          ; Down
    ld [current],a
    call TryApplyMove
    ld a,%00100000          ; Left
    ld [current],a
    call TryApplyMove
    ld a,%01000000          ; Up
    ld [current],a
    call TryApplyMove
.done
    ld hl,level4StartBoard
    ld de,puzzle
    call CopyLevel
    ret

; Pick a legal move with CheckMove and apply it with SwapTile.
MakeRandomMove:
.pick
    call NextRandomDirection          ; A = 0 (Up), 1 (Down), 2 (Left) or 3 (Right)
    cp 0
    jr z,.up
    cp 1
    jr z,.down
    cp 2
    jr z,.left
    ld a,%00010000              ; Right (bit 4 of current)
    jr .go
.up
    ld a,%01000000              ; Up (bit 6)
    jr .go
.down
    ld a,%10000000              ; Down (bit 7)
    jr .go
.left
    ld a,%00100000              ; Left (bit 5)
.go
    ld [current],a
    call CheckMove                ; Carry set on success, B = source index, C = old blank index
    jr nc,.pick                 ; Retry with another direction if the move is invalid.
    call SwapTile               ; Swap tiles and update emptyIndex.
    ret

; Use an 8-bit LFSR with period 255 to return a direction from 0 to 3.
NextRandomDirection:
    ld a,[randState]
    sla a
    jr nc,.no_xor
    xor $71
.no_xor
    ld [randState],a
    swap a
    and 3
    ret

; --- Number input and movement ---

HandleMoveInput: ; In: current = key mask. Dispatch bits 4-7. Out: Z = 1 if no direction, otherwise jump to Animove.
    ld a, [current]
    and %11110000 ; Mask non-direction bits.
    ret z
;   jp Animove

Animove: ; In: current = direction mask. Check validness, update movement inf and prepare animation move. Out: On success, update puzzle, undoDirection, canUndo and move count.
    call TryApplyMove
    ret nc ; Invalid moves leave the board and undo state unchanged.
    ld a, [current]
    ; Match CheckMove's priority when several buttons are pressed.
    bit 4, a
    jr nz, .undoLeft
    bit 5, a
    jr nz, .undoRight
    bit 6, a
    jr nz, .undoDown
    ld a, UP_BIT ; undoUp
    jr .end
.undoLeft:
    ld a, LEFT_BIT
    jr .end
.undoRight:
    ld a, RIGHT_BIT
    jr .end
.undoDown:
    ld a, DOWN_BIT

.end:
    ld [undoDirection], a
    ld a, 1
    ld [canUndo], a
    call AnimateTileSlide ; B = source index, C = destination index.
    call IncMoves
    ret

TryApplyMove: ; In: current = direction mask. See validness and swap. Out: Success: carry = 1, B = source index, C = destination index. Failure: carry = 0.
    call CheckMove
    ret nc
    call SwapTile
    xor a
    cp 1 ; 0 < 1, so carry = 1 after SwapTile, protects flag.
    ret

CheckMove: ; In: current, emptyIndex, boardSize, cellCount. Check bounds that validness. Out: Valid: carry = 1, B = source index, C = empty index. Invalid: carry = 0.
    ld a, [boardSize] ; N = boardSize
    ld d, a
    ld a, [emptyIndex] ; P = emptyIndex
    ld c, a
.column: ; Compute P mod N by repeated subtraction.
    cp d
    jr c, .ready
    sub d
    jr .column
.ready:
    ld e, a ; E = empty column.
    ld a, [current]
    bit 4, a
    jr nz, .moveRight
    bit 5, a
    jr nz, .moveLeft
    bit 6, a
    jr nz, .moveUp
    bit 7, a
    jr nz, .moveDown
    jr .invalid

.moveRight: ; Source index = P - 1, valid if P mod N != 0.
    ld a, e
    or a
    jp z, .invalid

    ld a, c
    dec a
    ld b, a
    jp .valid

.moveLeft: ; Source = P + 1 if P mod N != N - 1.
    ld a, e
    inc a
    cp d
    jp nc, .invalid

    ld a, c
    inc a
    ld b, a
    jp .valid

.moveUp: ; Source = P + N if P < N*N - N.
    ld a, [cellCount]
    sub d
    cp c
    jp c, .invalid
    jp z, .invalid

    ld a, c
    add a, d
    ld b, a
    jr .valid

.moveDown: ; Source = P - N if P >= N.
    ld a, c
    cp d
    jr c, .invalid

    ld a, c
    sub a, d
    ld b, a
;   jr .valid
.valid: ; carry = 1.
    xor a
    cp 1
    ret
.invalid: ; carry = 0.
    and a
    ret

SwapTile: ; In: B = source index, C = empty index. Move puzzle[B] to puzzle[C]. Out: puzzle[B] = 0, emptyIndex = B, BC unchanged.
    ld hl, puzzle
    ld d, 0
    ld e, b
    add hl, de ; HL = puzzle + B
    push hl
    ld hl, puzzle
    ld e, c
    add hl, de ; HL = puzzle + C
    pop de ; DE = source address, HL = destination address.
    ld a, [de]
    ld [hl], a
    xor a
    ld [de], a
    ld a, b
    ld [emptyIndex], a
    ret

; --- Puzzle rendering ---

DrawPuzzle: ; In: puzzle, boardSize, puzzleBase. Draw the board and cells. Out: TILEMAP1 updated, B = C = 0.
    call DrawBoardEdges
    ld de, puzzle
    ld hl, TILEMAP1
    ld a, [puzzleBase]
    ld b, 0
    ld c, a
    add hl, bc
    ld a, [boardSize]
    ld c, a
    ld b, a ; B = rows left, C = cells left in this row.
; DE = address of the current puzzle value in WRAM
; HL = address of the current cell in the VRAM tile map    
    call WaitVBlank
.line:
    push hl ; Save the start of this puzzle row
.cell:
    push hl
    ld a, [de]
    inc de
    push de
    call DrawCellAtHL ; A = puzzle value, HL = top-left tile address.
    pop de
    pop hl
    inc hl
    inc hl ; Advance two tile columns.
    dec c
    jr nz, .cell
    pop hl ; Restore the row start before advancing
    dec b
    ret z
    ld a, [boardSize]
    ld c, a
    push de
    ld de, TILEMAP_WIDTH * 2 ; Each puzzle row spans two 32-tile rows.
    add hl, de
    pop de
    jr .line

DrawPuzzleCell: ; In: B = cell index. Redraw one cell during VBlank. Out: B = cell value, C = board width, HL = bottom-right tile address.
    ld hl, puzzle
    ld d, 0
    ld e, b
    add hl, de
    ld a, [hl]
    ld b, a ; B = puzzle value.
    ld a, [boardSize]
    ld c, a ; C = board width.
    ld a, [puzzleBase]
    ld l, a
    ld h, HIGH(TILEMAP1) ; HL = TILEMAP1 + puzzleBase
    ld a, e ; A = original cell index.
    ld de, TILEMAP_WIDTH * 2
    ; Address = TILEMAP1 + puzzleBase + 64 * row + 2 * column.
.row: ; Add 64 per complete row.
    cp c
    jr c, .col
    sub c
    add hl, de
    jr .row
.col: ; A = column index.
    add a, a
    ld e, a
    add hl, de
    ld a, b
    call DrawCellAtHL ; A = puzzle value, HL = target address.
    ret

DrawCellAtHL: ; In: A = cell value, HL = top-left tile address. Write a 2x2 block. Out: A = last tile ID, HL = bottom-right tile address, DE = 31, BC unchanged.
    ; First tile ID = PUZZLE_TOP + 4 * puzzle value.
    add a, a
    add a, a
    add a, PUZZLE_TOP

    ; Tile offsets: 0, 1 on top and 2, 3 below.
    ld [hl+], a
    inc a
    ld [hl], a
    ld de, TILEMAP_WIDTH - 1
    add hl, de
    inc a
    ld [hl+], a
    inc a
    ld [hl], a
    ret

; --- Sliding animation ---

AnimateTileSlide: ; In: B = source index, C = destination index, current = direction mask. Slide four sprites. Out: Destination redrawn, sprites hidden, B = cell value, C = board width.
    call WaitVBlank
    push bc
    
    ld hl, puzzle
    ld d, 0
    ld e, c
    add hl, de
    ld a, [hl]
    add a, a
    add a, a
    add a, PUZZLE_TOP
    ld e, a ; E = first sprite tile ID = PUZZLE_TOP + 4 * puzzle[C].

    ld a, [boardSize]
    ld c, a ; C = board width N.
    ld a, [originY]
    ld d, a
    ld a, b
    ; X = originX + 16 * (B mod N), Y = originY + 16 * floor(B / N).
.row: ; D accumulates the Y coordinate.
    cp c
    jr c,.col
    ld h, a ; Save the remaining index while updating Y.
    ld a, d
    add a, CELL_SIZE_PX
    ld d, a
    ld a, h
    sub c
    jr .row
.col: ; A = source column.
    add a, a
    add a, a
    add a, a
    add a, a
    ld c, a
    ld a, [originX]
    add a, c
    ld c, a ; C = X, D = Y.
    ld hl, STARTOF(OAM)
    ; Write two rows of two sprites. Preserve each attribute byte.
REPT 2
    ld a, d
    ld [hl+], a
    ld a, c
    ld [hl+], a
    ld a, e
    ld [hl+], a
    inc e
    inc hl

    ld a, d
    ld [hl+], a
    ld a, c
    add a, TILE_WIDTH
    ld [hl+], a
    ld a, e
    ld [hl+], a
    inc e
    inc hl

    ld a, d
    add a, TILE_HEIGHT
    ld d, a
ENDR
    call DrawPuzzleCell ; B still holds the source index.
    ld a,[current]
    bit 4,a
    jp nz,.moveRight
    bit 5,a
    jp nz,.moveLeft
    bit 6,a
    jp nz,.moveUp
    bit 7,a
    jp nz,.moveDown
.finish: ; Hide all four sprites by clearing their OAM Y coordinates.
    xor a
    ld hl,STARTOF(OAM)
REPT 4
    ld [hl],a
    inc hl
    inc hl
    inc hl
    inc hl
ENDR
    pop bc ; Restore the original indices.
    ld b,c

    jp DrawPuzzleCell ; Draw the destination and return to Animove.

    ret
.moveRight:
    ld d, SLIDE_STEP_DISTANCE
    ld e, SLIDE_AXIS_CHOOSE_X
    jr .startMove
.moveLeft:
    ld d, -SLIDE_STEP_DISTANCE
    ld e, SLIDE_AXIS_CHOOSE_X
    jr .startMove
.moveUp:
    ld d, -SLIDE_STEP_DISTANCE
    ld e, SLIDE_AXIS_CHOOSE_Y
    jr .startMove
.moveDown:
    ld d, SLIDE_STEP_DISTANCE
    ld e, SLIDE_AXIS_CHOOSE_Y
.startMove:
    ld c, SLIDE_STEPS ; Move one cell.
.moveLoop: ; C = num of steps left, D = signed pixel step, E = axis.
    ld a,[rLY]
    cp LY_VBLANK
    jr nc,.moveLoop ; Wait for the current VBlank to end.
    call WaitVBlank ; Advance once per frame.
    ld hl,STARTOF(OAM)
    ld a,e
    or a
    jr z,.update ; E = 0 selects Y.
    inc hl ; E = 1 selects X.
.update: ; Update the same coordinate in all four OAM entries.
REPT 4
    ld a,[hl]
    add a,d
    ld [hl+],a
    inc hl
    inc hl
    inc hl
ENDR
    dec c
    jr nz,.moveLoop
    jp .finish

UndoMove: ; In: canUndo, undoDirection. Replay the inverse move if allowed. Out: On success, restore the board and clear canUndo.
    ld a, [canUndo]
    or a
    ret z
    ld a, [undoDirection]
    ld [current], a
    call Animove ; Replay the saved direction through the normal slide routine.
    xor a
    ld [canUndo], a
    call DecMoves ; Offset the increment in Animove.
    ret

IncMoves: ; In: moveCount, moveOverflow. Count a valid move. Out: At most 255 moves stored, moveOverflow = 1 above 255.
    ld a, [moveOverflow]
    and a
    ret nz
    ld a, [moveCount]
    inc a
    jr z, .overflow
    ld [moveCount], a
    ret
.overflow:
    ld a, 1
    ld [moveOverflow], a
    ret

DecMoves: ; In: moveCount, moveOverflow. Dec the stepcount during undo. Out: Subtract one from moveCount only if moveOverflow = 0.
    ld a, [moveOverflow]
    and a
    ret nz
    ld a, [moveCount]
    dec a
    ld [moveCount], a
    ret

ResetOAM:
; Clear 40 hardware sprites starting at HL. OAM
    ld b, 40 * 4
    ld a, 0
.loop:
    ld [hl+], a
    dec b
    jr nz, .loop
    ret

; --- Background and tile transfers ---

ResetBackground:;hl: TILEMAP0 or TILEMAP1
    ld bc, 32 * 32
.loop:
    ld a, 0
    ld [hl+], a
    dec bc
    ld a, b
    or c
    jr nz, .loop
    ret

CopyLineToBackground:;de: the line need to be copy  hl:the position in the background ;b the size of the line
.loop
  ld a,[de]
  ld[hl+],a
  inc de
  dec b
  jr nz,.loop
  ret

CopyTilesToVRAM:
    ld de, Tiles
    ld hl, STARTOF(VRAM)
    ld bc, TilesEnd - Tiles
.copy:
    ld a, [de]
    inc de
    ld [hl+], a
    ld [hl+], a
    dec bc
    ld a, b
    or c
    jr nz, .copy
    ld de, PuzzleTiles
    ld bc, TilesEnd - PuzzleTiles
    ret



SwitchBackground:
    ldh a,[rLCDC]
    xor  %00001000
    ldh [rLCDC],a
    ret

; --- Display timing and input ---

WaitVBlank:
    ld a, [rLY]
    cp 144
    jr nz, WaitVBlank
    ret

readKeys:
  ld    a,$20
  ldh   [rP1],a   
  ldh   a,[rP1] :: ldh a,[rP1]
  cpl
  and   $0F         ; lower nibble has down, up, left, right
  swap	a           ; becomes high nibble
  ld	b,a
  ld    a,$10
  ldh   [rP1],a
  ldh   a,[rP1] :: ldh a,[rP1] :: ldh a,[rP1]
  ldh   a,[rP1] :: ldh a,[rP1] :: ldh a,[rP1]
  cpl
  and   $0F         ; lower nibble has start, select, B, A
  or    b
  ld    b,a

  ld    a,[previous]  ; load previous state
  xor   b	      ; result will be 0 if it's the same as current read
  and   b	      ; keep buttons that were pressed during this read only
  ld    [current],a   ; store result in "current" variable and c register
  ld    c,a
  ld    a,b           ; current state will be previous in next read
  ld    [previous],a

  ld    a,$30         ; reset rP1
  ldh   [rP1],a
  ret

SECTION "Data", ROM0
Tiles:
    DB $00,$00,$00,$00,$00,$00,$00,$00 ; null
    DB $00,$18,$38,$18,$18,$18,$3C,$00 ; 1
    DB $00,$3C,$4E,$0E,$3C,$70,$7E,$00 ; 2
    DB $00,$7C,$0E,$3C,$0E,$0E,$7C,$00 ; 3
    DB $00,$3C,$6C,$4C,$4E,$7E,$0C,$00 ; 4
    DB $00,$7C,$60,$7C,$0E,$4E,$3C,$00 ; 5
    DB $00,$3C,$60,$7C,$66,$66,$3C,$00 ; 6
    DB $00,$7E,$06,$0C,$18,$38,$38,$00 ; 7
    DB $00,$3C,$4E,$3C,$4E,$4E,$3C,$00 ; 8
    DB $00,$3C,$4E,$4E,$3E,$0E,$3C,$00 ; 9
    DB $00,$3C,$66,$66,$66,$66,$3C,$00 ; 0
    DB $00,$18,$18,$7E,$7E,$18,$18,$00 ; +
    DB $3C,$66,$C3,$C3,$FF,$C3,$C3,$00 ; A
    DB $FC,$66,$66,$7C,$66,$66,$FC,$00 ; B
    DB $3C,$66,$C0,$C0,$C0,$66,$3C,$00 ; C
    DB $F8,$6C,$66,$66,$66,$6C,$F8,$00 ; D
    DB $FE,$60,$60,$7C,$60,$60,$FE,$00 ; E
    DB $FE,$60,$60,$7C,$60,$60,$60,$00 ; F
    DB $3C,$66,$C0,$CE,$C6,$66,$3C,$00 ; G
    DB $C3,$C3,$C3,$FF,$C3,$C3,$C3,$00 ; H
    DB $3C,$18,$18,$18,$18,$18,$3C,$00 ; I
    DB $1E,$0C,$0C,$0C,$CC,$CC,$78,$00 ; J
    DB $C6,$CC,$D8,$F0,$D8,$CC,$C6,$00 ; K
    DB $60,$60,$60,$60,$60,$60,$FE,$00 ; L
    DB $C3,$E7,$FF,$DB,$C3,$C3,$C3,$00 ; M
    DB $C3,$E3,$F3,$DB,$CF,$C7,$C3,$00 ; N
    DB $3C,$66,$C3,$C3,$C3,$66,$3C,$00 ; O
    DB $FC,$66,$66,$7C,$60,$60,$60,$00 ; P
    DB $3C,$66,$C3,$C3,$CB,$66,$3D,$00 ; Q
    DB $FC,$66,$66,$7C,$6C,$66,$63,$00 ; R
    DB $3C,$66,$60,$3C,$06,$66,$3C,$00 ; S
    DB $FF,$18,$18,$18,$18,$18,$18,$00 ; T
    DB $C3,$C3,$C3,$C3,$C3,$66,$3C,$00 ; U
    DB $C3,$C3,$C3,$C3,$66,$66,$3C,$00 ; V
    DB $C3,$C3,$C3,$DB,$FF,$E7,$C3,$00 ; W
    DB $C3,$66,$3C,$18,$3C,$66,$C3,$00 ; X
    DB $C3,$66,$3C,$18,$18,$18,$18,$00 ; Y
    DB $FF,$06,$0C,$18,$30,$60,$FF,$00 ; Z

PuzzleTiles:
    ; 0
    DB $00,$00,$00,$00,$00,$00,$00,$00
    DB $00,$00,$00,$00,$00,$00,$00,$00
    DB $00,$00,$00,$00,$00,$00,$00,$00
    DB $00,$00,$00,$00,$00,$00,$00,$00
    ; 1
    DB $7F,$FF,$FF,$FF,$F8,$FE,$FE,$FE
    DB $FC,$FE,$FE,$FE,$7E,$7E,$7E,$7E
    DB $FE,$FE,$F8,$FF,$FF,$FF,$7F,$00
    DB $7E,$7E,$3E,$FE,$FE,$FE,$FC,$00
    ; 2
    DB $7F,$FF,$FF,$FF,$F8,$FF,$FF,$FE
    DB $FC,$FE,$FE,$FE,$7E,$3E,$3E,$7E
    DB $FC,$F9,$F8,$FF,$FF,$FF,$7F,$00
    DB $FE,$FE,$3E,$FE,$FE,$FE,$FC,$00
    ; 3
    DB $7F,$FF,$FF,$FF,$F8,$FF,$FF,$FC
    DB $FC,$FE,$FE,$FE,$7E,$3E,$3E,$7E
    DB $FF,$FF,$F8,$FF,$FF,$FF,$7F,$00
    DB $3E,$3E,$7E,$FE,$FE,$FE,$FC,$00
    ; 4
    DB $7F,$FF,$FF,$FF,$FE,$FC,$F9,$FB
    DB $FC,$FE,$FE,$FE,$7E,$7E,$7E,$7E
    DB $F0,$FF,$FF,$FF,$FF,$FF,$7F,$00
    DB $1E,$7E,$7E,$FE,$FE,$FE,$FC,$00
    ; 5
    DB $7F,$FF,$FF,$FF,$F8,$F9,$F8,$FF
    DB $FC,$FE,$FE,$FE,$3E,$FE,$7E,$3E
    DB $FF,$FF,$F8,$FF,$FF,$FF,$7F,$00
    DB $3E,$3E,$7E,$FE,$FE,$FE,$FC,$00
    ; 6
    DB $7F,$FF,$FF,$FF,$FC,$F9,$F8,$F9
    DB $FC,$FE,$FE,$FE,$3E,$FE,$7E,$3E
    DB $F9,$F9,$FC,$FF,$FF,$FF,$7F,$00
    DB $BE,$3E,$7E,$FE,$FE,$FE,$FC,$00
    ; 7
    DB $7F,$FF,$FF,$FF,$F8,$FF,$FF,$FE
    DB $FC,$FE,$FE,$FE,$3E,$3E,$7E,$7E
    DB $FE,$FC,$FC,$FF,$FF,$FF,$7F,$00
    DB $7E,$FE,$FE,$FE,$FE,$FE,$FC,$00
    ; 8
    DB $7F,$FF,$FF,$FF,$FC,$F9,$F9,$FC
    DB $FC,$FE,$FE,$FE,$7E,$3E,$3E,$7E
    DB $F9,$F9,$F8,$FF,$FF,$FF,$7F,$00
    DB $3E,$3E,$3E,$FE,$FE,$FE,$FC,$00
    ; 9
    DB $7F,$FF,$FF,$FF,$FC,$F9,$FB,$F9
    DB $FC,$FE,$FE,$FE,$7E,$3E,$3E,$3E
    DB $F8,$FF,$F8,$FF,$FF,$FF,$7F,$00
    DB $3E,$3E,$7E,$FE,$FE,$FE,$FC,$00
    ; 10
    DB $7F,$FF,$FF,$FF,$C3,$F3,$F3,$F3
    DB $FC,$FE,$FE,$FE,$8E,$26,$76,$76
    DB $F3,$F3,$C1,$FF,$FF,$FF,$7F,$00
    DB $76,$26,$8E,$FE,$FE,$FE,$FC,$00
    ; 11
    DB $7F,$FF,$FF,$FF,$C3,$F3,$F3,$F3
    DB $FC,$FE,$FE,$FE,$0E,$CE,$CE,$CE
    DB $F3,$F3,$C1,$FF,$FF,$FF,$7F,$00
    DB $CE,$CE,$06,$FE,$FE,$FE,$FC,$00
    ; 12
    DB $7F,$FF,$FF,$FF,$C3,$F3,$F3,$F3
    DB $FC,$FE,$FE,$FE,$0E,$E6,$E6,$CE
    DB $F3,$F3,$C1,$FF,$FF,$FF,$7F,$00
    DB $9E,$3E,$06,$FE,$FE,$FE,$FC,$00
    ; 13
    DB $7F,$FF,$FF,$FF,$C3,$F3,$F3,$F3
    DB $FC,$FE,$FE,$FE,$0E,$E6,$E6,$8E
    DB $F3,$F3,$C1,$FF,$FF,$FF,$7F,$00
    DB $E6,$E6,$0E,$FE,$FE,$FE,$FC,$00
    ; 14
    DB $7F,$FF,$FF,$FF,$87,$E7,$E7,$E7
    DB $FC,$FE,$FE,$FE,$CE,$8E,$2E,$6E
    DB $E6,$E7,$83,$FF,$FF,$FF,$7F,$00
    DB $02,$EE,$EE,$FE,$FE,$FE,$FC,$00
    ; 15
    DB $7F,$FF,$FF,$FF,$C3,$F3,$F3,$F3
    DB $FC,$FE,$FE,$FE,$06,$3E,$0E,$E6
    DB $F3,$F3,$C1,$FF,$FF,$FF,$7F,$00
    DB $E6,$E6,$0E,$FE,$FE,$FE,$FC,$00



BoardEdges:
    DB $00,$00,$00,$00,$00,$00,$00,$00
    DB $00,$00,$00,$00,$00,$00,$00,$00
    DB $00,$00,$00,$00,$00,$00,$00,$00
    DB $00,$00,$00,$00,$00,$00,$00,$00
    DB $00,$00,$00,$00,$00,$00,$00,$00

TilesEnd:



SECTION "Titles",ROM0
    title1: DB "SLIDING"
    title2: DB "PUZZLE "
    level1: DB 2,3,1,0
    level2: DB 2,6,5,1,3,8,4,7,0
    level3: DB 2,6,4,8,1,3,12,11,5,7,10,15,9,13,14,0
    line_LEVEL: DB "LEVEL"
    line_PRESS_START: DB "PRESS  START"
    line_UNDO: DB "UNDO"
    line_SOLVED: DB "SOLVED"
    line_ALL_CLEAR: DB "ALL LEVELS CLEAR"
    line_SUMMARY_MOVES: DB "TOTAL MOVES"
    line_RETURN_TITLE: DB "START TO TITLE"

SECTION "Variables", WRAM0
    previous: DS 1
    current: DS 1
    boardSize: DS 1
    cellCount: DS 1
    currentLevel: DS 1
    moveCount: DS 1
    moveOverflow: DS 1 ; 1 for overflow, 0 for not overflow
    puzzle: DS 16
    originX: DS 1
    originY: DS 1
    undoDirection: DS 1 
    canUndo: DS 1; 0 for cannot undo, 1 for can undo
    puzzleBase: DS 1 ; Tile offset from TILEMAP1 to the top-left of the board
    
    level4StartBoard:DS 16
    emptyIndex: DS 1
    randState: DS 1
    shuffleStepsLeft: DS 1

