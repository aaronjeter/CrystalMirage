; Crystal Mirage's run loop (M1): starting a run, the node map's stops and checkpoints.

MirageStartRun::
; special: starts a run. [wScriptVar] = 0 casual, 1 classic; 2 more for an endless run.
; Clears the run state, the party, boxes 1 and 2 (the run box and the fallen box, which
; gets its name), the Pack (but its key items) and the TMs,
; gives the Trial Ball, rolls the run seed, then the run's own rolls (MirageRollRun).
	ld a, [wScriptVar]
	ld d, 1 << RUN_ACTIVE_F
	rra
	jr nc, .not_classic
	set RUN_CLASSIC_F, d
.not_classic
	rra
	jr nc, .got_mode
	set RUN_ENDLESS_F, d
.got_mode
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

	; box 1, the run box (the only box in a run)
	xor a
	ld [wCurBox], a
	ld c, MONS_PER_BOX
.box
	ld b, RUN_BOX
	push bc
	farcall RemoveStorageBoxMon
	pop bc
	ld b, RUN_FALLEN_BOX
	push bc
	farcall RemoveStorageBoxMon
	pop bc
	dec c
	jr nz, .box
	ld hl, .FallenBoxName
	ld de, wStringBuffer1
	ld bc, BOX_NAME_LENGTH
	rst CopyBytes
	ld b, RUN_FALLEN_BOX
	farcall SetBoxName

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
	call MirageGiveTrialBall
	farcall MirageMetaRunStarted
	jr MirageRollRun

.FallenBoxName:
	db "Fallen@@@"
	assert @ - .FallenBoxName == BOX_NAME_LENGTH

.Pockets:
	dw wNumItems
	dw wNumMedicine
	dw wNumBerries
	dw wNumHeldItems
	dw wNumTrainingItems
	dw wNumTreasures
	dw wNumBalls
	dw 0

MirageEndRun::
; special: the run is over (the Trial Ball goes; so do the run's boons and pact, which
; are read outside a run too).
	farcall MirageMetaRunEnded
	call MirageTakeTrialBall
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRunFlags)
	ldh [rSVBK], a
	ld hl, wRunFlags
	res RUN_ACTIVE_F, [hl]
	ld hl, wRunBoons
	ld bc, RUN_BOON_BYTES
	xor a
	rst ByteFill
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

MirageRollRun::
; special: rolls the run's own choices from the seed (RUN_STREAM_RUN), into unsaved
; WRAM: each stage's boss type (all different, each from its stage's tier in
; RunShape, its theme never the stage before's), the pact's stage and the Champion. The same seed always gives the same.
; New rolls go after these, so they don't change the old ones.
	ld b, RUN_STREAM_RUN
	ld c, 0
	ld de, 0
	call MirageSeedStream
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRunBossTypes)
	ldh [rSVBK], a
	ld hl, wRunBossTypes
	ld bc, NUM_BOSS_STAGES
	ld a, -1
	rst ByteFill
	ld e, 0 ; the stage - 1
.stage
	; hl = the stage's tier list
	push de
	ld hl, RunShape + RUN_STAGE_BOSS_TIER
	ld bc, RUN_STAGE_LENGTH
	ld a, e
	rst AddNTimes
	ld a, [hl]
	ld hl, BossTierTypes
	add a
	ld c, a
	ld b, 0
	add hl, bc
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld c, [hl] ; the tier's count
	inc hl
.roll
	call MirageRandomRange
	push hl
	ld e, a
	ld d, 0
	add hl, de
	ld d, [hl] ; the type
	ld hl, wRunBossTypes
	ld e, NUM_BOSS_STAGES
.used
	ld a, [hli]
	cp d
	jr z, .again
	dec e
	jr nz, .used
	; not the theme of the stage before
	ld b, d ; the type
	pop hl ; the tier list
	pop de ; e = the stage - 1
	push de
	push hl
	ld a, e
	and a
	jr z, .take
	push bc
	ld hl, wRunBossTypes - 1
	ld d, 0
	add hl, de
	ld a, [hl]
	call MirageStageTheme
	ld e, a ; the stage before's theme
	pop bc
	push bc
	push de
	ld a, b
	call MirageStageTheme
	pop de
	pop bc
	cp e
	jr z, .again
.take
	pop hl
	pop de
	ld a, b
	ld hl, wRunBossTypes
	ld d, 0
	add hl, de
	ld [hl], a
	inc e
	ld a, e
	cp NUM_BOSS_STAGES
	jr nz, .stage
	jr .pact

.again
	pop hl
	jr .roll

.pact
	ld c, PACT_LAST_STAGE - PACT_FIRST_STAGE + 1
	call MirageRandomRange
	add PACT_FIRST_STAGE
	ld [wRunPactStage], a
	ld c, NUM_CHAMPIONS
	call MirageRandomRange
	ld [wRunChampion], a
	pop af
	ldh [rSVBK], a
	ret

MirageStageTheme::
; Returns a = the stage theme (STAGE_THEME_*) of boss type a (STAGE_THEME_MEADOW if
; the type isn't listed).
	ld hl, BossTypeThemes
	ld b, a
.loop
	ld a, [hli]
	cp -1
	jr z, .none
	cp b
	ld a, [hli]
	ret z
	jr .loop

.none
	ld a, STAGE_THEME_MEADOW
	ret

INCLUDE "game/data/run/run_shape.asm"
INCLUDE "game/data/run/boss_types.asm"
