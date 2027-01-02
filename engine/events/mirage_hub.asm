; The hub shore's changes between runs (roguelike-progression.md): the places the trial ranks
; open (HUB_*), the plaza's statues, the Pokémon of the last winning team, and the tent.

Hub_IsOpen:
; carry if HUB_* a is open. Keeps bc, de and hl.
	push bc
	push de
	ld e, a
	ld d, 0
	ld b, LOCK_HUB
	farcall MirageIsLocked
	pop de
	pop bc
	ccf
	ret

MirageHubOpen::
; special: wScriptVar = TRUE if HUB_* [wScriptVar] is open.
	ld a, [wScriptVar]
	call Hub_IsOpen
	ld a, FALSE
	jr nc, .got
	inc a
.got
	ld [wScriptVar], a
	ret

Hub_BlockAddress:
; hl = where block b, c (x, y) of the map is loaded. Keeps bc and de.
	push bc
	ld hl, wOverworldMapBlocks + 3 * (HUB_SHORE_WIDTH + 6) + 3
	ld a, c
	push bc
	ld bc, HUB_SHORE_WIDTH + 6
	rst AddNTimes
	pop bc
	ld c, b
	ld b, 0
	add hl, bc
	pop bc
	ret

MirageHubBlocks::
; special, in the hub's tiles callback: the blocks of what is open (HubChanges), and the
; statues of the stage themes whose boss was beaten (HubStatues).
	ld hl, HubChanges
.change
	ld a, [hli]
	cp -1
	jr z, .statues
	call Hub_IsOpen
	jr c, .open
	ld de, 5
	add hl, de
	jr .change
.open
	ld a, [hli]
	ld b, a
	ld a, [hli]
	ld c, a ; bc = x, y
	ld a, [hli]
	ld d, a
	ld a, [hli]
	ld e, a ; de = the width, the height
	ld a, [hli]
	push hl
	call .Rectangle
	pop hl
	jr .change

.statues
	ld a, HUB_PLAZA
	call Hub_IsOpen
	ret nc
	ld hl, HubStatues
	ld d, NUM_HUB_STATUE_BLOCKS
.statue
	push de
	ld a, [hli]
	ld b, a
	ld a, [hli]
	ld c, a
	push bc
	ld a, [hli]
	call Hub_ThemeBeaten
	ld d, 0
	jr z, .no_left
	inc d
.no_left
	ld a, [hli]
	call Hub_ThemeBeaten
	jr z, .no_right
	set 1, d
.no_right
	pop bc
	; its block
	push hl
	ld e, d
	ld d, 0
	add hl, de
	ld e, [hl]
	call Hub_BlockAddress
	ld [hl], e
	pop hl
	ld de, 4
	add hl, de
	pop de
	dec d
	jr nz, .statue
	ret

.Rectangle:
; The blocks at b, c (x, y), d wide and e high: a, or with a = 0 those of HubShoreFullBlocks.
	push af
	push bc
	push de
	call Hub_BlockAddress
	push hl
	ld hl, HubShoreFullBlocks
	ld a, c
	push bc
	ld bc, HUB_SHORE_WIDTH
	rst AddNTimes
	pop bc
	ld c, b
	ld b, 0
	add hl, bc ; hl = the full map's
	pop bc ; bc = the loaded map's
	pop de
	push de
.block
	ld a, [hli]
	push hl
	ld hl, sp + 7 ; (the a coming in)
	inc [hl]
	dec [hl]
	jr z, .got_block
	ld a, [hl]
.got_block
	pop hl
	ld [bc], a
	inc bc
	dec d
	jr nz, .block
	pop de
	dec e
	jr z, .done
	; the next row
	push de
	ld a, HUB_SHORE_WIDTH
	sub d
	push af
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	pop af
	add 6
	add c
	ld c, a
	adc b
	sub c
	ld b, a
	jr .block
.done
	pop bc
	pop af
	ret

Hub_ThemeBeaten:
; nz if a boss of stage theme a was ever beaten. Keeps bc, de and hl.
	push hl
	push bc
	ld b, a
	ld hl, wBossThemesBeaten
	farcall Mirage_ReadRun
	inc b
.bit
	dec b
	jr z, .got_bit
	srl a
	jr .bit
.got_bit
	and 1
	pop bc
	pop hl
	ret

MirageNoteBossTheme::
; The boss of stage [wStageNumber] is beaten: its theme is noted for the hub's statues. Not
; the Champion, who has none.
	ld hl, wStageNumber
	farcall Mirage_ReadStage
	farcall Mirage_IsChampion
	ret z
	farcall Mirage_StageTheme
	ld b, a
	ld a, 1
	inc b
.bit
	dec b
	jr z, .got_bit
	add a
	jr .bit
.got_bit
	ld b, a
	ld hl, wBossThemesBeaten
	farcall Mirage_ReadRun
	or b
	farjp Mirage_WriteRun

MirageStatueText::
; special: prints what the statue of stage theme [wScriptVar] says in the open text box.
	ld a, [wScriptVar]
	push af
	ld hl, .Themes
	call Hub_Entry
	ld hl, wStringBuffer1
.copy
	ld a, [de]
	inc de
	ld [hli], a
	cp '@'
	jr nz, .copy
	pop af
	call Hub_ThemeBeaten
	ld hl, .Statue
	jr nz, .got_text
	ld hl, .Empty
.got_text
	jmp PrintText

.Themes:
	table_width 2
	dw .Forest, .Meadow, .Coast, .Cave, .Volcano, .Snowfield, .Ruins, .Peak
	assert_table_length NUM_STAGE_THEMES
.Forest:    db "Forest@"
.Meadow:    db "Meadow@"
.Coast:     db "Coast@"
.Cave:      db "Cave@"
.Volcano:   db "Volcano@"
.Snowfield: db "Snowfield@"
.Ruins:     db "Ruins@"
.Peak:      db "Peak@"

.Statue:
	text "For the boss of"
	line "the @"
	text_ram wStringBuffer1
	text ","
	cont "beaten in a trial."
	done

.Empty:
	text "A bare pedestal."
	line "It reads: “The"
	cont "@"
	text_ram wStringBuffer1
	text "”."
	done

Hub_Entry:
; de = entry a of the table of pointers at hl
	add a
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ret

MirageHubResidents::
; special: the first NUM_HUB_RESIDENTS Pokémon of the last team in the Hall of Fame get the
; sprite slots from SPRITE_MON_2 on. wScriptVar = how many there are (0 before any win).
	xor a
	ld [wScriptVar], a
	ld a, [wHallOfFameCount]
	and a
	ret z
	ld b, 0
.mon
	ld a, b
	call Hub_ResidentSpecies
	jr nc, .done
	; its slot
	ld a, b
	push hl
	ld hl, wMonSpriteSpecies + 2 * (SPRITE_MON_2 - SPRITE_MON_1)
	add a
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	pop de
	ld [hl], e
	inc hl
	ld [hl], d
	inc b
	ld a, b
	cp NUM_HUB_RESIDENTS
	jr nz, .mon
.done
	ld a, b
	ld [wScriptVar], a
	ret

Hub_ResidentSpecies:
; hl = the species index of Pokémon a of the last team in the Hall of Fame, with bit 7 of h
; set if it is known to be shiny; no carry if there is none. Keeps b.
	push bc
	ld c, a
	ld a, BANK(sHallOfFame)
	call OpenSRAM
	ld a, c
	ld hl, sHallOfFame1Mon1Species
	ld bc, HOF_MON_LENGTH
	rst AddNTimes
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call CloseSRAM
	pop bc
	cp -1
	jr z, .none ; the end of the team
	ld a, h
	and 1 << HOF_SHINY_KNOWN_F | 1 << HOF_SHINY_F
	cp 1 << HOF_SHINY_KNOWN_F | 1 << HOF_SHINY_F
	ld a, h
	res HOF_SHINY_KNOWN_F, a
	res HOF_SHINY_F, a
	jr nz, .got_high
	set 7, a
.got_high
	ld h, a
	or l
	jr z, .none
	scf
	ret
.none
	and a
	ret

MirageResidentText::
; special: resident [wScriptVar] of the hub cries, and its line is printed in the open text box.
	ld a, [wScriptVar]
	call Hub_ResidentSpecies
	ret nc
	res 7, h
	call GetPokemonIDFromIndex
	ld [wNamedObjectIndex], a
	push af
	call GetPokemonName
	pop af
	call PlayMonCry
	ld a, [wScriptVar]
	ld hl, .Texts
	call Hub_Entry
	ld h, d
	ld l, e
	jmp PrintText

.Texts:
	table_width 2
	dw .Proud, .Sun, .Flowers, .Again
	assert_table_length NUM_HUB_RESIDENTS

.Proud:
	text_ram wStringBuffer1
	text " won"
	line "the trial with"
	cont "you. It's proud!"
	done

.Sun:
	text_ram wStringBuffer1
	text_start
	line "listens to the"
	cont "waves."
	done

.Flowers:
	text_ram wStringBuffer1
	text_start
	line "is rolling in the"
	cont "grass."
	done

.Again:
	text_ram wStringBuffer1
	text_start
	line "looks ready for"
	cont "another trial!"
	done

MirageHubStuck::
; special: wScriptVar = TRUE if the player stands where nobody can (a save from before the
; map was changed).
	ld a, [wXCoord]
	add 4
	ld d, a
	ld a, [wYCoord]
	add 4
	ld e, a
	call GetCoordTileCollision
	call GetTilePermission
	and a
	jr z, .got
	ld a, TRUE
.got
	ld [wScriptVar], a
	ret

MirageTent::
; special: the tent's page, the player's look and outfit color; the map and the speech
; textbox are back after it.
	farcall FadeOutToWhite
	farcall TentPage
	; the outfit's color on the map
	farcall LoadPlayerColor
	ld a, d
	ld [wMapObjects + PLAYER_OBJECT * MAPOBJECT_LENGTH + MAPOBJECT_PALETTE], a
	dec a ; PAL_NPC_* -> PAL_OW_*
	ld [wObjectStructs + PLAYER * OBJECT_LENGTH + OBJECT_PAL_INDEX], a
	call UpdatePlayerSprite
	jmp ReturnToMapWithSpeechTextbox

INCLUDE "game/data/run/hub_changes.asm"
