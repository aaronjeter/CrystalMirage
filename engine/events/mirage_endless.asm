; Crystal Mirage's endless runs (RUN_ENDLESS_F; roguelike-m8b.md): past the last boss stage
; there is no Champion. Each stage after it has one of three RunShape rows
; (Mirage_RowOfStage), a boss type drawn here, and a party one level higher than the
; stage before.

DEF ENDLESS_TYPE_KEY EQU $e0 ; the RUN stream's extra key byte: an endless stage's boss type

MirageEndlessRoll::
; From MirageGenerateStage, once the run's rolls are made: wStageBossType = the boss type
; of stage b (0 for the Champion's). In an endless run past the boss stages it is drawn
; from the RUN stream keyed by the stage: one of EndlessBossTypes that none of the
; NUM_BOSS_STAGES - 1 stages before has and whose theme isn't the stage before's. The
; stages from NUM_BOSS_STAGES + 1 to b are drawn in turn (wEndlessTypes: the last
; NUM_BOSS_STAGES types). Keeps b.
	push bc
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRunFlags)
	ldh [rSVBK], a
	ld a, [wRunFlags]
	ld c, a
	ld a, BANK(wStageBossType)
	ldh [rSVBK], a
	ld a, b
	cp NUM_BOSS_STAGES + 1
	jr nc, .past
	dec a
	ld e, a
	ld d, 0
	ld hl, wRunBossTypes
	add hl, de
	ld a, [hl]
	jr .done

.past
	bit RUN_ENDLESS_F, c
	ld a, 0
	jr z, .done
	push bc
	ld hl, wRunBossTypes
	ld de, wEndlessTypes
	ld bc, NUM_BOSS_STAGES
	rst CopyBytes
	pop bc
	ld c, NUM_BOSS_STAGES + 1
.stage
	; stage c's type (b: the stage wanted)
	push bc
	ld b, RUN_STREAM_RUN
	ld d, 0
	ld e, ENDLESS_TYPE_KEY
	farcall MirageSeedStream
.draw
	ld c, NUM_ENDLESS_TYPES
	farcall MirageRandomRange
	ld e, a
	ld d, 0
	ld hl, EndlessBossTypes
	add hl, de
	ld d, [hl] ; the type
	ld hl, wEndlessTypes + 1
	ld e, NUM_BOSS_STAGES - 1
.used
	ld a, [hli]
	cp d
	jr z, .draw
	dec e
	jr nz, .used
	; not the theme of the stage before
	push de
	ld a, d
	farcall MirageStageTheme
	ld e, a
	ld a, [wEndlessTypes + NUM_BOSS_STAGES - 1]
	push de
	farcall MirageStageTheme
	pop de
	cp e
	pop de
	jr z, .draw
	; the list moves up
	push de
	ld hl, wEndlessTypes + 1
	ld de, wEndlessTypes
	ld bc, NUM_BOSS_STAGES - 1
	rst CopyBytes
	pop de
	ld a, d
	ld [wEndlessTypes + NUM_BOSS_STAGES - 1], a
	pop bc
	ld a, c
	inc c
	cp b
	jr nz, .stage
	ld a, d
.done
	ld [wStageBossType], a
	pop af
	ldh [rSVBK], a
	pop bc
	ret

EndlessBossTypes:
	db NORMAL, BUG, GRASS, FLYING, POISON, ELECTRIC
	db WATER, FIRE, ROCK, GROUND, FIGHTING, ICE, FAIRY
	db PSYCHIC_TYPE, GHOST, DARK, STEEL, DRAGON
DEF NUM_ENDLESS_TYPES EQU @ - EndlessBossTypes

MirageEndlessLevel::
; Mirage_NodeLevel, for a stage past those whose level rises by the column: in an endless
; run d = the stage's level, ENDLESS_BASE_LEVEL and one more for each stage after the
; last boss stage, MAX_LEVEL at most (the party's level-up stops there too:
; MirageSetStageLevel). Keeps bc, e and hl.
	push hl
	ld hl, wRunFlags
	farcall Mirage_ReadRun
	bit RUN_ENDLESS_F, a
	jr z, .done
	ld hl, wStageNumber
	farcall Mirage_ReadStage
	add ENDLESS_BASE_LEVEL - NUM_BOSS_STAGES
	jr c, .top
	cp MAX_LEVEL + 1
	jr c, .got_level
.top
	ld a, MAX_LEVEL
.got_level
	ld d, a
.done
	pop hl
	ret

MirageMapStageNumber::
; The node map's header: stage a's number after "Stage", from the left.
	push af
	ld hl, sp + 1
	ld d, h
	ld e, l
	hlcoord 6, 0
	lb bc, PRINTNUM_LEFTALIGN | 1, 3
	call PrintNum
	pop af
	ret

MirageMapThemeCoord::
; hl = where the node map's header has the stage's theme: a space after its number.
; Keeps de.
	ld hl, wRunStage
	farcall Mirage_ReadRun
	hlcoord 8, 0
	cp 10
	ret c
	inc hl
	cp 100
	ret c
	inc hl
	ret

MirageInfoStageNumber::
; MirageRunInfo: "Stage " with its "@" ends just before hl; in the "@"'s place the stage's number b
; and, unless the run is endless, " of 8". Keeps b.
	dec hl
	push bc
	push hl
	ld hl, wRunFlags
	farcall Mirage_ReadRun
	pop hl
	and 1 << RUN_ENDLESS_F
	push af
	ld a, b
	ld d, FALSE ; no digit yet
	ld c, 100
	call .Digit
	ld c, 10
	call .Digit
	add '0'
	ld [hli], a
	pop af
	ld de, .End
	jr nz, .copy
	ld de, .OfEight
.copy
	ld a, [de]
	inc de
	ld [hli], a
	cp '@'
	jr nz, .copy
	pop bc
	ret

.Digit:
; a's digit for c (100 or 10), unless it would be a leading 0; a = the rest
	ld e, '0'
.count
	cp c
	jr c, .counted
	sub c
	inc e
	jr .count
.counted
	push af
	ld a, e
	cp '0'
	jr nz, .put
	ld a, d
	and a
	jr z, .skip
.put
	ld [hl], e
	inc hl
	ld d, TRUE
.skip
	pop af
	ret

.OfEight: db " of 8"
.End:     db "@"

; ---------------------------------------------------------------- the finale

MirageLoadFinale::
; special: loads the finale's fight for startbattle: a raid against Celebi, holding Leftovers,
; and Mew at once (engine/battle/raid_duo.asm). They can't be caught (wBossNoCatch). The
; Champion's gimmicks and its ace's ability are over.
	xor a
	ld hl, wRunBossGimmick
	farcall Mirage_WriteStage
	ld hl, wRunBossAceAbility
	farcall Mirage_WriteStage
	ld hl, wRunRaidItem ; (the first wild Pokémon loaded holds it)
	ld a, LOW(LEFTOVERS)
	farcall Mirage_WriteStage
	inc hl
	ld a, HIGH(LEFTOVERS)
	farcall Mirage_WriteStage
	ld hl, MEW
	call GetPokemonIDFromIndex
	ld b, a
	ld c, FINALE_MEW_LEVEL
	ld e, BOSS_FINALE_MEW
	farcall SetRaidPartner
	ld hl, CELEBI
	call GetPokemonIDFromIndex
	ld [wTempWildMonSpecies], a
	ld a, FINALE_CELEBI_LEVEL
	ld [wCurPartyLevel], a
	ld a, BOSS_FINALE_CELEBI
	ld [wBossID], a
	ld a, TRUE
	ld [wBossNoCatch], a
	ret
