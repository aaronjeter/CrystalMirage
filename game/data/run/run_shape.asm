; Crystal Mirage's run shape: one row per stage, then the item theme weights per band.
; Tuned at the proof of concept (roguelike-m2.md §2).

MACRO run_stage
; level (at the stage's start; the party gains an equal part of the way to the next stage's
; level with each column of nodes, Mirage_NodeLevel), lanes min, lanes max, node weights (wild, trainer, item, event, Center),
; item band, boss tier, boss team size, wild boss side nodes min, max, the boss's kind
; (RUN_BOSS_*), a boss Pokémon's raid rank (0 to NUM_RAID_RANKS; 0: BOSS_STAGE_RAID*)
	db \1, \2, \3
	db \4, \5, \6, \7, \8
	assert \4 + \5 + \6 + \7 + \8 == 100 || \4 + \5 + \6 + \7 + \8 == 0, "node weights must add to 100"
	shift 8
	db \1, \2, \3, \4, \5
	assert \4 <= \5, "side nodes: min > max"
	db \6, \7
	assert \7 <= NUM_RAID_RANKS, "a raid's rank is 0 to {d:NUM_RAID_RANKS}"
ENDM

RunShape::
	table_width RUN_STAGE_LENGTH
	;         lvl lanes  wild trn item evt ctr  items       boss        team sides  boss kind         rank
	run_stage RUN_START_LEVEL, 2, 3,  15, 60, 15, 10,  0,  BAND_EARLY, TIER_EARLY, 4,   0, 0,  RUN_BOSS_RAID,    0 ; 1
	run_stage 26, 2, 3,  15, 60, 15, 10,  0,  BAND_EARLY, TIER_EARLY, 4,   0, 0,  RUN_BOSS_RAID,    1 ; 2
	run_stage 32, 2, 3,  15, 60, 15, 10,  0,  BAND_EARLY, TIER_EARLY, 4,   1, 2,  RUN_BOSS_TRAINER, 0 ; 3
	run_stage 38, 2, 3,  15, 60, 15, 10,  0,  BAND_MID,   TIER_MID,   5,   1, 2,  RUN_BOSS_RAID,    2 ; 4
	run_stage 44, 2, 3,  15, 60, 15, 10,  0,  BAND_MID,   TIER_MID,   5,   1, 2,  RUN_BOSS_RAID,    2 ; 5
	run_stage 50, 2, 3,  15, 60, 15, 10,  0,  BAND_MID,   TIER_MID,   5,   1, 2,  RUN_BOSS_TRAINER, 0 ; 6
	run_stage 56, 2, 3,  15, 60, 15, 10,  0,  BAND_LATE,  TIER_LATE,  6,   1, 2,  RUN_BOSS_RAID,    3 ; 7
	run_stage 62, 2, 3,  15, 60, 15, 10,  0,  BAND_LATE,  TIER_LATE,  6,   1, 2,  RUN_BOSS_RAID,    3 ; 8
	run_stage 68, 0, 0,   0,  0,  0,  0,  0,  BAND_LATE,  TIER_CHAMP, 6,   0, 0,  RUN_BOSS_TRAINER, 0 ; the Champion (ENDLESS_BASE_LEVEL)
	assert_table_length NUM_RUN_STAGES
; an endless run past stage NUM_BOSS_STAGES (Mirage_RowOfStage): the row of a stage whose
; number is a multiple of 3, of one more, of two more. Their levels aren't read: the
; party is one level higher each stage (MirageEndlessLevel).
	run_stage 62, 2, 3,  15, 60, 15, 10,  0,  BAND_LATE,  TIER_LATE,  6,   1, 2,  RUN_BOSS_TRAINER, 0
	run_stage 62, 2, 3,  15, 60, 15, 10,  0,  BAND_LATE,  TIER_LATE,  6,   1, 2,  RUN_BOSS_RAID,    3
	run_stage 62, 2, 3,  15, 60, 15, 10,  0,  BAND_LATE,  TIER_LATE,  6,   1, 2,  RUN_BOSS_RAID,    3

MACRO item_band
; weights: Recovery, Evolution, Power, Utility, Moves, Charm, Ability, Trickster's cache
	db \1, \2, \3, \4, \5, \6, \7, \8
	assert \1 + \2 + \3 + \4 + \5 + \6 + \7 + \8 == 100, "item theme weights must add to 100"
ENDM

ItemThemeWeights::
	table_width NUM_ITEM_THEMES
	;         rec evo pow utl mov chm abl trk
	item_band  15,  0, 10, 15, 18, 18, 18,  6 ; BAND_EARLY
	item_band  12,  0, 18, 12, 15, 18, 19,  6 ; BAND_MID
	item_band  12,  0, 20, 10, 14, 18, 20,  6 ; BAND_LATE
	assert_table_length NUM_ITEM_BANDS
