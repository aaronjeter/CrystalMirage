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
; stage N" for a slot that isn't open yet) and what the row is, if there is room.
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
	; no label beside a name that leaves no gap before it
	dec hl
	ld a, [hli]
	cp ' '
	ret nz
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
; What a Pokémon of species a may bring as it joins the run: with a low base stat total for
; the stage one or two things for sure (Mirage_SureBonuses), else e times in 100 one. One
; thing is an ability of MirageAbilityPicks (JOIN_ABILITY_PERCENT), a charm the player
; doesn't own that the stage band's Charm rounds offer (MirageCharmOdds;
; JOIN_CHARM_PERCENT) or an item of the band's MirageJoinItems; two are an ability and one
; of the others. An item stands in for a charm if there's none to give.
; Out: b = the ability, c = the charm, d = the item (its entry + 1); 0: none.
	ld hl, wCurSpecies
	ld b, [hl]
	push bc
	ld [hl], a
	push de
	call GetBaseData
	farcall Mirage_SureBonuses
	pop de
	call .Roll
	pop hl
	push bc
	push de
	ld a, h
	ld [wCurSpecies], a
	and a
	call nz, GetBaseData
	pop de
	pop bc
	ret

.Roll:
	ld bc, 0
	ld d, 0
	cp 1
	jr c, .maybe
	jr z, .one
	call .Ability
	call Random
	rrca
	jr c, .Item
	jr .Charm

.maybe
	ld a, 100
	call RandomRange
	cp e
	ret nc
.one
	ld a, 100
	call RandomRange
	cp JOIN_ABILITY_PERCENT
	jr c, .Ability
	cp JOIN_ABILITY_PERCENT + JOIN_CHARM_PERCENT
	jr nc, .Item
.Charm:
	push bc
	push de
	call CountOwnedCharms
	cp MAX_CHARMS_OWNED
	jr nc, .no_charm
	ld b, JOIN_BONUS_TRIES
.try
	push bc
	farcall Mirage_StageBand
	ld a, d
	add a
	ld hl, MirageCharmOdds
	call Charms_AddAToHL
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
	jr z, .next_try
	add FIRST_MIRAGE_CHARM
	ld e, a
	ld d, 0
	push bc
	ld b, LOCK_CHARM
	farcall MirageIsLocked
	pop bc
	jr c, .next_try
	ld d, e
	ld a, d
	push bc
	call IsCharmOwned
	pop bc
	jr c, .next_try
	ld a, d
	pop de
	pop bc
	ld c, a
	ret

.next_try
	dec b
	jr nz, .try
.no_charm
	pop de
	pop bc
.Item:
	push bc
	push de
	farcall Mirage_StageBand
	ld a, d
	add a
	ld hl, MirageJoinItemBands
	call Charms_AddAToHL
	ld a, [hli]
	ld b, a
	ld a, [hl]
	push bc
	call RandomRange
	pop bc
	add b
	inc a
	pop de
	pop bc
	ld d, a
	ret

.Ability:
	push bc
	push de
.draw_ability
	ld a, MirageAbilityPicksEnd - MirageAbilityPicks
	call RandomRange
	ld hl, MirageAbilityPicks
	call Charms_AddAToHL
	ld a, BANK(MirageAbilityPicks)
	call GetFarByte
	ld e, a
	ld d, 0
	ld b, LOCK_ABILITY
	farcall MirageIsLocked
	jr c, .draw_ability
	ld a, e
	pop de
	pop bc
	ld b, a
	ret

MirageRollPickBonus::
; A Pokémon pick node: what option c comes with (MirageRollJoinBonus, usually
; JOIN_BONUS_PERCENT times in 100) goes in wPickBonus and wPickBonusMore.
	push bc
	ld b, 0
	ld hl, wPickIDs
	add hl, bc
	ld a, [hl]
	ld e, JOIN_BONUS_PERCENT
	call MirageRollJoinBonus
	pop hl ; l = the option
	ld a, l
	ld hl, wPickBonus
	call Charms_AddAToHL
	push hl
	ld [hl], b
	ld a, c
	and a
	jr nz, .charm
	ld a, d
	and a
	jr z, .none
	ld b, 1 << MON_PICK_OFFERS
	jr .more
.charm
	ld b, 1
.more
	inc hl
	inc hl
	inc hl
	assert MON_PICK_OFFERS == 3 && 2 * MON_PICK_OFFERS <= MAX_PICK_OPTIONS
	ld [hl], a
	pop hl
	; the option's bit
	ld a, l
	sub LOW(wPickBonus)
	inc a
	ld c, a
	ld a, b
.shift
	dec c
	jr z, .got_bit
	add a
	jr .shift
.got_bit
	ld hl, wPickBonusMore
	or [hl]
	ld [hl], a
	ret

.none
	pop hl
	ret

Mirage_PickBonusOf:
; What option c of a Pokémon pick comes with, as MirageRollJoinBonus' b, c and d.
	ld a, [wPickBonusMore]
	ld b, a
	ld a, c
	cp MON_PICK_OFFERS
	ld de, 0
	jr nc, .nothing
	ld hl, wPickBonus
	call Charms_AddAToHL
	ld e, [hl] ; its ability
	inc hl
	inc hl
	inc hl
	ld a, b
	inc c
.bit
	dec c
	jr z, .got_bit
	rrca
	jr .bit
.got_bit
	bit 0, a
	ld c, [hl]
	jr nz, .got
	ld c, 0
	bit MON_PICK_OFFERS, a
	jr z, .got
	ld d, [hl]
.got
	ld b, e
	ret

.nothing
	ld bc, 0
	ret

MirageTakePickBonus::
; What the option chosen at a Pokémon pick node comes with is kept for
; MirageJoinBonusGive.
	ld a, [wPickCursor]
	ld c, a
	call Mirage_PickBonusOf
	; fallthrough
Mirage_KeepJoinBonus:
	ld hl, wRunJoinAbility
	ld a, b
	call WriteJoin
	ld hl, wRunJoinCharm
	ld a, c
	call WriteJoin
	ld hl, wRunJoinItem
	ld a, d
	; fallthrough
WriteJoin:
; [hl] (wRunJoin*) = a. Preserves bc, de and hl.
	push bc
	ld c, BANK(wRunJoinAbility)
	call Charms_WriteWRAM
	pop bc
	ret

ReadJoin:
; a = [hl] (wRunJoin*), z if it's 0. Preserves bc, de and hl.
	ld a, BANK(wRunJoinAbility)
	call GetFarWRAMByte
	and a
	ret

MirageJoinStart::
; Before a PokÃ©mon may join the run: it comes with nothing yet, and the party's count is
; noted, which tells whether it went to the box.
	ld bc, 0
	ld d, 0
	call Mirage_KeepJoinBonus
MirageJoinNoteParty::
	ld hl, wRunJoinParty
	ld a, [wPartyCount]
	jr WriteJoin

MirageJoinBonusLines::
; The pick-one screen, a Pokémon's text box: what option c comes with, named: a = how many
; things (0-2): "With <name>" in wStringBuffer1, "and <name>" in wStringBuffer3.
	call Mirage_PickBonusOf
	ld a, b
	or c
	or d
	ret z
	ld a, b
	and a
	jr z, .one
	; the second line first: an item's name goes through wStringBuffer1
	ld a, c
	or d
	push af
	push bc
	jr z, .ability
	call .Other
	ld hl, .AndText
	ld de, wStringBuffer3
	call .Line
.ability
	pop bc
	ld a, b
	ld e, JOINED_ABILITY
	call JoinBonusName
	call .With
	pop af
	ld a, 1
	ret z
	inc a
	ret

.one
	call .Other
	call .With
	ld a, 1
	ret

.Other:
; wStringBuffer2 = the name of charm c or, if that's 0, of item d
	ld a, c
	ld e, JOINED_CHARM
	and a
	jr nz, .name
	ld a, d
	ld e, JOINED_ITEM
.name
	jr JoinBonusName

.With:
	ld hl, .WithText
	ld de, wStringBuffer1
.Line:
; de = the text at hl and the name in wStringBuffer2
	call .Copy
	ld hl, wStringBuffer2
	call .Copy
	ld a, '@'
	ld [de], a
	ret

.Copy:
	ld a, [hli]
	cp '@'
	ret z
	ld [de], a
	inc de
	jr .Copy

.WithText: db "With @"
.AndText: db "and @"

	const_def
	const JOINED_ABILITY
	const JOINED_CHARM
	const JOINED_ITEM

JoinBonusName:
; wStringBuffer2 = the name of ability, charm or item a (e: JOINED_*).
	assert JOINED_ABILITY == 0 && JOINED_CHARM == 1
	dec e
	jmp z, CopyCharmName
	dec e
	jr z, .item
	farjp GetAbilityName

.item
	call JoinItemID
	ld [wNamedObjectIndex], a
	call GetItemName ; wStringBuffer1
	ld hl, wStringBuffer1
	ld de, wStringBuffer2
	ld bc, ITEM_NAME_LENGTH
	rst CopyBytes
	ret

JoinItemID:
; a = the item ID of MirageJoinItems entry a - 1.
	dec a
	add a
	ld hl, MirageJoinItems
	call Charms_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jmp GetItemIDFromIndex

MirageJoinBonusGive::
; special, after a Pokémon joined a run: it gets one of the things it came with
; (wRunJoinAbility, wRunJoinCharm, wRunJoinItem: the first there is, which is cleared): an
; ability in its first extra ability slot; a charm, which the player now owns, in its first
; charm slot; an item to hold (in the Pack if it holds one). In the box it gets the ability
; or the item too, but the charm only goes to the player's charms. wScriptVar = FALSE if
; there's nothing left; 1 if it has it (its nickname in wStringBuffer1, the name in
; wStringBuffer2), 2 if it's a boxed Pokémon's charm (the name in wStringBuffer2).
; MirageJoinBonusScript calls it again until nothing is left.
	call .Give
	ld [wScriptVar], a
	ret

.Give:
	ld hl, wRunJoinAbility
	call ReadJoin
	jr z, .charm
	ld d, a
	xor a
	call WriteJoin
	push de
	ld e, RUN_EXTRA_ABILITY_1
	call .IsBoxed
	jr c, .box_ability
	farcall SetMonExtra
	jr .ability_given
.box_ability
	farcall SetBufferMonExtra
	farcall UpdateStorageBoxMonFromTemp
.ability_given
	pop de
	ld a, d
	ld e, JOINED_ABILITY
	jr .named

.charm
	ld hl, wRunJoinCharm
	call ReadJoin
	jr z, .item
	ld d, a
	xor a
	call WriteJoin
	push de
	ld a, d
	call AddOwnedCharm
	pop de
	call .IsBoxed
	jr c, .boxed_charm
	push de
	ld e, 0 ; the first charm slot
	call SetCharmSlot
	pop de
	ld a, d
	ld e, JOINED_CHARM
	jr .named

.boxed_charm
	ld a, d
	call CopyCharmName
	ld a, 2
	ret

.item
	ld hl, wRunJoinItem
	call ReadJoin
	ret z
	ld d, a
	xor a
	call WriteJoin
	push de
	call JoinItemID
	ld b, a
	call .IsBoxed
	jr c, .box_item
	push bc
	ld a, MON_ITEM
	call GetPartyParamLocation
	pop bc
	ld a, [hl]
	and a
	jr nz, .to_pack
	ld [hl], b
	jr .item_given
.box_item
	ld hl, wBufferMonItem
	ld a, [hl]
	and a
	jr nz, .to_pack
	ld [hl], b
	farcall UpdateStorageBoxMonFromTemp
	jr .item_given
.to_pack
	ld a, b
	ld [wCurItem], a
	ld a, 1
	ld [wItemQuantityChange], a
	ld hl, wNumItems
	call ReceiveItem
.item_given
	pop de
	ld a, d
	ld e, JOINED_ITEM
.named
; the name of a (e: its kind) and the Pokémon's
	call JoinBonusName
	call .IsBoxed
	ld hl, wBufferMonNickname
	ld de, wStringBuffer1
	ld bc, MON_NAME_LENGTH
	jr c, .box_name
	ld a, [wCurPartyMon]
	ld hl, wPartyMonNicknames
	call GetNickname
	jr .got_name
.box_name
	rst CopyBytes
.got_name
	ld a, 1
	ret

.IsBoxed:
; carry if the Pokémon that joined went to the box: it's in wBufferMon then; else
; wCurPartyMon is it. Preserves bc and de.
	ld hl, wRunJoinParty
	call ReadJoin
	ld hl, wPartyCount
	cp [hl]
	jr z, .in_box
	ld [wCurPartyMon], a
	and a
	ret
.in_box
	push de
	push bc
	ld a, [wBufferMonBox]
	ld b, a
	ld a, [wBufferMonSlot]
	ld c, a
	farcall GetStorageBoxMon
	pop bc
	pop de
	scf
	ret

MirageCatchRoll::
; A wild Pokémon (wWildMon) was caught: at a run's stop it may come with something
; (MirageRollJoinBonus, usually CATCH_BONUS_PERCENT times in 100), which
; MirageJoinBonusGive gives it after the battle.
	farcall Mirage_InStop
	ret nc
	ld e, CATCH_BONUS_PERCENT
	ld a, [wWildMon]
	call MirageRollJoinBonus
	jmp Mirage_KeepJoinBonus

INCLUDE "game/data/run/join_bonus.asm"
