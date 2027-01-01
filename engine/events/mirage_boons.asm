; Crystal Mirage's boons (roguelike-boons.md, roguelike-m7.md part C): giving one, a boss's
; spoils pick, the boons that act as a battle starts, Cold Feet, and the Run page.
; CheckRunBoon (home) reads them.

; This section is not the run's (engine/events/mirage_run.asm and the files after it): the
; run's helpers are far calls here.

INCLUDE "game/data/run/boons.asm"

Boons_AddAToHL:
; hl += a
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	ret

MirageGiveBoon:
; The run has boon a from now on.
	ld c, a
	srl a
	srl a
	srl a
	ld hl, wRunBoons
	call Boons_AddAToHL
	ld a, c
	and 7
	ld c, a
	inc c
	xor a
	scf
.bit
	rla
	dec c
	jr nz, .bit
	ld b, a
	farcall Mirage_ReadRun
	or b
	farjp Mirage_WriteRun

RunBoonName::
; wStringBuffer2 = boon [wNamedObjectIndex]'s name.
	ld a, [wNamedObjectIndex]
	ld hl, RunBoonNames
	call .Entry
	ld de, wStringBuffer2
.copy
	ld a, [hli]
	ld [de], a
	inc de
	cp '@'
	jr nz, .copy
	ret

.Entry:
; hl = entry a of the table of pointers at hl
	add a
	call Boons_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ret

PlaceRunBoonDescription::
; boon a's description at hl
	push hl
	ld hl, RunBoonDescriptions
	call RunBoonName.Entry
	ld d, h
	ld e, l
	pop hl
	jmp PlaceString

RunBoonPictureItem::
; a = the ID of the item whose picture boon a has (a spoils boon or a starting boon).
	ld hl, RunBoonPictures
	cp FIRST_START_BOON
	jr c, .got_table
	sub FIRST_START_BOON
	ld hl, RunStartBoonPictures
.got_table
	call RunBoonName.Entry
	jmp GetItemIDFromIndex

MirageHasBoon::
; special: wScriptVar = TRUE if the run has boon [wScriptVar].
	ld a, [wScriptVar]
	call CheckRunBoon
	ld [wScriptVar], a
	ret

; ---------------------------------------------------------------- the starting boon

DEF START_BOON_KEY EQU $55 ; the RUN stream's extra key byte: the starting boons offered

MirageStartBoonPick::
; special, at a run's start: the starting boon, one of up to START_BOON_OFFERS drawn (RUN
; stream; MORE_START_BOON_OFFERS with START_PERK_BOONS) from the RunStartBoons whose milestone
; is reached and that the trial rank opens; none with the boosts off or before
; START_PERK_BOON. No cancel.
; out: wScriptVar = MIRAGE_PICK_BOON (the boon is held; wGivePick), or FALSE if none was
; offered.
	xor a ; FALSE
	ld [wScriptVar], a
	ld [wPickCount], a
	ld hl, wRunFlags
	farcall Mirage_ReadRun
	bit RUN_BOOSTS_OFF_F, a
	ret nz
	ld a, START_PERK_BOON
	farcall Rank_StartPerk
	ret nc
	ld b, RUN_STREAM_RUN
	ld c, 0
	ld d, 0
	ld e, START_BOON_KEY
	farcall MirageSeedStream
	ld b, SPOILS_TRIES
.try
	push bc
	ld c, NUM_START_BOONS
	farcall MirageRandomRange
	ld d, a
	add a
	ld hl, RunStartBoons
	call Boons_AddAToHL
	ld a, [hli]
	ld e, a
	ld a, [hl]
	and a
	jr z, .next
	ld a, e
	cp NO_MILESTONE
	jr z, .no_milestone
	farcall MirageMilestoneReached
	jr z, .next
.no_milestone
	ld a, d
	add FIRST_START_BOON
	ld d, a
	push de
	ld e, a
	ld d, 0
	ld b, LOCK_START_BOON
	farcall MirageIsLocked
	pop de
	jr c, .next
	ld e, PICK_BOONS
	call MirageSpoilsPick.Add
.next
	pop bc
	ld a, START_PERK_BOONS
	farcall Rank_StartPerk
	ld a, [wPickCount]
	jr nc, .two
	assert MORE_START_BOON_OFFERS == START_BOON_OFFERS + 1
	dec a
.two
	cp START_BOON_OFFERS
	jr z, .show
	dec b
	jr nz, .try
.show
	ld a, [wPickCount]
	and a
	ret z
	ld a, PICK_ITEMS
	ld [wPickMode], a
	ld a, PICK_NO_CANCEL | PICK_MIXED
	ld [wPickFlags], a
	farcall PickOneShow
	ld a, [wScriptVar]
	dec a
	ld e, a
	ld d, 0
	ld hl, wPickIDs
	add hl, de
	ld a, [hl]
	push af
	ld hl, wGivePick
	farcall Mirage_WriteStage
	pop af
	push af
	call MirageGiveBoon
	pop af
	cp RUNBOON_HAGGLER
	call z, MirageHagglerToken.Give ; the first stage's
	ld a, MIRAGE_PICK_BOON
	ld [wScriptVar], a
	ret

MirageHagglerToken::
; A stage starts: with Haggler, a Reroll Token (up to MAX_REROLL_TOKENS).
	ld a, RUNBOON_HAGGLER
	call CheckRunBoon
	ret z
.Give:
	ld hl, wRerollTokens
	farcall Mirage_ReadRun
	cp MAX_REROLL_TOKENS
	ret nc
	inc a
	farjp Mirage_WriteRun

MirageFieldMedic::
; A battle is over: if the run's player won it, each party Pokémon that can still fight
; gets some of its maximum HP back (at least 1 HP): TRAINER_WIN_HEAL_PERCENT after a
; trainer battle, and FIELD_MEDIC_PERCENT more with Field Medic (after any battle).
	ld a, [wBattleResult]
	and $f
	ret nz
	farcall MirageRunActive
	ret nc
	ld b, 0 ; the percentage
	ld a, [wBattleMode]
	cp TRAINER_BATTLE
	jr nz, .not_trainer
	farcall MirageRankTrainerWin
	ld b, TRAINER_WIN_HEAL_PERCENT
.not_trainer
	ld a, RUNBOON_FIELD_MEDIC
	call CheckRunBoon
	jr z, .no_medic
	ld a, b
	add FIELD_MEDIC_PERCENT
	ld b, a
.no_medic
	ld a, b
	and a
	ret z
	; fallthrough
MirageHealStanding::
; Each party Pokémon that can still fight gets b percent of its maximum HP back (at least 1
; HP).
	ld a, [wPartyCount]
	and a
	ret z
	ld c, a
	ld hl, wPartyMon1HP
.mon
	push bc
	push hl
	ld a, b
	ldh [hMultiplier], a
	ld a, [hli]
	or [hl]
	jr z, .next ; fainted (or an Egg)
	inc hl
	; the HP to give back
	xor a
	ldh [hMultiplicand], a
	ld a, [hli]
	ldh [hMultiplicand + 1], a
	ld b, a
	ld a, [hl]
	ldh [hMultiplicand + 2], a
	ld c, a ; bc = its maximum HP
	push bc
	call Multiply
	ld a, 100
	ldh [hDivisor], a
	ld b, 4
	call Divide
	pop bc
	ldh a, [hQuotient + 2]
	ld d, a
	ldh a, [hQuotient + 3]
	ld e, a
	or d
	jr nz, .got_heal
	inc e
.got_heal
	pop hl
	push hl
	ld a, [hli]
	ld l, [hl]
	ld h, a ; its HP
	add hl, de
	; no more than the maximum
	ld a, h
	cp b
	jr c, .set
	jr nz, .full
	ld a, l
	cp c
	jr c, .set
.full
	ld h, b
	ld l, c
.set
	ld d, h
	ld e, l
	pop hl
	push hl
	ld a, d
	ld [hli], a
	ld [hl], e
.next
	pop hl
	ld bc, PARTYMON_STRUCT_LENGTH
	add hl, bc
	pop bc
	dec c
	jr nz, .mon
	ret

; ---------------------------------------------------------------- a boss's spoils

DEF SPOILS_KEY EQU $52 ; the NODE stream's extra key byte: a boss's spoils
DEF SPOILS_TRIES EQU 64

MirageSpoilsPick::
; special, after a stage's boss (not the Champion): the spoils, one of up to three: the
; ace's ability (wRunBossAceAbility), a charm the player doesn't own (by the stage band's
; odds) and a boon the run doesn't have (one of RunBoonsOffered); with the Spoils boon one
; more charm or boon. From the NODE stream ([wScriptVar] = 0, or 1 for a boss's second
; spoils: other draws). No cancel.
; out: wScriptVar = MIRAGE_PICK_ABILITY, MIRAGE_PICK_CHARM (now owned) or MIRAGE_PICK_BOON
; (now held), with wGivePick what was picked; FALSE if there was nothing to offer.
	farcall Mirage_CurrentNode
	ld d, e
	ld a, [wScriptVar]
	add SPOILS_KEY
	ld e, a
	ld hl, wStageNumber
	farcall Mirage_ReadStage
	ld c, a
	ld b, RUN_STREAM_NODE
	farcall MirageSeedStream
	xor a
	ld [wPickCount], a
	; the ace's ability
	ld hl, wRunBossAceAbility
	farcall Mirage_ReadStage
	and a
	jr z, .no_ability
	ld d, a
	ld e, PICK_ABILITIES
	call .Add
.no_ability
	call .Charm
	call .Boon
	ld a, RUNBOON_SPOILS
	call CheckRunBoon
	jr z, .show
	; one more: a boon, or a charm if there's none
	ld a, [wPickCount]
	push af
	call .Boon
	pop af
	ld hl, wPickCount
	cp [hl]
	call z, .Charm
.show
	xor a ; FALSE
	ld [wScriptVar], a
	ld a, [wPickCount]
	and a
	ret z
	ld a, PICK_ITEMS
	ld [wPickMode], a
	ld a, PICK_NO_CANCEL | PICK_MIXED
	ld [wPickFlags], a
	farcall PickOneShow
	; wScriptVar = the option chosen (from 1)
	ld a, [wScriptVar]
	dec a
	ld e, a
	ld d, 0
	ld hl, wPickIDs
	add hl, de
	ld b, [hl] ; what was picked
	ld hl, wPickParams
	add hl, de
	ld c, [hl] ; its kind
	ld a, b
	ld hl, wGivePick
	farcall Mirage_WriteStage
	ld a, c
	cp PICK_CHARMS
	jr z, .charm
	cp PICK_BOONS
	jr z, .boon
	ld a, MIRAGE_PICK_ABILITY
	jr .done

.charm
	ld a, b
	farcall AddOwnedCharm
	ld a, MIRAGE_PICK_CHARM
	jr .done

.boon
	ld a, b
	call MirageGiveBoon
	ld a, MIRAGE_PICK_BOON
.done
	ld [wScriptVar], a
	ret

.Add:
; one more option: d of kind e, unless it's offered already
	ld a, [wPickCount]
	cp MAX_PICK_OPTIONS
	ret nc
	ld c, a
	ld b, a
	ld hl, wPickIDs
	inc b
.seen
	dec b
	jr z, .new
	ld a, [hli]
	cp d
	jr nz, .seen
	push hl
	push bc
	ld bc, MAX_PICK_OPTIONS - 1
	add hl, bc
	assert wPickParams == wPickIDs + MAX_PICK_OPTIONS
	ld a, [hl]
	pop bc
	pop hl
	cp e
	ret z
	jr .seen
.new
	ld b, 0
	ld hl, wPickIDs
	add hl, bc
	ld [hl], d
	ld hl, wPickParams
	add hl, bc
	ld [hl], e
	ld hl, wPickCount
	inc [hl]
	ret

.Charm:
; a charm the player doesn't own, by the stage band's odds
	farcall CountOwnedCharms
	cp MAX_CHARMS_OWNED
	ret nc
	farcall Mirage_CharmOddsOfBand
	ld b, SPOILS_TRIES
.charm_try
	ld c, NUM_MIRAGE_CHARMS
	farcall MirageRandomWeighted
	add FIRST_MIRAGE_CHARM
	ld d, a
	push hl
	push bc
	farcall IsCharmOwned
	pop bc
	pop hl
	jr c, .charm_next
	ld a, [wPickCount]
	push af
	push hl
	push bc
	ld e, PICK_CHARMS
	call .Add
	pop bc
	pop hl
	pop af
	push hl
	ld hl, wPickCount
	cp [hl]
	pop hl
	ret nz ; added
.charm_next
	dec b
	jr nz, .charm_try
	ret

.Boon:
; a boon of RunBoonsOffered the run doesn't have
	ld b, SPOILS_TRIES
.boon_try
	ld c, NUM_SPOILS_BOONS
	farcall MirageRandomRange
	ld d, a
	ld hl, RunBoonsOffered
	call Boons_AddAToHL
	ld a, [hl]
	and a
	jr z, .boon_next
	ld a, d
	call CheckRunBoon
	jr nz, .boon_next
	ld a, [wPickCount]
	push af
	push bc
	ld e, PICK_BOONS
	call .Add
	pop bc
	pop af
	ld hl, wPickCount
	cp [hl]
	ret nz ; added
.boon_next
	dec b
	jr nz, .boon_try
	ret

MirageBoonAsksTerrain::
; special: wScriptVar = TRUE if the boon just picked (wGivePick) is Home Turf, whose
; terrain the player chooses now.
	ld hl, wGivePick
	farcall Mirage_ReadStage
	cp RUNBOON_HOME_TURF
	ld a, TRUE
	jr z, .got
	xor a
.got
	ld [wScriptVar], a
	ret

MirageSetHomeTurf::
; special: Home Turf's terrain is TERRAIN_* [wScriptVar] (1 to NUM_TERRAINS).
	ld a, [wScriptVar]
	ld hl, wHomeTurfTerrain
	farjp Mirage_WriteRun

MirageBossAce:
; A run's boss's party is read: its ace's ability is kept for the spoils
; (wRunBossAceAbility), and with Cold Feet the party's first Pokémon stays home while
; more than COLD_FEET_MIN are left.
	ld a, [wOTPartyCount]
	dec a
	ld hl, wOTPartyMon1
	ld bc, PARTYMON_STRUCT_LENGTH
	rst AddNTimes
	farcall GetMonAbility
	ld hl, wRunBossAceAbility
	farcall Mirage_WriteStage
	ld a, RUNBOON_COLD_FEET
	call CheckRunBoon
	ret z
	ld a, [wOTPartyCount]
	cp COLD_FEET_MIN + 1
	ret c
	dec a
	ld [wOTPartyCount], a
	ld hl, wOTPartySpecies + 1
	ld de, wOTPartySpecies
	ld bc, PARTY_LENGTH
	rst CopyBytes
	ld hl, wOTPartyMon2
	ld de, wOTPartyMon1
	ld bc, PARTYMON_STRUCT_LENGTH * (PARTY_LENGTH - 1)
	rst CopyBytes
	ld hl, wOTPartyMonNicknames + MON_NAME_LENGTH
	ld de, wOTPartyMonNicknames
	ld bc, MON_NAME_LENGTH * (PARTY_LENGTH - 1)
	rst CopyBytes
	ret

; ---------------------------------------------------------------- as a battle starts

MirageBoonsBattleStart::
; Once the leads are out, in any battle of a run: Tailwind (BOON_TAILWIND_TURNS turns
; behind the player's side), Lucky Star (no critical hits against it, all battle), Home
; Turf (the player's terrain, wHomeTurfTerrain, for BOON_HOME_TURF_TURNS turns unless a
; terrain is up) and, in a trainer battle or against a stage's boss Pokémon (wBossNoCatch),
; Caltrops (a layer of Spikes on the foe's side).
; The pacts: Storm Front (a tailwind for PACT_STORM_TURNS; Trick Room in a boss battle) and
; Fortress's curse (Stealth Rock and a layer of Spikes on the player's side). hBattleTurn
; is left as it was.
	farcall MirageRunActive
	ret nc
	; for a Pokémon caught in this battle (MirageCatchRoll, MirageJoinBonusGive)
	farcall MirageJoinStart
	ldh a, [hBattleTurn]
	push af
	call .Do
	pop af
	ldh [hBattleTurn], a
	ret

.Do:
	call SetPlayerTurn
	xor a
	ld hl, wRunLastStandUsed
	farcall Mirage_WriteStage
	ld a, RUNBOON_LUCKY_STAR
	call CheckRunBoon
	jr z, .no_star
	ldh a, [rSVBK]
	push af
	ld a, BANK(wLuckyChantCounts)
	ldh [rSVBK], a
	ld a, 255
	ld [wLuckyChantCounts], a
	pop af
	ldh [rSVBK], a
.no_star
	ld b, 0
	ld a, RUNBOON_TAILWIND
	call CheckRunBoon
	jr z, .no_boon_wind
	ld b, BOON_TAILWIND_TURNS
.no_boon_wind
	ld a, RUNPACT_STORM_FRONT
	call CheckRunBoon
	jr z, .no_storm
	ld b, PACT_STORM_TURNS
.no_storm
	ld a, b
	and a
	jr z, .no_tailwind
	ld a, [wTailwindCounts]
	and $f0
	or b
	ld [wTailwindCounts], a
	ld hl, TailwindText
	call StdBattleTextbox
.no_tailwind
	; Storm Front's curse: Trick Room in a boss battle
	ld a, RUNPACT_STORM_FRONT
	call CheckRunBoon
	jr z, .no_room
	ld hl, wRunBossDraws
	farcall Mirage_ReadStage
	and a
	jr z, .no_room
	ld a, [wTrickRoomCount]
	and a
	jr nz, .no_room
	ld a, TRICK_ROOM_TURNS
	ld [wTrickRoomCount], a
	ld hl, TrickRoomText
	call StdBattleTextbox
.no_room
	; Fortress's curse: Stealth Rock and a layer of Spikes on the player's side
	ld a, RUNPACT_FORTRESS
	call CheckRunBoon
	jr z, .no_fortress
	xor a
	farcall ReadSideHazards
	ld c, a
	set HAZARD_STEALTH_ROCK_F, c
	and HAZARD_SPIKES_MASK
	jr nz, .has_spikes
	inc c
.has_spikes
	xor a
	farcall WriteSideHazards
	call SetEnemyTurn
	ld hl, StealthRockText
	call StdBattleTextbox
	call SetPlayerTurn
.no_fortress
	ld a, RUNBOON_HOME_TURF
	call CheckRunBoon
	jr z, .no_turf
	ld a, [wBattleTerrain]
	and a
	jr nz, .no_turf
	ld hl, wHomeTurfTerrain
	farcall Mirage_ReadRun
	and a
	jr z, .no_turf
	farcall StartTerrain
	ld a, BOON_HOME_TURF_TURNS
	ld [wTerrainCount], a
.no_turf
	ld a, RUNBOON_CALTROPS
	call CheckRunBoon
	ret z
	ld a, [wBattleMode]
	cp TRAINER_BATTLE
	jr z, .caltrops
	ld a, [wBossNoCatch]
	and a
	ret z
.caltrops
	ld a, 1
	farcall ReadSideHazards
	ld c, a
	and HAZARD_SPIKES_MASK
	ret nz
	inc c
	ld a, 1
	farcall WriteSideHazards
	ld hl, SpikesText
	jmp StdBattleTextbox

; ---------------------------------------------------------------- the Run page

MirageRunPage::
; special: the Run page: the stage, the boss, the mode and seed, the tokens, and the
; run's boons and pact in a list with the highlighted one's description (a pact's: its
; blessing and its curse). B leaves.
	farcall MirageRunInfo
	farcall FadeOutToWhite
	farcall BlankScreen
	ld b, SCGB_DIPLOMA
	call GetSGBLayout
	call SetDefaultBGPAndOBP
	call LoadStandardFont
	call LoadFontsBattleExtra
	hlcoord 0, 0
	lb bc, 4, 18
	call TextboxBorder
	hlcoord 1, 1
	ld de, wStringBuffer3
	call PlaceString
	hlcoord 1, 2
	ld de, wStringBuffer4
	call PlaceString
	hlcoord 1, 3
	ld de, wStringBuffer2
	call PlaceString
	hlcoord 1, 4
	ld de, .Tokens
	call PlaceString
	ld hl, wRerollTokens
	farcall Mirage_ReadRun
	ld [wTextDecimalByte], a
	hlcoord 8, 4
	call .Number
	ld hl, wSkipTickets
	farcall Mirage_ReadRun
	ld [wTextDecimalByte], a
	hlcoord 16, 4
	call .Number
	hlcoord 0, 6
	lb bc, 3, 18
	call TextboxBorder
	hlcoord 0, 11
	lb bc, 5, 18
	call TextboxBorder
	; the boons
	ld hl, wBoonsList
	ld c, 0
	ld b, 0
.list
	ld a, c
	call CheckRunBoon
	jr z, .next
	ld a, c
	ld [hli], a
	inc b
.next
	inc c
	ld a, c
	cp NUM_RUN_BOONS
	jr nz, .list
	ld [hl], -1
	ld a, b
	ld [wBoonsListCount], a
	and a
	jr nz, .menu
	hlcoord 1, 8
	ld de, .NoBoons
	call PlaceString
	call WaitBGMap
.wait
	call JoyTextDelay
	ldh a, [hJoyPressed]
	and A_BUTTON | B_BUTTON
	jr z, .wait
	ret

.menu
	ld hl, .MenuHeader
	call CopyMenuHeader
	xor a
	ld [wMenuCursorPosition], a
	ld [wMenuScrollPosition], a
.again
	call ScrollingMenu
	ld a, [wMenuJoypad]
	cp B_BUTTON
	ret z
	ld a, [wMenuSelection]
	inc a
	ret z ; Cancel
	jr .again

.Number:
	ld de, wTextDecimalByte
	lb bc, 1, 2
	jmp PrintNum

.Tokens:  db "Reroll    Skip@"
.NoBoons: db "No boons yet.@"

.MenuHeader:
	db MENU_BACKUP_TILES
	menu_coords 1, 7, SCREEN_WIDTH - 2, 10
	dw .MenuData
	db 1

.MenuData:
	db SCROLLINGMENU_DISPLAY_ARROWS | SCROLLINGMENU_ENABLE_FUNCTION3
	db 2, 0 ; rows, columns
	db SCROLLINGMENU_ITEMS_NORMAL
	dba wBoonsListCount
	dba .PlaceName
	dba NULL
	dba .PlaceDescription

.PlaceName:
	push de
	ld a, [wMenuSelection]
	ld [wNamedObjectIndex], a
	call RunBoonName
	pop hl
	ld de, wStringBuffer2
	jmp PlaceString

.PlaceDescription:
	hlcoord 1, 12
	lb bc, 5, 18
	call ClearBox
	ld a, [wMenuSelection]
	cp -1
	ret z
	hlcoord 1, 13
	cp FIRST_PACT
	jmp c, PlaceRunBoonDescription
	cp FIRST_START_BOON
	jmp nc, PlaceRunBoonDescription
	hlcoord 1, 12
	jmp PlacePactTexts

; ---------------------------------------------------------------- Celebi's pact

DEF PACT_KEY EQU $54 ; the NODE stream's extra key byte: the pact stop's offers
DEF PACT_TRIES EQU 96

MiragePactChoose::
; special: the pact stop's screen: PACT_OFFERS pacts of RunPactsOffered (drawn from the NODE
; stream; MiragePactFits), each with its blessing and its curse; A and Yes takes the
; highlighted one, B or Cancel walks away. wScriptVar = TRUE if one was taken (it is held
; from now on, its name in wStringBuffer3), FALSE if not. The map and the speech textbox
; are back after it.
	call .Do
	jmp ReturnToMapWithSpeechTextbox

.Do:
	farcall Mirage_CurrentNode
	ld d, e
	ld e, PACT_KEY
	ld hl, wStageNumber
	farcall Mirage_ReadStage
	ld c, a
	ld b, RUN_STREAM_NODE
	farcall MirageSeedStream
	xor a
	ld [wBoonsListCount], a
	ld a, -1
	ld [wBoonsList], a
	ld b, PACT_TRIES
.draw
	ld c, NUM_PACTS
	farcall MirageRandomRange
	ld d, a
	ld hl, RunPactsOffered
	call Boons_AddAToHL
	ld a, [hl]
	and a
	jr z, .next
	ld a, d
	add FIRST_PACT
	ld d, a
	push bc
	push de
	ld e, a
	ld d, 0
	ld b, LOCK_PACT
	farcall MirageIsLocked
	pop de
	pop bc
	jr c, .next
	call MiragePactFits
	jr nc, .next
	; not twice
	ld hl, wBoonsList
.seen
	ld a, [hli]
	cp -1
	jr z, .add
	cp d
	jr z, .next
	jr .seen
.add
	dec hl
	ld a, d
	ld [hli], a
	ld [hl], -1
	ld hl, wBoonsListCount
	inc [hl]
	ld a, [hl]
	cp PACT_OFFERS
	jr z, .show
.next
	dec b
	jr nz, .draw
.show
	xor a ; FALSE
	ld [wScriptVar], a
	ld a, [wBoonsListCount]
	and a
	ret z
	farcall FadeOutToWhite
	farcall BlankScreen
	ld b, SCGB_DIPLOMA
	call GetSGBLayout
	call SetDefaultBGPAndOBP
	call LoadStandardFont
	call LoadFontsBattleExtra
	hlcoord 0, 0
	lb bc, 8, 18
	call TextboxBorder
	hlcoord 0, 10
	lb bc, 6, 18
	call TextboxBorder
	ld hl, .MenuHeader
	call CopyMenuHeader
	xor a
	ld [wMenuCursorPosition], a
	ld [wMenuScrollPosition], a
.menu
	call ScrollingMenu
	ld a, [wMenuJoypad]
	cp B_BUTTON
	ret z
	ld a, [wMenuSelection]
	cp -1
	ret z
	hlcoord 1, 16
	ld de, .Ask
	call PlaceString
	call YesNoBox
	jr c, .menu_again
	ld a, [wMenuSelection]
	push af
	call MirageGiveBoon
	pop af
	ld [wNamedObjectIndex], a
	call RunBoonName
	ld hl, wStringBuffer2
	ld de, wStringBuffer3
	ld bc, STRING_BUFFER_LENGTH
	rst CopyBytes
	ld a, TRUE
	ld [wScriptVar], a
	ret

.menu_again
	hlcoord 1, 16
	lb bc, 1, 18
	call ClearBox
	jr .menu

.Ask: db "Take this pact?@"

.MenuHeader:
	db MENU_BACKUP_TILES
	menu_coords 1, 1, SCREEN_WIDTH - 2, 8
	dw .MenuData
	db 1

.MenuData:
	db SCROLLINGMENU_ENABLE_FUNCTION3
	db 4, 0 ; rows, columns
	db SCROLLINGMENU_ITEMS_NORMAL
	dba wBoonsListCount
	dba MirageRunPage.PlaceName
	dba NULL
	dba .PlacePact

.PlacePact:
	hlcoord 1, 11
	lb bc, 5, 18
	call ClearBox
	ld a, [wMenuSelection]
	cp -1
	ret z
	hlcoord 1, 11
	; fallthrough

PlacePactTexts:
; pact a: its blessing on the two rows at hl, "Price:" on the next row, its curse on the
; two after it.
	push af
	ld b, h
	ld c, l
	push bc
	ld hl, RunBoonDescriptions
	call RunBoonName.Entry
	call .Tight
	pop hl
	ld bc, SCREEN_WIDTH * 2
	add hl, bc
	push hl
	ld de, .Price
	call PlaceString
	pop hl
	ld bc, SCREEN_WIDTH
	add hl, bc
	ld b, h
	ld c, l
	pop af
	sub FIRST_PACT
	ld hl, RunPactCurses
	call RunBoonName.Entry
	; fallthrough
.Tight:
; the two-line description at hl goes to bc, without the empty row between its lines
	ld de, wStringBuffer1
.copy
	ld a, [hli]
	cp '<NEXT>'
	jr nz, .got_char
	ld a, '<LF>'
.got_char
	ld [de], a
	inc de
	cp '@'
	jr nz, .copy
	ld h, b
	ld l, c
	ld de, wStringBuffer1
	jmp PlaceString

.Price: db "Price:@"

MiragePactFits:
; carry if pact d can be offered now: Fortress while an extras slot is closed (before
; stage 6), Doppelganger with room in the party. Keeps bc and de.
	ld a, d
	cp RUNPACT_FORTRESS
	jr z, .fortress
	cp RUNPACT_DOPPELGANGER
	jr z, .doppelganger
	scf
	ret
.fortress
	ld hl, wStageNumber
	farcall Mirage_ReadStage
	cp 6
	ret
.doppelganger
	ld a, [wPartyCount]
	cp PARTY_LENGTH
	ret

; ---------------------------------------------------------------- the pacts' and boons' other hooks

MiragePartyLevelBonus::
; a = how many levels the run's party is above the stage's: Veteran's and Elite Few's.
	ld b, 0
	ld a, RUNBOON_VETERAN
	call CheckRunBoon
	jr z, .no_veteran
	ld b, BOON_VETERAN_LEVELS
.no_veteran
	ld a, RUNPACT_ELITE_FEW
	call CheckRunBoon
	ld a, b
	ret z
	add PACT_ELITE_LEVELS
	ret

MirageDamageBoost::
; BattleCommand_DamageCalc: with the Glass Cannon pact, every hit in a run's battle is x1.5.
	farcall MirageRunActive
	ret nc
	ld a, RUNPACT_GLASS_CANNON
	call CheckRunBoon
	ret z
	ld bc, 15 << 8 | 10
	farjp MultiplyCurDamage

MirageWeatherproof::
; carry if the battler whose turn it is takes no weather or entry hazard damage from the
; run's Weatherproof boon: the player's. Keeps bc, de and hl.
	ldh a, [hBattleTurn]
	and a
	ret nz ; nc
	push hl
	farcall MirageRunActive
	pop hl
	ret nc
	ld a, RUNBOON_WEATHERPROOF
	call CheckRunBoon
	ret z ; nc
	scf
	ret

MirageLastStand::
; BattleCommand_ApplyDamage: carry if the run's Last Stand holds this hit: a boss battle
; (wRunBossDraws), the foe's hit would knock the player's Pokémon out, and it's the first
; time this battle (wRunLastStandUsed). FalseSwipe then leaves it 1 HP.
	ldh a, [hBattleTurn]
	and a
	ret z ; nc: the player's move
	farcall MirageRunActive
	ret nc
	ld a, RUNBOON_LAST_STAND
	call CheckRunBoon
	ret z
	ld hl, wRunBossDraws
	farcall Mirage_ReadStage
	and a
	ret z
	ld hl, wRunLastStandUsed
	farcall Mirage_ReadStage
	and a
	ret nz ; nc
	; wCurDamage >= its HP?
	ld hl, wBattleMonHP
	ld a, [wCurDamage]
	cp [hl]
	jr c, .no
	jr nz, .yes
	inc hl
	ld a, [wCurDamage + 1]
	cp [hl]
	jr c, .no
.yes
	ld a, TRUE
	ld hl, wRunLastStandUsed
	farcall Mirage_WriteStage
	scf
	ret
.no
	and a
	ret

MiragePactGimmick::
; Mirage_RollGimmick: b = a boss's gimmick bits; with the Hubris pact one more of the mid
; list (from the BOSS stream), and one more in an endless run from ENDLESS_GIMMICK_STAGE;
; with Doppelganger the mirror match. Returns them in b.
	ld a, RUNPACT_DOPPELGANGER
	call CheckRunBoon
	jr z, .no_mirror
	set BOSS_GIMMICK_MIRROR_F, b
.no_mirror
	ld a, RUNPACT_HUBRIS
	call CheckRunBoon
	call nz, .More
	ld hl, wRunFlags
	farcall Mirage_ReadRun
	bit RUN_ENDLESS_F, a
	ret z
	ld hl, wStageNumber
	farcall Mirage_ReadStage
	cp ENDLESS_GIMMICK_STAGE
	ret c
.More:
; one more of the mid list that b doesn't have yet (eight tries)
	ld d, 8
.try
	ld c, NUM_MID_GIMMICKS
	farcall MirageRandomRange
	add NUM_EARLY_GIMMICKS
	ld c, a
	inc c
	xor a
	scf
.bit
	rla
	dec c
	jr nz, .bit
	ld c, a
	and b
	jr z, .new
	dec d
	jr nz, .try
	ret
.new
	ld a, b
	or c
	ld b, a
	ret

MirageMoreSpoils::
; special: wScriptVar = TRUE if a boss gives a second spoils pick (Hubris, Avarice).
	ld a, RUNPACT_HUBRIS
	call CheckRunBoon
	jr nz, .yes
	ld a, RUNPACT_AVARICE
	call CheckRunBoon
.yes
	ld a, FALSE
	jr z, .got
	inc a
.got
	ld [wScriptVar], a
	ret

MiragePactNoHeal::
; special: wScriptVar = TRUE if Centers don't heal (Avarice).
	ld a, RUNPACT_AVARICE
	call CheckRunBoon
	jr MirageMoreSpoils.yes

MirageScavenger::
; special: wScriptVar = TRUE if the player chooses a won trainer stop's pick's theme.
	ld a, RUNBOON_SCAVENGER
	call CheckRunBoon
	jr MirageMoreSpoils.yes

MiragePickTheme::
; MirageItemPick: a = the item theme of a pick; Undying's curse turns Recovery into
; Utility. Returns it in a.
	cp ITEM_THEME_RECOVERY
	ret nz
	ld a, RUNPACT_UNDYING
	call CheckRunBoon
	ld a, ITEM_THEME_RECOVERY
	ret z
	ld a, ITEM_THEME_UTILITY
	ret

MirageUndyingReturn::
; special, after a boss: with Undying every fallen Pokémon comes back, to the party while
; it has room and then the run box. wScriptVar = how many did.
	xor a
	ld [wScriptVar], a
	ld a, RUNPACT_UNDYING
	call CheckRunBoon
	ret z
	lb de, RUN_FALLEN_BOX, 1
.slot
	push de
	ld b, d
	ld c, e
	farcall GetStorageBoxPointer
	ld a, e
	pop de
	and a
	jr z, .next
	farcall MirageReviveFallen.Room
	jr c, .next
	push de
	farcall SwapStorageBoxSlots
	pop de
	and a
	jr nz, .next
	ld hl, wScriptVar
	inc [hl]
.next
	inc e
	ld a, e
	cp MONS_PER_BOX + 1
	jr nz, .slot
	ld a, [wScriptVar]
	and a
	ret z
	farjp HealParty

MirageTypeMatchup::
; GetMoveMatchupEffectiveness: a = a type matchup's effectiveness; with the Mirror World
; pact, in a run's battle, it is turned around: super effective and not very effective
; change places, and no effect becomes super effective. Keeps bc, de and hl.
	cp EFFECTIVE
	ret z
	push bc
	push hl
	ld b, a
	push bc
	farcall MirageRunActive
	pop bc
	jr nc, .same
	ld a, RUNPACT_MIRROR_WORLD
	call CheckRunBoon
	jr z, .same
	ld a, b
	cp SUPER_EFFECTIVE
	ld b, NOT_VERY_EFFECTIVE
	jr z, .same
	ld b, SUPER_EFFECTIVE
.same
	ld a, b
	pop hl
	pop bc
	ret

MirageBlitzPriority::
; ApplyPrankster: b = the priority of a move of the battler whose ability is at hl; with
; the Blitz pact the player's goes one higher. Keeps a, de and hl.
	push af
	ld a, l
	cp LOW(wBattleMonAbility)
	jr nz, .done
	ld a, h
	cp HIGH(wBattleMonAbility)
	jr nz, .done
	push hl
	push bc
	farcall MirageRunActive
	pop bc
	pop hl
	jr nc, .done
	ld a, RUNPACT_BLITZ
	call CheckRunBoon
	jr z, .done
	inc b
.done
	pop af
	ret

MirageBlitzHP::
; The player's party Pokémon wCurPartyMon is the battler (wBattleMon): with the Blitz pact
; its maximum HP in the battle is half its own, and its HP no more than that. Keeps bc, de
; and hl.
	push hl
	push de
	push bc
	call .Do
	pop bc
	pop de
	pop hl
	ret

.Do:
	farcall MirageRunActive
	ret nc
	ld a, RUNPACT_BLITZ
	call CheckRunBoon
	ret z
	ld a, MON_MAXHP
	call GetPartyParamLocation
	ld a, [hli]
	ld d, a
	ld e, [hl]
	srl d
	rr e
	ld a, d
	or e
	jr nz, .got_max
	inc e
.got_max
	ld hl, wBattleMonMaxHP
	ld a, d
	ld [hli], a
	ld [hl], e
	; its HP: no more than de
	ld hl, wBattleMonHP
	ld a, [hli]
	cp d
	jr c, .done
	jr nz, .clamp
	ld a, [hl]
	cp e
	jr c, .done
.clamp
	ld a, e
	ld [hld], a
	ld [hl], d
.done
	ret

MiragePactAfter::
; special, once a pact is sealed: what its blessing asks at once. wScriptVar = 1 for Mirror
; World (an Ability pick and a Charm pick), 2 for Doppelganger (MirageDoppelganger), else 0.
	ld b, 1
	ld a, RUNPACT_MIRROR_WORLD
	call CheckRunBoon
	jr nz, .got
	inc b
	ld a, RUNPACT_DOPPELGANGER
	call CheckRunBoon
	jr nz, .got
	ld b, 0
.got
	ld a, b
	ld [wScriptVar], a
	ret

MirageDoppelganger::
; special: the Doppelganger pact's blessing: the player chooses a party Pokémon (not an
; Egg; the party menu stays until one is chosen), and a copy of it joins the party: the
; same Pokémon with its extra abilities, without its charms. wScriptVar = FALSE if the
; party is full. The copy's name is in wStringBuffer1.
	xor a
	ld [wScriptVar], a
	ld a, [wPartyCount]
	cp PARTY_LENGTH
	ret nc
.choose
	farcall SelectMonFromParty
	jr c, .choose
	ld a, [wCurPartySpecies]
	cp EGG
	jr z, .choose
	; its extras
	farcall GetMonExtras
	push bc
	; the copy: the party's next slot
	ld a, [wCurPartyMon]
	ld hl, wPartyMon1
	ld bc, PARTYMON_STRUCT_LENGTH
	rst AddNTimes
	push hl
	ld a, [wPartyCount]
	ld hl, wPartyMon1
	ld bc, PARTYMON_STRUCT_LENGTH
	rst AddNTimes
	ld d, h
	ld e, l
	pop hl
	push de
	ld bc, PARTYMON_STRUCT_LENGTH
	rst CopyBytes
	pop hl
	push hl
	ld bc, MON_FLAGS
	add hl, bc
	ld a, [hl]
	and ~MON_EXTRAS_MASK
	ld [hl], a
	pop hl
	ld bc, MON_CHARM
	add hl, bc
	ld [hl], 0
	ld hl, wPartyMonNicknames
	call .CopyName
	ld hl, wPartyMonOTs
	call .CopyName
	ld a, [wPartyCount]
	ld e, a
	ld d, 0
	ld hl, wPartySpecies
	add hl, de
	ld a, [wCurPartySpecies]
	ld [hli], a
	ld [hl], -1
	ld hl, wPartyCount
	inc [hl]
	; the copy's extra abilities
	ld a, [wPartyCount]
	dec a
	ld [wCurPartyMon], a
	pop bc
	push bc
	ld a, b
	and a
	jr z, .no_first
	ld d, a
	ld e, RUN_EXTRA_ABILITY_1
	farcall SetMonExtra
.no_first
	pop bc
	ld a, c
	and a
	jr z, .no_second
	ld d, a
	ld e, RUN_EXTRA_ABILITY_2
	farcall SetMonExtra
.no_second
	ld a, [wCurPartySpecies]
	ld [wNamedObjectIndex], a
	call GetPokemonName
	ld a, TRUE
	ld [wScriptVar], a
	ret

.CopyName:
; the name of party Pokémon wCurPartyMon in the table at hl, to the party's next slot
	push hl
	ld a, [wCurPartyMon]
	ld bc, MON_NAME_LENGTH
	rst AddNTimes
	ld d, h
	ld e, l
	pop hl
	ld a, [wPartyCount]
	ld bc, MON_NAME_LENGTH
	rst AddNTimes
	push hl
	ld h, d
	ld l, e
	pop de
	ld bc, MON_NAME_LENGTH
	rst CopyBytes
	ret

; ---- Pokémon picks

MirageOfferTwin::
; special: the Twin Start boon's second starter: the first pick's offers again on the
; pick-one screen (no cancel), without the starter the run began with (wRunStarters; a
; favourite may be none of them).
; out: wScriptVar = the chosen 8-bit species ID
	xor a
	farcall MirageOfferStarters.Draw
	ld hl, wRunStarters
	farcall Mirage_ReadRun
	dec a
	ld e, a ; the entry taken
	ld a, PICK_MONS
	ld [wPickMode], a
	lb bc, 0, 0 ; the offer, the option
.option
	ld hl, wStringBuffer1
	ld a, b
	call Boons_AddAToHL
	ld a, [hl]
	cp e
	jr z, .next
	push bc
	push de
	farcall MirageStarterEvolvedID
	pop de
	pop bc
	push bc
	push de
	ld d, a
	ld e, RUN_START_LEVEL
	farcall Pick_SetOption
	pop de
	pop bc
	inc c
.next
	inc b
	ld a, b
	cp STARTER_OFFERS
	jr nz, .option
	ld a, c
	ld [wPickCount], a
	ld a, PICK_NO_CANCEL | PICK_RETURN_ID
	ld [wPickFlags], a
	farjp PickOneShow

DEF MON_PICK_OFFERS EQU 3
DEF MON_PICK_TRIES EQU 16 ; draws for a species not offered yet

MiragePokemonPick::
; special: a Pokémon pick node: MON_PICK_OFFERS Pokémon of any theme's wild pool on the
; pick-one screen (no cancel), each drawn as a wild stop's (MirageWildSpawnMon.run: its
; rarity by the stage's band, evolved to fit the party's level, not too strong for the
; stage) and no species twice. The first has a type that beats the stage's boss
; (MirageBossBeaterMon), if one is found. What each comes with (MirageRollPickBonus) is
; named on the screen; the chosen one's is kept for MirageJoinBonusGive.
; out: wScriptVar = the chosen 8-bit species ID
	ld a, PICK_MONS
	ld [wPickMode], a
	ld a, MON_PICK_OFFERS
	ld [wPickCount], a
	ld c, 0
.option
	ld b, MON_PICK_TRIES
.draw
	push bc
	ld a, c
	and a
	jr nz, .spawn
	farcall MirageBossBeaterMon
	jr c, .drawn
.spawn
	ld b, TRUE
	farcall MirageWildSpawnMon.run
.drawn
	pop bc
	; offered already?
	ld hl, wStringBuffer1
	ld a, [wTempWildMonSpecies]
	ld d, a
	ld e, c
	inc e
.offered
	dec e
	jr z, .new
	ld a, [hli]
	cp d
	jr nz, .offered
	dec b
	jr nz, .draw
.new
	ld hl, wStringBuffer1
	ld a, c
	call Boons_AddAToHL
	ld [hl], d
	ld a, [wBaseLevel]
	ld e, a
	push bc
	farcall Pick_SetOption
	pop bc
	push bc
	farcall MirageRollPickBonus ; what it comes with
	pop bc
	inc c
	ld a, c
	cp MON_PICK_OFFERS
	jr nz, .option
	ld a, PICK_NO_CANCEL | PICK_RETURN_ID
	ld [wPickFlags], a
	farcall PickOneShow
	farcall MirageTakePickBonus ; for MirageJoinBonusGive once it has joined
	farjp MirageJoinNoteParty

MirageBossGivesCharm::
; special, after a stage's boss is beaten: wScriptVar = TRUE if it leaves a Charm pick:
; a trainer who isn't the Champion.
	xor a ; FALSE
	ld [wScriptVar], a
	farcall Mirage_StageRaidRank
	ret c
	ld hl, wStageNumber
	farcall Mirage_ReadStage
	farcall Mirage_IsChampion
	ret z
	ld a, TRUE
	ld [wScriptVar], a
	ret
