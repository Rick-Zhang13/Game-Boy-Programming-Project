INCLUDE "hardware.inc"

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
    ld [previous],a
    ld [current],a
    call ResetMoves

    ; BG: 0 light gray, 1 white, 2 dark gray, 3 black.
    ; OBJ: 0 transparent. Numbered pieces use only 1, 2 and 3.
    ld a, %11100001
    ld [rBGP], a
    ld [rOBP0], a

    call   CopyTilesToVRAM
    ld     hl, STARTOF(OAM)
    call   ResetOAM
    ld     hl, shadowOAM
    call   ResetOAM
    ld hl,TILEMAP0
    call ResetBackground
    call InitializeTitle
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
    ld [level],a
    call WaitVBlank
    call SwitchBackground
    jr InitLevel

InitLevel:
    call WaitVBlank
    call ResetPuzzle

    ld a, [level]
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
    jp nz,ChangeToTitle

    ld a,c
    bit 1,a
    jp nz,InitLevel

    call UpdatePlayer
    jr c,.ChangeToSolved

    call WaitVBlank
    jr PlayingLoop


DEF SOLVED_POSITION EQU TILEMAP1 + 32 * 3 + 7
DEF SOLVED_LENGTH EQU 6

.ChangeToSolved:
  call WaitVBlank
  ld hl,SOLVED_POSITION
  ld de,line_SOLVED
  ld b,SOLVED_LENGTH
  call CopyLineToBackground
  jp SolvedLoop


SolvedLoop:
    call readKeys
    ld a,c
    bit 3,a
    jp nz,ChangeToTitle

    ld a,c
    bit 0,a
    jp nz,.nextLevel

    ld a,c
    bit 1,a
    jp nz,InitLevel

    call WaitVBlank
    jr SolvedLoop
.nextLevel:

    ld a,[level]
    inc a
    ld [level],a
    cp 5
    jp z,.ChangeToEnd
    cp 4
    call z,GenerateRandomLevel4
    jp InitLevel
.ChangeToEnd:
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
    call ResetMoves
    ld [rSCY],a
    jp TitleLoop
ChangeToTitle:
  ld a,0
    call ResetMoves
  call WaitVBlank
  call SwitchBackground
  call ResetPuzzle
  jp TitleLoop

SECTION "Functions", ROM0


InitializeGame:
    ld hl,TILEMAP1
    ld de,line_LEVEL
    ld b,5
    call CopyLineToBackground
    ret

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

CheckSolved:;z if Solved, nz if not Solved
  ld a,[number]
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

; The visible screen is 20 x 18 tiles. Each puzzle piece occupies 2 x 2 tiles.
DEF LEVEL1_X EQU 10 - 2
DEF LEVEL1_Y EQU 9 - 2
DEF LEVEL2_X EQU 10 - 3
DEF LEVEL2_Y EQU 9 - 3
DEF LEVEL3_X EQU 10 - 4
DEF LEVEL3_Y EQU 9 - 4

ResetLevel1:;back to the start of level1 except the background
    ld a,1
    ld [level],a
    add a
    ld [size],a
    add a
    ld [number],a
    ld a,8 + LEVEL1_X * 8
    ld [Xposition],a
    ld a,16 + LEVEL1_Y * 8
    ld [Yposition],a
    ld hl,puzzle
    ld de,level1
    call CopyLevel

    ld hl,TILEMAP1 + 5
    call WaitVBlank
    ld [hl],1
    ld hl,TILEMAP1 + LEVEL1_Y * 32 + LEVEL1_X
    ld de,puzzle
    call DrawPuzzle
    ret

ResetLevel2:
    ld a,2
    ld [level],a
    ld a,3
    ld [size],a
    ld a,9
    ld [number],a
    ld a,8 + LEVEL2_X * 8
    ld [Xposition],a
    ld a,16 + LEVEL2_Y * 8
    ld [Yposition],a
    ld hl,puzzle
    ld de,level2
    call CopyLevel

    ld hl,TILEMAP1 + 5
    call WaitVBlank
    ld [hl],2
    ld hl,TILEMAP1 + LEVEL2_Y * 32 + LEVEL2_X
    ld de,puzzle
    call DrawPuzzle
    ret

ResetLevel3:
    ld a,3
    ld [level],a

    ld a,4
    ld [size],a

    ld a,16
    ld [number],a
    ld a,8 + LEVEL3_X * 8
    ld [Xposition],a
    ld a,16 + LEVEL3_Y * 8
    ld [Yposition],a
    ld hl,puzzle
    ld de,level3
    call CopyLevel

    ld hl,TILEMAP1 + 5
    call WaitVBlank
    ld [hl],3
    ld hl,TILEMAP1 + LEVEL3_Y * 32 + LEVEL3_X
    ld de,puzzle
    call DrawPuzzle
    ret

ResetLevel4:
  ld a,4
    ld [level],a
    ld [size],a

    ld a,16
    ld [number],a
    ld a,8 + LEVEL3_X * 8
    ld [Xposition],a
    ld a,16 + LEVEL3_Y * 8
    ld [Yposition],a
    ld hl,puzzle
    ld de,level4
    call CopyLevel

    ld hl,TILEMAP1 + 5
    call WaitVBlank
    ld [hl],4
    ld hl,TILEMAP1 + LEVEL3_Y * 32 + LEVEL3_X
    ld de,puzzle
    call DrawPuzzle
    ret

; Call during VBlank. HL = top-left tile, DE = puzzle data.
; [size] is the number of pieces per row and column (2 to 4).
DrawPuzzle:
    ld a,l
    ld [boardOrigin],a
    ld a,h
    ld [boardOrigin+1],a
    ld a,[size]
.loop:
    push af                 ; Remaining puzzle rows

    push de                 ; Both halves read the same pieces
    ld a,[size]
    ld c,a
    ld b,PUZZLE_TOP
    call ResetLineToBackground
    pop de
    call .nextLine

    ld a,[size]
    ld c,a
    ld b,PUZZLE_BOTTOM
    call ResetLineToBackground
    call .nextLine

    pop af
    dec a
    jp z,FindEmpty
    ; 每次 VBlank 最多画两行拼图。
    cp 2
    jr nz,.loop
    call WaitVBlank
    ld a,2
    jr .loop

.nextLine:
    ; Skip the remaining tiles in this 32-tile background row.
    ld a,[size]
    add a
    ld c,a
    ld a,32
    sub c
    ld c,a
    ld b,0
    add hl,bc
    ret

GenerateRandomLevel4:
    ld a,16
    ld [number],a
    ; 1) 先用终局（solved4 就是 1..15,0）填满 puzzle
    ld hl,puzzle
    ld de,solved4
    call CopyLevel

    ; 2) 找到空格位置
    call FindEmpty

    ; 3) 用 DIV 和已走步数混合做种子；若恰好是 0，给个非零初值
    ld a,[rDIV]
    ld b,a
    ld a,[moves]
    xor b
    or a
    jr nz,.seed_ok
    ld a,$5A
.seed_ok
    ld [randState],a

    ; 4) 先乱走 200 步
    ld a,200
    ld [randSteps],a
.shuffle
    call RandomStep
    ld a,[randSteps]
    dec a
    ld [randSteps],a
    jr nz,.shuffle

    ; 5) 一直走到：空格回到右下角(15) 且 不是终局
.finish
    ld a,[emptyPos]
    cp 15
    jr nz,.more
    call IsSolved
    jr nz,.done             ; 不是终局 → 可以收工
.more
    call RandomStep
    jr .finish
.done
    ld hl,level4
    ld de,puzzle
    call CopyLevel
    ret

; 在 puzzle[0..15] 里找值 0 的下标，存到 emptyPos
FindEmpty:
    ld hl,puzzle
    ld c,0
.loop
    ld a,[hl]
    or a
    jr z,.found
    inc hl
    inc c
    ld a,c
    cp 16
    jr nz,.loop
    ld c,15
.found
    ld a,c
    ld [emptyPos],a
    ret

; 随机做一步合法滑动（空格和相邻块交换）
RandomStep:
    ld a,[emptyPos]
    ld c,a
.pick
    call NextDirection
    cp 0
    jr z,.up
    cp 1
    jr z,.down
    cp 2
    jr z,.left
    ; 右
    ld a,c
    and 3
    cp 3
    jr z,.pick
    ld a,c
    inc a
    jr .have_src
.up
    ld a,c
    cp 4
    jr c,.pick
    sub 4
    jr .have_src
.down
    ld a,c
    cp 12
    jr nc,.pick
    add 4
    jr .have_src
.left
    ld a,c
    and 3
    jr z,.pick
    ld a,c
    dec a
.have_src
    ld b,a                  ; B = 要滑进空格的块的下标

    ; DE = &puzzle[src]
    ld hl,puzzle
    ld a,b
    add a,l
    ld l,a
    ld a,h
    adc a,0
    ld h,a
    ld d,h
    ld e,l

    ; HL = &puzzle[empty]
    ld hl,puzzle
    ld a,c
    add a,l
    ld l,a
    ld a,h
    adc a,0
    ld h,a

    ; 交换
    ld a,[de]
    ld [hl],a
    ld a,0
    ld [de],a
    ld a,b
    ld [emptyPos],a
    ret

; 8 位 LFSR（周期 255），返回 0..3 的方向
NextDirection:
    ld a,[randState]
    sla a
    jr nc,.no_xor
    xor $71
.no_xor
    ld [randState],a
    swap a
    and 3
    ret

; 终局判定；是终局时返回 Z=1
IsSolved:
    ld hl,puzzle
    ld d,1
.loop
    ld a,[hl+]
    cp d
    ret nz
    inc d
    ld a,d
    cp 16
    jr nz,.loop
    ld a,[hl]
    or a
    ret


UpdatePlayer:
    ; current 只包含刚按下的键，一次最多处理一个方向
    ld a,[current]
    and $F0
    ret z
    jp TryMove

TryMove:
    ; C = 旧空格下标 P，D = 边长 N，E = 空格列号
    ; B = 数字块的来源下标
    ld a,[size]
    ld d,a
    ld a,[emptyPos]
    ld c,a
.column:
    cp d
    jr c,.ready
    sub d
    jr .column
.ready:
    ld e,a              ; P % N，兼容 2、3、4 列
    ld a,[current]
    bit 4,a
    jr nz,.moveRight
    bit 5,a
    jr nz,.moveLeft
    bit 6,a
    jr nz,.moveUp
    bit 7,a
    jr nz,.moveDown
    ret

    ; 方向表示数字块的移动方向。非法移动返回 Carry=0。
.moveRight:
    ld a,e
    or a
    ret z
    ld a,c
    dec a
    jr .swap
.moveLeft:
    ld a,e
    inc a
    cp d
    ret nc
    ld a,c
    inc a
    jr .swap
.moveUp:
    ld a,[number]
    sub d
    cp c
    jr c,.invalid
    ret z
    ld a,c
    add d
    jr .swap
.moveDown:
    ld a,c
    sub d
    jr c,.invalid
.swap:
    ld b,a
    ld hl,puzzle
    ld d,0
    ld e,b
    add hl,de
    push hl
    ld hl,puzzle
    ld e,c
    add hl,de
    pop de
    ld a,[de]
    ld [hl],a
    ld h,a              ; 暂存待移动的数字
    xor a
    ld [de],a
    ld a,b
    ld [emptyPos],a

    ld a,h
    call Animation
    call CountMove
    call CheckSolved
    jr nz,.invalid
    scf
    ret
.invalid:
    and a
    ret

; A = 格子下标。使用本关整盘绘制时保存的背景起点。
DrawPuzzleCell:
    ld hl,puzzle
    ld d,0
    ld e,a
    add hl,de
    ld a,[hl]
    add a,a
    add a,a
    add a,PUZZLE_TOP
    ld b,a              ; 左上角 Tile ID
    ld a,[size]
    ld c,a
    ld a,[boardOrigin]
    ld l,a
    ld a,[boardOrigin+1]
    ld h,a
    ld a,e
    ld de,64
.row:
    cp c
    jr c,.col
    sub c
    add hl,de
    jr .row
.col:
    add a,a
    ld e,a
    add hl,de
    ld a,b
    ld [hl+],a
    inc a
    ld [hl],a
    ld de,31
    add hl,de
    inc a
    ld [hl+],a
    inc a
    ld [hl],a
    ret

; 从 B 滑到 C，A 为数字。棋盘数据已交换，背景尚未改变。
; 每帧移动 2 像素，第 8 帧由背景接替精灵。
DEF SLIDE_STEP EQU 2
ASSERT 16 % SLIDE_STEP == 0 && SLIDE_STEP < 16

Animation:
    push bc
    call PrepareSprites
    pop bc
    push bc
    call WaitVBlank
    ld a,b
    call DrawPuzzleCell     ; 清除来源格，与首帧精灵同时显示
    pop bc
    push bc

    ; C-B 为 ±1 时改 X，为 ±size 时改 Y。
    ld a,c
    sub b
    ld hl,shadowOAM
    cp 1
    jr z,.horizontal
    cp -1
    jr nz,.axisReady
.horizontal:
    inc hl
.axisReady:
    ld c,SLIDE_STEP
    bit 7,a
    jr z,.forward
    ld c,-SLIDE_STEP
.forward:
    ld b,16 / SLIDE_STEP - 1
.frame:
    push hl
    REPT 4
        ld a,[hl]
        add c
        ld [hl+],a
        inc hl
        inc hl
        inc hl
    ENDR
    push bc
    call CopyShadowOAMtoOAM
    call WaitVBlank
    pop bc
    pop hl
    dec b
    jr nz,.frame

    ; 到达终点时，在同一个 VBlank 内隐藏精灵并更新背景。
    xor a
    FOR objIndex, 4
        ld [shadowOAM + objIndex * 4],a
    ENDR
    call CopyShadowOAMtoOAM
    pop bc
    ld a,c
    jp DrawPuzzleCell

; 使用关卡初始化好的 OAM 原点，四个 8×8 精灵拼成一个数字块。
PrepareSprites:
    add a,a
    add a,a
    add a,PUZZLE_TOP
    ld e,a
    ld a,[size]
    ld c,a
    ld a,[Yposition]
    ld d,a
    ld a,b
.row:
    cp c
    jr c,.col
    sub c
    ld b,a
    ld a,d
    add 16
    ld d,a
    ld a,b
    jr .row
.col:
    swap a                  ; 列号 0..3 乘 16
    ld c,a
    ld a,[Xposition]
    add c
    ld c,a

    ld hl,shadowOAM
    FOR part, 4
        ld a,d
        IF part >= 2
            add 8
        ENDC
        ld [hl+],a
        ld a,c
        IF part & 1
            add 8
        ENDC
        ld [hl+],a
        ld a,e
        ld [hl+],a
        inc e
        xor a
        ld [hl+],a
    ENDR
    ret

ResetLineToBackground:
    ; B = PUZZLE_TOP or PUZZLE_BOTTOM
    ; C = size of the map
    ; DE = location of the map
    ; HL = the place in the background

.loop:
    ld a,[de]
    inc de

    add a
    add a
    add b

    ld [hl+],a

    inc a
    ld [hl+],a

    dec c
    jr nz,.loop

    ret

; 从第 16 行开始显示结算页，底部两行回绕到标题页顶部的空白区。
DEF END_SCROLL_Y EQU 16 * 8
DEF END_MAP EQU TILEMAP0 + 32 * (END_SCROLL_Y / 8)

ResetMoves:
    xor a
    ld hl,moves
    REPT 5
        ld [hl+],a
    ENDR
    ret

CountMove:
    ld hl,moves
    ld b,5
.loop:
    inc [hl]
    ld a,[hl]
    cp 10
    ret c
    xor a
    ld [hl+],a
    dec b
    jr nz,.loop
    ret

DrawSummaryMoves:
    call WaitVBlank
    ld hl,END_MAP + 10 * 32 + 7
    ld de,moves+4
    ld b,5
    ld c,0              ; 前导空白，遇到首个非零数字后改为数字 0
.loop:
    ld a,b
    cp 1
    jr nz,.digit
    ld c,10
.digit:
    ld a,[de]
    dec de
    and a
    jr z,.zero
    ld c,10
    jr .write
.zero:
    ld a,c
.write:
    ld [hl+],a
    dec b
    jr nz,.loop
    ret

InitializeTitle:
    ld hl, TILEMAP0
    call ResetBackground
    ld hl, TILEMAP0
    ld bc, 230
    add hl, bc
    ld de, title1
    ld b, 7
    call CopyLineToBackground
    ld bc, 57
    add hl, bc
    ld de, title2
    ld b, 6
    call CopyLineToBackground
    ld bc, 57+32+28+3
    add hl, bc
    ld de,line_PRESS_START
    ld b,12
    call CopyLineToBackground
    ld hl,END_MAP + 4 * 32 + 2
    ld de,line_ALL_CLEAR
    ld b,16
    call CopyLineToBackground
    ld hl,END_MAP + 8 * 32 + 4
    ld de,line_SUMMARY_MOVES
    ld b,11
    call CopyLineToBackground
    ld hl,END_MAP + 14 * 32 + 3
    ld de,line_RETURN_TITLE
    ld b,14
    call CopyLineToBackground
    ret

CopyLevel:;hl :location of puzzle or Previous puzzle, de :start of this level

    ld a,[number]
    ld b,a
.loop:
    ld a,[de]
    inc de
    ld [hl+],a
    dec b
    jr nz,.loop
    ret

; Call during VBlank. Tile 0 is a space.
ClearSolved:
    ld hl,SOLVED_POSITION
    ld b,6
    ld a,0
.loop1:
    ld [hl+],a
    dec b
    jr nz,.loop1
    ret

ResetPuzzle:
    call ClearSolved
    ; Clear the largest board area, including all smaller boards.
    ld hl,TILEMAP1 + LEVEL3_Y * 32 + LEVEL3_X
    ld de,32-8
    ld a,0
    ld b,8
    ld c,8
.loop2:
    ld [hl+],a
    dec b
    jr nz,.loop2
    add hl,de
    ld b,8
    dec c
    jr nz,.loop2
    ret


CopyTilesToVRAM:
    ld de, Tiles
    ld hl, STARTOF(VRAM)
    ld bc, PuzzleTiles - Tiles
.copy:
    ; Keep text black on white.
    ld a,$FF
    ld [hl+],a
    ld a,[de]
    inc de
    ld [hl+],a
    dec bc
    ld a, b
    or c
    jr nz, .copy

    ; The first piece is just a border. Low plane 0 gives a light gray
    ; interior (index 0) and a dark gray border (index 2).
    ld b,32
.empty:
    xor a
    ld [hl+],a
    ld a,[de]
    inc de
    ld [hl+],a
    dec b
    jr nz,.empty

    ; Reuse the empty piece as a border mask for each numbered piece.
    ; Clear only border bits in the low plane, keeping the face opaque.
    ld a,(TilesEnd - PuzzleTiles) / 32 - 1
.piece:
    push af
    ld bc,PuzzleTiles
.row:
    ld a,[bc]
    inc bc
    cpl
    ld [hl+],a
    ld a,[de]
    inc de
    ld [hl+],a
    ld a,c
    cp LOW(PuzzleTiles + 32)
    jr nz,.row
    pop af
    dec a
    jr nz,.piece
    ret

CopyLineToBackground:;de: the line need to be copy  hl:the position in the background ;b the size of the line
.loop
  ld a,[de]
  ld[hl+],a
  inc de
  dec b
  jr nz,.loop
  ret


SwitchBackground:
    ldh a,[rLCDC]
    xor  %00001000
    ldh [rLCDC],a
    ret

WaitVBlank:
    ld a,[rLY]
    cp 144
    jr nc,WaitVBlank
.wait:
    ld a,[rLY]
    cp 144
    jr c,.wait
    ret

CopyShadowOAMtoOAM:
  ld hl, shadowOAM
  ld de, STARTOF(OAM)
  ld b, 4
.loop:
  ld a,[hl+]
  ld [de],a
  inc e
  ld a,[hl+]
  ld [de],a
  inc e
  ld a,[hl+]
  ld [de],a
  inc e
  ld a,[hl+]
  ld [de],a
  inc e
  dec b
  jr nz, .loop
  ret

ResetOAM:
; input: HL: location of OAM or Shadow OAM
    ld b, 40 * 4
    ld a, 0
.loop:
    ld [hl+], a
    dec b
    jr nz, .loop
    ret

;---------------------------------------------------------------------
readKeys:
;---------------------------------------------------------------------
; Output:
; b : raw state:   pressing key triggers given action continuously
;                  as long as it is pressed
; c : rising edge: pressing key triggers given action only once,
;                  key must be released and pressed again
; Requires to define variables `previous` and `current`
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
    DB $FF,$80,$80,$80,$80,$80,$80,$80
    DB $FF,$01,$01,$01,$01,$01,$01,$01
    DB $80,$80,$80,$80,$80,$80,$80,$FF
    DB $01,$01,$01,$01,$01,$01,$01,$FF
    ; 1
    DB $FF,$80,$80,$80,$87,$81,$81,$81
    DB $FF,$01,$01,$01,$81,$81,$81,$81
    DB $81,$81,$87,$80,$80,$80,$80,$FF
    DB $81,$81,$C1,$01,$01,$01,$01,$FF
    ; 2
    DB $FF,$80,$80,$80,$87,$80,$80,$81
    DB $FF,$01,$01,$01,$81,$C1,$C1,$81
    DB $83,$86,$87,$80,$80,$80,$80,$FF
    DB $01,$01,$C1,$01,$01,$01,$01,$FF
    ; 3
    DB $FF,$80,$80,$80,$87,$80,$80,$83
    DB $FF,$01,$01,$01,$81,$C1,$C1,$81
    DB $80,$80,$87,$80,$80,$80,$80,$FF
    DB $C1,$C1,$81,$01,$01,$01,$01,$FF
    ; 4
    DB $FF,$80,$80,$80,$81,$83,$86,$84
    DB $FF,$01,$01,$01,$81,$81,$81,$81
    DB $8F,$80,$80,$80,$80,$80,$80,$FF
    DB $E1,$81,$81,$01,$01,$01,$01,$FF
    ; 5
    DB $FF,$80,$80,$80,$87,$86,$87,$80
    DB $FF,$01,$01,$01,$C1,$01,$81,$C1
    DB $80,$80,$87,$80,$80,$80,$80,$FF
    DB $C1,$C1,$81,$01,$01,$01,$01,$FF
    ; 6
    DB $FF,$80,$80,$80,$83,$86,$87,$86
    DB $FF,$01,$01,$01,$C1,$01,$81,$C1
    DB $86,$86,$83,$80,$80,$80,$80,$FF
    DB $41,$C1,$81,$01,$01,$01,$01,$FF
    ; 7
    DB $FF,$80,$80,$80,$87,$80,$80,$81
    DB $FF,$01,$01,$01,$C1,$C1,$81,$81
    DB $81,$83,$83,$80,$80,$80,$80,$FF
    DB $81,$01,$01,$01,$01,$01,$01,$FF
    ; 8
    DB $FF,$80,$80,$80,$83,$86,$86,$83
    DB $FF,$01,$01,$01,$81,$C1,$C1,$81
    DB $86,$86,$87,$80,$80,$80,$80,$FF
    DB $C1,$C1,$C1,$01,$01,$01,$01,$FF
    ; 9
    DB $FF,$80,$80,$80,$83,$86,$84,$86
    DB $FF,$01,$01,$01,$81,$C1,$C1,$C1
    DB $87,$80,$87,$80,$80,$80,$80,$FF
    DB $C1,$C1,$81,$01,$01,$01,$01,$FF
    ; 10
    DB $FF,$80,$80,$80,$BC,$8C,$8C,$8C
    DB $FF,$01,$01,$01,$39,$6D,$45,$45
    DB $8C,$8C,$BE,$80,$80,$80,$80,$FF
    DB $45,$6D,$39,$01,$01,$01,$01,$FF
    ; 11
    DB $FF,$80,$80,$80,$BC,$8C,$8C,$8C
    DB $FF,$01,$01,$01,$79,$19,$19,$19
    DB $8C,$8C,$BE,$80,$80,$80,$80,$FF
    DB $19,$19,$7D,$01,$01,$01,$01,$FF
    ; 12
    DB $FF,$80,$80,$80,$BC,$8C,$8C,$8C
    DB $FF,$01,$01,$01,$79,$0D,$0D,$19
    DB $8C,$8C,$BE,$80,$80,$80,$80,$FF
    DB $31,$61,$7D,$01,$01,$01,$01,$FF
    ; 13
    DB $FF,$80,$80,$80,$BC,$8C,$8C,$8C
    DB $FF,$01,$01,$01,$79,$0D,$0D,$39
    DB $8C,$8C,$BE,$80,$80,$80,$80,$FF
    DB $0D,$0D,$79,$01,$01,$01,$01,$FF
    ; 14
    DB $FF,$80,$80,$80,$BC,$8C,$8C,$8C
    DB $FF,$01,$01,$01,$19,$39,$69,$49
    DB $8C,$8C,$BE,$80,$80,$80,$80,$FF
    DB $FF,$09,$09,$01,$01,$01,$01,$FF
    ; 15
    DB $FF,$80,$80,$80,$BC,$8C,$8C,$8C
    DB $FF,$01,$01,$01,$7D,$61,$79,$0D
    DB $8C,$8C,$BE,$80,$80,$80,$80,$FF
    DB $0D,$0D,$79,$01,$01,$01,$01,$FF


TilesEnd:

DEF PUZZLE_TOP EQU 38
DEF PUZZLE_BOTTOM EQU PUZZLE_TOP + 2

SECTION "Titles",ROM0
    title1: DB "SLIDING"
    title2: DB "PUZZLE "
    level1: DB 2,3,1,0
    level2: DB 2,5,3,1,6,8,4,7,0
    level3: DB 2,3,4,8,1,10,6,12,5,9,7,15,13,14,11,0
    solved4: DB 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0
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
    size: DS 1
    number: DS 1
    level: DS 1
    boardOrigin: DS 2
    moves: DS 5 ; decimal digits, least significant first
    puzzle: DS 16
    Xposition: DS 1
    Yposition: DS 1
    previousStep: DS 1

    level4:DS 16
    emptyPos: DS 1
    randState: DS 1
    randSteps: DS 1
    rowsLeft: DS 1


SECTION "shadowOAM",WRAM0
shadowOAM: DS 160

