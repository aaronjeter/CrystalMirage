; Crystal Mirage's stops (roguelike-m4.md): the map a node leads to, what's on it,
; the stage level, wild stops' Pokémon, one catch a stop, the theme's weather and the
; end of a run that's lost.

MirageEnterStop::
; special: warps to the stop of the node just taken: the shared Center for a Center,
; the stage's boss room (MirageBossStops) for the boss, else one of the stage theme's two
; stop maps, picked from the seed (RUN_STREAM_NODE,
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
	cp NODE_BOSS
	jr nz, .stop
	; the stage theme's arena; the Champion's room is the table's last
	ld hl, wStageNumber
	call Mirage_ReadStage
	call Mirage_IsChampion
	ld a, NUM_STAGE_THEMES
	call nz, Mirage_StageTheme
	add a
	add a
	ld hl, MirageBossStops
	call Gen_AddAToHL
	jr .warp

.stop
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

MirageBossStopSetup::
; special (the boss room's sprites callback): the boss's sprite, colors and movement: a
; boss Pokémon's own overworld sprite (SPRITE_MON_1) and colors, stepping in place; a
; trainer's or the Champion's by its class (MirageBossSprites), standing.
	call Mirage_StageRaidRank
	jr nc, .trainer
	call Mirage_StageRaidSpecies
	ld a, l
	ld [wMonSpriteSpecies], a
	ld a, h
	ld [wMonSpriteSpecies + 1], a
	lb bc, SPRITE_MON_1, SPRITEMOVEDATA_POKEMON
	ld d, PAL_NPC_DEFAULT
	jr .got_sprite

.trainer
	ld hl, wStageNumber
	call Mirage_ReadStage
	call Mirage_IsChampion
	jr z, .champion
	call Mirage_StageBoss
	jr .got_boss
.champion
	call Mirage_Champion
.got_boss
	ld e, [hl] ; its class
	ld hl, MirageBossSprites
.find
	ld a, [hli]
	cp e
	jr z, .found
	inc hl
	inc hl
	inc a
	jr nz, .find
	; (every class is in the table)
	lb bc, SPRITE_COOLTRAINER_M, SPRITEMOVEDATA_STANDING_DOWN
	ld d, PAL_NPC_DEFAULT
	jr .got_sprite

.found
	ld a, [hli]
	ld b, a
	ld d, [hl]
	ld c, SPRITEMOVEDATA_STANDING_DOWN
.got_sprite
	ld a, b
	ld [wVariableSprites + SPRITE_STOP_NPC - SPRITE_VARS], a
	ld a, c
	ld [wMap1ObjectMovement], a
	ld a, d
	ld [wMap1ObjectPalette], a
	ret

Mirage_Champion:
; hl = the run's Champion in MirageChampions (its class, its party).
	ld hl, wRunChampion
	call Mirage_ReadStage
	add a
	ld hl, MirageChampions
	jmp Gen_AddAToHL

MirageStopSetup::
; special (a stop map's objects callback): shows the objects the node needs: a trainer
; stop's trainers (two at a pair node), an event or pact node's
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
	cp NODE_EVENT
	jr nz, .not_event
	call Mirage_EventSprite
	ld b, a
	jr .npc
.not_event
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
; class drawn for them (Mirage_StopTrainerClass), with Mirage_StopTeamSize Pokémon. At a
; stop with two trainers they fight together: the other's team joins this one's when the
; party is read (STOP_LOADING_F, MirageBossPartyDone), in a double battle.
	ld hl, wStopTrainer
	call Mirage_ReadStage
	call Mirage_StopTrainerParty
	ld a, c
	ld [wOtherTrainerClass], a
	ld a, b
	ld [wOtherTrainerID], a
	ld hl, wStopState
	call Mirage_ReadStage
	set STOP_LOADING_F, a
	call Mirage_WriteStage
	ld a, (1 << 7) | 1
	ld [wBattleScriptFlags], a
	ld a, BATTLETYPE_NORMAL
	ld [wBattleType], a
	ret

Mirage_StopTrainerParty:
; Stop trainer a (0 or 1): c = its class, b = its party's ID.
	call Mirage_StopTrainerClass
	push bc
	push de
	call Mirage_StopTeamSize
	pop de
	pop bc
	sub 2 ; the first party has 2 Pokémon
	adc 0 ; a team of 1: that party, cut (Mirage_StopTrimParty)
	add d
	ld b, a
	ret

Mirage_StopTeamSize:
; a = how many Pokémon each trainer of the stop brings: STOP_TEAM_EARLY, from
; STOP_TEAM_LATE_STAGE on STOP_TEAM_LATE; one fewer each at a pair node; 1 in the run's
; first trainer battle (stage 1); TRIAL_TEAM in Mew's trial.
	ld hl, wStopState
	call Mirage_ReadStage
	bit STOP_TRIAL_F, a
	ld a, TRIAL_TEAM
	ret nz
	call Mirage_StopTrainerCount
	dec a
	ld b, a ; one fewer for a pair
	ld hl, wStageNumber
	call Mirage_ReadStage
	cp STOP_TEAM_LATE_STAGE
	ld c, STOP_TEAM_LATE
	jr nc, .got_size
	ld c, STOP_TEAM_EARLY
	dec a
	jr nz, .got_size
	call Mirage_TrainerOnTrail
	jr c, .got_size
	ld a, 1
	ret
.got_size
	ld a, c
	sub b
	ret

Mirage_TrainerOnTrail:
; carry if a trainer node of the stage was taken before the one the player is at. Keeps bc.
	push bc
	ld hl, wRunNode
	call Mirage_ReadRun
	and RUN_NODE_COLUMN_MASK
	jr z, .no ; (no carry)
	ld b, a ; the columns behind
	ld hl, wRunStageDone
	call Mirage_ReadRun
	ld e, a
	inc hl
	call Mirage_ReadRun
	ld d, a ; de = the trail: 2 bits a column
	ld c, 0 ; the column's slot 0
.column
	ld a, e
	and %11
	or c
	ld hl, wStageNodes
	call Gen_AddAToHL
	call Mirage_ReadStage
	and $f0
	cp NODE_TRAINER << 4
	scf
	jr z, .no ; (yes: carry)
	srl d
	rr e
	srl d
	rr e
	ld a, c
	add STAGE_SLOTS
	ld c, a
	dec b
	jr nz, .column
	and a
.no
	pop bc
	ret

Mirage_StopTrimParty:
; The OT party keeps its first a Pokémon.
	ld hl, wOTPartyCount
	cp [hl]
	ret nc
	ld [hli], a
	assert wOTPartySpecies == wOTPartyCount + 1
	call Gen_AddAToHL
	ld [hl], -1
	ret

MirageStopIsDuo::
; special: wScriptVar = TRUE at a stop with two trainers (they fight together).
	call Mirage_StopTrainerCount
	dec a
	jr z, .got
	ld a, TRUE
.got
	ld [wScriptVar], a
	ret

MirageLoadBoss::
; special: loads the stage's boss for startbattle: one of its boss type's bosses
; (Mirage_StageBoss), a level above the party's (wBaseLevel, as the node map set it; its
; ace one more); the Champion (MirageChampions) at the party's. The boss's wildcards
; are drawn from the BOSS stream (wRunBossDraws, MirageBossDraw), after its gimmick
; (Mirage_RollGimmick; the Champion: Mew's meddling, a field set-up of
; MirageBattleStart). Its name goes in wStringBuffer3. wScriptVar = FALSE; a stage whose
; boss is a Pokémon: MirageLoadStageRaid, and wScriptVar = TRUE.
	call Mirage_StageRaidRank
	jmp c, MirageLoadStageRaid
	xor a ; FALSE
	ld [wScriptVar], a
	farcall MirageBossLevelUp
	xor a
	ld hl, wRunBossGimmick
	call Mirage_WriteStage
	ld hl, wRunBossMega
	call Mirage_WriteStage
	ld hl, wStageNumber
	call Mirage_ReadStage
	call Mirage_IsChampion
	jr z, .champion
	call Mirage_StageBoss
	push hl
	inc hl
	inc hl
	ld a, [hl] ; TRUE: it has a Mega
	call Mirage_RollGimmick
	pop hl
	ld a, [hli]
	ld [wOtherTrainerClass], a
	ld b, [hl]
	ld hl, wRunBossMega
	call Mirage_ReadStage
	add b ; the party after it is the one with its Mega
	jr .got_id

.champion
	ld hl, wBaseLevel
	dec [hl] ; the party's level: not MirageBossLevelUp's one more
	; Mew meddles: Stealth Rock on the player's side, or a tailwind behind the Champion
	ld c, a
	ld b, RUN_STREAM_BOSS
	ld d, 0
	ld e, 0
	call MirageSeedStream
	ld c, 2
	call MirageRandomRange
	and a
	ld a, 1 << BOSS_GIMMICK_HAZARDS_F
	jr z, .meddling
	ld a, 1 << BOSS_GIMMICK_SIDE_F
.meddling
	ld hl, wRunBossGimmick
	call Mirage_WriteStage
	call Mirage_Champion
	ld a, [hli]
	ld [wOtherTrainerClass], a
	ld a, [hl]
.got_id
	ld [wOtherTrainerID], a
	ld b, a
	ld a, [wOtherTrainerClass]
	ld c, a
	farcall GetTrainerName
	ld hl, wStringBuffer1
	ld de, wStringBuffer3
	ld bc, NAME_LENGTH
	rst CopyBytes
	ld a, TRUE
	ld hl, wRunBossDraws
	call Mirage_WriteStage
	ld a, (1 << 7) | 1
	ld [wBattleScriptFlags], a
	ld a, BATTLETYPE_NORMAL
	ld [wBattleType], a
	ret

Mirage_StageBoss:
; hl = the stage's boss in MirageBosses (its class, its party, its Mega flag): one of the bosses of the
; stage's boss type, drawn from the BOSS stream, which is left seeded for the boss's
; team. Not for the Champion's stage.
	call Mirage_StageBossType
	ld e, a
	ld hl, MirageBosses
.find
	ld a, [hli]
	cp e
	jr z, .found
	cp -1
	jr z, .first ; (every boss type has bosses)
	ld a, [hli]
	ld c, a
	add a
	add c
	call Gen_AddAToHL
	jr .find

.first
	ld hl, MirageBosses + 1
.found
	ld a, [hli] ; the number of bosses
	push hl
	push af
	ld b, RUN_STREAM_BOSS
	ld d, 0
	ld e, 0
	call MirageSeedStream
	pop af
	ld c, a
	call MirageRandomRange
	pop hl
	ld c, a
	add a
	add c
	jmp Gen_AddAToHL

Mirage_StageRaidRank:
; Carry if the stage's boss is a Pokémon (RUN_BOSS_RAID in its RunShape row), with a = its
; raid's rank (0 to NUM_RAID_RANKS). Keeps de.
	call Mirage_StageRow
	ld bc, RUN_STAGE_BOSS_KIND
	add hl, bc
	ld a, [hli]
	cp RUN_BOSS_RAID
	jr nz, .no
	ld a, [hl]
	scf
	ret

.no
	and a
	ret

Mirage_StageRaidSpecies:
; hl = the species (its index) of the stage's boss Pokémon: one of its boss type's in
; MirageStageBosses, drawn from the BOSS stream, which is left seeded for the raid's
; other draws.
	call Mirage_StageBossType
	ld e, a
	ld hl, MirageStageBosses
.find
	ld a, [hli]
	cp e
	jr z, .found
	cp -1
	jr z, .first ; (every boss type has species)
	ld a, [hli]
	add a
	call Gen_AddAToHL
	jr .find

.first
	ld hl, MirageStageBosses + 1
.found
	ld a, [hli] ; how many
	push hl
	push af
	ld b, RUN_STREAM_BOSS
	ld d, 0
	ld e, 0
	call MirageSeedStream
	pop af
	ld c, a
	call MirageRandomRange
	pop hl
	add a
	call Gen_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ret

MirageLoadStageRaid:
; MirageLoadBoss, for a stage whose boss is a Pokémon: loads it for startbattle, a raid
; that can't be caught (wBossNoCatch), two levels above the party's (MirageRaidLevel). Its
; species is Mirage_StageRaidSpecies's; its rank the stage's, raised by the Hubris pact and
; a legendary start (MirageRaidRankUp). From rank 1 it has one of the styles that suit its species
; (LoadRaidRolledStyle). At rank 0 it has one of the BOSS_STAGE_RAID* records: a raised
; stat at its bar's break, its boss type's item (MirageBossTypeItems, wRunRaidItem) or,
; for a boss type in MirageFieldTypes, its field. All drawn from the BOSS stream. No
; gimmicks. Its ability (its species' first) is kept for the spoils
; (wRunBossAceAbility). Its name goes in wStringBuffer3; wScriptVar = TRUE.
	farcall MirageRaidRankUp
	push bc
	xor a
	ld hl, wRunBossGimmick
	call Mirage_WriteStage
	ld hl, wRunBossMega
	call Mirage_WriteStage
	ld hl, wRunRaidItem
	call Mirage_WriteStage
	inc hl
	call Mirage_WriteStage
	call Mirage_StageRaidSpecies
	push hl
	ld b, h
	ld c, l
	ld a, ABILITY_SLOT_1
	farcall GetSpeciesAbility
	ld hl, wRunBossAceAbility
	call Mirage_WriteStage
	pop hl
	call GetPokemonIDFromIndex
	ld [wTempWildMonSpecies], a
	ld [wNamedObjectIndex], a
	call GetPokemonName
	ld hl, wStringBuffer1
	ld de, wStringBuffer3
	ld bc, MON_NAME_LENGTH
	rst CopyBytes
	ld a, 1 << 7
	ld [wBattleScriptFlags], a
	ld a, BATTLETYPE_NORMAL
	ld [wBattleType], a
	pop bc
	ld a, b
	and a
	jr z, .rank_0
	ld [wScriptVar], a
	ld c, 1 << 7
	call MirageRandomRange
	ld e, a
	farcall LoadRaidRolledStyle
	jr .loaded

.rank_0
	call Mirage_StageBossType
	ld e, a
	ld c, 2
	ld hl, MirageFieldTypes
.field
	ld a, [hli]
	cp -1
	jr z, .roll
	cp e
	jr nz, .field
	inc c
.roll
	call MirageRandomRange
	assert BOSS_STAGE_RAID_FIELD == BOSS_STAGE_RAID + 1
	ld b, BOSS_STAGE_RAID_STAT
	and a
	jr z, .got_record
	ld b, BOSS_STAGE_RAID_FIELD
	dec a
	jr nz, .got_record
	dec b ; BOSS_STAGE_RAID, with its boss type's item
	ld hl, MirageBossTypeItems
.item
	ld a, [hli]
	cp -1
	jr z, .got_record
	cp e
	jr z, .got_item
	inc hl
	inc hl
	jr .item

.got_item
	ld a, [hli]
	ld d, [hl]
	ld hl, wRunRaidItem
	call Mirage_WriteStage
	inc hl
	ld a, d
	call Mirage_WriteStage
.got_record
	ld a, b
	ld [wBossID], a
.loaded
	farcall MirageRaidLevel
	ld a, TRUE
	ld [wBossNoCatch], a
	ld [wScriptVar], a
	ld hl, wRunBossDraws
	jmp Mirage_WriteStage

MirageRaidItem::
; _LoadEnemyMon, a wild Pokémon's item: carry and b = the item a run's boss Pokémon holds
; (wRunRaidItem, which is cleared). Keeps c, de and hl.
	push hl
	push de
	ld hl, wRunRaidItem
	call Mirage_ReadStage
	ld e, a
	inc hl
	call Mirage_ReadStage
	ld d, a
	or e
	jr z, .done
	xor a
	call Mirage_WriteStage
	dec hl
	call Mirage_WriteStage
	ld h, d
	ld l, e
	call GetItemIDFromIndex
	ld b, a
	scf
.done
	pop de
	pop hl
	ret

MirageRaidAbility::
; BossSetAbility: a = the ability a run's boss Pokémon has in its battle, the one its
; spoils give (wRunBossAceAbility). Keeps bc, de and hl.
	push hl
	ld hl, wRunBossAceAbility
	call Mirage_ReadStage
	pop hl
	ret

MirageRaidBars::
; BossSetBars: b = a boss's extra bars. A run's boss Pokémon (wBossNoCatch) has one
; fewer with the Cold Feet boon, down to one. Keeps de and hl.
	ld a, [wBossNoCatch]
	and a
	ret z
	ld a, b
	cp 2
	ret c
	ld a, RUNBOON_COLD_FEET
	call CheckRunBoon
	ret z
	dec b
	ret

DEF WILD_BOSS_KEY EQU $40 ; the NODE stream's extra key byte: a wild boss node's species

MirageLoadWildBoss::
; special: loads the node's wild boss for startbattle: a raid (LoadRaidRandomStyle)
; against one of the stage theme's wild bosses (MirageWildBosses: the late band's from
; that band on, now and then one of its legendary Pokémon then), drawn from the NODE
; stream, a level above the party's. The raid's rank is
; the stage band's (1 to 3). From the mid band on it's a pack leader, which calls allies
; (its partner in RaidSpecies, or one of the theme's wild Pokémon: MirageWildSpawnMon),
; WILD_BOSS_PACK_PERCENT times in 100 whatever its species. Its name goes in wStringBuffer3.
	call Mirage_StageRow
	ld bc, RUN_STAGE_ITEM_BAND
	add hl, bc
	ld a, [hl]
	push af
	call Mirage_CurrentNode
	ld d, e
	ld e, WILD_BOSS_KEY
	ld hl, wStageNumber
	call Mirage_ReadStage
	ld c, a
	ld b, RUN_STREAM_NODE
	call MirageSeedStream
	call Mirage_StageTheme
	ld c, a
	add a
	add c
	add a
	ld hl, MirageWildBosses
	call Gen_AddAToHL
	pop af
	push af
	assert BAND_LATE == 2
	cp BAND_LATE
	jr nz, .got_list
	inc hl
	inc hl
	ld c, 100
	call MirageRandomRange
	cp LEGENDARY_WILD_BOSS_PERCENT
	jr nc, .got_list
	ld b, LOCK_LEGENDS
	ld de, 0
	farcall MirageIsLocked
	jr c, .got_list
	inc hl
	inc hl
.got_list
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, [hli]
	ld c, a
	call MirageRandomRange
	add a
	call Gen_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call GetPokemonIDFromIndex
	ld [wTempWildMonSpecies], a
	ld [wNamedObjectIndex], a
	call GetPokemonName
	ld hl, wStringBuffer1
	ld de, wStringBuffer3
	ld bc, MON_NAME_LENGTH
	rst CopyBytes
	ld a, 1 << 7
	ld [wBattleScriptFlags], a
	ld a, BATTLETYPE_NORMAL
	ld [wBattleType], a
	ld c, 100
	call MirageRandomRange
	ld e, a
	pop af
	push af
	push de
	inc a ; the rank
	ld [wScriptVar], a
	farcall LoadRaidRandomStyle
	pop de
	pop af
	; from the mid band on, now and then it's a pack leader whatever its species
	assert BAND_EARLY == 0
	and a
	jr z, .got_style
	ld d, a
	ld a, e
	cp WILD_BOSS_PACK_PERCENT
	jr nc, .got_style
	ld a, d
	add FIRST_STYLE_BOSS + RAID_STYLE_PACK_LEADER_F * NUM_RAID_RANKS
	ld [wBossID], a
.got_style
	ld a, [wBaseLevel]
	inc a
	ld [wCurPartyLevel], a
	ret

Mirage_StageBossType:
; a = the stage's boss type, c = the stage. Not for the Champion's stage.
	ld hl, wStageNumber
	call Mirage_ReadStage
	ld c, a
	jmp Mirage_BossTypeOf

Mirage_RollGimmick:
; The stage's boss's gimmicks (wRunBossGimmick, BOSS_GIMMICK_*_F bits), from the BOSS
; stream as Mirage_StageBoss left it. By the stage's band: early, one of the early list
; (its ace's item, an extra bar or, for a boss type in MirageFieldTypes, its field); mid,
; one of the mid list; late, one of each. a = TRUE if the boss has a Mega: then the mid
; list has one more, its Mega in its ace's place (wRunBossMega = TRUE).
	assert BOSS_GIMMICK_ITEM_F == 0 && BOSS_GIMMICK_FIELD_F == 2
	push af
	call Mirage_StageBossType
	ld e, a
	call Mirage_StageRow
	ld bc, RUN_STAGE_ITEM_BAND
	add hl, bc
	ld d, [hl]
	ld b, 0 ; the bits
	ld a, d
	cp BAND_MID
	jr z, .mid
	ld c, NUM_EARLY_GIMMICKS - 1
	ld hl, MirageFieldTypes
.field
	ld a, [hli]
	cp -1
	jr z, .roll
	cp e
	jr nz, .field
	inc c
.roll
	call MirageRandomRange
	call .Bit
	ld b, a
	ld a, d
	assert BAND_EARLY == 0
	and a
	jr z, .done
.mid
	pop af
	push af
	assert TRUE == 1
	add NUM_MID_GIMMICKS
	ld c, a
	call MirageRandomRange
	cp NUM_MID_GIMMICKS
	jr z, .mega
	add NUM_EARLY_GIMMICKS
	push bc
	call .Bit
	pop bc
	or b
	ld b, a
.done
	pop af
	farcall MiragePactGimmick ; (Hubris, Doppelganger)
	ld a, b
	ld hl, wRunBossGimmick
	jmp Mirage_WriteStage

.mega
	ld a, TRUE
	ld hl, wRunBossMega
	call Mirage_WriteStage
	jr .done

.Bit:
; a = 1 << a
	inc a
	ld c, a
	xor a
	scf
.shift
	rla
	dec c
	jr nz, .shift
	ret

MirageBossPartyDone::
; After a trainer's party is read: a stop trainer's goes to Mirage_StopPartyDone; a run's
; boss (wRunBossDraws) gets its gimmicks
; (wRunBossGimmick). On its ace, the party's last Pokémon: its boss type's item
; (BOSS_GIMMICK_ITEM_F, MirageBossTypeItems), a charm (BOSS_GIMMICK_CHARM_F,
; MirageAceCharms), and with BOSS_GIMMICK_BAR_F, _FIELD_F or _STATS_F it is the trainer's
; boss, with the BOSS_RUN_* record of those three (in the late band BOSS_RUN_LATE_*, or
; BOSS_RUN_ROOM_* for a boss type of MirageTrickRoomTypes).
; BOSS_GIMMICK_MIRROR_F: the party's
; first Pokémon becomes a copy of one of the player's, healed.
	call MirageRunActive
	ret nc
	ld hl, wStopState
	call Mirage_ReadStage
	bit STOP_LOADING_F, a
	jmp nz, Mirage_StopPartyDone
	ld hl, wRunBossDraws
	call Mirage_ReadStage
	and a
	ret z
	farcall MirageBossAce
	ld hl, wRunBossGimmick
	call Mirage_ReadStage
	and a
	ret z
	ld d, a
	bit BOSS_GIMMICK_ITEM_F, d
	call nz, .Item
	bit BOSS_GIMMICK_CHARM_F, d
	call nz, .Charm
	bit BOSS_GIMMICK_MIRROR_F, d
	call nz, .Mirror
	assert BOSS_RUN_STATS == BOSS_RUN_FIELD + 1 && BOSS_RUN_FIELD_STATS == BOSS_RUN_FIELD + 2
	assert BOSS_RUN_BAR == BOSS_RUN_FIELD + 3 && BOSS_RUN_BAR_FIELD_STATS == BOSS_RUN_BAR + 3
	ld a, BOSS_RUN_FIELD - 1
	bit BOSS_GIMMICK_FIELD_F, d
	jr z, .no_field
	inc a
.no_field
	bit BOSS_GIMMICK_STATS_F, d
	jr z, .no_stats
	add 2
.no_stats
	bit BOSS_GIMMICK_BAR_F, d
	jr z, .no_bar
	add 4
	; in the late band, the records whose bar break starts a phase
	assert BOSS_RUN_LATE_BAR == BOSS_RUN_BAR + 4
	push af
	call Mirage_StageRow
	ld bc, RUN_STAGE_ITEM_BAND
	add hl, bc
	ld a, [hl]
	cp BAND_LATE
	jr nz, .not_late
	pop af
	add 4
	push af
	; a boss type of MirageTrickRoomTypes: the phase toggles Trick Room
	assert BOSS_RUN_ROOM_BAR == BOSS_RUN_LATE_BAR + 4
	call Mirage_StageBossType
	ld e, a
	ld hl, MirageTrickRoomTypes
.room
	ld a, [hli]
	cp -1
	jr z, .not_late
	cp e
	jr nz, .room
	pop af
	add 4
	push af
.not_late
	pop af
.no_bar
	cp BOSS_RUN_FIELD
	ret c
	ld [wBossID], a
	ld a, [wOTPartyCount]
	dec a
	ld [wBossSlot], a
	farjp BossSetBars

.AceField:
; hl = the ace's party struct field bc. Keeps de.
	ld a, [wOTPartyCount]
	dec a
	ld hl, wOTPartyMon1
	add hl, bc
	ld bc, PARTYMON_STRUCT_LENGTH
	rst AddNTimes
	ret

.Item:
	push de
	call Mirage_StageBossType
	ld e, a
	ld hl, MirageBossTypeItems
.find
	ld a, [hli]
	cp -1
	jr z, .item_done
	cp e
	jr z, .found
	inc hl
	inc hl
	jr .find

.found
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call GetItemIDFromIndex
	push af
	ld bc, MON_ITEM
	call .AceField
	pop af
	ld [hl], a
.item_done
	pop de
	ret

.Charm:
	push de
	ld c, MirageAceCharms.End - MirageAceCharms
	call MirageRandomRange
	ld hl, MirageAceCharms
	call Gen_AddAToHL
	ld a, [hl]
	push af
	ld bc, MON_CHARM
	call .AceField
	pop af
	ld [hl], a
	pop de
	ret

.Mirror:
	push de
	ld a, [wPartyCount]
	ld c, a
	call MirageRandomRange
	ld e, a
	ld d, 0
	ld hl, wPartySpecies
	add hl, de
	ld a, [hl]
	cp EGG
	jr z, .mirror_done
	ld [wOTPartySpecies], a
	ld a, e
	ld hl, wPartyMon1
	ld bc, PARTYMON_STRUCT_LENGTH
	rst AddNTimes
	push de
	ld de, wOTPartyMon1
	ld bc, PARTYMON_STRUCT_LENGTH
	rst CopyBytes
	pop de
	xor a
	ld [wOTPartyMon1Status], a
	ld hl, wOTPartyMon1MaxHP
	ld a, [hli]
	ld [wOTPartyMon1HP], a
	ld a, [hl]
	ld [wOTPartyMon1HP + 1], a
	ld a, e
	ld hl, wPartyMonNicknames
	ld bc, MON_NAME_LENGTH
	rst AddNTimes
	ld de, wOTPartyMonNicknames
	ld bc, MON_NAME_LENGTH
	rst CopyBytes
.mirror_done
	pop de
	ret

Mirage_StopPartyDone:
; A stop trainer's party was read (STOP_LOADING_F, cleared here). At a stop with two
; trainers the other one's team joins it and the battle is a double battle. Then the held
; items: in the mid band the last Pokémon gets MirageStopTrainerItems' first, in the late
; band each Pokémon the one of its place.
	res STOP_LOADING_F, a
	call Mirage_WriteStage
	call Mirage_StopTeamSize
	push af
	call Mirage_StopTrimParty
	pop af
	push af
	call Mirage_StopTrainerCount
	dec a
	pop bc ; b = the team's size
	jr z, .items
	push bc
	ld hl, wStopTrainer
	call Mirage_ReadStage
	xor 1
	call Mirage_StopTrainerParty
	farcall ReadTrainerPartyAppend
	pop af
	add a
	call Mirage_StopTrimParty
	ld hl, wOtherTrainerType
	set TRAINERTYPE_DOUBLE_F, [hl]
.items
	call Mirage_StageRow
	ld bc, RUN_STAGE_ITEM_BAND
	add hl, bc
	ld a, [hl]
	assert BAND_EARLY == 0
	and a
	ret z
	cp BAND_LATE
	jr z, .late
	ld a, [wOTPartyCount]
	dec a
	ld c, 0
	jr .Give

.late
	ld a, [wOTPartyCount]
.late_loop
	dec a
	push af
	ld c, a
	call .Give
	pop af
	jr nz, .late_loop
	ret

.Give:
; party Pokémon a holds entry c of MirageStopTrainerItems
	push af
	ld a, c
	add a
	ld hl, MirageStopTrainerItems
	call Gen_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call GetItemIDFromIndex
	ld e, a
	pop af
	ld hl, wOTPartyMon1Item
	ld bc, PARTYMON_STRUCT_LENGTH
	rst AddNTimes
	ld [hl], e
	ret

MirageBattleStart::
; At the start of a single battle, once the leads are out: a run's boss's gimmicks that
; set the field up. BOSS_GIMMICK_HAZARDS_F: Stealth Rock on the player's side.
; BOSS_GIMMICK_SIDE_F, by its boss type: Ice, snow and Aurora Veil on its side; a type in
; MirageTrickRoomTypes, Trick Room; any other, and the Champion, a tailwind behind its
; side. The Champion's is Mew's meddling, with a text.
	call MirageRunActive
	ret nc
	ld hl, wRunBossDraws
	call Mirage_ReadStage
	and a
	ret z
	ld hl, wRunBossGimmick
	call Mirage_ReadStage
	ld d, a
	and 1 << BOSS_GIMMICK_HAZARDS_F | 1 << BOSS_GIMMICK_SIDE_F
	ret z
	call SetEnemyTurn
	ld hl, wStageNumber
	call Mirage_ReadStage
	call Mirage_IsChampion
	jr nz, .not_champion
	push de
	ld hl, .MeddlingText
	call BattleTextbox
	pop de
.not_champion
	bit BOSS_GIMMICK_HAZARDS_F, d
	jr z, .no_hazards
	push de
	xor a
	farcall ReadSideHazards
	set HAZARD_STEALTH_ROCK_F, a
	ld c, a
	xor a
	farcall WriteSideHazards
	ld hl, StealthRockText
	call StdBattleTextbox
	pop de
.no_hazards
	bit BOSS_GIMMICK_SIDE_F, d
	jr z, .done
	ld hl, wStageNumber
	call Mirage_ReadStage
	call Mirage_IsChampion
	jr z, .tailwind
	call Mirage_StageBossType
	cp ICE
	jr z, .veil
	ld e, a
	ld hl, MirageTrickRoomTypes
.room
	ld a, [hli]
	cp -1
	jr z, .tailwind
	cp e
	jr nz, .room
	ld a, TRICK_ROOM_TURNS
	ld [wTrickRoomCount], a
	ld hl, TrickRoomText
	jr .text

.tailwind
	ld a, [wTailwindCounts]
	and $f
	or TAILWIND_TURNS << 4
	ld [wTailwindCounts], a
	ld hl, TailwindEnemyText
	jr .text

.veil
	ld a, WEATHER_SNOW
	ld [wBattleWeather], a
	ld a, BOSS_WEATHER_TURNS
	ld [wWeatherCount], a
	ld hl, ItStartedToSnowText
	call StdBattleTextbox
	ld hl, wEnemyScreens
	set SCREENS_AURORA_VEIL, [hl]
	ld a, 5
	ld [wEnemyAuroraVeilCount], a
	ld hl, AuroraVeilEnemyText
.text
	call StdBattleTextbox
.done
	jmp SetPlayerTurn

.MeddlingText:
	text "Mew is meddling!"
	prompt

MirageStopList::
; a = a random list -> in a run, a stop trainers' list (STOP_FOREST to STOP_PEAK) becomes
; the one of the stage's band (STOP_<THEME>_MID, STOP_<THEME>_LATE). Keeps bc and de.
	assert STOP_PEAK - STOP_FOREST + 1 == NUM_STAGE_THEMES
	assert STOP_FOREST_MID == STOP_FOREST + NUM_STAGE_THEMES
	assert STOP_FOREST_LATE == STOP_FOREST_MID + NUM_STAGE_THEMES
	assert BAND_EARLY == 0 && BAND_MID == 1 && BAND_LATE == 2
	cp STOP_FOREST
	ret c
	cp STOP_PEAK + 1
	ret nc
	push bc
	push af
	call MirageRunActive
	jr nc, .same
	call Mirage_StageRow
	ld bc, RUN_STAGE_ITEM_BAND
	add hl, bc
	ld b, [hl]
	pop af
	inc b
.band
	dec b
	jr z, .done
	add NUM_STAGE_THEMES
	jr .band

.same
	pop af
.done
	pop bc
	ret

MirageBossDraw::
; For TrainerWildcardRandom: with a run's boss loaded (wRunBossDraws), carry and a = 0 to
; c - 1 from the BOSS stream; else no carry. Keeps bc, de and hl.
	push hl
	call MirageRunActive
	jr nc, .no
	ld hl, wRunBossDraws
	call Mirage_ReadStage
	and a
	jr z, .no
	pop hl
	call MirageRandomRange
	scf
	ret

.no
	pop hl
	and a
	ret

MirageStopTrainerWon::
; special: the talked-to stop trainer is beaten (a loss ends the run instead); at a stop
; with two trainers, both.
	ld hl, wStopTrainer
	call Mirage_ReadStage
	call Mirage_StopTrainerBit
	push bc
	call Mirage_StopTrainerCount
	pop bc
	dec a
	jr z, .got_bits
	ld b, 1 << STOP_TRAINER_1_BEATEN_F | 1 << STOP_TRAINER_2_BEATEN_F
.got_bits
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
	; with Veteran or Elite Few the party goes higher (MiragePartyLevelBonus): wBaseLevel
	; is the party's level until .Do is over
	push af
	farcall MiragePartyLevelBonus
	ld hl, wBaseLevel
	add [hl]
	cp MAX_LEVEL + 1
	jr c, .got_level
	ld a, MAX_LEVEL
.got_level
	ld [hl], a
	call .Do
	pop af
	ld [wBaseLevel], a
	ld [wCurPartyLevel], a
	ret

.Do:
	xor a
	ld hl, wRunBossDraws
	call Mirage_WriteStage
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
	ld b, SCGB_DIPLOMA ; (a layout with no VRAM bank 1 tiles)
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

Mirage_AimType:
; carry, and a = the type of the boss that picks aim at: the stage's, or once the player is
; at the boss's node (it's beaten) the next stage's. No carry if it has no type (the
; Champion) or isn't known yet (an endless run's next stage).
	ld hl, wStageNumber
	call Mirage_ReadStage
	ld c, a
	call Mirage_CurrentNode
	and $f0
	cp NODE_BOSS << 4
	ld a, c
	jr nz, .got_stage
	inc a
	cp NUM_BOSS_STAGES + 1
	ret nc
.got_stage
	call Mirage_IsChampion
	jr z, .none
	call Mirage_BossTypeOf
	scf
	ret

.none
	and a
	ret

Mirage_BeatsType:
; carry if type d is super effective against type e (the Mirror World pact counted).
; Keeps de.
	ld hl, TypeMatchups
.entry
	call .Byte
	cp -2
	ret nc ; (no carry)
	cp d
	jr nz, .skip_2
	call .Byte
	cp e
	jr nz, .skip_1
	call .Byte
	farcall MirageTypeMatchup
	cp SUPER_EFFECTIVE
	ccf
	ret

.skip_2
	inc hl
.skip_1
	inc hl
	jr .entry

.Byte:
	ld a, BANK(TypeMatchups)
	call GetFarByte
	inc hl
	ret

DEF BOSS_BEATER_TRIES EQU 96
DEF WILD_STRENGTH_TRIES EQU 16 ; draws for a wild PokÃ©mon that isn't too strong
DEF WILD_ANY_THEME_ODDS EQU 3

MirageBossBeaterMon:
; MirageWildSpawnMon.run, but the family is of any theme's pool and one of its types is
; super effective against the boss that picks aim at (Mirage_AimType). No carry if there's
; no such boss or BOSS_BEATER_TRIES draws found none.
	call Mirage_AimType
	ret nc
	ld b, BOSS_BEATER_TRIES
	ld c, a
.draw
	push bc
	call Mirage_SpawnRarity
	push de
	ld a, NUM_STAGE_THEMES
	call RandomRange
	pop de
	call Mirage_PoolMon
	pop bc
	push bc
	ld a, [wTempWildMonSpecies]
	ld [wCurSpecies], a
	call GetBaseData
	pop bc
	ld e, c
	ld a, [wBaseType1]
	ld d, a
	call Mirage_BeatsType
	jr c, .beats
	ld a, [wBaseType2]
	ld d, a
	call Mirage_BeatsType
	jr nc, .next
.beats
	push bc
	call Mirage_TooStrong
	pop bc
	ccf
	ret c
.next
	dec b
	jr nz, .draw
	and a
	ret

Mirage_StrengthRow:
; hl = the stage's MirageWildStrength row.
	ld hl, wStageNumber
	call Mirage_ReadStage
	dec a
	cp CHAMPION_STAGE - 1
	jr c, .got_row
	ld a, CHAMPION_STAGE - 1
.got_row
	add a
	ld c, a
	add a
	add c ; * 3 words
	ld hl, MirageWildStrength
	jmp Gen_AddAToHL

Mirage_BaseTotal:
; de = the base stat total of the species whose base data is loaded (GetBaseData).
	ld hl, wBaseStats
	ld de, 0
	ld b, NUM_STATS
.add
	ld a, [hli]
	add e
	ld e, a
	adc d
	sub e
	ld d, a
	dec b
	jr nz, .add
	ret

Mirage_BelowWord:
; carry if de is less than the word at hl; hl is past it.
	ld a, [hli]
	ld c, a
	ld a, e
	sub c
	ld a, [hli]
	ld c, a
	ld a, d
	sbc c
	ret

Mirage_TooStrong:
; carry if the species whose base data is loaded is above the stage's ceiling.
	call Mirage_BaseTotal
	dec de
	push de
	call Mirage_StrengthRow
	pop de
	call Mirage_BelowWord ; (total - 1 < ceiling: total <= ceiling)
	ccf
	ret

Mirage_SureBonuses:
; a = how many things the species whose base data is loaded is sure to come with when it
; joins at this stage: 0, 1 or 2, more the weaker it is.
	call Mirage_BaseTotal
	push de
	call Mirage_StrengthRow
	pop de
	inc hl
	inc hl ; past the ceiling
	call Mirage_BelowWord
	ld a, 0
	ret nc
	call Mirage_BelowWord
	ld a, 1
	ret nc
	inc a
	ret

MirageWildSpawnMon::
; ChooseWildSpawnMon in a run's stop map: carry, with wTempWildMonSpecies and
; wCurPartyLevel: a family of the stage theme's pool, one time in WILD_ANY_THEME_ODDS of
; any theme's (its rarity drawn by the stage's band), evolved along its level evolutions to
; fit the party's level (wBaseLevel), and not too strong for the stage. The same in a
; run's raid (a wild boss calling an ally), always of the stage's theme. No carry anywhere
; else.
	call Mirage_InStop
	jr c, .stop
	call MirageRunActive
	ret nc
	ld a, [wRaidFlags]
	and RAID_BATTLE
	ret z
	jr .theme

.stop
	ld a, WILD_ANY_THEME_ODDS
	call RandomRange
	and a
	jr z, .any
.theme
	ld b, FALSE
	jr .run
.any
	ld b, TRUE
.run
; b = TRUE: of any theme's pool
	ld a, [wCurSpecies]
	push af
	ld c, WILD_STRENGTH_TRIES
.draw
	push bc
	call Mirage_SpawnRarity
	pop bc
	push bc
	push de
	ld a, b
	and a
	jr z, .stage_theme
	ld a, NUM_STAGE_THEMES
	call RandomRange
	jr .got_theme
.stage_theme
	call Mirage_StageTheme
.got_theme
	pop de
	call Mirage_PoolMon
	ld a, [wTempWildMonSpecies]
	ld [wCurSpecies], a
	call GetBaseData
	call Mirage_TooStrong
	pop bc
	jr nc, .got_mon
	dec c
	jr nz, .draw
.got_mon
	pop af
	ld [wCurSpecies], a
	scf
	ret

Mirage_SpawnRarity:
; d = the stage's band, e = a rarity drawn by its odds (0 common, 1 uncommon, 2 rare);
; wCurPartyLevel = the party's level (wBaseLevel).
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
	ret c
	inc hl
	inc e ; uncommon
	cp [hl]
	ret c
	inc e ; rare
	ret

Mirage_PoolMon:
; wTempWildMonSpecies = a family of theme a's wild pool, of rarity e (0 common, 1 uncommon,
; 2 rare; from band d's BAND_MID on the rare ones include the late rares), evolved along its
; level evolutions to fit [wCurPartyLevel]. Carry.
	push de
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
; A wild Pokémon is caught: a run's stop has its one catch (with Second Net: the first of
; its two, then the second).
	call Mirage_InStop
	ret nc
	ld hl, wStopState
	call Mirage_ReadStage
	ld b, a
	ld a, RUNBOON_SECOND_NET
	call CheckRunBoon
	ld a, b
	jr z, .last
	bit STOP_CAUGHT_ONCE_F, a
	jr nz, .last
	set STOP_CAUGHT_ONCE_F, a
	jmp Mirage_WriteStage
.last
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
	call Mirage_IsChampion
	ld b, a
	ld a, STAGE_THEME_MEADOW
	ret z
	ld a, b
	call Mirage_BossTypeOf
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
; one an equal part of the way to the next stage's level, which it has once the last
; column of stops is behind it (the stage's last column is its boss). The Champion's
; stage stays at its level.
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
	farcall MirageEndlessLevel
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
	ld a, STAGE_COLUMNS - 1
	sub c
	ld c, a ; the stage's columns of stops
	cp b
	jr nc, .got_behind
	ld b, c ; (the boss's column)
.got_behind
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
Mirage_RowOfStage:
; hl = the RunShape row of stage a: in an endless run past the boss stages, one of the
; three rows after the table, by the stage's number. Keeps de.
	cp CHAMPION_STAGE
	jr c, .row
	call Mirage_IsChampion
	jr z, .row
.thirds
	sub 3
	jr nc, .thirds
	add 3 + NUM_RUN_STAGES + 1
.row
	dec a
	ld hl, RunShape
	ld bc, RUN_STAGE_LENGTH
	rst AddNTimes
	ret

Mirage_IsChampion:
; z if stage a is the Champion's: CHAMPION_STAGE of a run that isn't endless. Keeps a, bc,
; de and hl.
	cp CHAMPION_STAGE
	ret nz
	push hl
	push bc
	ld b, a
	ld hl, wRunFlags
	call Mirage_ReadRun
	bit RUN_ENDLESS_F, a
	ld a, b
	pop bc
	pop hl
	ret

Mirage_BossTypeOf:
; a = the boss type of stage a: one of the run's (wRunBossTypes) or, for the stage built in
; an endless run past them, wStageBossType.
	cp NUM_BOSS_STAGES + 1
	ld hl, wStageBossType
	jr nc, .read
	dec a
	ld hl, wRunBossTypes
	call Gen_AddAToHL
.read
	jmp Mirage_ReadStage

DEF STOP_TRAINERS_KEY EQU $50 ; the NODE stream's extra key byte: a stop's trainer classes
DEF TRIAL_KEY EQU $51 ; Mew's trial's team

Mirage_StopTrainerClass:
; Stop trainer a (0 or 1): c = its class, d = its first party's ID, a = its sprite. The
; stop's two trainers are two different ones of the stage theme's STOP_THEME_TRAINERS
; (MirageStopTrainers), drawn from the NODE stream.
	push af
	call Mirage_CurrentNode
	ld d, e
	ld e, STOP_TRAINERS_KEY
	ld hl, wStageNumber
	call Mirage_ReadStage
	ld c, a
	ld b, RUN_STREAM_NODE
	call MirageSeedStream
	ld c, STOP_THEME_TRAINERS
	call MirageRandomRange
	ld b, a ; the first trainer
	pop af
	and a
	jr z, .got_trainer
	; the second: one of the others
	ld c, STOP_THEME_TRAINERS - 1
	call MirageRandomRange
	inc a
	add b
	cp STOP_THEME_TRAINERS
	jr c, .wrapped
	sub STOP_THEME_TRAINERS
.wrapped
	ld b, a
.got_trainer
	push bc
	call Mirage_StageTheme
	ld c, a
	add a
	add c
	add a
	add a ; * STOP_THEME_TRAINERS * 3 bytes
	assert STOP_THEME_TRAINERS == 4
	ld hl, MirageStopTrainers
	call Gen_AddAToHL
	pop bc
	ld a, b
	add a
	add b
	call Gen_AddAToHL
	ld a, [hli]
	ld c, a
	ld a, [hli]
	ld d, a
	ld a, [hl]
	ret

Mirage_StopTrainerCount:
; a = how many trainers a trainer stop has: 1, or 2 at a pair node (a TRAINER_PAIR_*
; param; not in Mew's trial).
	ld hl, wStopState
	call Mirage_ReadStage
	bit STOP_TRIAL_F, a
	jr nz, .one
	call Mirage_CurrentNode
	and $f
	assert TRAINER_SINGLE == 0
	jr z, .one
	ld a, 2
	ret
.one
	ld a, 1
	ret

MiragePairPick::
; special: after a stop's trainers are beaten: wScriptVar = MirageItemPick's kind for a
; pair node's pick (a charm or an ability), or FALSE at another trainer node.
	call Mirage_StopTrainerCount
	dec a
	jr z, .got
	call Mirage_CurrentNode
	and $f
	cp TRAINER_PAIR_CHARM
	ld a, 8 + ITEM_THEME_CHARM
	jr z, .got
	ld a, 8 + ITEM_THEME_ABILITY
.got
	ld [wScriptVar], a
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
INCLUDE "game/data/run/bosses.asm"
INCLUDE "game/data/run/boss_sprites.asm"
INCLUDE "game/data/run/boss_gimmicks.asm"
INCLUDE "game/data/run/wild_bosses.asm"
INCLUDE "game/data/run/stage_bosses.asm"
