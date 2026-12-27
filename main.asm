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
    ld [moveCount],a
    ld[moveOverflow],a
    ld a, %11110000 ; the color palette for the title screen and black for 11, 10 and white for 00, 01
    ld [rOBP0], a

    call   CopyTilesToVRAM
    ld     hl, STARTOF(OAM)
    call   ResetOAM
    ld     hl, shadowOAM
    call   ResetOAM
    ld hl,TILEMAP0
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
    
    
DEF SOLVED_POSITION EQU TILEMAP1 + 32 * 3 + 7
DEF SOLVED_LENGTH EQU 6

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
    ld [moveCount],a
    ld [moveOverflow],a
    ld [rSCY],a
    jp TitleLoop
ReturnToTitle:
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

InitializeGame:
    ld hl,TILEMAP1
    ld de,line_LEVEL
    ld b,5
    call CopyLineToBackground
    ret

; 从第 16 行开始显示结算页，底部两行回绕到标题页顶部的空白区。
DEF END_SCROLL_Y EQU 16 * 8
DEF END_MAP EQU TILEMAP0 + 32 * (END_SCROLL_Y / 8)

DrawSummaryMoves:
    ; B、C、D 分别保存百位、十位、个位的图块编号。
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
    ; 固定显示三位，数字 0 使用图块 10，图块 0 是空格。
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
    ; 每次覆盖四格，清除上一局的数字和加号。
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

; The visible screen is 20 x 18 tiles. Each puzzle piece occupies 2 x 2 tiles.
DEF LEVEL1_X EQU 10 - 2
DEF LEVEL1_Y EQU 9 - 2
DEF LEVEL2_X EQU 10 - 3
DEF LEVEL2_Y EQU 9 - 3
DEF LEVEL3_X EQU 10 - 4
DEF LEVEL3_Y EQU 9 - 4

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

; --- Level 4 generation ---

GenerateRandomLevel4:
    ; 先设好 4x4 棋盘尺寸（后面借用 CheckMove 时需要）
    ld a,4
    ld [boardSize],a
    ld a,16
    ld [cellCount],a

    ; 1) 从第三关的初始布局开始打乱
    ld hl,puzzle
    ld de,level3
    call CopyLevel

    ; 2) 第 3 关初始布局的空格就在右下角（下标 15）
    ld a,15
    ld [emptyIndex],a

    ; 3) 用 DIV 和已走步数混合做种子；若恰好是 0，给个非零初值
    ld a,[rDIV]
    ld b,a
    ld a,[moveCount]
    xor b
    or a
    jr nz,.seed_ok
    ld a,$5A
.seed_ok
    ld [randState],a

    ; 4) 先乱走 200 步
    ld a,200
    ld [shuffleStepsLeft],a
.shuffle
    call MakeRandomMove
    ld a,[shuffleStepsLeft]
    dec a
    ld [shuffleStepsLeft],a
    jr nz,.shuffle

    ; 5) 强制把空格推到右下角。
    ;    按键方向是数字块的移动方向，所以：
    ;    让空格右移要按“左”，让空格下移要按“上”。
    ld a,5
    ld [shuffleStepsLeft],a
.force_right
    ld a,%00100000          ; 左：右边的块滑入空格，空格右移
    ld [current],a
    call TryApplyMove
    ld a,[shuffleStepsLeft]
    dec a
    ld [shuffleStepsLeft],a
    jr nz,.force_right

    ld a,5
    ld [shuffleStepsLeft],a
.force_down
    ld a,%01000000          ; 上：下面的块滑入空格，空格下移
    ld [current],a
    call TryApplyMove
    ld a,[shuffleStepsLeft]
    dec a
    ld [shuffleStepsLeft],a
    jr nz,.force_down

    ; 6) 空格已在 15；如果恰好是终局，用固定的角上 4 步循环打破它：
    ;    右、下、左、上。四步是合法滑动，最后空格仍在 15，但棋盘一定不再是终局。
    call CheckSolved
    jr nz,.done
    ld a,%00010000          ; 右
    ld [current],a
    call TryApplyMove
    ld a,%10000000          ; 下
    ld [current],a
    call TryApplyMove
    ld a,%00100000          ; 左
    ld [current],a
    call TryApplyMove
    ld a,%01000000          ; 上
    ld [current],a
    call TryApplyMove
.done
    ld hl,level4StartBoard
    ld de,puzzle
    call CopyLevel
    ret

; 随机做一步合法滑动：用 CheckMove 判断方向是否走得通，用 SwapTile 完成交换
MakeRandomMove:
.pick
    call NextRandomDirection          ; A = 0..3（0 上、1 下、2 左、3 右）
    cp 0
    jr z,.up
    cp 1
    jr z,.down
    cp 2
    jr z,.left
    ld a,%00010000              ; 右：current 的 bit 4
    jr .go
.up
    ld a,%01000000              ; 上：bit 6
    jr .go
.down
    ld a,%10000000              ; 下：bit 7
    jr .go
.left
    ld a,%00100000              ; 左：bit 5
.go
    ld [current],a
    call CheckMove                ; 合法：进位=1、B=来源下标、C=旧空格下标
    jr nc,.pick                 ; 不合法：换个方向重试
    call SwapTile               ; 交换并更新 emptyIndex
    ret

; 8 位 LFSR（周期 255），返回 0..3 的方向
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

; --- Player movement and move count ---

UndoMove:
    ld a,[canUndo]
    or a
    ret z
    ld a,[undoDirection]
    ld [current],a
    call Animove
    ld a,0
    ld [canUndo],a
    call DecMoves
    ret


HandleMoveInput:
    ; current 只包含刚按下的键，一次最多处理一个方向
    ld a,[current]
    and $F0
    ret z
    jp Animove

Animove:
    call TryApplyMove
    ret nc
    ld a,[current]
    ; Match CheckMove's priority when several buttons are pressed.
    bit 4,a
    jr nz,.undoLeft
    bit 5,a
    jr nz,.undoRight
    bit 6,a
    jr nz,.undoDown
    ld a,%01000000
    jr .end
.undoLeft:
    ld a,%100000
    jr .end
.undoRight:
    ld a,%10000
    jr .end
.undoDown:
    ld a,%10000000

.end:
    ld [undoDirection],a
    ld a,1
    ld [canUndo],a
    call AnimateTileSlide
    call IncMoves
    ret
    
TryApplyMove:
    call CheckMove
    ret nc
    call SwapTile
    xor a
    cp 1
    ret

CheckMove: ; carry if movement valid
    ; C = 旧空格下标 P，D = 边长 N，E = 空格列号
    ; B 留给你保存要移动的数字块下标（不是数字本身）
    ld a,[boardSize]
    ld d,a
    ld a,[emptyIndex]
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
    jr .invalid
    ; [ChatGPT 修改 1/3] 方向指数字块的移动方向。目标永远是空格 C。
    ; 例如 4x4 棋盘，C=15 时按右，来源是 14，数字填到 15。
    ; 无效时直接 ret，返回调用 HandleMoveInput 的主循环，不修改棋盘。
.moveRight:
    ld a, e
    or a                 ; 新增。ld 不更新 Z，or a 保持 A 的值，同时检测 A 是否为 0
    jp nz, .validRight   ; E 非零，空格左边才有数字
    jp .invalid                  ; E=0，减一会跨行或下溢
.validRight:
    ld a, c
    dec a
    ld b, a
    jp .valid

.moveLeft:
    ld a, e
    inc a                ; 试着走到右边一列，仅修改 A
    cp d                 ; 改为和边长 D 比较。4 列的合法列号只有 0 到 3
    jr c, .validLeft     ; E+1 < D 时有借位。这里 c 指 Carry 标志
    jp .invalid                  ; E+1 已到边长，右边没有方块
.validLeft:
    ld a, c              ; 这里 c 指寄存器 C，保存旧空格下标
    inc a
    ld b, a
    jp .valid

    ; [ChatGPT 修改 2/3] 上下相邻的格子相差一整行，即 D 个元素。
    ; 原循环每轮都重新读取 C，减法结果没有保留，可能一直重复。
    ; 直接检查下标范围即可，无需计算行号。
.moveUp:
    ld a,[cellCount]        ; 总格数 N*N，例如 16
    sub d                ; 减去一行，得到最后一行起点，例如 12
    cp c                 ; 比较 12 与空格下标。若 12 <= C，则空格在最后一行
    jp c, .invalid                ; 12 < C，无下方数字
    jp z, .invalid                ; 12 = C，同样不能向上移
.validUp:
    ld a, c
    add a, d             ; 取空格下一行的同一列
    ld b,a               ; 新增。四个方向必须统一用 B 传递来源下标
    jr .valid

.moveDown:
    ld a,c
    cp d                 ; 第一行下标为 0 到 D-1
    jr c, .invalid                ; C < D 时，上面没有数字可移下来
.validDown:
    ld a, c
    sub a, d             ; 取空格上一行的同一列
    ld b,a               ; 新增。保留 C，后面还要重画旧空格
    jr .valid
    ; [ChatGPT 修改 1、2 结束]
.valid:
    xor a
    cp 1
    ret
.invalid:
    and a
    ret

SwapTile: ; do swapping between number and 0 tiles on puzzle in WRAM
    ; [原框架，ChatGPT 补注释] B、C 都是下标，每格只占一个字节。
    ld hl,puzzle
    ld d,0
    ld e,b
    add hl,de            ; HL = puzzle + B
    push hl              ; 暂存来源地址，空出 HL 计算0地址
    ld hl,puzzle
    ld e,c
    add hl,de            ; HL = puzzle + C
    pop de               ; 取回来源地址到 DE。现在两个地址都准备好了
    ; [ChatGPT 修改 3/3] 完成交换。RGBDS 的 ld 左边是目的地。
    ld a, [de]           ; 保留你的读取。A = 来源数字，例如 15
    ld [hl],a            ; 把 15 写进旧空格。原来的 ld a,[hl] 会用 0 覆盖 A
    xor a                ; A = 0，因为数字移走了，来源现在应当为空
    ld [de],a            ; 原来源格清零。此时棋盘中又只剩一个 0
    ld a,b               ; B=14 是新空格的下标，与刚才搬动的数字 15 不同
    ld [emptyIndex],a      ; 下一次按键从新位置开始判断
    ; [ChatGPT 修改结束] B、C 仍保存两个下标，原框架随后负责刷新这两格。
    ; 已提供：同一个 VBlank 刷新两格，无需动 shadowOAM
    ret

IncMoves:
  ld a,[moveOverflow]
  and a
  ret nz
  ld a,[moveCount]
  inc a
  jr z,.overflow
  ld [moveCount],a
  ret
.overflow:  
  ld a,1
  ld [moveOverflow],a
  ret

DecMoves:
  ld a,[moveOverflow]
  and a
  ret nz
  ld a,[moveCount]
  dec a
  ld [moveCount],a
  ret

; --- Puzzle rendering ---

ClearPuzzleArea:
    call ClearSolved
    ; Clear the largest board area, including all smaller boards.
    ld hl,TILEMAP1 + LEVEL3_Y * 32 + LEVEL3_X
    ld de,32-8
    ld a,0
    ld b,8
    ld c,8
.clearTiles:
    ld [hl+],a
    dec b
    jr nz,.clearTiles
    add hl,de
    ld b,8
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

; Call during VBlank. DrawPuzzleCell reads puzzleBase and puzzle.
; [boardSize] is the number of pieces per row and column (2 to 4).
DrawPuzzle:
    ld hl,puzzle
    ld e,l
    ld d,h
    ld hl,TILEMAP1
    ld a,[puzzleBase]
    ld b,0
    ld c,a
    add hl,bc
    ld a,[boardSize]
    ld c,a
    ld b,a
    call WaitVBlank
.line:
    push hl             ; Save the start of this puzzle row
.cell:
    push hl
    ld a,[de]
    inc de
    push de
    call DrawCellAtHL
    pop de
    pop hl
    inc hl
    inc hl
    dec c
    jr nz,.cell
    pop hl              ; Restore the row start before advancing
    dec b
    ret z
    ld a,[boardSize]
    ld c,a
    push de
    ld de,64            ; Two tilemap rows of 32 tiles each
    add hl,de
    pop de
    jr .line

; A = 格子下标。按第三关当前背景布局画一个 16x16 数字块。
; 只在 VBlank 内调用，使用 AF、BC、DE、HL。
DrawPuzzleCell: ;modify TILEMAPS1 in VRAM
    ld hl,puzzle ;now the puzzle map is already moved, but not printed
    ld d,0
    ld e,b
    add hl,de
    ld a,[hl]
    ld b,a              ; 左上角 Tile ID in B
    ld a,[boardSize]
    ld c,a ; c = boardSize
    ld a,[puzzleBase]
    ld l, a
    ld h,HIGH(TILEMAP1) ; HL = TILEMAP1 + puzzleBase
    ld a,e ; e = index of moved 0(b), number(c)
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
    call DrawCellAtHL
    ret

DrawCellAtHL:
    add a,a
    add a,a
    add a,PUZZLE_TOP

    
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

; --- Sprite animation and OAM ---

AnimateTileSlide:;
    call WaitVBlank
    push bc
    call DrawPuzzleCell
    pop bc
    push bc

    ld a, c
    ld hl,puzzle ;now the puzzle map is already moved, but not printed
    ld d,0
    ld e,a
    add hl,de
    ld a,[hl]
    add a,a
    add a,a
    add a,SLIDE_TOP
    ld hl,shadowOAM + 2
REPT 4
    ld [hl],a
    inc a
    inc hl
    inc hl
    inc hl
    inc hl
ENDR
    ld a, [boardSize]
    ld c, a ; c = boardSize
    ld a, [originY]
    ld d, a
    ld a, b
.row:
    cp c
    jr c,.col
    push af
    ld a, d
    add 16
    ld d, a
    pop af
    sub c ;c = index of col of new 0(originally is number),16*C + 64 = X. D = Y
    jr .row
.col:
    add a, a
    add a, a
    add a, a
    add a, a
    ld c, a
    ld a, [originX]
    add a, c ; C = X, D = Y
    ld c, a
    ld hl, shadowOAM
    ld a, d
    ld [hl+], a
    ld a, c
    ld [hl+], a
    inc hl
    inc hl

    ld a, d
    ld [hl+], a
    ld a, c
    add a, 8
    ld [hl+], a
    inc hl
    inc hl

    ld a, d
    add a, 8
    ld [hl+], a
    ld a, c
    ld [hl+], a
    inc hl
    inc hl

    ld a, d
    add a, 8
    ld [hl+], a
    ld a, c
    add a, 8
    ld [hl+], a
    inc hl
    ; 同一帧把起点换成空格并显示精灵，避免数字消失一帧。
    call DrawPuzzleCell
    call CopyShadowOAMtoOAM
    ld a,[current]
    bit 4,a
    jp nz,.moveRight
    bit 5,a
    jp nz,.moveLeft
    bit 6,a
    jp nz,.moveUp
    bit 7,a
    jp nz,.moveDown
.finish:
    xor a
    ld hl,shadowOAM
REPT 4
    ld [hl],a
    inc hl
    inc hl
    inc hl
    inc hl
ENDR
    call CopyShadowOAMtoOAM
    
    pop bc
    ld b,c
    
    jp DrawPuzzleCell
    
    ret
.moveRight:  ; restructured the movements, gathers repeated work.
    ld d, 2
    ld e, 1
    jr .startMove
.moveLeft:
    ld d, -2
    ld e, 1
    jr .startMove
.moveUp:
    ld d, -2
    ld e, 0
    jr .startMove
.moveDown:
    ld d, 2
    ld e, 0
.startMove: ; all moves, C = times of D moves
    ld c,8
.moveLoop: ; D = +-2( pixel distance of each move), E refers X or Y
    ld hl,shadowOAM
    ld a,e
    or a
    jr z,.update ; E = 0, modify Y
    inc hl          ; E = 1，modify X
.update:
REPT 4
    ld a,[hl]
    add a,d
    ld [hl+],a
    inc hl
    inc hl
    inc hl
ENDR
    push de
    call WaitVBlank
    call CopyShadowOAMtoOAM
    pop de
    dec c
    jr nz,.moveLoop
    jp .finish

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
    ; 紧接背景图块，生成一套滑动精灵专用的拼图图块。
    ld de, PuzzleTiles
    ld bc, TilesEnd - PuzzleTiles
.slide:
    ld a, $FF
    ld [hl+], a     ; 低位全为 1，避免透明像素 00
    ld a, [de]
    inc de
    ld [hl+], a     ; 高位取原图，得到白色 01 或黑色 11
    dec bc
    ld a, b
    or c
    jr nz, .slide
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
DEF SLIDE_TOP EQU (TilesEnd - Tiles) / 8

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
    

SECTION "shadowOAM",WRAM0
shadowOAM: DS 160
