DEF TITLE_SCENE_STATIC_TILE EQU $1c ; the scene's unchanging tiles: vTiles2, VRAM bank 0, after the logo

_TitleScreen:
	call ClearBGPalettes
	call ClearSprites
	call ClearTilemap

; Turn BG Map update off
	xor a
	ldh [hBGMapMode], a

; Reset timing variables
	ld hl, wJumptableIndex
	ld [hli], a ; wJumptableIndex
	ld [hli], a ; wTitleScreenSelectedOption
	ld [hli], a ; wTitleScreenTimer
	ld [hl], a  ; wTitleScreenTimer + 1

; Turn LCD off
	call DisableLCD

; VRAM bank 1
	ld a, 1
	ldh [rVBK], a

; The tiles of the scene's cells that change as the Pokemon float
	ld hl, TitleSceneAnimGFX
	ld de, vTiles1
	call Decompress

; Clear screen palettes
	hlbgcoord 0, 0
	ld bc, 20 * BG_MAP_WIDTH
	xor a
	rst ByteFill

; Fill tile palettes:

; BG Map 1:

; line 0 (copyright)
	hlbgcoord 0, 0, vBGMap1
	ld bc, BG_MAP_WIDTH
	ld a, 7 ; palette
	rst ByteFill

; BG Map 0:

; The sky and the logo (rows 0-9): one palette, whose colors TitleSkyLCD
; (engine/movie/title_sky.asm) rewrites line by line
	hlbgcoord 0, 0
	ld bc, 10 * BG_MAP_WIDTH
	ld a, 2
	rst ByteFill

; 'CRYSTAL MIRAGE'
	hlbgcoord 5, 9
	ld bc, 11 ; length of the subtitle
	ld a, 1
	rst ByteFill

; The scene (rows 10-17)
	ld de, TitleSceneAttrs
	hlbgcoord 0, 10
	ld b, 8
.scene_attr_row
	ld c, SCREEN_WIDTH
.scene_attr_col
	ld a, [de]
	inc de
	ld [hli], a
	dec c
	jr nz, .scene_attr_col
	ld a, BG_MAP_WIDTH - SCREEN_WIDTH
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	dec b
	jr nz, .scene_attr_row

; Back to VRAM bank 0
	xor a
	ldh [rVBK], a

; Decompress logo
	ld hl, TitleLogoGFX
	ld de, vTiles1
	call Decompress

; The scene's unchanging tiles
	ld hl, TitleSceneStaticGFX
	ld de, vTiles2 tile TITLE_SCENE_STATIC_TILE
	call Decompress

; Clear screen tiles
	hlbgcoord 0, 0
	ld bc, 64 * BG_MAP_WIDTH
	ld a, ' '
	rst ByteFill

; Draw Pokemon logo
	hlcoord 0, 3
	lb bc, 7, 20
	lb de, $80, 20
	call DrawTitleGraphic

; The shore (the window's line): solid tile $19 from the logo gfx, then the date and name
	hlbgcoord 0, 0, vBGMap1
	ld bc, SCREEN_WIDTH
	ld a, $19
	rst ByteFill

; Draw copyright text
	hlbgcoord 3, 0, vBGMap1
	lb bc, 1, 13
	lb de, $c, 16
	call DrawTitleGraphic

; Draw the scene
	ld e, 0
	call LoadTitleSceneFrame

; Update palette colors
	ldh a, [rSVBK]
	push af
	ld a, BANK(wBGPals1)
	ldh [rSVBK], a

	ld hl, TitleScreenPalettes
	ld de, wBGPals1
	ld bc, 16 palettes
	rst CopyBytes

	ld hl, TitleScreenPalettes
	ld de, wBGPals2
	ld bc, 16 palettes
	rst CopyBytes

	pop af
	ldh [rSVBK], a

; LY/SCX trickery starts here

	; a = [rSVBK]
	push af
	ld a, BANK(wLYOverrides)
	ldh [rSVBK], a

; Make sure the LYOverrides buffer is empty
	ld hl, wLYOverrides
	xor a
	ld bc, wLYOverridesEnd - wLYOverrides
	rst ByteFill

	pop af
	ldh [rSVBK], a

; The sky's gradient: its handler also scrolls the lines by wLYOverrides
	farcall TitleSky_On
	ld hl, rIE
	set LCD_STAT, [hl]

; Reset audio
	call ChannelsOff
	call EnableLCD

; Set sprite size to 8x16
	ldh a, [rLCDC]
	set rLCDC_SPRITE_SIZE, a
	ldh [rLCDC], a

	ld a, +112
	ldh [hSCX], a
	ld a, 8
	ldh [hSCY], a
	ld a, 7
	ldh [hWX], a
	ld a, -112
	ldh [hWY], a

	ld a, TRUE
	ldh [hCGBPalUpdate], a

; Update BG Map 0 (bank 0)
	ldh [hBGMapMode], a

	xor a
	ld [wSuicuneFrame], a

; Play starting sound effect
	call SFXChannelsOff
	ld de, SFX_TITLE_SCREEN_ENTRANCE
	jmp PlaySFX

TitleSceneAnimate:
	ld hl, wSuicuneFrame
	ld a, [hl]
	ld c, a
	inc [hl]

; Only do this once every 32 frames
	and %11111
	ret nz

	ld a, c
	rlca
	rlca
	rlca
	and %11
	ld e, a ; animation step 0-3
	ld d, 0
	ld hl, TitleSceneFrameOrder
	add hl, de
	ld e, [hl]
	xor a
	ldh [hBGMapMode], a
	call LoadTitleSceneFrame
; Copy the middle third of the screen on this frame and the bottom third on the next
	ld a, $1
	ldh [hBGMapMode], a
	ldh [hBGMapThird], a
	ret

LoadTitleSceneFrame:
; Draw frame e of the scene (rows 10-17): Celebi and Mew float up and down.
	ld hl, TitleSceneFrames
	ld bc, 8 * SCREEN_WIDTH
	ld a, e
	and a
	jr z, .got_frame
.next_frame
	add hl, bc
	dec a
	jr nz, .next_frame
.got_frame
	decoord 0, 10
	rst CopyBytes
	ret

DrawTitleGraphic:
; input:
;   hl: draw location
;   b: height
;   c: width
;   d: tile to start drawing from
;   e: number of tiles to advance for each bgrows
.bgrows
	push de
	push bc
	push hl
.col
	ld a, d
	ld [hli], a
	inc d
	dec c
	jr nz, .col
	pop hl
	ld bc, SCREEN_WIDTH
	add hl, bc
	pop bc
	pop de
	ld a, e
	add d
	ld d, a
	dec b
	jr nz, .bgrows
	ret

TitleSceneAnimGFX:
INCBIN "gfx/title/scene_anim.2bpp.lz"

TitleLogoGFX:
INCBIN "gfx/title/logo.2bpp.lz"

TitleSceneStaticGFX:
INCBIN "gfx/title/scene_static.2bpp.lz"

INCLUDE "gfx/title/scene_map.asm"

TitleScreenPalettes:
INCLUDE "gfx/title/title.pal"
