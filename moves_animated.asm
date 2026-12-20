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
