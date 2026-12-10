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

    ld a,%11111100 ; black and white palette
    ld [rOBP0], a

    call   CopyTilesToVRAM
    ld     hl, STARTOF(OAM)
    call   ResetOAM
    ld     hl, shadowOAM
    call   ResetOAM

; LCD on, enable object layer (no background)
    ld a, LCDC_ON | LCDC_OBJ_ON | LCDC_BG_ON | LCDC_BLOCK01
    ld [rLCDC], a

MainLoop:

    call WaitVBlank
    call CopyShadowOAMtoOAM
    jp MainLoop

SECTION "Functions", ROM0

CopyShadowOAMtoOAM:
    ld hl, shadowOAM
    ld de, STARTOF(OAM)
    ld b, OBJCOUNT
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




WaitVBlank:
    ld a, [rLY]
    cp 144
    jr nz, WaitVBlank
    ret

ResetOAM:
; input: HL: location of OAM or Shadow OAM
    ld b,40*4
    ld a,0
.loop:
    ld [hl+],a
    dec b
    jr nz,.loop
    ret

CopyTilesToVRAM:
    ld de, Tiles
    ld hl, STARTOF(VRAM)
    ld bc, TilesEnd - Tiles
.copy:
    ld a,[de]
    inc de
    ld [hl+],a
    ld [hl+],a
    dec bc
    ld a,b
    or c
    jr nz, .copy
    ret

SECTION "Data", ROM0
Tiles:
; ID 0: smiling face
 DB %01111110
 DB %10000001
 DB %10100101
 DB %10000001
 DB %10100101
 DB %10011001
 DB %10000001
 DB %01111110
TilesEnd:

SECTION "Variables", WRAM0
select: DS 1

SECTION "shadowOAM",WRAM0
shadowOAM: DS 160
