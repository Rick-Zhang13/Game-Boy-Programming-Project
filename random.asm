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
