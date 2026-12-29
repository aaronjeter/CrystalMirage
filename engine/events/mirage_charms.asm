; Crystal Mirage's charms outside battle: the charms the run owns (wCharmsOwned), who wears
; them, giving a picked charm or ability to a party Pokémon, the Charms list (the Start
; menu's entry, laid out like a Pack pocket), the party menu's Charm entry and the stats
; screen's extras page. A Pokémon has two charm slots: 0 is its MON_CHARM, 1 is in its
; extras entry (engine/battle/extras.asm), open from a later stage. "Worn" isn't saved: it's
; looked up in the party.

INCLUDE "data/charms/names.asm"
INCLUDE "data/charms/descriptions.asm"
INCLUDE "data/charms/pictures.asm"

; ---------------------------------------------------------------- the owned charms

IsCharmOwned::
; carry if the player owns charm a. Preserves bc, de and hl.
	push hl
	push bc
	ld b, a
	ld c, MAX_CHARMS_OWNED
	ld hl, wCharmsOwned
.loop
	ld a, BANK(wCharmsOwned)
	call GetFarWRAMByte
	cp b
	scf
	jr z, .done
	inc hl
	dec c
	jr nz, .loop
	and a
.done
	pop bc
	pop hl
	ret

CountOwnedCharms::
; a = how many charms the player owns. Preserves de.
	ld hl, wCharmsOwned
	ld c, 0
.loop
	ld a, BANK(wCharmsOwned)
	call GetFarWRAMByte
	and a
	ld a, c
	ret z
	inc hl
	inc c
	ld a, c
	cp MAX_CHARMS_OWNED
	jr nz, .loop
	ret

AddOwnedCharm::
; The player gets charm a (nothing happens if they own it, or MAX_CHARMS_OWNED charms).
	ld b, a
	call IsCharmOwned
	ret c
	push bc
	call CountOwnedCharms
	pop bc
	cp MAX_CHARMS_OWNED
	ret nc
	ld hl, wCharmsOwned
	call Charms_AddAToHL
	ld c, BANK(wCharmsOwned)
	ld a, b
	; fallthrough
Charms_WriteWRAM:
; [c:hl] = a. Preserves bc, de and hl.
	push bc
	ld b, a
	ldh a, [rSVBK]
	push af
	ld a, c
	ldh [rSVBK], a
	ld [hl], b
	pop af
	ldh [rSVBK], a
	pop bc
	ret

Charms_AddAToHL:
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	ret

GetGivePick:
; a = the charm or ability being given. Preserves bc, de and hl.
	push hl
	ld hl, wGivePick
	ld a, BANK(wGivePick)
	call GetFarWRAMByte
	pop hl
	ret

SetGivePick:
; Preserves bc, de and hl.
	push hl
	push bc
	ld hl, wGivePick
	ld c, BANK(wGivePick)
	call Charms_WriteWRAM
	pop bc
	pop hl
	ret

GetGiveSlot:
; e = the slot being given to. Preserves bc, d and hl.
	push hl
	ld hl, wGiveSlot
	ld a, BANK(wGiveSlot)
	call GetFarWRAMByte
	ld e, a
	pop hl
	ret

SetGiveSlot:
; Preserves bc, de and hl.
	push hl
	push bc
	ld hl, wGiveSlot
	ld c, BANK(wGiveSlot)
	ld a, e
	call Charms_WriteWRAM
	pop bc
	pop hl
	ret

; ---------------------------------------------------------------- wearing

GetCharmSlot:
; a = the charm party Pokémon wCurPartyMon wears in slot e (0: none). Preserves bc and de.
	push de
	push bc
	ld a, e
	and a
	jr nz, .second
	ld a, MON_CHARM
	call GetPartyParamLocation
	ld a, [hl]
	and CHARM_INDEX_MASK
	jr .done

.second
	farcall GetMonExtras
	ld a, d
.done
	pop bc
	pop de
	ret

SetCharmSlot:
; Party Pokémon wCurPartyMon wears charm d (0: none) in slot e.
	ld a, e
	and a
	jr nz, .second
	push de
	ld a, MON_CHARM
	call GetPartyParamLocation
	pop de
	ld [hl], d
	ret

.second
	call GetCharmSlot
	cp d
	ret z ; (no entry is taken for nothing)
	ld e, RUN_EXTRA_CHARM
	farjp SetMonExtra

CharmWearer:
; carry if a party Pokémon wears charm a: b = the Pokémon, e = the slot. Preserves
; wCurPartyMon.
	ld d, a
	ld a, [wCurPartyMon]
	push af
	xor a
	ld [wCurPartyMon], a
.mon
	ld a, [wCurPartyMon]
	ld hl, wPartyCount
	cp [hl]
	jr nc, .none
	ld e, 0
	call GetCharmSlot
	cp d
	jr z, .found
	inc e
	call GetCharmSlot
	cp d
	jr z, .found
	ld hl, wCurPartyMon
	inc [hl]
	jr .mon

.found
	ld a, [wCurPartyMon]
	ld b, a
	pop af
	ld [wCurPartyMon], a
	scf
	ret

.none
	pop af
	ld [wCurPartyMon], a
	and a
	ret

TakeOffCharm:
; Charm a isn't worn by anyone any more. Preserves wCurPartyMon.
	call CharmWearer
	ret nc
	ld a, [wCurPartyMon]
	push af
	ld a, b
	ld [wCurPartyMon], a
	ld d, 0
	call SetCharmSlot
	pop af
	ld [wCurPartyMon], a
	ret

SecondCharmSlotOpen:
; carry if the second charm slot is open at this stage. Preserves de.
	push de
	ld e, RUN_EXTRA_CHARM
	farcall ExtraSlotOpen
	pop de
	ret

; ---------------------------------------------------------------- names

CopyCharmName:
; wStringBuffer2 = charm a's name. Preserves bc and de.
	push de
	push bc
	ld hl, CharmNames
	call GetCharmTableEntry
	ld d, h
	ld e, l
	ld hl, wStringBuffer2
.loop
	ld a, [de]
	ld [hli], a
	inc de
	cp '@'
	jr nz, .loop
	pop bc
	pop de
	ret

GetCharmTableEntry:
; hl = charm a's entry in the table of words at hl.
	add a ; (a charm's index has 7 bits)
	call Charms_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ret

PickName::
; The pick-one screen: wStringBuffer2 = the name of charm (PICK_CHARMS), ability
; (PICK_ABILITIES) or boon (PICK_BOONS) [wNamedObjectIndex], or of the rest (PICK_REST).
	ld a, [wPickMode]
	cp PICK_REST
	jr nz, .not_rest
	ld hl, .Rest
	ld de, wStringBuffer2
	ld bc, .RestEnd - .Rest
	rst CopyBytes
	ret
.Rest: db "Rest@"
.RestEnd
.not_rest
	cp PICK_BOONS
	jr nz, .not_boon
	farjp RunBoonName
.not_boon
	cp PICK_CHARMS
	ld a, [wNamedObjectIndex]
	jr z, CopyCharmName
	farjp GetAbilityName

PickPictureItem::
; The pick-one screen: a = the item whose picture option a has: itself, or a stand-in for
; a charm or an ability. Preserves bc, de and hl.
	push hl
	push de
	push bc
	ld b, a
	ld a, [wPickMode]
	ld hl, BERRY_JUICE
	cp PICK_REST
	jr z, .item
	cp PICK_BOONS
	jr nz, .not_boon
	ld a, b
	farcall RunBoonPictureItem
	jr .done
.not_boon
	cp PICK_CHARMS
	ld a, b
	jr c, .done
	jr z, .charm
	ld hl, ABILITY_CAPSULE
.item
	call GetItemIDFromIndex
	jr .done

.charm
	call CharmPictureItem
.done
	pop bc
	pop de
	pop hl
	ret

CharmPictureItem:
; a = the ID of the item whose picture charm a has.
	ld hl, CharmPictures
	call GetCharmTableEntry
	jmp GetItemIDFromIndex

PickDescription::
; The pick-one screen's text box: the highlighted charm's or ability's ([wCurSpecies])
; description, or the rest's.
	ld a, [wPickMode]
	cp PICK_REST
	jr nz, .not_rest
	hlcoord 1, 14
	ld de, .Rest
	jmp PlaceString
.Rest:
	db   "Heals the party by"
	next "two fifths, now.@"
.not_rest
	cp PICK_BOONS
	jr nz, .not_boon
	ld a, [wCurSpecies]
	hlcoord 1, 14
	farjp PlaceRunBoonDescription
.not_boon
	cp PICK_CHARMS
	ld a, [wCurSpecies]
	hlcoord 1, 14
	jr z, PlaceCharmDescription
	farjp PlaceAbilityDescription

PlaceCharmDescription:
; charm a's description at hl
	push hl
	ld hl, CharmDescriptions
	call GetCharmTableEntry
	ld d, h
	ld e, l
	pop hl
	jmp PlaceString

MirageGivePickName::
; special: wStringBuffer3 = the name of the charm (wScriptVar = MIRAGE_PICK_CHARM), boon
; (MIRAGE_PICK_BOON) or ability just picked (wGivePick). Keeps wScriptVar.
	ld a, [wScriptVar]
	cp MIRAGE_PICK_BOON
	jr nz, .not_boon
	call GetGivePick
	ld [wNamedObjectIndex], a
	farcall RunBoonName
	jr .copy
.not_boon
	cp MIRAGE_PICK_CHARM
	call GetGivePick
	jr z, .charm
	farcall GetAbilityName
	jr .copy

.charm
	call CopyCharmName
.copy
	ld hl, wStringBuffer2
	ld de, wStringBuffer3
	ld bc, STRING_BUFFER_LENGTH
	rst CopyBytes
	ret

MirageSlotOpened::
; special: after a stage-up, wScriptVar = TRUE if it opened an extras slot (its name in
; wStringBuffer3), else FALSE.
	ld hl, wRunStage
	ld a, BANK(wRunStage)
	call GetFarWRAMByte
	ld de, .Charm2
	cp 2
	jr z, .opened
	ld de, .Ability2
	cp 3
	jr z, .opened
	xor a ; FALSE
	ld [wScriptVar], a
	ret

.opened
	ld a, TRUE
	ld [wScriptVar], a
	ld h, d
	ld l, e
	ld de, wStringBuffer3
	ld bc, STRING_BUFFER_LENGTH
	rst CopyBytes
	ret

.Charm2: db "second charm@"
	ds STRING_BUFFER_LENGTH - (@ - .Charm2)
.Ability2: db "2nd new ability@"
	ds STRING_BUFFER_LENGTH - (@ - .Ability2)

; ---------------------------------------------------------------- boxes

Charms_Say:
; Text hl (it ends in a prompt) in a text box over the screen.
	push hl
	ld hl, CharmsTextboxHeader
	call LoadMenuHeader
	pop hl
	call PrintText
	jmp ExitMenu

Charms_Ask:
; Text hl and a yes/no box; carry if no.
	push hl
	ld hl, CharmsTextboxHeader
	call LoadMenuHeader
	pop hl
	call PrintText
	call YesNoBox
	push af
	call ExitMenu
	pop af
	ret

CharmsTextboxHeader:
	db MENU_BACKUP_TILES ; flags
	menu_coords 0, 12, SCREEN_WIDTH - 1, SCREEN_HEIGHT - 1

Charms_ChooseSlotMenu:
; A menu of two slots: the names in wStringBuffer3 + SLOTMENU_NAMES. e = the slot (0 or 1);
; carry if B.
	ld hl, wStringBuffer3
	call LoadMenuHeader
	call VerticalMenu
	push af
	call ExitMenu
	pop af
	ret c
	ld a, [wMenuCursorY]
	dec a
	ld e, a
	and a
	ret

DEF SLOTMENU_NAMES EQU 10 ; the header and the data's flags and count

Charms_StartSlotMenu:
; The slot menu's header in wStringBuffer3; de = where the two names go. Preserves bc.
	push bc
	ld hl, .Header
	ld de, wStringBuffer3
	ld bc, SLOTMENU_NAMES
	rst CopyBytes
	pop bc
	ld de, wStringBuffer3 + SLOTMENU_NAMES
	ret

.Header:
	db MENU_BACKUP_TILES ; flags
	menu_coords 2, 7, SCREEN_WIDTH - 1, TEXTBOX_Y - 1
	dw wStringBuffer3 + 8
	db 1 ; default option
	db STATICMENU_CURSOR | STATICMENU_NO_TOP_SPACING ; flags
	db 2 ; items
	assert @ - .Header == SLOTMENU_NAMES

Charms_CopyName:
; the string at hl to de, its '@' too
.loop
	ld a, [hli]
	ld [de], a
	inc de
	cp '@'
	jr nz, .loop
	ret

ChooseCharmSlot:
; e = the charm slot of party Pokémon wCurPartyMon to use: 0 while the second is closed,
; else chosen from a menu of what's in them; carry if B.
	ld e, 0
	call SecondCharmSlotOpen
	ret nc
	call Charms_StartSlotMenu
	ld c, 0
.name
	push bc
	push de
	ld e, c
	call GetCharmSlot
	pop de
	and a
	ld hl, CharmsEmptyString
	jr z, .copy
	call CopyCharmName
	ld hl, wStringBuffer2
.copy
	call Charms_CopyName
	pop bc
	inc c
	ld a, c
	cp 2
	jr nz, .name
	jr Charms_ChooseSlotMenu

CharmsEmptyString:
	db "Empty slot@"

; ---------------------------------------------------------------- choosing a Pokémon

Charms_OpenPartyScreen:
	call FadeToMenu
Charms_ReopenPartyScreen:
	call ClearBGPalettes
	call ClearScreen
	call DelayFrame
	call LoadStandardFont ; the overworld leaves parts of it out
	ld b, SCGB_PACKPALS
	jmp GetSGBLayout

Charms_ChooseMon:
; The party menu; carry if cancelled. An Egg can't be chosen.
	call ClearBGPalettes
	farcall LoadPartyMenuGFX
	farcall InitPartyMenuWithCancel
	farcall InitPartyMenuGFX
	ld a, PARTYMENUACTION_GIVE_ITEM
	ld [wPartyMenuActionText], a
.loop
	farcall WritePartyMenuTilemap
	farcall PlacePartyMenuText
	call WaitBGMap
	call SetDefaultBGPAndOBP
	call DelayFrame
	farcall PartyMenuSelect
	ret c
	ld a, [wCurPartySpecies]
	cp EGG
	jr z, .egg
	ld a, [wCurPartyMon]
	ld hl, wPartyMonNicknames
	call GetNickname
	and a
	ret

.egg
	ld de, SFX_WRONG
	call PlaySFX
	call WaitSFX
	jr .loop

MirageGiveCharm::
; special: the party menu to give the picked charm (wGivePick) to a party Pokémon. B leaves
; it with the charms.
	call Charms_OpenPartyScreen
	call GiveCharmFromParty
	jmp CloseSubmenu

GiveCharmFromParty:
	call Charms_ChooseMon
	ret c
	call ChooseCharmSlot
	jr c, GiveCharmFromParty
	call WearPickedCharm
	ld a, [wCurPartyMon]
	ld hl, wPartyMonNicknames
	call GetNickname
	call GetGivePick
	call CopyCharmName
	ld hl, .WearsText
	jmp Charms_Say

.WearsText:
	text_ram wStringBuffer1
	text " put on"
	line "the @"
	text_ram wStringBuffer2
	text "!"
	prompt

WearPickedCharm:
; Party Pokémon wCurPartyMon wears charm wGivePick in slot e, and nobody else does.
	call SetGiveSlot
	call GetGivePick
	call TakeOffCharm
	call GetGivePick
	ld d, a
	call GetGiveSlot
	call SetCharmSlot
	ld de, SFX_FULL_HEAL
	jmp PlaySFX

; ---------------------------------------------------------------- giving an ability

MirageGiveAbility::
; special: the party menu to give the picked ability (wGivePick) to a party Pokémon: in its
; first open extra ability slot that's empty, or in place of one it has (asked). B leaves
; the ability behind (asked).
	call Charms_OpenPartyScreen
.choose
	call Charms_ChooseMon
	jr nc, .chosen
	call .PickName
	ld hl, .LeaveText
	call Charms_Ask
	jr c, .choose
	jmp CloseSubmenu

.chosen
	call MonHasPickedAbility
	jr nc, .new
	call .PickName
	ld de, SFX_WRONG
	call PlaySFX
	ld hl, .HasText
	call Charms_Say
	jr .choose

.new
	call .FindSlot
	jr c, .choose
	push de
	call GetGivePick
	pop de
	ld d, a
	farcall SetMonExtra
	call .PickName
	ld de, SFX_FULL_HEAL
	call PlaySFX
	ld hl, .GotText
	call Charms_Say
	jmp CloseSubmenu

.PickName:
; wStringBuffer1 = the Pokémon's nickname, wStringBuffer2 = the ability
	ld a, [wCurPartyMon]
	ld hl, wPartyMonNicknames
	call GetNickname
	call GetGivePick
	farjp GetAbilityName

.FindSlot:
; e = the extra ability slot to use; carry if the player keeps what's there
	farcall GetMonExtras
	ld e, RUN_EXTRA_ABILITY_1
	ld a, b
	and a
	ret z
	push bc
	ld e, RUN_EXTRA_ABILITY_2
	farcall ExtraSlotOpen
	pop bc
	jr nc, .replace_first
	ld a, c
	and a
	ret z
	; both are taken: which one goes?
	push bc
	ld hl, .FullText
	call Charms_Say
	pop bc
	call Charms_StartSlotMenu
	ld a, b
	call .CopyAbility
	ld a, c
	call .CopyAbility
	jmp Charms_ChooseSlotMenu
	assert RUN_EXTRA_ABILITY_1 == 0 && RUN_EXTRA_ABILITY_2 == 1

.replace_first
	ld a, b
	farcall GetAbilityName
	ld hl, .ReplaceText
	call Charms_Ask
	ld e, RUN_EXTRA_ABILITY_1
	ret

.CopyAbility:
	push bc
	farcall GetAbilityName
	ld hl, wStringBuffer2
	call Charms_CopyName
	pop bc
	ret

.LeaveText:
	text "Leave the ability"
	line "@"
	text_ram wStringBuffer2
	text "?"
	done

.HasText:
	text_ram wStringBuffer1
	text " has"
	line "@"
	text_ram wStringBuffer2
	text "!"
	prompt

.FullText:
	text "Which bonus"
	line "ability goes?"
	prompt

.ReplaceText:
	text "Replace"
	line "@"
	text_ram wStringBuffer2
	text "?"
	done

.GotText:
	text_ram wStringBuffer1
	text " gained"
	line "@"
	text_ram wStringBuffer2
	text "!"
	prompt

MonHasPickedAbility:
; carry if party Pokémon wCurPartyMon has the ability wGivePick: its own or an extra one
; (a charm never has an ability of the Ability round's).
	call GetGivePick
	push af
	ld a, MON_SPECIES
	call GetPartyParamLocation
	farcall GetMonAbility
	ld b, a
	pop af
	cp b
	scf
	ret z
	push af
	farcall GetMonExtras
	pop af
	cp b
	scf
	ret z
	cp c
	scf
	ret z
	and a
	ret

; ---------------------------------------------------------------- the party menu's entry

MonCharmMenu::
; The party menu's Charm entry for party Pokémon wCurPartyMon: give it a charm, or take
; the one it wears.
	call ChooseCharmSlot
	ret c
	call SetGiveSlot
	call GetCharmSlot
	and a
	jr z, .give
	ld hl, .SwapMenuHeader
	call LoadMenuHeader
	call VerticalMenu
	push af
	call ExitMenu
	pop af
	ret c
	ld a, [wMenuCursorY]
	dec a
	jr z, .give
	dec a
	ret nz ; Cancel
	call GetGiveSlot
	ld d, 0
	call SetCharmSlot
	ld de, SFX_READ_TEXT_2
	jmp PlaySFX

.give
	ld a, TRUE
	call CharmsList
	ret c
	call GetGiveSlot
	jmp WearPickedCharm

.SwapMenuHeader:
	db MENU_BACKUP_TILES ; flags
	menu_coords 11, 5, SCREEN_WIDTH - 1, TEXTBOX_Y - 1
	dw .SwapMenuData
	db 1 ; default option

.SwapMenuData:
	db STATICMENU_CURSOR | STATICMENU_NO_TOP_SPACING ; flags
	db 3 ; items
	db "Swap@"
	db "Take@"
	db "Cancel@"

; ---------------------------------------------------------------- the Charms list

CharmsMenu::
; The Start menu's Charms: the list, where A on a charm gives it or takes it off.
.list
	xor a ; FALSE
	call CharmsList
	ret c
	call Charms_ReopenPartyScreen
	call GiveCharmFromParty
	jr .list

CharmsList:
; The owned charms, laid out like the Pack. a = TRUE: A chooses a charm (wGivePick; moving
; a worn one is asked), carry if none. a = FALSE: A opens Give, Take (if it's worn) and
; Cancel; no carry with wGivePick to give, carry when the player leaves.
	ld b, a
	ld a, [wCurPocket]
	push af
	push bc
	ld a, KEY_ITEM_POCKET ; the bag picture
	ld [wCurPocket], a
	call CharmsList_Build
	call CharmsList_InitGFX
	ld a, 1
	ld [wMenuCursorPosition], a
	xor a
	ld [wMenuScrollPosition], a
.menu
	ld hl, CharmsListMenuHeader
	call CopyMenuHeader
	call ScrollingMenu
	ld a, [wMenuJoypad]
	cp B_BUTTON
	jr z, .leave
	ld a, [wMenuCursorY]
	ld [wMenuCursorPosition], a
	ld a, [wMenuSelection]
	cp -1
	jr z, .leave
	call SetGivePick
	pop bc
	push bc
	ld a, b
	and a
	jr nz, .choose
	call .GiveTakeMenu
	jr c, .menu ; Cancel, or taken off
.choose
	call .AskMove
	jr c, .menu
	pop bc
	pop af
	ld [wCurPocket], a
	and a
	ret

.leave
	pop bc
	pop af
	ld [wCurPocket], a
	scf
	ret

.AskMove:
; If a party Pokémon wears charm wGivePick: move it? Carry if no.
	call GetGivePick
	call CharmWearer
	ret nc
	ld a, b
	ld hl, wPartyMonNicknames
	call GetNickname
	ld hl, .MoveText
	call Charms_Ask
	ret

.MoveText:
	text_ram wStringBuffer1
	text " wears"
	line "it. Move it?"
	done

.GiveTakeMenu:
; no carry: Give
	call GetGivePick
	call CharmWearer
	ld hl, .GiveMenuHeader
	jr nc, .got_menu
	ld hl, .GiveTakeMenuHeader
.got_menu
	push af
	call LoadMenuHeader
	call VerticalMenu
	push af
	call ExitMenu
	pop af
	jr c, .cancel
	pop bc ; c = the flags: carry if worn
	ld a, [wMenuCursorY]
	dec a
	ret z ; Give (no carry)
	dec a
	scf
	ret nz ; Cancel, after Take
	bit 4, c ; the carry flag
	scf
	ret z ; Cancel
	call GetGivePick
	call TakeOffCharm
	ld de, SFX_READ_TEXT_2
	call PlaySFX
	scf
	ret

.cancel
	pop bc
	scf
	ret

.GiveMenuHeader:
	db MENU_BACKUP_TILES ; flags
	menu_coords 11, 7, SCREEN_WIDTH - 1, TEXTBOX_Y - 1
	dw .GiveMenuData
	db 1 ; default option

.GiveMenuData:
	db STATICMENU_CURSOR | STATICMENU_NO_TOP_SPACING ; flags
	db 2 ; items
	db "Give@"
	db "Cancel@"

.GiveTakeMenuHeader:
	db MENU_BACKUP_TILES ; flags
	menu_coords 11, 5, SCREEN_WIDTH - 1, TEXTBOX_Y - 1
	dw .GiveTakeMenuData
	db 1 ; default option

.GiveTakeMenuData:
	db STATICMENU_CURSOR | STATICMENU_NO_TOP_SPACING ; flags
	db 3 ; items
	db "Give@"
	db "Take@"
	db "Cancel@"

CharmsListMenuHeader:
	db MENU_BACKUP_TILES ; flags
	menu_coords 7, 1, SCREEN_WIDTH - 1, TEXTBOX_Y - 1
	dw .MenuData
	db 1 ; default option

.MenuData:
	db STATICMENU_WRAP | STATICMENU_CURSOR ; flags
	db 5, 8 ; rows, columns
	db SCROLLINGMENU_ITEMS_NORMAL ; item format
	dbw 0, wBoonsListCount
	dba CharmsList_PlaceName
	dba CharmsList_PlaceWearer
	dba CharmsList_UpdateDescription

CharmsList_Build:
; wBoonsListCount and wBoonsList (shared with the boon list): the owned charms in the
; order they were picked, -1 after them
	ld hl, wCharmsOwned
	ld de, wBoonsList
	ld c, 0
.loop
	ld a, BANK(wCharmsOwned)
	call GetFarWRAMByte
	and a
	jr z, .done
	inc hl
	ld [de], a
	inc de
	inc c
	ld a, c
	cp MAX_CHARMS_OWNED
	jr nz, .loop
.done
	ld a, -1
	ld [de], a
	ld a, c
	ld [wBoonsListCount], a
	ret
	assert MAX_CHARMS_OWNED <= NUM_BOONS

CharmsList_InitGFX:
; the Pack's screen, with the Charms label
	call ClearBGPalettes
	call ClearTilemap
	call ClearSprites
	call DisableLCD
	ld hl, PackMenuGFX
	ld de, vTiles2
	lb bc, BANK(PackMenuGFX), 80
	call DecompressRequest2bpp
	ld de, CharmsLabelGFX
	ld hl, vTiles2 tile $60
	lb bc, BANK(CharmsLabelGFX), 5
	call Get2bpp
	hlcoord 0, 1
	ld bc, 11 * SCREEN_WIDTH
	ld a, $24
	rst ByteFill
	hlcoord 5, 1
	lb bc, 11, 15
	call ClearBox
	hlcoord 0, 0
	ld bc, SCREEN_WIDTH
	ld a, $28
	rst ByteFill
	hlcoord 0, 0
	ld a, $60
	ld c, 5
.label
	ld [hli], a
	inc a
	dec c
	jr nz, .label
	farcall PlacePackGFX
	hlcoord 0, SCREEN_HEIGHT - 4 - 2
	lb bc, 4, SCREEN_WIDTH - 2
	call Textbox
	call EnableLCD
	farcall DrawPackGFX
	farjp Pack_InitColors

CharmsList_PlaceName:
	push de
	ld a, [wMenuSelection]
	call CopyCharmName
	pop hl
	ld de, wStringBuffer2
	jmp PlaceString

CharmsList_PlaceWearer:
; the nickname of who wears it, under its name (de = the name's position + the menu's 8
; columns)
	push de
	ld a, [wMenuSelection]
	call CharmWearer
	pop de
	ret nc
	ld hl, SCREEN_WIDTH - 7
	add hl, de
	push hl
	ld a, b
	ld hl, wPartyMonNicknames
	call GetNickname
	pop hl
	ld de, wStringBuffer1
	jmp PlaceString

CharmsList_UpdateDescription:
	hlcoord 0, 12
	lb bc, 4, SCREEN_WIDTH - 2
	call Textbox
	ld a, [wMenuSelection]
	cp -1
	jr z, .no_picture
	hlcoord 1, 14
	call PlaceCharmDescription
	ld a, [wMenuSelection]
	call CharmPictureItem
	ld [wCurSpecies], a
.no_picture
	farjp ShowPackItemPicture

CharmsLabelGFX:
INCBIN "gfx/pack/charms_label.2bpp"

; ---------------------------------------------------------------- the stats screen

DEF BUILD_ENTRIES   EQU 6   ; the build page's rows
DEF BUILD_NO_CURSOR EQU $ff
	const_def
	const BUILD_ABILITY
	const BUILD_ITEM
	const BUILD_CHARM
DEF wBuildPageCursor EQUS "wStringBuffer4" ; the row under the cursor, or BUILD_NO_CURSOR

StatsScreen_FirstPage::
; a = the page the stats screen opens on: the orange one (the build page) in a run.
	farcall MirageRunActive
	ld a, PINK_PAGE
	ret nc
	ld a, ORANGE_PAGE
	ret

StatsScreen_BuildSubpage::
; A on the stats screen's orange page. In a run: a cursor over the build page's rows (Up
; and Down, around the ends), the description under the list follows it; A or B ends it.
; Out: carry outside a run (nothing was done).
	farcall MirageRunActive
	ccf
	ret c
	call PlayClickSFX
	xor a
.set
	ld [wBuildPageCursor], a
	call .Show
.loop
	call DelayFrame
	call GetJoypad
	ldh a, [hJoyPressed]
	ld c, a
	and A_BUTTON | B_BUTTON
	jr nz, .exit
	ld a, [wBuildPageCursor]
	bit D_UP_F, c
	jr nz, .up
	bit D_DOWN_F, c
	jr z, .loop
	inc a
	cp BUILD_ENTRIES
	jr c, .set
	xor a
	jr .set

.up
	and a
	jr nz, .not_first
	ld a, BUILD_ENTRIES
.not_first
	dec a
	jr .set

.exit
	call PlayClickSFX
	ld a, BUILD_NO_CURSOR
	ld [wBuildPageCursor], a
	call .Show
	and a
	ret

.Show:
	xor a
	ldh [hBGMapMode], a
	call BuildPage_Draw
	farjp HDMATransferTilemapToWRAMBank3

MirageBuildPage::
; The stats screen's orange page in a run, for the Pokémon in wTempMon: a row each for its
; ability, its two extra abilities, its held item and its two charms, with what the row is
; at the right; under a divider, the description of the row under the cursor (of the first
; row without a cursor).
	ld a, BUILD_NO_CURSOR
	ld [wBuildPageCursor], a
BuildPage_Draw:
	hlcoord 0, 8
	lb bc, 10, SCREEN_WIDTH
	call ClearBox
	ld c, 0
.row
	push bc
	call BuildPage_Row
	pop bc
	inc c
	ld a, c
	cp BUILD_ENTRIES
	jr c, .row
	hlcoord 0, 14
	ld bc, SCREEN_WIDTH
	ld a, $62 ; horizontal divider (empty HP/exp bar)
	rst ByteFill
	ld a, [wBuildPageCursor]
	cp BUILD_NO_CURSOR
	jr nz, .got_row
	xor a
.got_row
	ld c, a
	call BuildPage_Entry
	and a
	ret z
	hlcoord 1, 15
	inc b
	dec b ; BUILD_ABILITY?
	jr z, .ability
	dec b ; BUILD_ITEM?
	jr z, .item
	call PlaceCharmDescription
	jr .second_line

.ability
	farcall PlaceAbilityDescription
	jr .second_line

.item
	ld b, a
	ld a, [wCurSpecies]
	push af
	ld a, b
	ld [wCurSpecies], a
	decoord 1, 15
	farcall PrintItemDescription
	pop af
	ld [wCurSpecies], a
.second_line
	; a description's second line is two rows down: up to row 16
	hlcoord 0, 17
	decoord 0, 16
	ld bc, SCREEN_WIDTH
	rst CopyBytes
	hlcoord 0, 17
	ld bc, SCREEN_WIDTH
	ld a, ' '
	rst ByteFill
	ret

BuildPage_Entry:
; c = a row of the build page. Out: a = what it holds (0: nothing), b = BUILD_*, e = its
; RUN_EXTRA_* slot ($ff: not one of those). Keeps c.
	ld a, c
	and a
	jr z, .own_ability
	cp 3
	jr z, .item
	cp 4
	jr z, .charm
	push bc
	ld a, [wTempMonFlags]
	farcall GetFlagsExtras
	ld h, b
	ld l, c
	pop bc
	ld a, c
	dec a
	jr z, .ability_1
	dec a
	jr z, .ability_2
	ld a, d
	ld b, BUILD_CHARM
	ld e, RUN_EXTRA_CHARM
	ret

.ability_1
	ld a, h
	ld e, RUN_EXTRA_ABILITY_1
	jr .ability

.ability_2
	ld a, l
	ld e, RUN_EXTRA_ABILITY_2
	jr .ability

.own_ability
	push bc
	ld hl, wTempMon
	farcall GetMonAbility
	pop bc
	ld e, $ff
.ability
	ld b, BUILD_ABILITY
	ret

.item
	ld a, [wTempMonItem]
	ld b, BUILD_ITEM
	ld e, $ff
	ret

.charm
	ld a, [wTempMonCharm]
	and CHARM_INDEX_MASK
	ld b, BUILD_CHARM
	ld e, $ff
	ret

BuildPage_Row:
; Row c of the build page: the cursor, the name of what it holds ("---" for nothing, "At
; stage N" for a slot that isn't open yet) and what the row is.
	call BuildPage_Entry
	push af
	push bc
	hlcoord 1, 8
	ld a, c
	ld bc, SCREEN_WIDTH
	rst AddNTimes
	pop bc
	pop af
	push hl
	push bc
	call .Name
	pop bc
	pop hl
	dec hl
	ld a, [wBuildPageCursor]
	cp c
	jr nz, .no_cursor
	ld [hl], '▶'
.no_cursor
	ld a, b
	ld de, .Ability
	ld bc, SCREEN_WIDTH - 7
	and a ; BUILD_ABILITY?
	jr z, .label
	ld de, .Item
	ld bc, SCREEN_WIDTH - 4
	dec a ; BUILD_ITEM?
	jr z, .label
	ld de, .Charm
	ld bc, SCREEN_WIDTH - 5
.label
	add hl, bc
	rst PlaceString
	ret

.Name:
; at hl: the name of a (b = BUILD_*, e = its slot)
	and a
	jr z, .nothing
	push hl
	inc b
	dec b ; BUILD_ABILITY?
	jr z, .ability_name
	dec b ; BUILD_ITEM?
	jr z, .item_name
	call CopyCharmName
	jr .buffer
.ability_name
	farcall GetAbilityName
.buffer
	pop hl
	ld de, wStringBuffer2
	rst PlaceString
	ret

.item_name
	ld [wNamedObjectIndex], a
	call GetItemName
	pop hl
	rst PlaceString
	ret

.nothing
	ld a, e
	inc a
	jr z, .none ; not a slot that opens
	push hl
	push de
	farcall ExtraSlotOpen
	pop de
	pop hl
	jr c, .none
	push hl
	ld d, 0
	ld hl, ExtraSlotStageDigits
	add hl, de
	ld a, [hl]
	pop hl
	push af
	ld de, .AtStage
	rst PlaceString
	pop af
	ld h, b
	ld l, c
	ld [hl], a
	ret

.none
	ld de, .NoneString
	rst PlaceString
	ret

.Ability:    db "Ability@"
.Item:       db "Item@"
.Charm:      db "Charm@"
.NoneString: db "---@"
.AtStage:    db "At stage @"

ExtraSlotStageDigits:
; by RUN_EXTRA_*: the stage that opens it (ExtraSlotOpen's table)
	db "132"

; ---------------------------------------------------------------- joining with something


MirageRollJoinBonus::
; A bonus for a Pokémon that may join the run: a times in 100, an ability of
; MirageAbilityPicks or, one time in four while the charm list has room, a charm the player
; doesn't own that the stage band's Charm rounds offer (MirageCharmOdds).
; Out: a = the ability or charm (0: nothing), carry if it's a charm. Keeps bc.
	push bc
	ld b, a
	ld a, 100
	call RandomRange
	cp b
	jr nc, .none
	call Random
	and %11
	jr nz, .ability
	call CountOwnedCharms
	cp MAX_CHARMS_OWNED
	jr nc, .ability
	ld b, JOIN_BONUS_TRIES
.charm
	push bc
	farcall Mirage_StageBand
	ld a, d
	add a
	ld hl, MirageCharmOdds
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	ld a, BANK(MirageCharmOdds)
	call GetFarWord
	push hl
	ld a, NUM_MIRAGE_CHARMS
	call RandomRange
	pop hl
	ld c, a
	ld b, 0
	add hl, bc
	ld a, BANK(MirageCharmOdds)
	call GetFarByte
	and a
	ld a, c
	pop bc
	jr z, .next_charm
	add FIRST_MIRAGE_CHARM
	ld d, a
	call IsCharmOwned
	jr c, .next_charm
	ld a, d
	pop bc
	scf
	ret

.next_charm
	dec b
	jr nz, .charm
.ability
	ld a, MirageAbilityPicksEnd - MirageAbilityPicks
	call RandomRange
	ld hl, MirageAbilityPicks
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	ld a, BANK(MirageAbilityPicks)
	call GetFarByte
	pop bc
	and a
	ret

.none
	pop bc
	xor a
	ret

MirageJoinBonusLine::
; The pick-one screen, a Pokémon's text box: wStringBuffer1 = "With <the ability or
; charm>" for option c's wPickBonus.
	ld hl, wPickBonus
	ld b, 0
	add hl, bc
	ld d, [hl]
	ld a, [wPickBonusCharms]
	inc c
.bit
	rra
	dec c
	jr nz, .bit
	ld a, d
	call JoinBonusName
	ld hl, .With
	ld de, wStringBuffer1
.with
	ld a, [hli]
	cp '@'
	jr z, .name
	ld [de], a
	inc de
	jr .with
.name
	ld hl, wStringBuffer2
.copy
	ld a, [hli]
	ld [de], a
	inc de
	cp '@'
	jr nz, .copy
	ret

.With: db "With @"

JoinBonusName:
; wStringBuffer2 = the name of ability a, or of charm a with carry.
	jmp c, CopyCharmName
	farjp GetAbilityName

MirageJoinBonusGive::
; special, after a Pokémon joined a run: it gets what it came with (wRunJoinBonus, which
; is cleared): an ability in its first extra ability slot, or a charm, which the player
; now owns, in its first charm slot. wScriptVar = FALSE if it came with nothing (or an
; ability and went to the box), 1 if the party's newest Pokémon has it (its nickname in
; wStringBuffer1, the bonus's name in wStringBuffer2), 2 if it went to the box and its
; charm to the player's charms (the name in wStringBuffer2).
	call .Give
	ld [wScriptVar], a
	ret

.Give:
	ld hl, wRunJoinBonus
	ld a, [hl]
	and a
	ret z
	ld d, a
	ld [hl], 0
	ld a, [wRunJoinBonusCharm]
	and a
	jr z, .not_owned
	push de
	ld a, d
	call AddOwnedCharm
	pop de
.not_owned
	ld a, [wRunJoinParty]
	ld b, a
	inc a
	ld hl, wPartyCount
	cp [hl]
	jr nz, .boxed
	ld a, b
	ld [wCurPartyMon], a
	ld a, [wRunJoinBonusCharm]
	and a
	jr z, .ability
	push de
	ld e, 0 ; the first charm slot
	call SetCharmSlot
	pop de
	scf
	jr .named
.ability
	push de
	ld e, RUN_EXTRA_ABILITY_1
	farcall SetMonExtra
	pop de
	and a
.named
	ld a, d
	call JoinBonusName
	ld a, [wCurPartyMon]
	ld hl, wPartyMonNicknames
	call GetNickname
	ld a, 1
	ret

.boxed
	ld a, [wRunJoinBonusCharm]
	and a
	ret z
	ld a, d
	call CopyCharmName
	ld a, 2
	ret

MirageCatchRoll::
; A wild Pokémon was caught: at a run's stop, CATCH_BONUS_PERCENT times in 100 it comes
; with a charm or an ability (MirageRollJoinBonus), which MirageJoinBonusGive gives it
; after the battle.
	farcall Mirage_InStop
	ret nc
	ld a, CATCH_BONUS_PERCENT
	call MirageRollJoinBonus
	ld [wRunJoinBonus], a
	ld a, 0
	rla
	ld [wRunJoinBonusCharm], a
	ret
