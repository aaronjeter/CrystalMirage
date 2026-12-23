; Crystal Mirage's stops (roguelike-m4.md): the map a node leads to, what's on it,
; the stage level, wild stops' Pokémon, one catch a stop, the theme's weather and the
; end of a run that's lost.

MirageEnterStop::
; special: warps to the stop of the node just taken: the shared Center for a Center,
; else one of the stage theme's two stop maps, picked from the seed (RUN_STREAM_NODE,
; keyed by the stage and the node; extra 1), so a node always leads to the same map.
	ld hl, wStopState
	xor a
	call Mirage_WriteStage
	call Mirage_CurrentNode
	swap a
	and $f
	ld hl, MirageCenterStop
	cp NODE_CENTER
	jr z, .warp
	push de
	call Mirage_StageTheme
	add a
	add a
	add a ; * 2 maps * 4 bytes
	ld hl, MirageStopMaps
	call Gen_AddAToHL
	pop de ; e = the node's index
	push hl
	ld hl, wStageNumber
	call Mirage_ReadStage
	ld c, a
	ld d, e
	ld e, 1
	ld b, RUN_STREAM_NODE
	call MirageSeedStream
	ld c, 2
	call MirageRandomRange
	pop hl
	add a
	add a
	call Gen_AddAToHL
.warp
	ld a, [hli]
	ld [wMapGroup], a
	ld a, [hli]
	ld [wMapNumber], a
	ld a, [hli]
	ld [wXCoord], a
	ld a, [hl]
	ld [wYCoord], a
	ld a, SPAWN_N_A
	ld [wDefaultSpawnpoint], a
	ld a, MAPSETUP_WARP
	ldh [hMapEntryMethod], a
	ld a, MAPSTATUS_ENTER
	jmp LoadMapStatus

MirageStopSetup::
; special (a stop map's objects callback): shows the objects the node needs: a trainer
; stop's trainers (two from STOP_TWO_TRAINERS_STAGE), an event or pact node's
; stand-in; and sets their sprites.
	ld de, EVENT_STOP_TRAINER_1_GONE
	call .Hide
	ld de, EVENT_STOP_TRAINER_2_GONE
	call .Hide
	ld de, EVENT_STOP_NPC_GONE
	call .Hide
	call Mirage_CurrentNode
	swap a
	and $f
	cp NODE_TRAINER
	jr z, .trainers
	ld b, SPRITE_SAGE
	cp NODE_EVENT
	jr z, .npc
	ld b, SPRITE_ELDER
	cp NODE_PACT
	ret nz
.npc
	ld a, b
	ld [wVariableSprites + SPRITE_STOP_NPC - SPRITE_VARS], a
	ld de, EVENT_STOP_NPC_GONE
	jr .Show

.trainers
	xor a
	call Mirage_StopTrainerClass
	ld [wVariableSprites + SPRITE_STOP_TRAINER_1 - SPRITE_VARS], a
	ld de, EVENT_STOP_TRAINER_1_GONE
	call .Show
	call Mirage_StopTrainerCount
	dec a
	ret z
	ld a, 1
	call Mirage_StopTrainerClass
	ld [wVariableSprites + SPRITE_STOP_TRAINER_2 - SPRITE_VARS], a
	ld de, EVENT_STOP_TRAINER_2_GONE
	jr .Show

.Hide:
	ld b, SET_FLAG
	jmp EventFlagAction

.Show:
	ld b, RESET_FLAG
	jmp EventFlagAction

MirageStopPickTrainer::
; special: the stop trainer [wScriptVar] (0 or 1) is talked to. wScriptVar = TRUE if
; they're beaten already.
	ld a, [wScriptVar]
	ld hl, wStopTrainer
	call Mirage_WriteStage
	call Mirage_StopTrainerBit
	ld hl, wStopState
	call Mirage_ReadStage
	and b
	jr z, .no
	ld a, TRUE
.no
	ld [wScriptVar], a
	ret

MirageStopLoadTrainer::
; special: loads the talked-to stop trainer for startbattle (as loadtrainer does): the
; theme's class, with STOP_TRAINER_TEAM_DROP Pokémon fewer than the stage's boss.
	ld hl, wStopTrainer
	call Mirage_ReadStage
	call Mirage_StopTrainerClass
	ld a, c
	ld [wOtherTrainerClass], a
	call Mirage_StageRow
	ld bc, RUN_STAGE_TEAM_SIZE
	add hl, bc
	ld a, [hl]
	sub STOP_TRAINER_TEAM_DROP + 2 ; the first party has 2 Pokémon
	add d
	ld [wOtherTrainerID], a
	ld a, (1 << 7) | 1
	ld [wBattleScriptFlags], a
	ld a, BATTLETYPE_NORMAL
	ld [wBattleType], a
	ret

MirageLoadBoss::
; special: loads the stage's stand-in boss for startbattle (until M6's illusions): the
; boss type's leader class (MirageBossStandins) with a team of the stage's team size
; from its theme's list, a level above the party's (wBaseLevel, as the node map set
; it); the Champion (MirageChampionStandins) with 6, two levels above.
	ld hl, wBaseLevel
	inc [hl]
	call Mirage_StageRow
	ld bc, RUN_STAGE_TEAM_SIZE
	add hl, bc
	ld e, [hl]
	ld hl, wStageNumber
	call Mirage_ReadStage
	cp CHAMPION_STAGE
	jr z, .champion
	dec a
	ld hl, wRunBossTypes
	call Gen_AddAToHL
	call Mirage_ReadStage
	ld c, a
	ld hl, MirageBossStandins
.find
	ld a, [hli]
	cp -1
	jr z, .champion ; (every boss type has a stand-in)
	cp c
	jr z, .found
	inc hl
	inc hl
	jr .find
.found
	ld a, [hli]
	ld [wOtherTrainerClass], a
	ld a, e
	sub 4 ; the 4-Pokémon party comes first
	add [hl]
	jr .got_id

.champion
	ld hl, wBaseLevel
	inc [hl]
	ld hl, wRunChampion
	call Mirage_ReadStage
	add a
	ld hl, MirageChampionStandins
	call Gen_AddAToHL
	ld a, [hli]
	ld [wOtherTrainerClass], a
	ld a, [hl]
.got_id
	ld [wOtherTrainerID], a
	ld a, (1 << 7) | 1
	ld [wBattleScriptFlags], a
	ld a, BATTLETYPE_NORMAL
	ld [wBattleType], a
	ret

MirageStopTrainerWon::
; special: the talked-to stop trainer is beaten (a loss ends the run instead).
	ld hl, wStopTrainer
	call Mirage_ReadStage
	call Mirage_StopTrainerBit
	ld hl, wStopState
	call Mirage_ReadStage
	or b
	jmp Mirage_WriteStage

MirageStopCanLeave::
; special: wScriptVar = TRUE if the player can leave: every trainer is beaten.
	ld a, TRUE
	ld [wScriptVar], a
	call Mirage_CurrentNode
	swap a
	and $f
	cp NODE_TRAINER
	ret nz
	call Mirage_StopTrainerCount
	ld b, 1 << STOP_TRAINER_1_BEATEN_F
	dec a
	jr z, .got_needed
	ld b, 1 << STOP_TRAINER_1_BEATEN_F | 1 << STOP_TRAINER_2_BEATEN_F
.got_needed
	ld hl, wStopState
	call Mirage_ReadStage
	and b
	cp b
	ret z
	xor a ; FALSE
	ld [wScriptVar], a
	ret

MirageSetStageLevel::
; special (the node map): the party's level now (Mirage_NodeLevel), which is the stop
; trainers' and the wild Pokémon's too (wBaseLevel; the trainers' parties' level offset is
; 0), and every party Pokémon below it
; is raised to it (its Exp. and stats with it; the HP it gains added, unless it has
; fainted). A box Pokémon
; catches up once it's in the party. Then, if any was raised, on a menu screen: each
; gets the level-up moves of the levels it crossed while it has an empty move slot (the
; rest are left for the party menu's Moves, and the Pokémon is marked: .QuietMoves), a
; text gives the numbers of both, its happiness goes to the top (happiness evolutions
; happen at a stage-up), and those that can evolve do (the evolution screen; B stops it,
; as does an Everstone).
	call Mirage_NodeLevel
	ld [wBaseLevel], a
	xor a
	ld [wCurPartyMon], a
	ld [wEvolvableFlags], a
	assert PARTY_LENGTH <= 8
	ld e, a ; any raised
.mon
	ld a, [wCurPartyMon]
	ld hl, wPartyCount
	cp [hl]
	jr nc, .raised
	push de
	call .Raise
	pop de
	or e
	ld e, a
	ld hl, wCurPartyMon
	inc [hl]
	jr .mon

.raised
	ld a, [wBaseLevel]
	ld [wCurPartyLevel], a
	ld a, e
	and a
	ret z
	call FadeToMenu
	call ClearBGPalettes
	call ClearScreen
	call DelayFrame
	call LoadStandardFont ; the overworld leaves parts of it out
	ld b, SCGB_PACKPALS
	call GetSGBLayout
	call SetDefaultBGPAndOBP
	xor a
	ld [wCurPartyMon], a
	ld hl, wStageUpLearned
	call Mirage_WriteStage
	ld hl, wStageUpNew
	call Mirage_WriteStage
.learn
	ld a, [wCurPartyMon]
	ld hl, wPartyCount
	cp [hl]
	jr nc, .evolve
	ld hl, wStageUpLevels
	call Gen_AddAToHL
	call Mirage_ReadStage
	and a
	jr z, .next_learn
	ld [wTempLevel], a
	ld a, [wCurPartyMon]
	ld c, a
	ld b, 0
	ld hl, wPartySpecies
	add hl, bc
	ld a, [hl]
	ld [wCurPartySpecies], a
	ld a, [wBaseLevel]
	ld [wCurPartyLevel], a
	call .QuietMoves
	ld a, MON_HAPPINESS
	call GetPartyParamLocation
	ld [hl], $ff
	; it may evolve
	ld a, [wCurPartyMon]
	ld c, a
	ld a, 1
	inc c
.bit
	dec c
	jr z, .got_bit
	add a
	jr .bit
.got_bit
	ld hl, wEvolvableFlags
	or [hl]
	ld [hl], a
.next_learn
	ld hl, wCurPartyMon
	inc [hl]
	jr .learn

.evolve
	ld hl, wStageUpLearned
	call Mirage_ReadStage
	ld [wStringBuffer2], a
	ld b, a
	ld hl, wStageUpNew
	call Mirage_ReadStage
	ld [wStringBuffer2 + 1], a
	or b
	jr z, .no_moves
	ld hl, .MovesText
	call PrintText
.no_moves
	xor a
	ld [wForceEvolution], a
	farcall EvolveAfterBattle
	ld a, [wBaseLevel]
	ld [wCurPartyLevel], a
	jmp ExitAllMenus

.MovesText:
	text "Moves learned: @"
	text_decimal wStringBuffer2, 1, 2
	text_start
	line "More in Moves: @"
	text_decimal wStringBuffer2 + 1, 1, 2
	text_start
	prompt

.QuietMoves:
; Party Pokémon wCurPartyMon and the level-up moves of the levels from wTempLevel + 1 to
; wBaseLevel (LearnLevelMovesQuietly): those that went in empty slots are added to
; wStageUpLearned, those left out to wStageUpNew, and with any left out its
; MON_NEW_MOVES_F is set.
	ld a, [wTempLevel]
.level
	ld hl, wBaseLevel
	cp [hl]
	ret nc
	inc a
	push af
	ld [wCurPartyLevel], a
	farcall LearnLevelMovesQuietly
	ld hl, wStageUpLearned
	ld a, b
	call .Add
	ld hl, wStageUpNew
	ld a, c
	call .Add
	ld a, c
	and a
	jr z, .none_left
	ld a, MON_FLAGS
	call GetPartyParamLocation
	set MON_NEW_MOVES_F, [hl]
.none_left
	pop af
	jr .level

.Add:
; [hl] in the stage's RAM += a
	ld d, a
	call Mirage_ReadStage
	add d
	jmp Mirage_WriteStage

.Raise:
; Raises party Pokémon wCurPartyMon to wBaseLevel if it's below. a = 1 if it was raised
; (its old level in wStageUpLevels), else 0.
	ld a, [wCurPartyMon]
	ld hl, wStageUpLevels
	call Gen_AddAToHL
	xor a
	call Mirage_WriteStage
	ld a, [wCurPartyMon]
	ld e, a
	ld d, 0
	ld hl, wPartySpecies
	add hl, de
	ld a, [hl]
	cp EGG
	jr z, .not_raised
	ld [wCurSpecies], a
	ld a, MON_LEVEL
	call GetPartyParamLocation
	ld a, [wBaseLevel]
	cp [hl]
	jr c, .not_raised
	jr z, .not_raised
	ld b, [hl] ; the old level
	ld [hl], a
	ld a, [wCurPartyMon]
	ld hl, wStageUpLevels
	call Gen_AddAToHL
	ld a, b
	call Mirage_WriteStage
	ld a, [wBaseLevel]
	ld [wCurPartyLevel], a
	call GetBaseData
	ld a, [wBaseLevel]
	ld d, a
	farcall CalcExpAtLevel
	ld a, MON_EXP
	call GetPartyParamLocation
	ldh a, [hMultiplicand + 0]
	ld [hli], a
	ldh a, [hMultiplicand + 1]
	ld [hli], a
	ldh a, [hMultiplicand + 2]
	ld [hl], a
; its stats, the HP it gains added to its HP
	ld a, MON_MAXHP
	call GetPartyParamLocation
	ld a, [hli]
	ld b, a
	ld c, [hl]
	push bc
	ld a, MON_MAXHP
	call GetPartyParamLocation
	ld d, h
	ld e, l
	ld a, MON_EVS - 1
	call GetPartyParamLocation
	ld b, TRUE
	predef CalcMonStats
	pop bc
	ld a, MON_MAXHP + 1
	call GetPartyParamLocation
	ld a, [hld]
	sub c
	ld c, a
	ld a, [hl]
	sbc b
	ld b, a ; the HP gained
	ld a, MON_HP + 1
	call GetPartyParamLocation
	ld a, [hld]
	or [hl]
	jr z, .raised_one ; fainted: it stays down
	inc hl
	ld a, [hl]
	add c
	ld [hld], a
	ld a, [hl]
	adc b
	ld [hl], a
.raised_one
	ld a, 1
	ret

.not_raised
	xor a
	ret

; ---- wild stops

MirageWildSpawnMon::
; ChooseWildSpawnMon in a run's stop map: carry, with wTempWildMonSpecies and
; wCurPartyLevel: a family of the stage theme's pool (its rarity drawn by the stage's
; band), evolved along its level evolutions to fit the party's level (wBaseLevel). No
; carry on any other map.
	call Mirage_InStop
	ret nc
	call Mirage_StageRow
	ld a, [wBaseLevel]
	ld [wCurPartyLevel], a
	ld bc, RUN_STAGE_ITEM_BAND
	add hl, bc
	ld a, [hl]
	ld d, a ; the band
	add a
	ld hl, MirageWildRarity
	call Gen_AddAToHL
	call Random
	ld e, 0 ; common
	cp [hl]
	jr c, .got_rarity
	inc hl
	inc e ; uncommon
	cp [hl]
	jr c, .got_rarity
	inc e ; rare
.got_rarity
	push de
	call Mirage_StageTheme
	add a
	add a
	add a ; * 4 lists * 2 bytes
	ld hl, MirageWildPools
	call Gen_AddAToHL
	pop de
	ld a, e
	add a
	call Gen_AddAToHL
	push hl
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld c, [hl] ; the list's size
	pop hl
	ld b, 0 ; the late rares' size
	ld a, e
	cp 2
	jr nz, .draw
	ld a, d
	cp BAND_MID
	jr c, .draw
	push hl
	inc hl
	inc hl
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld b, [hl]
	pop hl
.draw
	ld a, c
	add b
	call RandomRange
	cp c
	jr c, .got_list
	sub c ; in the late rares
	inc hl
	inc hl
.got_list
	push af
	ld a, [hli]
	ld h, [hl]
	ld l, a
	inc hl ; past the size
	pop af
	add a
	call Gen_AddAToHL
	ld a, [hli]
	ld e, a
	ld d, [hl]
	ld a, [wCurPartyLevel]
	ld c, a
	farcall WonderTradeLevelEvolve
	call GetPokemonIDFromIndex
	ld [wTempWildMonSpecies], a
	scf
	ret

MirageSpawnsAllowed::
; CheckWildSpawnsAllowed: carry if this is a run's stop map without spawns: not a wild
; stop, or its one catch is made.
	call Mirage_InStop
	ret nc
	call Mirage_CurrentNode
	swap a
	and $f
	cp NODE_WILD
	scf
	ret nz
	; fallthrough

MirageSpawnsFlee::
; After a spawn's battle: carry if a run's stop has its one catch, so the rest go.
	call Mirage_InStop
	ret nc
	ld hl, wStopState
	call Mirage_ReadStage
	and 1 << STOP_CAUGHT_F
	ret z ; nc
	scf
	ret

MirageCatchRefused::
; A ball is thrown: carry if this run's stop has its one catch already.
	jr MirageSpawnsFlee

MirageNoteCatch::
; A wild Pokémon is caught: a run's stop has its one catch.
	call Mirage_InStop
	ret nc
	ld hl, wStopState
	call Mirage_ReadStage
	set STOP_CAUGHT_F, a
	jmp Mirage_WriteStage

MirageStopWeather::
; GetMapWeather: carry, a = the stage theme's weather on a run's stop map.
	call Mirage_InStop
	ret nc
	call Mirage_StageTheme
	ld hl, MirageStopWeathers
	call Gen_AddAToHL
	ld a, [hl]
	scf
	ret

MirageWhiteout::
; The whiteout script, after healing: in a run, the run is lost: it ends, and the hub
; saves a checkpoint when the player comes back. wScriptVar = TRUE in a run.
	xor a ; FALSE
	ld [wScriptVar], a
	ld hl, wRunFlags
	call Mirage_ReadRun
	bit RUN_ACTIVE_F, a
	ret z
	call MirageEndRun
	ld de, EVENT_RUN_CHECKPOINT_PENDING
	ld b, SET_FLAG
	call EventFlagAction
	ld a, TRUE
	ld [wScriptVar], a
	ret

; ---- the Trial Ball

MirageGiveTrialBall:
; The run starts with the Trial Ball (it isn't used up).
	ld hl, TRIAL_BALL
	call GetItemIDFromIndex
	ld [wCurItem], a
	ld a, 1
	ld [wItemQuantityChange], a
	ld hl, wNumItems
	jmp ReceiveItem

MirageTakeTrialBall:
; The run is over: the Trial Ball goes.
	ld hl, TRIAL_BALL
	call GetItemIDFromIndex
	ld [wCurItem], a
	ld a, 1
	ld [wItemQuantityChange], a
	ld hl, wNumItems
	jmp TossItem

; ---- helpers

MirageRunActive::
; carry if a run is on. Keeps bc and de.
	ld hl, wRunFlags
	call Mirage_ReadRun
	and 1 << RUN_ACTIVE_F
	ret z ; nc
	scf
	ret

Mirage_InStop:
; carry if the player is on one of a run's 16 stop maps (not the Center).
	ld a, [wMapGroup]
	cp GROUP_STOP_FOREST_A
	jr nz, .no
	ld a, [wMapNumber]
	cp MAP_STOP_FOREST_A
	jr c, .no
	cp MAP_STOP_PEAK_B + 1
	jr c, MirageRunActive

.no
	and a
	ret

Mirage_CurrentNode:
; a = the node byte the player is at, e = its index in wStageNodes. Keeps bc.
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
	ld e, a
	ld hl, wStageNodes
	call Gen_AddAToHL
	jmp Mirage_ReadStage

Mirage_StageTheme:
; a = the stage theme (STAGE_THEME_*) of stage [wStageNumber]; the Champion's stage
; counts as a meadow. Keeps de.
	ld hl, wStageNumber
	call Mirage_ReadStage
	cp CHAMPION_STAGE
	ld a, STAGE_THEME_MEADOW
	ret nc
	ld hl, wStageNumber
	call Mirage_ReadStage
	dec a
	ld hl, wRunBossTypes
	call Gen_AddAToHL
	call Mirage_ReadStage
	jmp MirageStageTheme

Mirage_NodeLevel:
; a = the party's level at this point of the stage: Mirage_LevelPastColumn for the column
; of the node the player is at (the stage's level at its start).
	ld hl, wRunNode
	call Mirage_ReadRun
	bit RUN_NODE_AT_F, a
	jr nz, .at_node
	ld a, -1
	jr Mirage_LevelPastColumn
.at_node
	and RUN_NODE_COLUMN_MASK
	; fallthrough
Mirage_LevelPastColumn:
; a = the party's level once column a's node is behind it (-1, or a column before the
; stage's first: no node yet): the stage's level, and for each column of nodes up to that
; one an equal part of the way to the next stage's level (the stage's last column is its
; boss). The Champion's stage stays at its level.
	inc a
	push af ; the columns behind, counted from column 0
	call Mirage_StageRow
	ld d, [hl] ; RUN_STAGE_LEVEL
	ld bc, RUN_STAGE_LENGTH
	add hl, bc
	ld a, [hl]
	sub d
	ld e, a ; the levels to the next stage
	ld hl, wStageNumber
	call Mirage_ReadStage
	cp CHAMPION_STAGE
	jr nc, .no_node
	pop af
	and a
	jr z, .stage_level
	ld b, a
	; the stage's first column with a node
	ld hl, wStageNodes
	ld c, 0
.find_first
	call Mirage_ReadStage
	and a
	jr nz, .first_found
	inc hl
	inc c
	ld a, c
	cp STAGE_COLUMNS * STAGE_SLOTS
	jr nz, .find_first
.stage_level
	ld a, d
	ret

.no_node
	pop af
	jr .stage_level

.first_found
	srl c
	srl c ; its column
	assert STAGE_SLOTS == 4
	ld a, b
	sub c
	jr c, .stage_level
	jr z, .stage_level
	ld b, a ; the columns behind
	ld a, STAGE_COLUMNS
	sub c
	ld c, a ; the stage's columns
	; d + b * e / c
	xor a
.multiply
	add e
	dec b
	jr nz, .multiply
.divide
	sub c
	jr c, .done
	inc d
	jr .divide
.done
	ld a, d
	ret

Mirage_StageRow:
; hl = the RunShape row of stage [wStageNumber]. Keeps de.
	ld hl, wStageNumber
	call Mirage_ReadStage
	dec a
	ld hl, RunShape
	ld bc, RUN_STAGE_LENGTH
	rst AddNTimes
	ret

Mirage_StopTrainerClass:
; Stop trainer a (0 or 1) of the stage theme: c = its class, d = its first party's ID,
; a = its sprite.
	push af
	call Mirage_StageTheme
	ld c, a
	add a
	add c
	add a ; * 2 trainers * 3 bytes
	ld hl, MirageStopTrainers
	call Gen_AddAToHL
	pop af
	ld c, a
	add a
	add c
	call Gen_AddAToHL
	ld a, [hli]
	ld c, a
	ld a, [hli]
	ld d, a
	ld a, [hl]
	ret

Mirage_StopTrainerCount:
; a = how many trainers a trainer stop has (1, or 2 from STOP_TWO_TRAINERS_STAGE).
	ld hl, wStageNumber
	call Mirage_ReadStage
	cp STOP_TWO_TRAINERS_STAGE
	ld a, 1
	ret c
	inc a
	ret

Mirage_StopTrainerBit:
; b = the STOP_TRAINER_*_BEATEN_F bit of stop trainer a (0 or 1).
	ld b, 1 << STOP_TRAINER_1_BEATEN_F
	and a
	ret z
	ld b, 1 << STOP_TRAINER_2_BEATEN_F
	ret

Mirage_WriteStage:
; [hl] = a in WRAMX bank 2. Keeps a, bc, de and hl.
	push bc
	ld b, a
	ldh a, [rSVBK]
	ld c, a
	ld a, BANK(wStageNodes)
	ldh [rSVBK], a
	ld [hl], b
	ld a, c
	ldh [rSVBK], a
	ld a, b
	pop bc
	ret

INCLUDE "game/data/run/stop_maps.asm"
INCLUDE "game/data/run/stop_pools.asm"
INCLUDE "game/data/run/boss_standins.asm"
