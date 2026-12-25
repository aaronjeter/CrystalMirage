; Crystal Mirage's classic mode (roguelike-m7.md): a Pokémon that has fainted when a battle
; is won is fallen: it goes to the fallen box (RUN_FALLEN_BOX), where the PC shows it and a
; reviving item brings it back; and the mark that makes a battle left unfinished a lost run.

MirageClassicRun::
; carry in a classic run. Keeps bc, de and hl.
	push hl
	ld hl, wRunFlags
	call Mirage_ReadRun
	pop hl
	and 1 << RUN_ACTIVE_F | 1 << RUN_CLASSIC_F
	cp 1 << RUN_ACTIVE_F | 1 << RUN_CLASSIC_F
	scf
	ret z
	and a
	ret

MirageIsFallenBox::
; carry if box b is a classic run's fallen box. Keeps bc, de and hl.
	ld a, b
	cp RUN_FALLEN_BOX
	jr z, MirageClassicRun
	and a
	ret

MirageEndOfBattle::
; After a battle: the battle mark goes; in a classic run that goes on (the battle wasn't
; lost and a Pokémon is left standing), every fainted party Pokémon goes to the fallen box
; (its charms stay with the player).
	xor a
	call Mirage_WriteBattleMark
	farcall MirageFieldMedic
	call MirageClassicRun
	ret nc
	ld a, [wBattleResult]
	and $f
	cp LOSE
	ret z
	call .CountStanding
	ret z
; wBufferMon shares its memory with a map trainer's data (wTempTrainer): that data is kept
; on the stack meanwhile, for the trainer's after-battle script.
	assert wTempTrainerEnd - wSeenTrainerBank == 16
	add sp, -16
	ld hl, sp+0
	ld d, h
	ld e, l
	ld hl, wSeenTrainerBank
	ld bc, 16
	rst CopyBytes
	call .MoveFainted
	ld hl, sp+0
	ld de, wSeenTrainerBank
	ld bc, 16
	rst CopyBytes
	add sp, 16
	farjp DropBoxedCharms

.MoveFainted:
	ld c, 0
.loop
	ld a, [wPartyCount]
	cp c
	ret z
	call .IsFainted
	jr z, .fallen
	inc c
	jr .loop

.fallen
	push bc
	ld a, c
	ld [wCurPartyMon], a
	ld hl, wPartyMonNicknames
	ld bc, MON_NAME_LENGTH
	rst AddNTimes
	ld de, wStringBuffer1
	ld bc, MON_NAME_LENGTH
	rst CopyBytes
	ld a, [wCurPartyMon]
	farcall NuzlockeEndOfBattle.RemoveEvolvableFlag
	farcall PassportMonFallen
	ld a, [wCurPartyMon]
	inc a
	ld c, a
	farcall MirageMovePartyMonToFallenBox
	ld hl, .FallenText
	jr z, .got_text
	ld hl, .LostText
.got_text
	call BattleTextbox
	pop bc
	jr .loop ; the next Pokémon is in slot c now

.CountStanding:
; z if no party Pokémon other than Eggs has HP left.
	ld c, 0
.count_loop
	ld a, [wPartyCount]
	cp c
	ret z
	call .IsFainted
	jr z, .count_next
	ld hl, wPartySpecies
	ld b, 0
	add hl, bc
	ld a, [hl]
	cp EGG
	jr z, .count_next
	or 1
	ret
.count_next
	inc c
	jr .count_loop

.IsFainted:
; z if party Pokémon c is not an Egg and has no HP. Keeps bc.
	ld hl, wPartySpecies
	ld b, 0
	add hl, bc
	ld a, [hl]
	cp EGG
	jr z, .not_fainted
	push bc
	ld hl, wPartyMon1HP
	ld a, c
	ld bc, PARTYMON_STRUCT_LENGTH
	rst AddNTimes
	pop bc
	ld a, [hli]
	or [hl]
	ret
.not_fainted
	or 1
	ret

.FallenText:
	text_ram wStringBuffer1
	text_start
	line "has fallen…"
	prompt

.LostText:
	text_ram wStringBuffer1
	text " is"
	line "lost for good…"
	prompt

MirageReviveFallen::
; A reviving item used outside battle in a classic run: a list of the fallen box's Pokémon;
; the one chosen comes back to the party, or the run box if the party is full, with half
; its HP for a Revive and all of it for any other. wItemEffectSucceeded = TRUE if one did.
	xor a
	ld [wItemEffectSucceeded], a
	; (the menu changes wCurItem: it's kept in the list's union, and put back)
	ld a, [wCurItem]
	ld [wBoonsTargetSlot], a
	call .Do
	ld a, [wBoonsTargetSlot]
	ld [wCurItem], a
	ret

.Do:
	; the fallen: their box slots, as a scrolling menu's list
	ld hl, wBoonsList
	lb bc, RUN_FALLEN_BOX, 1
	ld d, 0
.list
	push hl
	push de
	farcall GetStorageBoxPointer
	ld a, e
	pop de
	pop hl
	and a
	jr z, .next
	ld a, c
	ld [hli], a
	inc d
.next
	inc c
	ld a, c
	cp MONS_PER_BOX + 1
	jr nz, .list
	ld [hl], -1
	ld a, d
	ld [wBoonsListCount], a
	and a
	ld hl, .NoneText
	jmp z, PrintText
	; room in the party or the run box?
	call .Room
	ld hl, .NoRoomText
	jmp c, PrintText

	farcall BlankScreen
	ld b, SCGB_DIPLOMA
	call GetSGBLayout
	call SetDefaultBGPAndOBP
	hlcoord 0, 0
	lb bc, 1, 18
	call TextboxBorder
	hlcoord 1, 1
	ld de, .Title
	call PlaceString
	hlcoord 0, 3
	lb bc, 13, 18
	call TextboxBorder
	call LoadStandardFont
	call LoadFontsBattleExtra
	ld hl, .MenuHeader
	call CopyMenuHeader
	xor a
	ld [wMenuCursorPosition], a
	ld [wMenuScrollPosition], a
	call ScrollingMenu
	ld a, [wMenuJoypad]
	cp B_BUTTON
	ret z

	; its name, then the move
	ld a, [wMenuSelection]
	ld c, a
	ld b, RUN_FALLEN_BOX
	push bc
	farcall GetStorageBoxMon
	ld hl, wBufferMonNickname
	ld de, wStringBuffer1
	ld bc, MON_NAME_LENGTH
	rst CopyBytes
	pop de ; the fallen box's slot
	call .Room ; bc = where it goes
	push bc
	farcall SwapStorageBoxSlots
	pop bc
	and a
	ret nz
	ld a, b
	and a
	jr nz, .done ; it went to the run box, whose Pokémon are healthy
	ld a, [wPartyCount]
	dec a
	ld [wCurPartyMon], a
	; in the party: its HP, no status
	ld a, MON_STATUS
	call GetPartyParamLocation
	ld [hl], 0
	ld a, MON_MAXHP
	call GetPartyParamLocation
	ld a, [hli]
	ld d, a
	ld e, [hl]
	push de
	ld a, [wBoonsTargetSlot]
	call GetItemIndexFromID
	cphl16 REVIVE
	pop de
	jr nz, .got_hp
	srl d
	rr e
	ld a, d
	or e
	jr nz, .got_hp
	inc e
.got_hp
	ld a, MON_HP
	call GetPartyParamLocation
	ld a, d
	ld [hli], a
	ld [hl], e
.done
	ld a, TRUE
	ld [wItemEffectSucceeded], a
	farcall BlankScreen
	ld hl, .BackText
	jmp PrintText

.Room:
; bc = where a revived Pokémon goes: the party (b = 0) while it has room, else the run box
; (b = RUN_BOX), with c = 0 for any slot. Carry if neither has room. Keeps de.
	ld a, [wPartyCount]
	cp PARTY_LENGTH
	lb bc, 0, 0
	ccf
	ret nc
	lb bc, RUN_BOX, 1
.box
	push de
	push bc
	farcall GetStorageBoxPointer
	ld a, e
	pop bc
	pop de
	and a
	jr z, .box_room
	inc c
	ld a, c
	cp MONS_PER_BOX + 1
	jr nz, .box
	scf
	ret
.box_room
	ld c, 0
	ret

.Title:
	db "Revive whom?@"

.MenuHeader:
	db MENU_BACKUP_TILES
	menu_coords 1, 4, SCREEN_WIDTH - 2, 16
	dw .MenuData
	db 1

.MenuData:
	db SCROLLINGMENU_DISPLAY_ARROWS
	db 6, 0 ; rows, columns
	db SCROLLINGMENU_ITEMS_NORMAL
	dba wBoonsListCount
	dba .PlaceName
	dba NULL
	dba NULL

.PlaceName:
; the nickname and level of the fallen box's Pokémon wMenuSelection, at de
	push de
	ld a, [wMenuSelection]
	ld c, a
	ld b, RUN_FALLEN_BOX
	farcall GetStorageBoxMon
	pop hl
	push hl
	ld de, wBufferMonNickname
	call PlaceString
	pop hl
	ld bc, MON_NAME_LENGTH
	add hl, bc
	ld a, [wBufferMonLevel]
	ld [wTempMonLevel], a
	jmp PrintLevel

.NoneText:
	text "No one has fallen."
	prompt

.NoRoomText:
	text "The party and the"
	line "box are full."
	prompt

.BackText:
	text_ram wStringBuffer1
	text_start
	line "came back!"
	prompt

; ---------------------------------------------------------------- the battle mark

MirageSetBattleMark::
; A battle starts: in a classic run, sRunBattleMark is set until MirageEndOfBattle.
	call MirageClassicRun
	ret nc
	ld a, TRUE
	; fallthrough

Mirage_WriteBattleMark:
	push af
	ld a, BANK(sRunBattleMark)
	call OpenSRAM
	pop af
	ld [sRunBattleMark], a
	jmp CloseSRAM

MirageBattleMarkCheck::
; special: wScriptVar = TRUE if a classic run's battle was left unfinished (the mark is
; still set). The mark goes.
	ld a, BANK(sRunBattleMark)
	call OpenSRAM
	ld a, [sRunBattleMark]
	ld b, a
	call CloseSRAM
	xor a
	ld [wScriptVar], a
	call Mirage_WriteBattleMark
	ld a, b
	cp TRUE
	ret nz
	call MirageClassicRun
	ret nc
	ld a, TRUE
	ld [wScriptVar], a
	ret
