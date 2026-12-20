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

.swap:
    ; [原框架，ChatGPT 补注释] B、C 都是下标，每格只占一个字节。
    ; DE 先当作 16 位偏移量，D 清零，E 放下标。
    ld hl,puzzle
    ld d,0
    ld e,b
    add hl,de            ; HL = puzzle + B
    push hl              ; 暂存来源地址，空出 HL 计算另一个地址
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
    ld a,c
    jp DrawPuzzleCell

; A = 格子下标。按第三关当前背景布局画一个 16x16 数字块。
; 只在 VBlank 内调用，使用 AF、BC、DE、HL。
DrawPuzzleCell:
    ld hl,puzzle
    ld d,0
    ld e,a
    add hl,de
    ld a,[hl]
    add a,a
    add a,a
    add a,37
    ld b,a              ; 左上角 Tile ID
    ld a,[size]
    ld c,a
    ld a,e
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
