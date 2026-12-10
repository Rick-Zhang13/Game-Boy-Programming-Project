INCLUDE "hardware.inc"

DEF TILE_BLANK equ 1
DEF OAM_START  equ $FE00

SECTION "Header", ROM0[$100]
    jp EntryPoint

    ds $150 - @, 0

EntryPoint:
    call WaitVBlank
    ld a, 0
    ld [rLCDC], a
    ld [rSCX], a
    ld [rSCY], a

    ld a,%11100100 ; normal background palette
    ld [rBGP], a
    ld a,%11111100 ; black and white palette
    ld [rOBP0], a

    call   CopyTilesToVRAM
    call   InitBackground
    ld     hl, OAM_START
    call   ResetOAM
    ld     hl, shadowOAM
    call   ResetOAM

; LCD on; use BG map 0 with the shared tile block and enable objects.
    ld a, LCDC_ON | LCDC_OBJ_ON | LCDC_BG_ON | LCDC_BLOCK01 | LCDC_BG_9800
    ld [rLCDC], a

MainLoop:

    call WaitVBlank
    call CopyShadowOAMtoOAM
    jp MainLoop

SECTION "Functions", ROM0

InitBackground:
; Fill the complete BG map so scrolling cannot expose uninitialised tiles.
    ld hl, TILEMAP0
    ld d, TILE_BLANK
    ld b, TILEMAP_HEIGHT
.row:
    ld c, TILEMAP_WIDTH
.column:
    ld a, d
    ld [hl+], a
    dec c
    jr nz, .column
    dec b
    jr nz, .row
    ret

CopyShadowOAMtoOAM:
    ld hl, shadowOAM
    ld de, OAM_START
    ld b, OAM_COUNT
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
    ld hl, TILEBLOCK0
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
; ID 1: blank background tile
 DS 8, 0
TilesEnd:

SECTION "Variables", WRAM0
select: DS 1

SECTION "shadowOAM",WRAM0
shadowOAM: DS 160
