; Crystal Mirage's meta progress, kept across runs (roguelike-m8.md): the milestones
; (wMilestones: a bit each reached, and from MILESTONE_TOLD_BYTE a bit each Celebi has
; told the player about) and the counters (wMetaCounters, META_*).

Meta_Do:
; Call hl with the save extension's WRAM bank. bc and de go to it; a and the flags come
; back.
	ldh a, [rSVBK]
	push af
	ld a, BANK(wMilestones)
	ldh [rSVBK], a
	call _hl_
	pop bc
	push af
	ld a, b
	ldh [rSVBK], a
	pop af
	ret

Meta_Reach:
; Milestone a is reached (the save extension's bank is set).
	ld e, a
	ld d, 0
	ld hl, wMilestones
	ld b, SET_FLAG
	jmp FlagAction

MirageMilestoneReached::
; nz if milestone a is reached. Keeps de.
	push de
	ld e, a
	ld hl, Meta_Reached
	call Meta_Do
	pop de
	ret

Meta_Reached:
; nz if milestone e is reached (the save extension's bank is set).
	ld d, 0
	ld hl, wMilestones
	ld b, CHECK_FLAG
	call FlagAction
	ld a, c
	and a
	ret

Meta_Inc16:
; [hl] (two bytes, big-endian) + 1, up to 65535
	inc hl
	inc [hl]
	ret nz
	dec hl
	inc [hl]
	ret nz
	dec [hl]
	inc hl
	dec [hl]
	ret

Meta_Inc8:
; [hl] + 1, up to 255
	inc [hl]
	ret nz
	dec [hl]
	ret

MirageMetaRunStarted::
; A run starts (its flags hold the mode only): counted; no starters noted yet
; (MirageOfferStarters notes them). The run takes the board's switches (the boosts, the
; Dragon's Path, a legendary start) and what the milestones give it: more wild boss nodes
; once one was ever beaten; with the boosts on, the bigger item pool and a Reroll Token.
	ld hl, .Do
	jr Meta_Do

.Do:
	ld hl, wMetaCounters + META_RUNS_STARTED
	call Meta_Inc16
	ld e, MILESTONE_WILD_BOSS
	call Meta_Reached
	jr z, .board
	ld hl, wRunFlags
	set RUN_MORE_WILD_BOSSES_F, [hl]
.board
	ld a, [wBoardFlags]
	bit BOARD_BOOSTS_OFF_F, a
	jr z, .boosts
	ld hl, wRunFlags
	set RUN_BOOSTS_OFF_F, [hl]
	jr .starters
.boosts
	ld e, MILESTONE_THREE_STARTERS
	call Meta_Reached
	jr z, .token
	ld hl, wRunFlags
	set RUN_BIG_POOL_F, [hl]
.token
	ld e, MILESTONE_ENDLESS_2
	call Meta_Reached
	jr z, .starters
	ld hl, wRerollTokens
	inc [hl]
.starters
	; the board's paths (it only offers one once its milestone is reached, one at a time)
	ld a, [wBoardFlags]
	ld hl, wRunFlags
	bit BOARD_DRAGONS_PATH_F, a
	jr z, .no_dragons
	set RUN_DRAGONS_PATH_F, [hl]
.no_dragons
	bit BOARD_LEGEND_START_F, a
	jr z, .no_legend
	set RUN_LEGEND_START_F, [hl]
.no_legend
	ld hl, wRunStarters
	xor a
rept NUM_RUN_STARTERS
	ld [hli], a
endr
	ld hl, wMetaCounters + META_BEST_STAGE
	ld a, [hl]
	and a
	ret nz
	inc [hl] ; stage 1 is reached
	ret

MirageMetaStage::
; The run is at a new stage ([wRunStage], set): the best stage so far (the Champion's at
; most), or an endless run's, and the milestones for reaching one.
	ld hl, .Do
	jmp Meta_Do

.Do:
	ld a, [wRunFlags]
	bit RUN_ENDLESS_F, a
	ld a, [wRunStage]
	jr z, .trial
	ld hl, wMetaCounters + META_ENDLESS_BEST
	cp [hl]
	jr c, .endless_marks
	ld [hl], a
.endless_marks
	cp ENDLESS_MARK_1
	ret c
	push af
	ld a, MILESTONE_ENDLESS_1
	call Meta_Reach
	pop af
	cp ENDLESS_MARK_2
	ret c
	ld a, MILESTONE_ENDLESS_2
	jmp Meta_Reach

.trial
	cp CHAMPION_STAGE + 1
	jr c, .got_stage
	ld a, CHAMPION_STAGE
.got_stage
	ld hl, wMetaCounters + META_BEST_STAGE
	cp [hl]
	jr c, .marks
	ld [hl], a
.marks
	cp 5
	ret c
	call Meta_Favourites
	ld a, MILESTONE_STAGE_5
	jmp Meta_Reach

Meta_Favourites:
; The run's starters join the favourites (the save extension's bank is set).
	ld hl, wRunStarters
	ld c, NUM_RUN_STARTERS
.starter
	ld a, [hli]
	and a
	jr z, .next
	dec a
	cp NUM_POOL_STARTERS
	jr nc, .next ; a dragon or a legendary Pokémon is no favourite
	push hl
	push bc
	ld e, a
	ld d, 0
	ld hl, wFavourites
	ld b, SET_FLAG
	call FlagAction
	pop bc
	pop hl
.next
	dec c
	jr nz, .starter
	ret

MirageMetaRunEnded::
; A run is about to end (won, lost or given up; nothing if none is under way): counted.
	ld hl, .Do
	jmp Meta_Do

.Do:
	ld a, [wRunFlags]
	bit RUN_ACTIVE_F, a
	ret z
	ld hl, wMetaCounters + META_RUNS_FINISHED
	call Meta_Inc16
	ld a, MILESTONE_FIRST_RUN
	jmp Meta_Reach

MirageMetaWildBoss::
; special: after a wild boss node's raid: if it was won, counted.
	ld a, [wBattleResult]
	and $f
	ret nz
	ld hl, .Do
	jmp Meta_Do

.Do:
	ld hl, wMetaCounters + META_WILD_BOSSES
	call Meta_Inc8
	ld a, MILESTONE_WILD_BOSS
	jmp Meta_Reach

MirageMetaWon::
; The Champion is beaten (the win is counted already): the milestones for wins; the run's
; starter (its first starter pick) joins wChampionStarters, and with
; CHAMPION_STARTERS_MARK of them there that milestone is reached.
	ld hl, .Do
	jmp Meta_Do

.Do:
	ld a, MILESTONE_CHAMPION
	call Meta_Reach
	ld a, [wRunFlags]
	bit RUN_CLASSIC_F, a
	ld a, MILESTONE_CLASSIC_WIN
	call nz, Meta_Reach
	ld a, [wRunFlags]
	bit RUN_DRAGONS_PATH_F, a
	ld a, MILESTONE_DRAGONS_PATH
	call nz, Meta_Reach
	ld a, [wMetaCounters + META_WINS_CASUAL]
	ld hl, wMetaCounters + META_WINS_CLASSIC
	add [hl]
	jr c, .three
	cp 3
	jr c, .starters
.three
	ld a, MILESTONE_THREE_WINS
	call Meta_Reach
.starters
	ld a, [wRunStarters]
	and a
	jr z, .count
	dec a
	cp NUM_POOL_STARTERS
	jr nc, .count ; a dragon or a legendary Pokémon has no bit
	ld e, a
	ld d, 0
	ld hl, wChampionStarters
	ld b, SET_FLAG
	call FlagAction
.count
	ld hl, wChampionStarters
	ld b, CHAMPION_STARTER_BYTES
	ld c, 0
.byte
	ld a, [hli]
.bit
	and a
	jr z, .next_byte
	srl a
	jr nc, .bit
	inc c
	jr .bit
.next_byte
	dec b
	jr nz, .byte
	ld a, c
	cp CHAMPION_STARTERS_MARK
	ret c
	ld a, MILESTONE_THREE_STARTERS
	jmp Meta_Reach

MirageBoostUnlocked::
; special: wScriptVar = TRUE if the run has its boosts on and milestone [wScriptVar] is
; reached.
	ld a, [wScriptVar]
	ld e, a
	ld hl, .Do
	call Meta_Do
	ld [wScriptVar], a
	ret

.Do:
	ld a, [wRunFlags]
	bit RUN_BOOSTS_OFF_F, a
	ld a, FALSE
	ret nz
	call Meta_Reached
	ret z
	ld a, TRUE
	ret

MirageBoardBoosts::
; special: wScriptVar = TRUE if Mew's board has the boosts on; with [wScriptVar] = TRUE
; coming in, the switch is flipped first.
	ld a, [wScriptVar]
	ld e, a
	ld hl, .Do
	call Meta_Do
	ld [wScriptVar], a
	ret

.Do:
	ld hl, wBoardFlags
	ld a, e
	and a
	jr z, .read
	ld a, [hl]
	xor 1 << BOARD_BOOSTS_OFF_F
	ld [hl], a
.read
	bit BOARD_BOOSTS_OFF_F, [hl]
	ld a, TRUE
	ret z
	xor a ; FALSE
	ret

MirageNextMilestone::
; special: wScriptVar = 1 + the first milestone reached that Celebi hasn't told the player
; about, which now counts as told; 0 if there is none.
	ld hl, .Do
	call Meta_Do
	ld [wScriptVar], a
	ret

.Do:
	ld e, 0
.loop
	push de
	ld d, 0
	ld hl, wMilestones
	ld b, CHECK_FLAG
	call FlagAction
	pop de
	ld a, c
	and a
	jr z, .next
	push de
	ld d, 0
	ld hl, wMilestones + MILESTONE_TOLD_BYTE
	ld b, CHECK_FLAG
	call FlagAction
	pop de
	ld a, c
	and a
	jr z, .found
.next
	inc e
	ld a, e
	cp NUM_MILESTONES
	jr c, .loop
	xor a
	ret

.found
	push de
	ld d, 0
	ld hl, wMilestones + MILESTONE_TOLD_BYTE
	ld b, SET_FLAG
	call FlagAction
	pop de
	ld a, e
	inc a
	ret

MirageMilestoneText::
; special: prints Celebi's line for milestone wScriptVar - 1 (its name from
; MilestoneNames) in the open text box.
	ld a, [wScriptVar]
	dec a
	ld hl, MilestoneNames
	add a
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, wStringBuffer1
.copy
	ld a, [hli]
	ld [de], a
	inc de
	cp '@'
	jr nz, .copy
	ld hl, .Text
	jmp PrintText

.Text:
	text "Celebi: A new mark"
	line "for the shrine!"

	para "@"
	text_ram wStringBuffer1
	text "!"
	done

; ---------------------------------------------------------------- the hub's screens

Meta_ListScreen:
; A blank screen with the standard font, ready for boxes and a list.
	farcall FadeOutToWhite
	farcall BlankScreen
	ld b, SCGB_DIPLOMA
	call GetSGBLayout
	call SetDefaultBGPAndOBP
	call LoadStandardFont
	jmp LoadFontsBattleExtra

MirageShrinePage::
; special: the shrine's screen: the milestones in a list, a mark by each one reached; the
; highlighted one's state and what it gives. B or Cancel leaves; the map and the speech
; textbox are back after it.
	call .Do
	jmp ReturnToMapWithSpeechTextbox

.Do:
	call Meta_ListScreen
	hlcoord 0, 0
	lb bc, 1, 18
	call TextboxBorder
	hlcoord 1, 1
	ld de, .Title
	rst PlaceString
	; the marks reached, of all
	ld hl, wBoonsList
	ld c, 0
	ld b, 0
.list
	ld a, c
	ld [hli], a
	push hl
	push bc
	call MirageMilestoneReached
	pop bc
	pop hl
	jr z, .next
	inc b
.next
	inc c
	ld a, c
	cp NUM_MILESTONES
	jr nz, .list
	ld [hl], -1
	ld a, c
	ld [wBoonsListCount], a
	ld a, b
	ld [wTextDecimalByte], a
	hlcoord 13, 1
	ld de, wTextDecimalByte
	lb bc, 1, 2
	call PrintNum
	ld a, NUM_MILESTONES
	ld [wTextDecimalByte], a
	ld [hl], '/'
	inc hl
	ld de, wTextDecimalByte
	lb bc, 1, 2
	call PrintNum
	hlcoord 0, 3
	lb bc, 6, 18
	call TextboxBorder
	hlcoord 0, 11
	lb bc, 5, 18
	call TextboxBorder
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

.Title: db "The shrine@"

.MenuHeader:
	db MENU_BACKUP_TILES
	menu_coords 1, 4, SCREEN_WIDTH - 2, 10
	dw .MenuData
	db 1

.MenuData:
	db SCROLLINGMENU_DISPLAY_ARROWS | SCROLLINGMENU_ENABLE_FUNCTION3
	db 3, 0 ; rows, columns
	db SCROLLINGMENU_ITEMS_NORMAL
	dba wBoonsListCount
	dba .PlaceName
	dba NULL
	dba .PlaceDescription

.PlaceName:
; a mark if it is reached, then its name
	push de
	ld a, [wMenuSelection]
	call MirageMilestoneReached
	pop hl
	ld a, ' '
	jr z, .got_mark
	ld a, '■'
.got_mark
	ld [hli], a
	push hl
	ld a, [wMenuSelection]
	ld hl, MilestoneNames
	call Meta_Entry
	pop hl
	rst PlaceString
	ret

.PlaceDescription:
	hlcoord 1, 12
	lb bc, 5, 18
	call ClearBox
	ld a, [wMenuSelection]
	cp -1
	ret z
	call MirageMilestoneReached
	ld de, .NotYet
	jr z, .got_state
	ld de, .Reached
.got_state
	hlcoord 1, 12
	rst PlaceString
	ld a, [wMenuSelection]
	ld hl, MilestoneGifts
	call Meta_Entry
	hlcoord 1, 14
	rst PlaceString
	ret

.Reached: db "Reached!@"
.NotYet:  db "Not reached yet.@"

Meta_Entry:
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

MirageRunRecord::
; special: the Passport, which opens on its run record page; the map and the speech
; textbox are back after it.
	farcall FadeOutToWhite
	farcall Passport
	jmp ReturnToMapWithSpeechTextbox

MirageHallOfFame::
; special: the Hall of Fame's teams (the parties that beat the Champion), as the PC shows
; them. wScriptVar = FALSE if there is none yet.
	xor a ; FALSE
	ld [wScriptVar], a
	ld a, [wHallOfFameCount]
	and a
	ret z
	call FadeToMenu
	call LoadStandardFont
	farcall _HallOfFamePC
	call CloseSubmenu
	ld a, TRUE
	ld [wScriptVar], a
	ret

MirageFinaleOffered::
; special, the Champion just beaten and that win not counted yet: wScriptVar = TRUE if
; the finale is offered: this is at least the run record's FINALE_WINS-th Champion win.
	ld hl, .Do
	call Meta_Do
	ld [wScriptVar], a
	ret

.Do:
	ld a, [wMetaCounters + META_WINS_CASUAL]
	ld hl, wMetaCounters + META_WINS_CLASSIC
	add [hl]
	jr c, .yes
	cp FINALE_WINS - 1
	ld a, FALSE
	ret c
.yes
	ld a, TRUE
	ret

MirageFinaleWon::
; special: Mew and Celebi are beaten: their milestone.
	ld hl, .Do
	jmp Meta_Do

.Do:
	ld a, MILESTONE_FINALE
	jmp Meta_Reach

MirageEndlessUnlocked::
; special: wScriptVar = TRUE if endless runs can be chosen: the Champion was beaten once.
	ld hl, .Do
	call Meta_Do
	ld [wScriptVar], a
	ret

.Do:
	ld e, MILESTONE_CHAMPION
	call Meta_Reached
	ret z
	ld a, TRUE
	ret

MirageHasFavourites::
; special: wScriptVar = TRUE if a starter is among the favourites and the run isn't on the
; Dragon's Path or a legendary start (whose first Pokémon comes from their own lists).
	ld hl, .Do
	call Meta_Do
	ld [wScriptVar], a
	ret

.Do:
	ld a, [wRunFlags]
	and 1 << RUN_DRAGONS_PATH_F | 1 << RUN_LEGEND_START_F
	ld a, FALSE
	ret nz
	ld hl, wFavourites
	ld b, FAVOURITE_BYTES
	xor a
.byte
	or [hl]
	inc hl
	dec b
	jr nz, .byte
	and a
	ret z
	ld a, TRUE
	ret

MirageFavouritePick::
; special: the favourites in a list. wScriptVar = the 8-bit ID of the one chosen (for
; givepoke), or FALSE if the player backed out. The map and the speech textbox are back
; after it.
	call .Do
	ld [wScriptVar], a
	jmp ReturnToMapWithSpeechTextbox

.Do:
	; the favourites' species, in MirageStarters' order
	ld hl, wBoonsList
	ld c, 0
	ld b, 0
.list
	push hl
	push bc
	ld e, c
	ld hl, .Check
	call Meta_Do
	pop bc
	pop hl
	jr z, .next
	push hl
	push bc
	ld a, c
	call MirageStarterID
	pop bc
	pop hl
	ld [hli], a
	inc b
.next
	inc c
	ld a, c
	cp NUM_POOL_STARTERS
	jr nz, .list
	ld [hl], -1
	ld a, b
	ld [wBoonsListCount], a
	and a
	ret z
	call Meta_ListScreen
	hlcoord 0, 0
	lb bc, 1, 18
	call TextboxBorder
	hlcoord 1, 1
	ld de, .Title
	rst PlaceString
	hlcoord 0, 3
	lb bc, 13, 18
	call TextboxBorder
	ld hl, .MenuHeader
	call CopyMenuHeader
	xor a
	ld [wMenuCursorPosition], a
	ld [wMenuScrollPosition], a
	call ScrollingMenu
	ld a, [wMenuJoypad]
	cp B_BUTTON
	jr z, .none
	ld a, [wMenuSelection]
	cp -1
	jr z, .none
	; its MirageStarters entry: the run's first starter, given as a run gives starters
	ld b, a
	ld c, -1
.find
	inc c
	push bc
	ld a, c
	call MirageStarterID
	pop bc
	cp b
	jr nz, .find
	push bc
	ld e, c
	ld hl, .Note
	call Meta_Do
	pop bc
	ld a, c
	jmp MirageStarterEvolvedID

.none
	xor a
	ret

.Note:
	ld a, e
	inc a
	ld [wRunStarters], a
	ret

.Check:
; nz if MirageStarters entry e is a favourite
	ld d, 0
	ld hl, wFavourites
	ld b, CHECK_FLAG
	call FlagAction
	ld a, c
	and a
	ret

.Title: db "Your favourites@"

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
	push de
	ld a, [wMenuSelection]
	ld [wNamedObjectIndex], a
	call GetPokemonName
	pop hl
	ld de, wStringBuffer1
	rst PlaceString
	ret

INCLUDE "game/data/run/milestones.asm"

; ---------------------------------------------------------------- starter lists, a legendary start

MirageStarterID::
; a = the 8-bit ID of MirageStarters entry a's species.
	call Mirage_StarterIndex
	jmp GetPokemonIDFromIndex

MirageStarterEvolvedID::
; a = the 8-bit ID of MirageStarters entry a's species as a run gives it: evolved along its
; level evolutions as far as RUN_START_LEVEL allows.
	call Mirage_StarterIndex
	ld d, h
	ld e, l
	ld c, RUN_START_LEVEL
	farcall WonderTradeLevelEvolve
	jmp GetPokemonIDFromIndex

Mirage_StarterIndex:
; hl = the species of MirageStarters entry a.
	ld l, a
	ld h, 0
	ld d, h
	ld e, l
	add hl, hl
	add hl, de
	ld de, MirageStarters
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ret

MirageStarterType::
; a = the first type of MirageStarters entry a. Keeps bc, de and hl.
	push hl
	push de
	ld l, a
	ld h, 0
	ld d, h
	ld e, l
	add hl, hl
	add hl, de
	ld de, MirageStarters + 2
	add hl, de
	ld a, [hl]
	pop de
	pop hl
	ret

INCLUDE "game/data/run/starters.asm"

MirageDrawStarter::
; a = a MirageStarters entry for a starter offer, drawn with the seeded RNG's next roll:
; from the base pool and the variants the milestones have added; on the Dragon's Path or
; with a legendary start, from that list. Keeps b, de and hl.
	push hl
	push de
	push bc
	ld hl, .List
	call Meta_Do
	ld hl, .Lists
	add a
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	ld a, [hli]
	ld d, a
	ld c, [hl]
	farcall MirageRandomRange
	add d
	pop bc
	pop de
	pop hl
	ret

.List:
; a = which of .Lists
	ld a, [wRunFlags]
	bit RUN_LEGEND_START_F, a
	ld a, 4
	ret nz
	ld a, [wRunFlags]
	bit RUN_DRAGONS_PATH_F, a
	ld a, 3
	ret nz
	ld e, MILESTONE_CHAMPION
	call Meta_Reached
	ld a, 0
	ret z
	ld e, MILESTONE_THREE_STARTERS
	call Meta_Reached
	ld a, 1
	ret z
	inc a
	ret

.Lists:
; the first entry, how many
	db 0, NUM_BASE_STARTERS
	db 0, NUM_BASE_STARTERS + NUM_FIRST_VARIANTS
	db 0, NUM_POOL_STARTERS
	db FIRST_DRAGON_STARTER, NUM_DRAGON_STARTERS
	db FIRST_LEGEND_STARTER, NUM_LEGEND_STARTERS

Meta_LegendStart:
; nz on a legendary start. Keeps bc, de and hl.
	push bc
	push hl
	ld hl, .Do
	call Meta_Do
	pop hl
	pop bc
	ret

.Do:
	ld a, [wRunFlags]
	and 1 << RUN_LEGEND_START_F
	ret

MirageBossLevelUp::
; A trainer boss is loaded: wBaseLevel, the level of its team, is one above the party's;
; LEGEND_START_LEVELS more on a legendary start.
	ld hl, wBaseLevel
	inc [hl]
	call Meta_LegendStart
	ret z
	ld a, [hl]
	add LEGEND_START_LEVELS
	ld [hl], a
	ret

MirageRaidLevel::
; A stage's boss Pokémon is loaded: wCurPartyLevel, its level, is two above the party's
; (wBaseLevel); LEGEND_START_LEVELS more on a legendary start.
	call Meta_LegendStart
	ld a, [wBaseLevel]
	jr z, .got_level
	add LEGEND_START_LEVELS
.got_level
	add 2
	ld [wCurPartyLevel], a
	ret

MirageRaidRankUp::
; b = the rank of a stage's boss Pokémon, from a, its stage's: one more with the Hubris
; pact and one more on a legendary start, up to NUM_RAID_RANKS.
	ld b, a
	ld a, RUNPACT_HUBRIS
	call CheckRunBoon
	call nz, .Up
	call Meta_LegendStart
	ret z
.Up:
	ld a, b
	cp NUM_RAID_RANKS
	ret z
	inc b
	ret

MirageLegendLevels::
; The node map's boss info: b, the boss's levels above the party's, with a legendary
; start's LEGEND_START_LEVELS. Keeps c, de and hl.
	call Meta_LegendStart
	ret z
	ld a, b
	add LEGEND_START_LEVELS
	ld b, a
	ret

; ---------------------------------------------------------------- Mew's board

DEF BOARD_CANCEL EQU $ff
DEF wBoardList   EQUS "wStringBuffer4"     ; the switches listed (BOARD_*_F), then BOARD_CANCEL
DEF wBoardCursor EQUS "wStringBuffer5"     ; the row under the cursor
DEF wBoardRows   EQUS "wStringBuffer5 + 1" ; how many rows (with Cancel)

MirageBoardMenu::
; special: Mew's board: a list of its switches, each with ON or OFF: the boosts, the
; Dragon's Path once MILESTONE_CLASSIC_WIN is reached, a legendary start once
; MILESTONE_FINALE is; then Cancel. The text box (open) describes the one under the
; cursor. A flips it (wBoardFlags; the two paths are never on together); B or Cancel
; leaves.
	ld hl, .Unlocked
	call Meta_Do
	ld c, a
	ld hl, wBoardList
	ld a, BOARD_BOOSTS_OFF_F
	ld [hli], a
	ld b, 2
	bit 0, c
	jr z, .no_dragons
	ld a, BOARD_DRAGONS_PATH_F
	ld [hli], a
	inc b
.no_dragons
	bit 1, c
	jr z, .no_legend
	ld a, BOARD_LEGEND_START_F
	ld [hli], a
	inc b
.no_legend
	ld [hl], BOARD_CANCEL
	ld a, b
	ld [wBoardRows], a
	xor a
	ld [wBoardCursor], a
	ld hl, .MenuHeader
	call LoadMenuHeader
.redraw
	call .Draw
	call ApplyTilemap
.input
	call DelayFrame
	call GetJoypad
	ldh a, [hJoyPressed]
	ld c, a
	ld a, [wBoardRows]
	ld b, a
	ld a, [wBoardCursor]
	bit B_BUTTON_F, c
	jr nz, .done
	bit A_BUTTON_F, c
	jr nz, .a_button
	bit D_UP_F, c
	jr nz, .up
	bit D_DOWN_F, c
	jr z, .input
	inc a
	cp b
	jr c, .moved
	xor a
	jr .moved

.up
	and a
	jr nz, .not_first
	ld a, b
.not_first
	dec a
.moved
	ld [wBoardCursor], a
	jr .redraw

.a_button
	call .Entry
	cp BOARD_CANCEL
	jr z, .done
	ld e, a
	ld hl, .Flip
	call Meta_Do
	call PlayClickSFX
	jr .redraw

.done
	call PlayClickSFX
	jmp CloseWindow

.Entry:
; a = the switch of the row under the cursor, or BOARD_CANCEL
	ld a, [wBoardCursor]
	ld hl, wBoardList
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	ld a, [hl]
	ret

.Unlocked:
; a: bit 0 if the Dragon's Path is unlocked, bit 1 if a legendary start is
	ld e, MILESTONE_FINALE
	call Meta_Reached
	ld a, 0
	jr z, .no_finale
	ld a, 1 << 1
.no_finale
	push af
	ld e, MILESTONE_CLASSIC_WIN
	call Meta_Reached
	pop bc
	ld a, b
	ret z
	inc a
	ret

.Flip:
; switch e flipped; a path that goes on puts the other off
	ld hl, wBoardFlags
	ld a, e
	cp BOARD_BOOSTS_OFF_F
	jr nz, .path
	ld a, [hl]
	xor 1 << BOARD_BOOSTS_OFF_F
	ld [hl], a
	ret

.path
	cp BOARD_DRAGONS_PATH_F
	ld a, [hl]
	jr nz, .legend
	xor 1 << BOARD_DRAGONS_PATH_F
	and LOW(~(1 << BOARD_LEGEND_START_F))
	ld [hl], a
	ret

.legend
	xor 1 << BOARD_LEGEND_START_F
	and LOW(~(1 << BOARD_DRAGONS_PATH_F))
	ld [hl], a
	ret

.Draw:
	xor a
	ldh [hBGMapMode], a
	hlcoord 0, 0
	ld a, [wBoardRows]
	ld b, a
	ld c, SCREEN_WIDTH - 2
	call Textbox
	ld c, 0
.row
	push bc
	hlcoord 1, 1
	ld a, c
	ld bc, SCREEN_WIDTH
	rst AddNTimes
	pop bc
	ld a, [wBoardCursor]
	cp c
	jr nz, .no_cursor
	ld [hl], '▶'
.no_cursor
	inc hl
	push bc
	push hl
	ld a, c
	ld hl, wBoardList
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	ld a, [hl]
	pop hl
	cp BOARD_CANCEL
	jr z, .cancel
	push af
	push hl
	ld hl, .Names
	call .Pointer
	pop hl
	push hl
	rst PlaceString
	pop hl
	ld bc, 14
	add hl, bc
	pop af
	push hl
	ld e, a
	ld hl, .IsOn
	call Meta_Do
	pop hl
	ld de, .On
	jr nz, .state
	ld de, .Off
.state
	rst PlaceString
	jr .next_row

.cancel
	ld de, .Cancel
	rst PlaceString
.next_row
	pop bc
	inc c
	ld a, [wBoardRows]
	cp c
	jr nz, .row
	; the text box: what the switch under the cursor does
	hlcoord 1, 14
	lb bc, 3, SCREEN_WIDTH - 2
	call ClearBox
	call .Entry
	cp BOARD_CANCEL
	ret z
	ld hl, .Descriptions
	call .Pointer
	hlcoord 1, 14
	rst PlaceString
	ret

.Pointer:
; de = entry a of the pointer table at hl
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

.IsOn:
; nz if switch e is on (the boosts' bit is their being off)
	ld a, [wBoardFlags]
	ld d, a
	ld a, e
	cp BOARD_BOOSTS_OFF_F
	ld a, d
	jr nz, .not_boosts
	cpl
	and 1 << BOARD_BOOSTS_OFF_F
	ret

.not_boosts
	ld a, e
	cp BOARD_DRAGONS_PATH_F
	ld a, d
	jr nz, .is_legend
	and 1 << BOARD_DRAGONS_PATH_F
	ret

.is_legend
	and 1 << BOARD_LEGEND_START_F
	ret

.Names:
	table_width 2
	dw .Boosts
	dw .Dragons
	dw .Legend
	assert_table_length BOARD_LEGEND_START_F + 1

.Descriptions:
	table_width 2
	dw .BoostsText
	dw .DragonsText
	dw .LegendText
	assert_table_length BOARD_LEGEND_START_F + 1

.Boosts:  db "Boosts@"
.Dragons: db "Dragon's Path@"
.Legend:  db "Legend start@"
.Cancel:  db "Cancel@"
.On:      db "ON@"
.Off:     db "OFF@"

.BoostsText:
	db   "Boons and gifts a"
	next "run starts with.@"
.DragonsText:
	db   "Start with one of"
	next "four small dragons@"
.LegendText:
	db   "A legendary start;"
	next "bosses hit harder.@"

.MenuHeader:
	db MENU_BACKUP_TILES
	menu_coords 0, 0, SCREEN_WIDTH - 1, 5
	dw 0
	db 1
