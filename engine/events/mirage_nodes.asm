; Crystal Mirage's node choice (a list menu until the M3 node-map screen), stage
; progress and the run's end. The stage map is in WRAMX bank 2 (mirage_gen.asm); the
; saved run state in WRAMX bank 5.

MirageNodeMenu::
; special: lists the nodes the player can take next (from the current node's links, or
; the stage's first column), then "Run info". Sets wScriptVar: 0 if B was pressed,
; RUNMENU_INFO, or the type of the node taken (its position and trail are saved).
	call Mirage_FindChoices
	ld [wStringBuffer5], a ; the count
	ld de, wStringBuffer5 + 1 ; their node bytes
	ld c, 0
.copy
	ld a, c
	ld hl, wRunChoices
	call Gen_AddAToHL
	call Mirage_ReadStage
	cp -1
	jr z, .none
	ld hl, wStageNodes
	call Gen_AddAToHL
	call Mirage_ReadStage
	jr .got

.none
	xor a
.got
	ld [de], a
	inc de
	inc c
	ld a, c
	cp 4
	jr nz, .copy

	call Mirage_BuildMenu
	ld hl, wStringBuffer1
	call LoadMenuHeader
	call VerticalMenu
	push af
	call CloseWindow
	call UpdateSprites
	pop af
	jr c, .cancel
	ld a, [wStringBuffer5]
	ld b, a
	ld a, [wMenuCursorY]
	dec a
	cp b
	jr c, Mirage_TakeChoice
	ld a, RUNMENU_INFO
	ld [wScriptVar], a
	ret

.cancel
	xor a
	ld [wScriptVar], a
	ret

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
	cp 4 * 4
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

Mirage_BuildMenu:
; A vertical menu in wStringBuffer1-4, from the count in wStringBuffer5 and the node
; bytes after it: their names, then "Run info". Sized to fit above the textbox.
	ld a, [wStringBuffer5]
	inc a
	ld b, a ; the items
	ld hl, wStringBuffer1
	ld a, MENU_BACKUP_TILES
	ld [hli], a
	ld a, b
	add a
	cpl
	inc a
	add TEXTBOX_Y - 2 ; the top: 2 rows per item and the frame, above the textbox
	ld [hli], a
	xor a
	ld [hli], a ; left
	ld a, TEXTBOX_Y - 1
	ld [hli], a ; bottom
	ld a, 12
	ld [hli], a ; right
	ld de, wStringBuffer1 + 8
	ld a, e
	ld [hli], a
	ld a, d
	ld [hli], a
	ld a, 1
	ld [hli], a ; the default option
	ld a, STATICMENU_CURSOR
	ld [hli], a
	ld a, b
	ld [hli], a
	ld de, wStringBuffer5 + 1
	ld a, [wStringBuffer5]
	and a
	jr z, .info
	ld c, a
.node
	ld a, [de]
	inc de
	push de
	push bc
	call Mirage_NodeNameToHL
	pop bc
	pop de
	dec c
	jr nz, .node
.info
	ld de, .RunInfo
	jmp Mirage_CopyString

.RunInfo:
	db "Run info@"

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
	cp CHAMPION_STAGE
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
	cp "@"
	jr nz, Mirage_CopyString
	ret

MirageRunInfo::
; special: the run's info for a text: wStringBuffer3 "Stage N of 8" (or "The Champion"),
; wStringBuffer4 "Boss: <type>" (or the Champion's name), wStringBuffer2 the mode and seed.
	ld hl, wRunStage
	call Mirage_ReadRun
	ld b, a
	ld hl, wStringBuffer3
	cp CHAMPION_STAGE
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
	dec hl
	ld a, b
	add "0"
	ld [hli], a
	ld de, .OfEight
	call Mirage_CopyString
	; the boss's type
	ld a, b
	dec a
	ld hl, wRunBossTypes
	call Gen_AddAToHL
	call Mirage_ReadStage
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
	ld a, " "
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
	ld [hl], "@"
	ret

.Hex:
	and $f
	cp 10
	jr c, .digit
	add "A" - 10
	ld [hli], a
	ret

.digit
	add "0"
	ld [hli], a
	ret

.Stage:       db "Stage @"
.OfEight:     db " of 8@"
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
	ld hl, wRunStage
	call Mirage_ReadRun
	inc a
	call Mirage_WriteRun
	cp CHAMPION_STAGE + 1
	ld a, FALSE
	jr c, .not_won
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
; special: the Champion is beaten: counts the win (casual or classic) and ends the run.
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
	jmp MirageEndRun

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
