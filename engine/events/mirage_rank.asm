; The trial rank: points that every run adds to (wTrialPoints, kept across runs) and the
; rank they reach (TrialRankPoints). See roguelike-progression.md.

Rank_Add:
; a more points, for the run too (the save extension's bank is set)
	ld b, a
	ld hl, wRunTrialPoints
	add [hl]
	ld [hl], a
	ld hl, wTrialPoints
	ld a, b
	add [hl]
	jr c, .full
	cp MAX_TRIAL_POINTS
	jr c, .got_points
.full
	ld a, MAX_TRIAL_POINTS
.got_points
	ld [hl], a
	ret

Rank_Now:
; c = the trial rank (the save extension's bank is set). Keeps b and de.
	ld hl, TrialRankPoints
	ld c, 0
.loop
	ld a, [wTrialPoints]
	cp [hl]
	ret c
	inc hl
	inc c
	ld a, c
	cp NUM_TRIAL_RANKS
	jr nz, .loop
	ret

Rank_CountPastRuns:
; Once per save: points for the runs in the record from before points were counted (the
; save extension's bank is set). Celebi then only tells of the last rank they reach.
	ld hl, wBoardFlags
	bit BOARD_PAST_RUNS_F, [hl]
	ret nz
	set BOARD_PAST_RUNS_F, [hl]
	ld c, 0
	ld a, [wMetaCounters + META_WINS_CASUAL]
	ld b, a
	ld a, [wMetaCounters + META_WINS_CLASSIC]
	add b
	jr c, .full
	jr z, .no_wins
	ld b, a
.win
	ld a, c
	add TRIAL_POINTS_PAST_WIN
	jr c, .full
	ld c, a
	dec b
	jr nz, .win
.no_wins
	ld a, [wMetaCounters + META_WILD_BOSSES]
	add c
	jr c, .full
	ld c, a
	ld a, [wMetaCounters + META_RUNS_FINISHED]
	and a
	jr nz, .full
	ld a, [wMetaCounters + META_RUNS_FINISHED + 1]
	add c
	jr nc, .got_points
.full
	ld a, MAX_TRIAL_POINTS
.got_points
	ld c, a
	ld a, [wRunTrialPoints]
	push af
	ld a, c
	call Rank_Add
	pop af
	ld [wRunTrialPoints], a
	call Rank_Now
	ld a, c
	and a
	ret z
	dec a
	ld [wTrialRankTold], a
	ret

MirageTrialRank::
; a = the trial rank
	ld hl, .Do
	jmp Meta_Do

.Do:
	call Rank_Now
	ld a, c
	ret

Rank_StartRun:
; A run starts: its pools have what the rank now opens, until it ends (the save extension's
; bank is set).
	call Rank_CountPastRuns
	xor a
	ld [wRunTrialPoints], a
	ld hl, wBoardFlags
	bit BOARD_ALL_OPEN_F, [hl]
	jr nz, .got_rank
	call Rank_Now
	ld a, c
	inc a
.got_rank
	ld [wRunTrialRank], a
	ret

MirageIsLocked::
; carry if thing de of kind b (LOCK_*) isn't open yet: a later rank of RankLocks opens it than
; the one the run started at (kinds from FIRST_START_LOCK on: than the one now). Keeps bc, de
; and hl.
	push hl
	push bc
	push de
	ld a, b
	cp FIRST_START_LOCK
	ld hl, .RunRank
	jr c, .got_rank
	ld hl, .RankNow
.got_rank
	push bc
	push de
	call Meta_Do
	pop de
	pop bc
	ld c, a ; 1 + the rank
	and a
	jr z, .done ; (no carry)
	ld hl, RankLocks
.find
	ld a, [hli]
	and a
	jr z, .done ; not listed: open (no carry)
	push af
	ld a, [hli]
	cp b
	jr nz, .next
	ld a, [hli]
	cp e
	ld a, [hl]
	jr nz, .next_hl
	cp d
	jr z, .found
.next_hl
	inc hl
	pop af
	jr .find
.next
	inc hl
	inc hl
	pop af
	jr .find
.found
	pop af ; the rank that opens it
	cp c
	ccf
.done
	pop de
	pop bc
	pop hl
	ret

.RunRank:
	ld a, [wRunTrialRank]
	ret

.RankNow:
	call Rank_Now
	ld a, c
	inc a
	ret

MirageStartPerk::
; special: wScriptVar = TRUE if the run has its boosts on and START_PERK_* [wScriptVar] is open.
	ld a, [wScriptVar]
	call Rank_StartPerk
	ld a, FALSE
	jr nc, .got
	inc a
.got
	ld [wScriptVar], a
	ret

Rank_StartPerk::
; carry if the run has its boosts on and START_PERK_* a is open. Keeps bc, de and hl.
	push hl
	push bc
	push de
	ld e, a
	ld d, 0
	ld b, LOCK_START
	call MirageIsLocked
	ccf
	jr nc, .done
	ld hl, .BoostsOff
	call Meta_Do
	and a
	jr nz, .done ; (no carry)
	scf
.done
	pop de
	pop bc
	pop hl
	ret

.BoostsOff:
	ld a, [wRunFlags]
	and 1 << RUN_BOOSTS_OFF_F
	ret

MirageRankTrainerWin::
; A trainer battle of a run is won: a point if the run has none yet.
	ld hl, .Do
	jmp Meta_Do

.Do:
	ld a, [wRunTrialPoints]
	and a
	ret nz
	inc a
	jmp Rank_Add

MirageRunPoints::
; special: wScriptVar = the points the last run earned, which then count as told.
	ld hl, .Do
	call Meta_Do
	ld [wScriptVar], a
	ret

.Do:
	call Rank_CountPastRuns
	ld hl, wRunTrialPoints
	ld a, [hl]
	ld [hl], 0
	ret

MirageRunPointsText::
; special: Celebi's line for a run's wScriptVar points, in the open text box.
	ld a, [wScriptVar]
	ld [wTextDecimalByte], a
	dec a
	ld hl, .OneText
	jr z, .got_text
	ld hl, .Text
.got_text
	jmp PrintText

.Text:
	text "Celebi: That run"
	line "earned @"
	text_decimal wTextDecimalByte, 1, 2
	text " points!"
	done

.OneText:
	text "Celebi: That run"
	line "earned a point!"
	done

MirageNextRank::
; special: wScriptVar = the next rank reached that Celebi hasn't told the player about, which
; now counts as told; 0 if there is none.
	ld hl, .Do
	call Meta_Do
	ld [wScriptVar], a
	ret

.Do:
	call Rank_Now
	ld hl, wTrialRankTold
	ld a, [hl]
	cp c
	ld a, 0
	ret nc
	inc [hl]
	ld a, [hl]
	ret

MirageRankText::
; special: prints Celebi's line for rank wScriptVar in the open text box.
	ld a, [wScriptVar]
	ld [wTextDecimalByte], a
	dec a
	ld hl, TrialRankNames
	call Meta_Entry
	ld hl, wStringBuffer1
.copy
	ld a, [de]
	inc de
	ld [hli], a
	cp '@'
	jr nz, .copy
	ld a, [wScriptVar]
	dec a
	call Rank_IsLater
	ld hl, .Text
	jr z, .got_text
	ld hl, .LaterText
.got_text
	jmp PrintText

.Text:
	text "Celebi: You are"
	line "at trial rank @"
	text_decimal wTextDecimalByte, 1, 2
	text "!"

	para "@"
	text_ram wStringBuffer1
	text "!"
	done

.LaterText:
	text "Celebi: You are"
	line "at trial rank @"
	text_decimal wTextDecimalByte, 1, 2
	text "!"

	para "Its gift will come"
	line "later."
	done

Rank_IsLater:
; nz if what rank a (from 0) gives isn't in the game yet. Keeps bc and de.
	ld hl, TrialRanksLater
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	ld a, [hl]
	and a
	ret

MirageShrinePage::
; special: the shrine's screens: the trial rank, and Left or Right to the milestones and
; back. B or Cancel leaves; the map and the speech textbox are back after it.
	ld hl, Rank_CountPastRuns
	call Meta_Do
.ranks
	call Rank_Page
	jr nc, .done
	call Milestone_Page
	jr c, .ranks
.done
	jmp ReturnToMapWithSpeechTextbox

Meta_ListMenu:
; The list menu set up, until it's left: carry with Left or Right (to the other page).
	call ScrollingMenu
	ld a, [wMenuJoypad]
	cp B_BUTTON
	ret z
	cp D_LEFT
	jr z, .page
	cp D_RIGHT
	jr z, .page
	ld a, [wMenuSelection]
	inc a
	ret z ; Cancel (no carry)
	jr Meta_ListMenu
.page
	scf
	ret

Rank_Page:
; The trial rank, the meter to the next one, and the ranks in a list with what each gives:
; those reached (with a mark) and the next; the rest aren't told. Carry: on to the other page.
	call Meta_ListScreen
	ld de, .MeterGFX
	ld hl, vTiles2 tile RANK_METER_TILE
	lb bc, BANK(.MeterGFX), NUM_RANK_METER_TILES
	call Get2bpp
	hlcoord 0, 0
	lb bc, 3, 18
	call TextboxBorder
	hlcoord 1, 1
	ld de, .Title
	rst PlaceString
	call MirageTrialRank
	ld [wTextDecimalByte], a
	hlcoord 12, 1
	ld de, wTextDecimalByte
	lb bc, PRINTNUM_LEFTALIGN | 1, 2
	call PrintNum
	hlcoord 18, 1
	ld [hl], '▶'
	call .Meter
	ld hl, wBoonsList
	xor a
.list
	ld [hli], a
	inc a
	cp NUM_TRIAL_RANKS
	jr nz, .list
	ld [hl], -1
	ld [wBoonsListCount], a
	hlcoord 0, 5
	lb bc, 6, 18
	call TextboxBorder
	hlcoord 0, 13
	lb bc, 3, 18
	call TextboxBorder
	ld hl, .MenuHeader
	call CopyMenuHeader
	; the next rank in the middle row
	call MirageTrialRank
	ld b, 1
	and a
	jr z, .got_position
	dec a
	inc b
	cp NUM_TRIAL_RANKS - 1
	jr c, .got_position
	dec a ; (the last one reached)
.got_position
	ld [wMenuScrollPosition], a
	ld a, b
	ld [wMenuCursorPosition], a
	jmp Meta_ListMenu

.Title: db "Trial rank@"

.MenuHeader:
	db MENU_BACKUP_TILES
	menu_coords 1, 6, SCREEN_WIDTH - 2, 12
	dw .MenuData
	db 1

.MenuData:
	db SCROLLINGMENU_DISPLAY_ARROWS | SCROLLINGMENU_ENABLE_FUNCTION3 | SCROLLINGMENU_ENABLE_LEFT | SCROLLINGMENU_ENABLE_RIGHT
	db 3, 0 ; rows, columns
	db SCROLLINGMENU_ITEMS_NORMAL
	dba wBoonsListCount
	dba .PlaceName
	dba NULL
	dba .PlaceGift

.Meter:
; the points from this rank to the next one, and how many are missing
	hlcoord 1, 2
	ld [hl], RANK_METER_TILE + 9
	hlcoord 18, 2
	ld [hl], RANK_METER_TILE + 10
	ld hl, .Points
	call Meta_Do ; d = the points, e = the rank
	ld a, e
	cp NUM_TRIAL_RANKS
	jr z, .all
	; c = the points at the next rank, b = at this one
	ld hl, TrialRankPoints
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	ld c, [hl]
	ld b, 0
	ld a, e
	and a
	jr z, .got_start
	dec hl
	ld b, [hl]
.got_start
	ld a, c
	sub d
	push de
	push bc
	ld [wTextDecimalByte], a
	hlcoord 1, 3
	ld de, wTextDecimalByte
	lb bc, PRINTNUM_LEFTALIGN | 1, 2
	call PrintNum
	ld de, .More
	rst PlaceString
	ld h, b
	ld l, c
	pop bc
	pop de
	push de
	push bc
	ld a, e
	inc a
	ld [wTextDecimalByte], a
	ld de, wTextDecimalByte
	lb bc, PRINTNUM_LEFTALIGN | 1, 2
	call PrintNum
	pop bc
	pop de
	; the meter's pixels: the points since this rank * RANK_METER_PIXELS / its cost
	ld a, c
	sub b
	ld c, a
	ld a, d
	sub b
	ld l, a
	ld h, 0
	assert RANK_METER_PIXELS == 1 << 7
rept 7
	add hl, hl
endr
	ld b, h
	ld d, -1
.divide
	inc d
	ld a, l
	sub c
	ld l, a
	ld a, h
	sbc 0
	ld h, a
	jr nc, .divide
	jr .cells

.all
	hlcoord 1, 3
	ld de, .AllReached
	rst PlaceString
	ld d, RANK_METER_PIXELS
.cells
	hlcoord 2, 2
	ld b, RANK_METER_PIXELS / 8
.cell
	ld a, d
	cp 8
	jr c, .got_fill
	ld a, 8
.got_fill
	ld c, a
	add RANK_METER_TILE
	ld [hli], a
	ld a, d
	sub c
	ld d, a
	dec b
	jr nz, .cell
	ret

.Points:
	call Rank_Now
	ld e, c
	ld a, [wTrialPoints]
	ld d, a
	ret

.More:       db " more to rank @"
.AllReached: db "Every rank reached@"

.PlaceName:
; a mark if it is reached, its number and its name
	push de
	call MirageTrialRank
	pop hl
	ld b, a
	ld a, [wMenuSelection]
	cp b
	ld [hl], '■'
	jr c, .reached
	ld [hl], ' '
.reached
	inc hl
	inc a
	ld [wTextDecimalByte], a
	ld de, wTextDecimalByte
	lb bc, 1, 2
	call PrintNum
	inc hl
	push hl
	call .Told
	ld de, .Unknown
	jr nc, .got_name
	ld hl, TrialRankNames
	call Meta_Entry
.got_name
	pop hl
	rst PlaceString
	ret

.Told:
; a = the highlighted rank; carry if it is reached or the next
	call MirageTrialRank
	inc a
	ld b, a
	ld a, [wMenuSelection]
	cp b
	ret

.PlaceGift:
	hlcoord 1, 14
	lb bc, 3, 18
	call ClearBox
	ld a, [wMenuSelection]
	cp -1
	ret z
	call .Told
	ld de, .StillToCome
	jr nc, .got_gift
	ld c, a
	call Rank_IsLater
	ld de, .Later
	jr nz, .got_gift
	ld a, c
	ld hl, TrialRankGifts
	call Meta_Entry
.got_gift
	hlcoord 1, 14
	rst PlaceString
	ret

.Unknown:     db "?????@"
.StillToCome: db "Still to come.@"
.Later:       db "Coming later.@"

.MeterGFX:
; a cell with 0 to 8 pixels filled, the left end, the right end
	dw `00000000
	dw `33333333
	dw `00000000
	dw `00000000
	dw `00000000
	dw `00000000
	dw `33333333
	dw `00000000
	dw `00000000
	dw `33333333
	dw `20000000
	dw `20000000
	dw `20000000
	dw `20000000
	dw `33333333
	dw `00000000
	dw `00000000
	dw `33333333
	dw `22000000
	dw `22000000
	dw `22000000
	dw `22000000
	dw `33333333
	dw `00000000
	dw `00000000
	dw `33333333
	dw `22200000
	dw `22200000
	dw `22200000
	dw `22200000
	dw `33333333
	dw `00000000
	dw `00000000
	dw `33333333
	dw `22220000
	dw `22220000
	dw `22220000
	dw `22220000
	dw `33333333
	dw `00000000
	dw `00000000
	dw `33333333
	dw `22222000
	dw `22222000
	dw `22222000
	dw `22222000
	dw `33333333
	dw `00000000
	dw `00000000
	dw `33333333
	dw `22222200
	dw `22222200
	dw `22222200
	dw `22222200
	dw `33333333
	dw `00000000
	dw `00000000
	dw `33333333
	dw `22222220
	dw `22222220
	dw `22222220
	dw `22222220
	dw `33333333
	dw `00000000
	dw `00000000
	dw `33333333
	dw `22222222
	dw `22222222
	dw `22222222
	dw `22222222
	dw `33333333
	dw `00000000
	dw `00000000
	dw `00000033
	dw `00000300
	dw `00000300
	dw `00000300
	dw `00000300
	dw `00000033
	dw `00000000
	dw `00000000
	dw `33000000
	dw `00300000
	dw `00300000
	dw `00300000
	dw `00300000
	dw `33000000
	dw `00000000
	assert (@ - .MeterGFX) / LEN_2BPP_TILE == NUM_RANK_METER_TILES

INCLUDE "game/data/run/ranks.asm"
INCLUDE "game/data/run/rank_locks.asm"
