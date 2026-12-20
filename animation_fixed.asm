INCLUDE "hardware.inc"

SECTION "Header", ROM0[$100]
    jp EntryPoint

    ds $150 - @, 0

EntryPoint:;background1 for the title , background2 for the game
    call WaitVBlank
    ld a, 0
    ld [rLCDC], a
    ld [rSCX], a
    ld [rSCY], a
    ld [moves] ,a
    ld [current], a
    ld [previous], a

    ; Color 1 is opaque white, color 3 is black on both layers.
    ld a, %11110000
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
    call SwitchBackground
    call ResetLevel3

    call FindEmpty         ; 第三关测试，开局只找一次空格
TitleLoop:
    call readKeys
    call UpdatePlayer
    call WaitVBlank
    jp TitleLoop

SECTION "Functions", ROM0

InitializeGame:
    ld hl,TILEMAP1
    ld a,22
    ld [hl+],a
    ld a,15
    ld [hl+],a
    ld a,32
    ld [hl+],a
    ld a,15
    ld [hl+],a
    ld a,22
    ld [hl+],a
    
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

ResetUpLineToBackGround:;b is the size of this line; de is the start of this line
    ld c,b
.loop1:    
    ld a, [de]
    inc de
    add a
    add a
    jr z,.skip
    add a,33
    ld [hl+],a
    inc a
    ld [hl+],a
    dec c
    jr nz,.loop1
    ld a,b
    jr .retde
.skip:
    ld a,b
    inc hl
    inc hl
   
.retde:
    dec de
    dec a
    jr nz,.retde
    ret
    
    
ResetDownLineToBackGround:;b is the size of this line; de is the start of this line
    ld c,b
.loop1:    
    ld a, [de]
    inc de
    add a
    add a
    jr z, .skip
    add a,35
    ld [hl+],a
    inc a
    ld [hl+],a
    dec c
    jr nz,.loop1
    ld a,b
    jr .retde
.skip:
    ld a,b
    inc hl
    inc hl

.retde:
    dec de
    dec a
    jr nz,.retde
    ret
    
    
ResetLevel1:;back to the start of level1 except the background
    ld a,1
    ld [level],a
    add a
    ld [size],a
    add a
    ld [number],a
    ld hl,puzzle
    ld de,level1
    call CopyLevel
    ld hl,previousPuzzle
    ld de,level1
    call CopyLevel
    ld hl,TILEMAP1
    ld de ,5
    add hl,de
    call WaitVBlank
    
    ld [hl],1
    ld de, 163
    add hl,de
    ld de,level1
     ; ===== Puzzle Row 1 =====
    push de
    ld b,37
    ld c,2
    call ResetLineToBackground
    pop de
    call .nextLine
    ld b,39
    ld c,2
    call ResetLineToBackground
    call .nextLine
    
    ; ===== Puzzle Row 2 =====
    push de
    ld b,37
    ld c,2
    call ResetLineToBackground
    pop de
    call .nextLine
    ld b,39
    ld c,2
    call ResetLineToBackground
    call .nextLine
  
    ret
.nextLine:
    ld bc,28
    add hl,bc
    ret
    
ResetLevel2:
    ld a,2
    ld [level],a
    ld a,3
    ld [size],a
    ld a,9
    ld [number],a
    ld hl,puzzle
    ld de,level2
    call CopyLevel
    ld hl,previousPuzzle
    ld de,level2
    call CopyLevel
    ld hl,TILEMAP1
    ld de ,5
    add hl,de
    ld de, level2
    call WaitVBlank
    
    ld [hl],2
    ld de, 163
    add hl,de
    ld de,level2
    ; ===== Puzzle Row 1 =====
    push de
    ld b,37
    ld c,3
    call ResetLineToBackground
    pop de
    call .nextLine
    ld b,39
    ld c,3
    call ResetLineToBackground
    call .nextLine
    
    ; ===== Puzzle Row 2 =====
    push de
    ld b,37
    ld c,3
    call ResetLineToBackground
    pop de
    call .nextLine
    ld b,39
    ld c,3
    call ResetLineToBackground
    call .nextLine
    ; ===== Puzzle Row 3 =====
    push de
    ld b,37
    ld c,3
    call ResetLineToBackground
    pop de
    call .nextLine
    ld b,39
    ld c,3
    call ResetLineToBackground
    call .nextLine
 
    ret
.nextLine:
    ld bc,26
    add hl,bc
    ret
    
  
    
ResetLevel3:
    ld a,3
    ld [level],a

    ld a,4
    ld [size],a
    
    ld a,16
    ld [number],a

    ld hl,puzzle
    ld de,level3
    call CopyLevel

    ld hl,previousPuzzle
    ld de,level3
    call CopyLevel

    ld hl,TILEMAP1
    ld de,5
    add hl,de

    ld de,level3

    call WaitVBlank
    
    ld [hl],3
    ld de, 163
    add hl,de
    ld de,level3

    ; ===== Puzzle Row 1 =====

    push de
    ld b,37
    ld c,4
    call ResetLineToBackground
    pop de

    call .nextLine

    ld b,39
    ld c,4
    call ResetLineToBackground

    call .nextLine

    ; ===== Puzzle Row 2 =====

    push de
    ld b,37
    ld c,4
    call ResetLineToBackground
    pop de

    call .nextLine

    ld b,39
    ld c,4
    call ResetLineToBackground

    call .nextLine

    ; ===== Puzzle Row 3 =====

    push de
    ld b,37
    ld c,4
    call ResetLineToBackground
    pop de

    call .nextLine

    ld b,39
    ld c,4
    call ResetLineToBackground

    call .nextLine

    ; ===== Puzzle Row 4 =====

    push de
    ld b,37
    ld c,4
    call ResetLineToBackground
    pop de

    call .nextLine

    ld b,39
    ld c,4
    call ResetLineToBackground

    call .nextLine

    ret

.nextLine:
    ld bc,24
    add hl,bc
    ret
    


; ============================================================
; 第 4 关：4x4，随机初始布局
; 规则：从终局出发随机合法滑动若干步（必然可解），
;       停在“空格回到右下角(下标 15) 且 不是终局”的局面。
; ============================================================
ResetLevel4:
    ld a,4
    ld [level],a
    ld a,4
    ld [size],a
    ld a,16
    ld [number],a

    call GenerateRandomPuzzle

    ld hl,initialPuzzle
    ld de,puzzle
    call CopyLevel          ; 备份初始布局：按 B 重开本关要恢复同一份

    ld hl,previousPuzzle
    ld de,puzzle
    call CopyLevel          ; 撤销用：开局时“上一局面”就是初始布局

DrawLevel4:
    ld hl,TILEMAP1
    ld de,5
    add hl,de
    call WaitVBlank
    ld [hl],4               ; 标题写上 "LEVEL4"

    ld de,163
    add hl,de
    ld de,puzzle

    ld a,4
    ld [rowsLeft],a
.row
    push de
    ld b,37
    ld c,4
    call ResetLineToBackground
    pop de
    call .nextLine

    ld b,39
    ld c,4
    call ResetLineToBackground
    call .nextLine

    ld a,[rowsLeft]
    dec a
    ld [rowsLeft],a
    jr nz,.row
    ret

.nextLine:
    ld bc,24
    add hl,bc
    ret

; 按 B 重开第 4 关：恢复同一套初始布局，不重新随机
RestartLevel4:
    ld hl,puzzle
    ld de,initialPuzzle
    call CopyLevel
    ld hl,previousPuzzle
    ld de,initialPuzzle
    call CopyLevel
    call DrawLevel4
    ret

; ------------------------------------------------------------
; 生成随机可解布局到 puzzle
; ------------------------------------------------------------
GenerateRandomPuzzle:
    ; 1) 先用终局（level3 就是 1..15,0）填满 puzzle
    ld hl,puzzle
    ld de,level3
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


ResetLineToBackground:
    ; B = 37 uper part
    ; B = 37 down part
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

InitializeTitle:
    ld hl, TILEMAP0
    call ResetBackground
    ld hl, TILEMAP0
    ld bc, 230
    add hl, bc
    ld de, title1
    call CopyTitleToBackground
    ld bc, 57
    add hl, bc
    ld de, title2
    call CopyTitleToBackground
    ret

CopyLevel:;hl :location of level or Previous level, de : start of this level

    ld a,[number] 
    ld b,a
.loop:
    ld a,[de]
    inc de
    ld [hl+],a
    dec b
    jr nz,.loop
    ret

UpdatePlayer:
    ; current 只包含刚按下的键，一次最多处理一个方向
    ld a,[current]
    and $F0
    ret z
    jp TryMove

TryMove:
    ; C = 旧空格下标 P，D = 边长 N，E = 空格列号
    ; B 留给你保存要移动的数字块下标（不是数字本身）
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

    ; [ChatGPT 修改 1/3] 方向指数字块的移动方向。目标永远是空格 C。
    ; 例如 4x4 棋盘，C=15 时按右，来源是 14，数字填到 15。
    ; 无效时直接 ret，返回调用 UpdatePlayer 的主循环，不修改棋盘。
.moveRight:
    ld a, e
    or a                 ; 新增。ld 不更新 Z，or a 保持 A 的值，同时检测 A 是否为 0
    jp nz, .validRight   ; E 非零，空格左边才有数字
    ret                  ; E=0，减一会跨行或下溢
.validRight:
    ld a, c
    dec a
    ld b, a
    jp .swap

.moveLeft:
    ld a, e
    inc a                ; 试着走到右边一列，仅修改 A
    cp d                 ; 改为和边长 D 比较。4 列的合法列号只有 0 到 3
    jr c, .validLeft     ; E+1 < D 时有借位。这里 c 指 Carry 标志
    ret                  ; E+1 已到边长，右边没有方块
.validLeft:
    ld a, c              ; 这里 c 指寄存器 C，保存旧空格下标
    inc a
    ld b, a
    jp .swap

    ; [ChatGPT 修改 2/3] 上下相邻的格子相差一整行，即 D 个元素。
    ; 原循环每轮都重新读取 C，减法结果没有保留，可能一直重复。
    ; 直接检查下标范围即可，无需计算行号。
.moveUp:
    ld a,[number]        ; 总格数 N*N，例如 16
    sub d                ; 减去一行，得到最后一行起点，例如 12
    cp c                 ; 比较 12 与空格下标。若 12 <= C，则空格在最后一行
    ret c                ; 12 < C，无下方数字
    ret z                ; 12 = C，同样不能向上移
.validUp:
    ld a, c
    add a, d             ; 取空格下一行的同一列
    ld b,a               ; 新增。四个方向必须统一用 B 传递来源下标
    jr .swap

.moveDown:
    ld a,c
    cp d                 ; 第一行下标为 0 到 D-1
    ret c                ; C < D 时，上面没有数字可移下来
.validDown:
    ld a, c
    sub a, d             ; 取空格上一行的同一列
    ld b,a               ; 新增。保留 C，后面还要重画旧空格
    jr .swap
    ; [ChatGPT 修改 1、2 结束]

.swap: ; do swapping between number and 0 tiles on puzzle in WRAM
    ; [原框架，ChatGPT 补注释] B、C 都是下标，每格只占一个字节。
    ; DE 先当作 16 位偏移量，D 清零，E 放下标。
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
    ld [emptyPos],a      ; 下一次按键从新位置开始判断
    ; [ChatGPT 修改结束] B、C 仍保存两个下标，原框架随后负责刷新这两格。

    ; 已提供：同一个 VBlank 刷新两格，无需动 shadowOAM
    call WaitVBlank
    push bc
    ld a,b
    call DrawPuzzleCell
    pop bc
    push bc
    call Animation
    pop bc
    ld a,c
    jp DrawPuzzleCell

; A = 格子下标。按第三关当前背景布局画一个 16x16 数字块。
; 只在 VBlank 内调用，使用 AF、BC、DE、HL。
DrawPuzzleCell: ;modify TILEMAPS1 in VRAM
    ld hl,puzzle ;now the puzzle map is already moved, but not printed
    ld d,0
    ld e,a
    add hl,de
    ld a,[hl]
    add a,a
    add a,a
    add a,37
    ld b,a              ; 左上角 Tile ID in B
    ld a,[size]
    ld c,a ; c = size
    ld a,e ; e = index of moved 0(b), number(c)
    ld hl,TILEMAP1 + 168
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

Animation:
    ld a, c
    ld hl,puzzle ;now the puzzle map is already moved, but not printed
    ld d,0
    ld e,a
    add hl,de
    ld a,[hl]
    add a,a
    add a,a
    add a,37
    ld hl, shadowOAM
    inc hl
    inc hl
    ld [hl], a
    inc hl
    inc hl
    inc hl
    inc hl
    inc a
    ld [hl], a
    inc hl
    inc hl
    inc hl
    inc hl
    inc a
    ld [hl], a
    inc hl
    inc hl
    inc hl
    inc hl
    inc a
    ld [hl], a
    ld a, [size]
    ld c, a ; c = size
    ld a, 56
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
    add a, 72
    ld c, a ; C = X, D = Y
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
    inc hl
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
    jp CopyShadowOAMtoOAM 
.moveRight:
    ld c, 16
.right:
    ld hl, shadowOAM +1
REPT 4
    inc [hl]
    inc hl
    inc hl
    inc hl
    inc hl
ENDR
    call WaitVBlank
    call WaitVBlank
    call CopyShadowOAMtoOAM
    dec c
    jp nz, .right
    jp .finish 
.moveLeft:
    ld c,16
.left:
    ld hl,shadowOAM + 1
REPT 4
    dec [hl]
    inc hl
    inc hl
    inc hl
    inc hl
ENDR
    call WaitVBlank
    call WaitVBlank
    call CopyShadowOAMtoOAM
    dec c
    jp nz,.left
    jp .finish

.moveUp:
    ld c,16
.up:
    ld hl,shadowOAM
REPT 4
    dec [hl]
    inc hl
    inc hl
    inc hl
    inc hl
ENDR
    call WaitVBlank
    call WaitVBlank
    call CopyShadowOAMtoOAM
    dec c
    jp nz,.up
    jp .finish

.moveDown:
    ld c,16
.down:
    ld hl,shadowOAM
REPT 4
    inc [hl]
    inc hl
    inc hl
    inc hl
    inc hl
ENDR
    call WaitVBlank
    call WaitVBlank
    call CopyShadowOAMtoOAM
    dec c
    jp nz,.down
    jp .finish

CopyShadowOAMtoOAM:
    push bc
    ld hl, shadowOAM
    ld de, STARTOF(OAM)
    ld b, 4
.loop:
    ld a, [hl+]
    ld [de], a
    inc e
    ld a, [hl+]
    ld [de], a
    inc e
    ld a, [hl+]
    ld [de], a
    inc e
    ld a, [hl+]
    ld [de], a
    inc e
    dec b
    jr nz, .loop
    pop bc
    ret

WaitVBlank:
    ld a, [rLY]
    cp 144
    jr nz, WaitVBlank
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

CopyTilesToVRAM:
    ld de, Tiles
    ld hl, STARTOF(VRAM)
    ld bc, TilesEnd - Tiles
.copy:
    ; Low plane always 1. The original bitmap supplies the high plane.
    ; White pixels now cover the grid under the moving object.
    ld a, $FF
    ld [hl+], a
    ld a, [de]
    inc de
    ld [hl+], a
    dec bc
    ld a, b
    or c
    jr nz, .copy
    ret
    
CopyTitleToBackground:
  ld b,7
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
    
    
    ; Top Left
BlankBoxTL:
    db $FF
    db $80,$80,$80,$80,$80,$80,$80

; Top Right
BlankBoxTR:
    db $FF
    db $01,$01,$01,$01,$01,$01,$01

; Bottom Left
BlankBoxBL:
    db $80,$80,$80,$80,$80,$80,$80
    db $FF

; Bottom Right
BlankBoxBR:
    db $01,$01,$01,$01,$01,$01,$01
    db $FF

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

SECTION "Titles",ROM0
    title1: DB 29,22,19,14,19,24,17
    title2: DB 26,31,36,36,22,15,0
    level1: DB 1,2,3,0
    level2: DB 1,2,3,4,5,6,7,8,0
    level3: DB 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0
SECTION "Variables", WRAM0
    size: DS 1
    number: DS 1
    level: DS 1
    moves: DS 1
    puzzle: DS 16
    previousPuzzle: DS 16
    initialPuzzle: DS 16
    emptyPos: DS 1
    randState: DS 1
    randSteps: DS 1
    rowsLeft: DS 1
    paused: DS 1
    previous: DS 1
    current: DS 1
    

SECTION "shadowOAM",WRAM0
shadowOAM: DS 160
