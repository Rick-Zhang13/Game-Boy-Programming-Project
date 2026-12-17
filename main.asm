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
  ld [moves],a
    
    ld a, %11111100 ; black and white palette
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
    jp nz,ChangeToLevel1
    call WaitVBlank
    jr TitleLoop
    
ChangeToLevel1:
  call ResetLevel1
  call WaitVBlank
  call SwitchBackground
  jp Level1Loop
  
Level1Loop:
    call readKeys
    ld a,c
    bit 3,a
    jp nz,ChangeToTitle
    
    ld a,c
    bit 1,a
    call nz,ResetLevel1
    
    ld a,c
    bit 0,a
    jp nz, ChangeToSolvedLevel1
    call WaitVBlank
    jr Level1Loop
    
ChangeToSolvedLevel1:
  ld hl,TILEMAP1
  ld de,32*3+7
  add hl,de
  ld de,line_SOLVED
  ld b,6
  call WaitVBlank
  call CopyLineToBackground
  jp SolvedLevel1Loop
  
    
SolvedLevel1Loop:
    call readKeys
    ld a,c
    bit 3,a
    jp nz,ChangeToTitle
    
    ld a,c
    bit 0,a
    jp nz,ChangeToLevel2
    
    ld a,c
    bit 1,a
    jr nz,.restart
    
    jr SolvedLevel1Loop
.restart:
    call ResetLevel1
    jr Level1Loop
    
ChangeToLevel2: 
  call WaitVBlank
  call ResetPuzzle
  call ResetLevel2
  jp Level2Loop
    
Level2Loop:
    jr Level2Loop
Level3Loop:
    jr Level3Loop
Level4Loop:
    jr Level4Loop
EndLoop:
    jr EndLoop
    
ChangeToTitle:
  ld a,0
  ld [moves],a
  call WaitVBlank
  call SwitchBackground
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
    ld de,level1
    ; ===== Puzzle Row 1 =====
    push de
    ld b,PUZZLE_TOP
    ld c,2
    call ResetLineToBackground
    pop de
    call .nextLine
    ld b,PUZZLE_BOTTOM
    ld c,2
    call ResetLineToBackground
    call .nextLine
    
    ; ===== Puzzle Row 2 =====
    push de
    ld b,PUZZLE_TOP
    ld c,2
    call ResetLineToBackground
    pop de
    call .nextLine
    ld b,PUZZLE_BOTTOM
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
    ld de,level2
    ; ===== Puzzle Row 1 =====
    push de
    ld b,PUZZLE_TOP
    ld c,3
    call ResetLineToBackground
    pop de
    call .nextLine
    ld b,PUZZLE_BOTTOM
    ld c,3
    call ResetLineToBackground
    call .nextLine
    
    ; ===== Puzzle Row 2 =====
    push de
    ld b,PUZZLE_TOP
    ld c,3
    call ResetLineToBackground
    pop de
    call .nextLine
    ld b,PUZZLE_BOTTOM
    ld c,3
    call ResetLineToBackground
    call .nextLine
    ; ===== Puzzle Row 3 =====
    push de
    ld b,PUZZLE_TOP
    ld c,3
    call ResetLineToBackground
    pop de
    call .nextLine
    ld b,PUZZLE_BOTTOM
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
    ld de,level3
    ; ===== Puzzle Row 1 =====

    push de
    ld b,PUZZLE_TOP
    ld c,4
    call ResetLineToBackground
    pop de

    call .nextLine

    ld b,PUZZLE_BOTTOM
    ld c,4
    call ResetLineToBackground

    call .nextLine

    ; ===== Puzzle Row 2 =====

    push de
    ld b,PUZZLE_TOP
    ld c,4
    call ResetLineToBackground
    pop de

    call .nextLine

    ld b,PUZZLE_BOTTOM
    ld c,4
    call ResetLineToBackground

    call .nextLine

    ; ===== Puzzle Row 3 =====

    push de
    ld b,PUZZLE_TOP
    ld c,4
    call ResetLineToBackground
    pop de

    call .nextLine

    ld b,PUZZLE_BOTTOM
    ld c,4
    call ResetLineToBackground

    call .nextLine

    ; ===== Puzzle Row 4 =====

    push de
    ld b,PUZZLE_TOP
    ld c,4
    call ResetLineToBackground
    pop de

    call .nextLine

    ld b,PUZZLE_BOTTOM
    ld c,4
    call ResetLineToBackground

    call .nextLine

    ret

.nextLine:
    ld bc,24
    add hl,bc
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
    
ResetPuzzle:
    ; Clear the largest board area, including all smaller boards.
    ld hl,TILEMAP1 + LEVEL3_Y * 32 + LEVEL3_X
    ld de,32-8
    ld a,0
    ld b,8
    ld c,8
.loop:
    ld [hl+],a
    dec b
    jr nz,.loop
    add hl,de
    ld b,8
    dec c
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
    ld a, [rLY]
    cp 144
    jr nz, WaitVBlank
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
    level1: DB 3,2,1,0
    level2: DB 1,2,3,4,5,6,7,8,0
    level3: DB 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0
    line_LEVEL: DB "LEVEL"
    line_PRESS_START: DB "PRESS  START"
    line_UNDO: DB "UNDO"
    line_SOLVED: DB "SOLVED"

SECTION "Variables", WRAM0
    previous: DS 1
    current: DS 1
    size: DS 1
    number: DS 1
    level: DS 1
    moves: DS 1
    puzzle: DS 16
    Xposition: DS 1
    Yposition: DS 1
    previousStep: DS 1
    

SECTION "shadowOAM",WRAM0
shadowOAM: DS 160
