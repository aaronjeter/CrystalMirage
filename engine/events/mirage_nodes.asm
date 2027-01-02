; Crystal Mirage's node choice (taken on the node map, mirage_map.asm), stage
; progress and the run's end. The stage map is in WRAMX bank 2 (mirage_gen.asm); the
; saved run state in WRAMX bank 5.

Mirage_TakeChoice:
; Takes choice a (0-3): saves the position and the trail; wScriptVar = its type.
	ld hl, wRunChoices
	call Gen_AddAToHL
	call Mirage_ReadStage
	ld e, a ; the node's index
	ld hl, wStageNodes
	call Gen_AddAToHL
	call Mirage_ReadStage
	swap a
	and $f
	ld [wScriptVar], a
	ld a, e
	and %11
	ld d, a ; the slot
	ld a, e
	rrca
	rrca
	and RUN_NODE_COLUMN_MASK
	ld c, a ; the column
	ld a, d
	add a
	add a
	add a
	or c
	or 1 << RUN_NODE_AT_F
	ld hl, wRunNode
	call Mirage_WriteRun
; the trail: the slot, 2 bits per column
	ld l, d
	ld h, 0
	ld a, c
	add a
	jr z, .shifted
.shift
	add hl, hl
	dec a
	jr nz, .shift
.shifted
	ld b, h
	ld c, l
	ld hl, wRunStageDone
	call Mirage_ReadRun
	or c
	call Mirage_WriteRun
	inc hl
	call Mirage_ReadRun
	or b
	jmp Mirage_WriteRun

Mirage_FindChoices:
; Fills wRunChoices with the node indexes the player can take next (-1 for none);
; returns a = how many.
	ld hl, wRunNode
	call Mirage_ReadRun
	ld e, a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wStageNodes)
	ldh [rSVBK], a
	ld hl, wRunChoices
	ld a, -1
	ld [hli], a
	ld [hli], a
	ld [hli], a
	ld [hl], a
	ld hl, wRunChoices
	bit RUN_NODE_AT_F, e
	jr nz, .from_node
; at the stage's start: the first column that has a node
	ld c, 0
.find_first
	call .Node
	jr nz, .first_found
	inc c
	ld a, c
	cp (STAGE_COLUMNS - 1) * STAGE_SLOTS
	jr nz, .find_first
	jr .done

.first_found
	ld a, c
	and %11111100
	ld c, a
	ld b, 4
.first_column
	call .Node
	jr z, .first_next
	ld a, c
	ld [hli], a
.first_next
	inc c
	dec b
	jr nz, .first_column
	jr .done

.from_node
	ld a, e
	and RUN_NODE_COLUMN_MASK
	ld d, a
	ld a, e
	rrca
	rrca
	rrca
	and %11
	ld c, a
	ld a, d
	add a
	add a
	add c
	push hl
	ld hl, wStageEdges
	call Gen_AddAToHL
	ld b, [hl] ; its links
	pop hl
	ld a, d
	inc a
	add a
	add a
	ld c, a ; the next column's slot 0
	ld d, 4
.links
	srl b
	jr nc, .links_next
	ld a, c
	ld [hli], a
.links_next
	inc c
	dec d
	jr nz, .links

.done
	ld a, l
	sub LOW(wRunChoices)
	ld b, a
	pop af
	ldh [rSVBK], a
	ld a, b
	ret

.Node:
; nz if node c has a node byte (bank 2 is in).
	push hl
	ld a, c
	ld hl, wStageNodes
	call Gen_AddAToHL
	ld a, [hl]
	pop hl
	and a
	ret

MirageNodeName::
; special: wStringBuffer3 = the current node's name (events shown as what they are);
; wScriptVar = its type.
	ld hl, wRunNode
	call Mirage_ReadRun
	ld e, a
	and RUN_NODE_COLUMN_MASK
	add a
	add a
	ld d, a
	ld a, e
	rrca
	rrca
	rrca
	and %11
	add d
	ld hl, wStageNodes
	call Gen_AddAToHL
	call Mirage_ReadStage
	push af
	swap a
	and $f
	ld [wScriptVar], a
	pop af
	ld hl, wStringBuffer3
	ld c, TRUE
	jr Mirage_NodeNameRevealed

Mirage_NodeNameToHL:
; Copies node byte a's name to hl (events and the pact as "?"); hl ends after it.
	ld c, FALSE
Mirage_NodeNameRevealed:
; c = TRUE: events and the pact as what they are.
	ld b, a
	swap a
	and $f
	cp NODE_ITEM
	jr z, .item
	cp NODE_EVENT
	jr z, .event
	cp NODE_PACT
	jr z, .pact
	cp NODE_BOSS
	jr z, .boss
	ld de, .TypeNames
.table
	; de = a table of string pointers, a = the index
	push hl
	ld l, e
	ld h, d
	add a
	call Gen_AddAToHL
	ld e, [hl]
	inc hl
	ld d, [hl]
	pop hl
	jp Mirage_CopyString

.item
	ld a, b
	and $f
	ld de, .ItemThemeNames
	jr .table

.event
	ld a, c
	and a
	jr z, .hidden
	ld a, b
	and $f
	ld de, .EventNames
	jr .table

.pact
	ld a, c
	and a
	jr z, .hidden
	ld de, .Pact
	jp Mirage_CopyString

.hidden
	ld de, .Hidden
	jp Mirage_CopyString

.boss
	push hl
	ld hl, wRunStage
	call Mirage_ReadRun
	pop hl
	call Mirage_IsChampion
	ld de, .Boss
	jp nz, Mirage_CopyString
	ld de, .Champion
	jp Mirage_CopyString

.TypeNames:
	table_width 2
	dw .Hidden   ; NODE_NONE
	dw .Wild     ; NODE_WILD
	dw .Trainer  ; NODE_TRAINER
	dw .Hidden   ; NODE_ITEM (by theme)
	dw .Hidden   ; NODE_EVENT (by kind)
	dw .Center   ; NODE_CENTER
	dw .WildBoss ; NODE_WILD_BOSS
	dw .Boss     ; NODE_BOSS
	dw .Hidden   ; NODE_PACT
	dw .Pick     ; NODE_PICK
	assert_table_length NUM_NODE_TYPES

.ItemThemeNames:
	table_width 2
	dw .Recovery
	dw .Evolution
	dw .Power
	dw .Utility
	dw .Moves
	dw .Charm
	dw .Ability
	dw .Cache
	assert_table_length NUM_ITEM_THEMES

.EventNames:
	table_width 2
	dw .Tutor
	dw .Egg
	dw .Gamble
	dw .Trial
	dw .Rest
	assert_table_length NUM_EVENTKINDS

.Hidden:    db "?@"
.Wild:      db "Wild@"
.Trainer:   db "Trainer@"
.Center:    db "Center@"
.WildBoss:  db "Wild boss@"
.Boss:      db "Boss@"
.Champion:  db "Champion@"
.Pact:      db "Pact@"
.Pick:      db "#mon@"
.Recovery:  db "Recovery@"
.Evolution: db "Evolution@"
.Power:     db "Power@"
.Utility:   db "Utility@"
.Moves:     db "Moves@"
.Charm:     db "Charm@"
.Ability:   db "Ability@"
.Cache:     db "Cache@"
.Tutor:     db "Tutor@"
.Egg:       db "Egg@"
.Gamble:    db "Gamble@"
.Trial:     db "Trial@"
.Rest:      db "Rest spot@"

Mirage_CopyString:
; Copies the string at de, with its "@", to hl; hl ends after the "@".
	ld a, [de]
	inc de
	ld [hli], a
	cp '@'
	jr nz, Mirage_CopyString
	ret

MirageRunInfo::
; special: the run's info for a text: wStringBuffer3 "Stage N of 8" (or "The Champion"),
; wStringBuffer4 "Boss: <type>" (or the Champion's name), wStringBuffer2 the mode and seed.
	ld hl, wRunStage
	call Mirage_ReadRun
	ld b, a
	ld hl, wStringBuffer3
	call Mirage_IsChampion
	jr nz, .stage
	ld de, .TheChampion
	call Mirage_CopyString
	ld hl, wRunChampion
	call Mirage_ReadStage
	ld hl, .ChampionNames
	add a
	call Gen_AddAToHL
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld hl, wStringBuffer4
	call Mirage_CopyString
	jr .mode

.stage
	ld de, .Stage
	call Mirage_CopyString
	farcall MirageInfoStageNumber
	; the boss's type
	ld a, b
	call Mirage_BossTypeOf
	ld [wNamedObjectIndex], a
	farcall GetTypeName
	ld hl, wStringBuffer4
	ld de, .BossType
	call Mirage_CopyString
	dec hl
	ld de, wStringBuffer1
	call Mirage_CopyString

.mode
	ld hl, wRunFlags
	call Mirage_ReadRun
	ld de, .Casual
	bit RUN_CLASSIC_F, a
	jr z, .got_mode
	ld de, .Classic
.got_mode
	ld hl, wStringBuffer2
	call Mirage_CopyString
	dec hl
	ld a, ' '
	ld [hli], a
	; the seed in hex, top byte first
	ld de, wRunSeed + 3
	ld b, 4
.seed
	push de
	push hl
	ld l, e
	ld h, d
	call Mirage_ReadRun
	pop hl
	pop de
	push af
	swap a
	call .Hex
	pop af
	call .Hex
	dec de
	dec b
	jr nz, .seed
	ld [hl], '@'
	ret

.Hex:
	and $f
	cp 10
	jr c, .digit
	add 'A' - 10
	ld [hli], a
	ret

.digit
	add '0'
	ld [hli], a
	ret

.Stage:       db "Stage @"
.TheChampion: db "The Champion@"
.BossType:    db "Boss: @"
.Casual:      db "Casual@"
.Classic:     db "Classic@"

.ChampionNames:
	table_width 2
	dw .Lance
	dw .Agatha
	dw .Steven
	dw .Red
	dw .Green
	dw .Wally
	assert_table_length NUM_CHAMPIONS
.Lance:  db "Lance@"
.Agatha: db "Agatha@"
.Steven: db "Steven@"
.Red:    db "Red@"
.Green:  db "Green@"
.Wally:  db "Wally@"

MirageStageCleared::
; special: the stage's boss is beaten: on to the next stage, at its start. wScriptVar =
; TRUE if that was the Champion (the run is won).
	farcall MirageNoteBossTheme
	ld hl, wRunStage
	call Mirage_ReadRun
	inc a
	call Mirage_WriteRun
	push af
	farcall MirageMetaStage
	farcall MirageHagglerToken
	pop af
	dec a ; the stage cleared
	call Mirage_IsChampion
	ld a, FALSE
	jr nz, .not_won
	ld a, TRUE
.not_won
	ld [wScriptVar], a
	xor a
	ld hl, wRunNode
	call Mirage_WriteRun
	ld hl, wRunStageDone
	call Mirage_WriteRun
	inc hl
	call Mirage_WriteRun
	ld hl, wRunRerolls
	call Mirage_WriteRun
	inc hl
	jr Mirage_WriteRun

MirageRunWon::
; special: the Champion is beaten: counts the win (MirageCountWin) and ends the run.
	call MirageCountWin
	jmp MirageEndRun

MirageCountWin::
; special: the Champion is beaten: counts the win (casual or classic), with its milestones
; and its Hall of Fame entry. The run goes on (the finale).
	ld hl, wRunFlags
	call Mirage_ReadRun
	ld hl, wMetaCounters + META_WINS_CASUAL
	bit RUN_CLASSIC_F, a
	jr z, .count
	ld hl, wMetaCounters + META_WINS_CLASSIC
.count
	call Mirage_ReadRun
	inc a
	jr z, .end ; at 255 already
	call Mirage_WriteRun
.end
	farcall MirageMetaWon
	farjp RecordHallOfFameTeam

; ---- reading and writing the run's banks

Mirage_ReadRun:
; a = [hl] in WRAMX bank 5 (the saved run state). Keeps bc, de and hl.
	push bc
	ld b, BANK(wRunFlags)
	jr Mirage_ReadBank

Mirage_ReadStage:
; a = [hl] in WRAMX bank 2 (the stage map and run rolls). Keeps bc, de and hl.
	push bc
	ld b, BANK(wStageNodes)
Mirage_ReadBank:
	ldh a, [rSVBK]
	ld c, a
	ld a, b
	ldh [rSVBK], a
	ld b, [hl]
	ld a, c
	ldh [rSVBK], a
	ld a, b
	pop bc
	ret

Mirage_WriteRun:
; [hl] = a in WRAMX bank 5. Keeps a, bc, de and hl.
	push bc
	ld b, a
	ldh a, [rSVBK]
	ld c, a
	ld a, BANK(wRunFlags)
	ldh [rSVBK], a
	ld [hl], b
	ld a, c
	ldh [rSVBK], a
	ld a, b
	pop bc
	ret
