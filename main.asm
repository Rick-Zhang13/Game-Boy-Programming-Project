INCLUDE "hardware.inc"

SECTION "Header", ROM0[$100]
    jp EntryPoint

    ds $150 - @, 0

EntryPoint:
    call WaitVBlank
    ld a, 0
    ld [rLCDC], a
    ld [rSCX], a
    ld [rSCY], a

    ld a, %11111100 ; black and white palette
    ld [rOBP0], a

    call   CopyTilesToVRAM
    ld     hl, STARTOF(OAM)
    call   ResetOAM
    ld     hl, shadowOAM
    call   ResetOAM
    call   InitializeBackGround

; LCD on, enable object layer (no background)
    ld a, LCDC_ON | LCDC_OBJ_ON | LCDC_BG_ON | LCDC_BLOCK01
    ld [rLCDC], a

MainLoop:

    call WaitVBlank
    jp MainLoop

SECTION "Functions", ROM0

; Sliding puzzle
ResetBackground:
    ld hl, TILEMAP0
    ld bc, 32 * 32
.loop:
    ld a, 0
    ld [hl+], a
    dec bc
    ld a, b
    or c
    jr nz, .loop
    ret

InitializeBackGround:
    call ResetBackground
    ld hl, TILEMAP0
    ld bc, 256 + 6
    add hl, bc
    ld a, 29
    ld [hl+], a
    ld a, 22
    ld [hl+], a
    ld a, 19
    ld [hl+], a
    ld a, 14
    ld [hl+], a
    ld a, 19
    ld [hl+], a
    ld a, 24
    ld [hl+], a
    ld a, 17
    ld [hl+], a
    ld bc, 25
    add hl, bc
    ld a, 26
    ld [hl+], a
    ld a, 31
    ld [hl+], a
    ld a, 36
    ld [hl+], a
    ld a, 36
    ld [hl+], a
    ld a, 22
    ld [hl+], a
    ld a, 15
    ld [hl+], a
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

SECTION "Data", ROM0
Tiles:
    DB $00,$00,$00,$00,$00,$00,$00,$00 ; null
    DB $00,$3C,$66,$66,$66,$66,$3C,$00 ; 0
    DB $00,$18,$38,$18,$18,$18,$3C,$00 ; 1
    DB $00,$3C,$4E,$0E,$3C,$70,$7E,$00 ; 2
    DB $00,$7C,$0E,$3C,$0E,$0E,$7C,$00 ; 3
    DB $00,$3C,$6C,$4C,$4E,$7E,$0C,$00 ; 4
    DB $00,$7C,$60,$7C,$0E,$4E,$3C,$00 ; 5
    DB $00,$3C,$60,$7C,$66,$66,$3C,$00 ; 6
    DB $00,$7E,$06,$0C,$18,$38,$38,$00 ; 7
    DB $00,$3C,$4E,$3C,$4E,$4E,$3C,$00 ; 8
    DB $00,$3C,$4E,$4E,$3E,$0E,$3C,$00 ; 9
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
TilesEnd:

SECTION "Variables", WRAM0
select: DS 1

SECTION "shadowOAM",WRAM0
shadowOAM: DS 160
