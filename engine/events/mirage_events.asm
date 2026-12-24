; Crystal Mirage's events (roguelike-m7.md, part B): what an event stop's stand-in offers,
; by the node's kind (EVENTKIND_*, drawn by the generator from MirageEventWeights): a move
; tutor, an Egg, a gamble, Mew's trial or a rest spot. The scripts are in StopCommon.asm.

INCLUDE "game/data/run/events.asm"

MirageEventKind::
; special: wScriptVar = the event stop's kind, or NUM_EVENTKINDS once the event is done.
	ld hl, wStopState
	call Mirage_ReadStage
	bit STOP_EVENT_DONE_F, a
	ld a, NUM_EVENTKINDS
	jr nz, .got
	call Mirage_CurrentNode
	and $f
.got
	ld [wScriptVar], a
	ret

MirageEventDone::
; special: the stop's event is done.
	ld hl, wStopState
	call Mirage_ReadStage
	set STOP_EVENT_DONE_F, a
	jmp Mirage_WriteStage

Mirage_EventSprite:
; a = the sprite of the event stop's stand-in.
	call Mirage_CurrentNode
	and $f
	ld hl, MirageEventSprites
	call Gen_AddAToHL
	ld a, [hl]
	ret

Mirage_StageBand:
; d = the stage's band (BAND_*). Keeps e.
	push de
	call Mirage_StageRow
	ld bc, RUN_STAGE_ITEM_BAND
	add hl, bc
	pop de
	ld d, [hl]
	ret

MirageEventEgg::
; special: an Egg joins the party: the first stage of a family of the stage theme's pool
; (rare EGG_RARE_PERCENT times in 100, else uncommon). It hatches at the next stage
; (MirageHatchEggs). wScriptVar = FALSE if the party is full.
	xor a
	ld [wScriptVar], a
	ld a, [wPartyCount]
	cp PARTY_LENGTH
	ret nc
	ld a, 100
	call RandomRange
	cp EGG_RARE_PERCENT
	ld e, 2 ; rare
	jr c, .got_rarity
	dec e
.got_rarity
	call Mirage_StageBand
	ld a, EGG_LEVEL
	ld [wCurPartyLevel], a
	call Mirage_StageTheme
	call Mirage_PoolMon
	ld a, [wTempWildMonSpecies]
	ld [wCurPartySpecies], a
	xor a
	ld [wMonType], a
	ld a, EGG_LEVEL
	ld [wCurPartyLevel], a
	farcall GiveEgg
	ld hl, wRunStage
	call Mirage_ReadRun
	ld hl, wRunStageUpPending
	call Mirage_WriteRun
	ld a, TRUE
	ld [wScriptVar], a
	ret

MirageHatchEggs::
; special (the node map, before the stage's level is set): at a later stage than the one
; the party's Eggs came in (wRunStageUpPending), they hatch.
	ld hl, wRunStageUpPending
	call Mirage_ReadRun
	and a
	ret z
	ld b, a
	ld hl, wRunStage
	call Mirage_ReadRun
	cp b
	ret z
	ret c
	xor a
	ld hl, wRunStageUpPending
	call Mirage_WriteRun
	; every Egg's steps are over
	ld hl, wPartySpecies
	ld de, wPartyMon1Happiness
	ld c, 0
.loop
	ld a, [hli]
	cp -1
	jr z, .done
	cp EGG
	jr nz, .next
	xor a
	ld [de], a
	inc c
.next
	push hl
	ld hl, PARTYMON_STRUCT_LENGTH
	add hl, de
	ld d, h
	ld e, l
	pop hl
	jr .loop
.done
	ld a, c
	and a
	ret z
	farjp OverworldHatchEgg

MirageEventGamble::
; special: the player gives a party Pokémon (chosen on the party menu; not an Egg) and
; gets one at the party's level from any theme's pool (MirageGambleRarity). wScriptVar =
; FALSE if none was given; else the given one's name is in wStringBuffer3 and the new
; one's in wStringBuffer1.
	xor a
	ld [wScriptVar], a
	farcall SelectMonFromParty
	ret c
	ld a, [wCurPartySpecies]
	cp EGG
	ret z
	ld a, [wCurPartyMon]
	ld hl, wPartyMonNicknames
	ld bc, MON_NAME_LENGTH
	rst AddNTimes
	ld de, wStringBuffer3
	ld bc, MON_NAME_LENGTH
	rst CopyBytes
	farcall FreeMonExtras
	xor a ; REMOVE_PARTY
	ld [wPokemonWithdrawDepositParameter], a
	farcall RemoveMonFromParty
	; the new one
	call Random
	ld hl, MirageGambleRarity
	ld e, 0
	cp [hl]
	jr c, .got_rarity
	inc hl
	inc e
	cp [hl]
	jr c, .got_rarity
	inc e
.got_rarity
	call Mirage_StageBand
	ld a, [wBaseLevel]
	ld [wCurPartyLevel], a
	ld a, NUM_STAGE_THEMES
	call RandomRange
	call Mirage_PoolMon
	ld a, [wTempWildMonSpecies]
	ld [wCurPartySpecies], a
	ld [wNamedObjectIndex], a
	xor a
	ld [wMonType], a
	ld a, [wBaseLevel]
	ld [wCurPartyLevel], a
	predef TryAddMonToParty
	call GetPokemonName
	ld a, TRUE
	ld [wScriptVar], a
	ret

MirageEventLoadTrial::
; special: loads Mew's trial for startbattle: this node's first stop trainer alone, with a
; team of TRIAL_TEAM, and Mew's set-up from the start (TRIAL_GIMMICKS, by
; MirageBattleStart, as for a boss; so the team's draws come from the seeded stream too).
	ld hl, wStopState
	call Mirage_ReadStage
	set STOP_TRIAL_F, a
	call Mirage_WriteStage
	xor a
	ld hl, wStopTrainer
	call Mirage_WriteStage
	call MirageStopLoadTrainer
	call Mirage_CurrentNode
	ld d, e
	ld e, TRIAL_KEY
	ld hl, wStageNumber
	call Mirage_ReadStage
	ld c, a
	ld b, RUN_STREAM_NODE
	call MirageSeedStream
	ld a, TRUE
	ld hl, wRunBossDraws
	call Mirage_WriteStage
	ld a, TRIAL_GIMMICKS
	ld hl, wRunBossGimmick
	jmp Mirage_WriteStage
