; Crystal Mirage's run loop (M1): starting a run, the node map's stops and checkpoints.

MirageStartRun::
; special: starts a run. [wScriptVar] = 0 casual, 1 classic.
; Clears the run state, the party, box 1, the Pack (but its key items) and the TMs,
; and rolls the run seed.
	ld a, [wScriptVar]
	and a
	ld a, 1 << RUN_ACTIVE_F
	jr z, .got_mode
	or 1 << RUN_CLASSIC_F
.got_mode
	ld d, a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRunFlags)
	ldh [rSVBK], a
	push de
	ld hl, wRunFlags
	ld bc, wMilestones - wRunFlags
	xor a
	rst ByteFill
	pop de
	ld a, d
	ld [wRunFlags], a
	ld hl, wRunSeed
	ld b, 4
.seed
	push hl
	push bc
	call Random
	pop bc
	pop hl
	ld [hli], a
	dec b
	jr nz, .seed
	ld a, 1
	ld [wRunStage], a
	pop af
	ldh [rSVBK], a

	; the party
	xor a
	ld [wPartyCount], a
	dec a
	ld [wPartySpecies], a

	; box 1, the run box
	ld c, MONS_PER_BOX
.box
	ld b, 1
	push bc
	farcall RemoveStorageBoxMon
	pop bc
	dec c
	jr nz, .box

	; the Pack's pockets but the key items, and the TMs
	ld hl, .Pockets
.pocket
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	or e
	jr z, .tms
	xor a
	ld [de], a ; no items
	inc de
	dec a
	ld [de], a ; the list's end
	jr .pocket
.tms
	ld hl, wTMsHMs
	ld bc, (NUM_TMHM_BITS + 7) / 8
	xor a
	rst ByteFill
	ret

.Pockets:
	dw wNumItems
	dw wNumMedicine
	dw wNumBerries
	dw wNumHeldItems
	dw wNumTrainingItems
	dw wNumTreasures
	dw wNumBalls
	dw 0

MirageNodeDone::
; special: the current node is done; the player moves on to the next one.
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRunNode)
	ldh [rSVBK], a
	ld a, [wRunNode]
	ld c, a
	ld hl, wRunStageDone
	ld b, SET_FLAG
	ld d, 0
	predef SmallFarFlagAction
	ld hl, wRunNode
	inc [hl]
	pop af
	ldh [rSVBK], a
	ret

MirageEndRun::
; special: the run is over.
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRunFlags)
	ldh [rSVBK], a
	ld hl, wRunFlags
	res RUN_ACTIVE_F, [hl]
	pop af
	ldh [rSVBK], a
	ret

MirageCheckpoint::
; special: saves the game without asking or printing (a checkpoint).
	ld a, TRUE
	ld [wGameLogicPaused], a
	farcall SaveGameData
	xor a
	ld [wGameLogicPaused], a
	ld de, SFX_SAVE
	jmp WaitPlaySFX
