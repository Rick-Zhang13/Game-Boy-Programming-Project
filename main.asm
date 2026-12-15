INCLUDE "hardware.inc"

CHARMAP " ",0
CHARMAP "A",11
CHARMAP "B",12
CHARMAP "C",13
CHARMAP "D",14
CHARMAP "E",15
CHARMAP "F",16
CHARMAP "G",17
CHARMAP "H",18
CHARMAP "I",19
CHARMAP "J",20
CHARMAP "K",21
CHARMAP "L",22
CHARMAP "M",23
CHARMAP "N",24
CHARMAP "O",25
CHARMAP "P",26
CHARMAP "Q",27
CHARMAP "R",28
CHARMAP "S",29
CHARMAP "T",30
CHARMAP "U",31
CHARMAP "V",32
CHARMAP "W",33
CHARMAP "X",34
CHARMAP "Y",35
CHARMAP "Z",36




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
    call ResetLevel1

    ld hl, TILEMAP1
    call CopyGameToBackground
    

; LCD on, enable object layer and background layer
    ld a, LCDC_ON | LCDC_OBJ_ON | LCDC_BG_ON | LCDC_BLOCK01
    ld [rLCDC], a
    call SwitchBackground

TitleLoop:
    call WaitVBlank
    jp TitleLoop

SECTION "Functions", ROM0

SwitchBackground:
    ldh a,[rLCDC]
    xor  %00001000
    ldh [rLCDC],a
    ret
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

CopyShadowOAMtoOAM:
    ld hl, shadowOAM
    ld de, STARTOF(OAM)
    ; ld b, OBJCOUNT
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
    ld a, [de]
    inc de
    ld [hl+], a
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

CopyGameToBackground:
  ld hl, puzzle
  ld d,h
  ld e,l
  ld bc,194
  ld hl,TILEMAP1
  inc hl
  inc hl
  inc hl
  inc hl
  inc hl
  ld a,[level]
  ld [hl],a
  add hl,bc
  ld a,[number]
  ld b, a
  ld a,[size]
  ld c,a
.loop:
  ld a,[de]
  inc de
  ld [hl+],a
  dec c
  call z, .nextLine
  dec b
  jr nz, .loop
  ret 
.nextLine:
  ld a,b
  ld bc,28
  add hl, bc
  ld b,a
  ld a,[size]
  ld c,a
  cp a,4
  jr z, .size4
  cp a,3
  jr z,.size3
  inc hl
.size3
  inc hl
.size4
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
    

SECTION "shadowOAM",WRAM0
shadowOAM: DS 160
