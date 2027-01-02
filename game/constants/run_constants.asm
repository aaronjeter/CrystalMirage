; Crystal Mirage's saved run state and meta data (game/save_wram_2.asm, the save extension).
; The stage map, its offers and the boss rolls are rebuilt from the run seed, not saved.

; wRunFlags bits
	const_def
	const RUN_ACTIVE_F       ; a run is in progress
	const RUN_CLASSIC_F      ; classic mode (else casual)
	const RUN_BOOSTS_OFF_F   ; hub boosts turned off for this run
	const RUN_DRAGONS_PATH_F ; the Dragon's Path
	const RUN_LEGEND_START_F ; a legendary start
	const RUN_ENDLESS_F      ; endless mode
	const RUN_MORE_WILD_BOSSES_F ; set at the run's start once a wild boss was ever beaten: MORE_WILD_BOSSES more side nodes a stage
	const RUN_BIG_POOL_F     ; set at the run's start with that boost: item picks draw from one band on BIG_POOL_PERCENT times in 100

; wRunExtras: one entry per Pokémon that has extras (its MON_FLAGS holds the entry's index, 1-26)
DEF NUM_RUN_EXTRAS EQU PARTY_LENGTH + 20 ; the party and the run box
	rsreset
DEF RUN_EXTRA_ABILITY_1 rb ; an ability ID
DEF RUN_EXTRA_ABILITY_2 rb ; an ability ID
DEF RUN_EXTRA_CHARM     rb ; a charm index (the first charm is in the party struct)
DEF RUN_EXTRA_LENGTH EQU _RS
DEF RUN_EXTRA_USED_F EQU 7 ; in RUN_EXTRA_CHARM: the entry is a Pokémon's

; wCharmsOwned: charm indexes, then their 2-bit levels (4 a byte)
DEF MAX_CHARMS_OWNED EQU 16
DEF CHARMS_OWNED_LENGTH EQU MAX_CHARMS_OWNED + MAX_CHARMS_OWNED / 4

; wPactFlags bits
	const_def
	const PACT_USED_F      ; the pact was taken this run
	const HOURGLASS_USED_F ; the Hourglass was used this stage

; meta data
DEF MILESTONE_BYTES EQU 8 ; wMilestones: a bit per milestone
DEF META_COUNTER_BYTES EQU 12 ; wMetaCounters: run counters (runs, wins, best stage...), laid out at M8
DEF CHAMPION_STARTER_BYTES EQU 4 ; wChampionStarters
DEF FAVOURITE_BYTES EQU 4 ; wFavourites

; the run's stages (game/data/run/run_shape.asm): 8 bosses, then the Champion
DEF NUM_BOSS_STAGES EQU 8
DEF CHAMPION_STAGE EQU NUM_BOSS_STAGES + 1
DEF NUM_RUN_STAGES EQU CHAMPION_STAGE
DEF FINALE_WINS EQU 3 ; from this Champion win on, Celebi offers the finale after the Champion
DEF FINALE_CELEBI_LEVEL EQU 72
DEF FINALE_MEW_LEVEL EQU 74
DEF ENDLESS_GIMMICK_STAGE EQU 13 ; from this stage an endless run's trainer bosses have one more gimmick
DEF ENDLESS_BASE_LEVEL EQU 68 ; the party's level at the last boss stage's end (RunShape: the Champion's stage): an endless run's stages after it are one level higher each

; seeded RNG streams (engine/events/mirage_rng.asm, MirageSeedStream's b)
	const_def 1
	const RUN_STREAM_RUN    ; the run's rolls: boss types, the pact's stage, the Champion
	const RUN_STREAM_MAP    ; a stage's map
	const RUN_STREAM_NODE   ; a node's own rolls (offers, trainers, wild species)
	const RUN_STREAM_REROLL ; a rerolled offer
	const RUN_STREAM_BOSS   ; a boss's team and gimmick

; a boss's gimmicks (wRunBossGimmick's bits; game/data/run/boss_gimmicks.asm)
	const_def
; the early list
	const BOSS_GIMMICK_ITEM_F    ; its ace holds its type's item
	const BOSS_GIMMICK_BAR_F     ; its ace has an extra bar
	const BOSS_GIMMICK_FIELD_F   ; its ace brings its types' weather or terrain
; the mid list
	const BOSS_GIMMICK_STATS_F   ; its ace comes in with raised stats
	const BOSS_GIMMICK_MIRROR_F  ; its first Pokémon is a copy of one of the player's
	const BOSS_GIMMICK_HAZARDS_F ; Stealth Rock on the player's side from the start
	const BOSS_GIMMICK_SIDE_F    ; from the start: a tailwind, Trick Room or snow and Aurora Veil, by its type
	const BOSS_GIMMICK_CHARM_F   ; its ace wears a charm
DEF NUM_EARLY_GIMMICKS EQU BOSS_GIMMICK_FIELD_F + 1
DEF NUM_MID_GIMMICKS   EQU BOSS_GIMMICK_CHARM_F + 1 - NUM_EARLY_GIMMICKS

; node types (a node byte's high nibble)
	const_def
	const NODE_NONE
	const NODE_WILD
	const NODE_TRAINER
	const NODE_ITEM
	const NODE_EVENT
	const NODE_CENTER
	const NODE_WILD_BOSS
	const NODE_BOSS
	const NODE_PACT
	const NODE_PICK ; a pick of one of three Pokémon (no stop)
DEF NUM_NODE_TYPES EQU const_value

; item themes (an item node's param)
	const_def
	const ITEM_THEME_RECOVERY
	const ITEM_THEME_EVOLUTION
	const ITEM_THEME_POWER
	const ITEM_THEME_UTILITY
	const ITEM_THEME_MOVES
	const ITEM_THEME_CHARM
	const ITEM_THEME_ABILITY
	const ITEM_THEME_TRICKSTER
DEF NUM_ITEM_THEMES EQU const_value

; item pick pools (MirageItemPools in game/data/run/item_pools.asm)
	const_def
	const MIRAGE_POOL_RECOVERY
	const MIRAGE_POOL_POWER
	const MIRAGE_POOL_UTILITY
	const MIRAGE_POOL_EVOLUTION
	const MIRAGE_POOL_TRICKSTER
	const MIRAGE_POOL_RECOVERY_PP      ; a Recovery node's item for PP or status
	const MIRAGE_POOL_RECOVERY_PREMIUM ; its premium item
DEF MIRAGE_MEGA_SLOT EQU $ffff ; a pool entry: a Mega stone someone can use, from MEGA_PICK_STAGE
DEF MIRAGE_BOOSTER_SLOT EQU $fffe ; a pool entry: the item that boosts a type of a party Pokémon
DEF MIRAGE_EVOLUTION_SLOT EQU $fffd ; a pool entry: an item a party Pokémon evolves with
DEF MIRAGE_REST_SLOT EQU $fffc ; a Recovery node's rest, among its drawn items
DEF MEGA_PICK_STAGE EQU 5
DEF MIRAGE_PICK_TAUGHT EQU $fe ; MirageItemPick's wScriptVar: a Moves pick's move was taught
DEF MIRAGE_PICK_CHARM   EQU $fd ; a charm was picked (wGivePick), now owned
DEF MIRAGE_PICK_ABILITY EQU $fc ; an ability was picked (wGivePick), not given yet
DEF MIRAGE_PICK_RESTED EQU $fa ; the rest was picked: the party is healed
DEF REST_HEAL_PERCENT EQU 40 ; of their maximum HP, to the standing Pokémon

; event kinds (an event node's param)
	const_def
	const EVENTKIND_TUTOR
	const EVENTKIND_EGG
	const EVENTKIND_GAMBLE
	const EVENTKIND_TRIAL
	const EVENTKIND_REST
DEF NUM_EVENTKINDS EQU const_value

; stage themes (from the stage's boss type)
	const_def
	const STAGE_THEME_FOREST
	const STAGE_THEME_MEADOW
	const STAGE_THEME_COAST
	const STAGE_THEME_CAVE
	const STAGE_THEME_VOLCANO
	const STAGE_THEME_SNOWFIELD
	const STAGE_THEME_RUINS
	const STAGE_THEME_PEAK
DEF NUM_STAGE_THEMES EQU const_value

; item theme weight bands (run_shape.asm's item_band rows)
	const_def
	const BAND_EARLY
	const BAND_MID
	const BAND_LATE
DEF NUM_ITEM_BANDS EQU const_value

; boss type tiers (game/data/run/boss_types.asm)
	const_def
	const TIER_EARLY
	const TIER_MID
	const TIER_LATE
	const TIER_CHAMP
DEF NUM_BOSS_TIERS EQU const_value

DEF NUM_CHAMPIONS EQU 6 ; Lance, Agatha, Steven, Red, Green, Wally
DEF PACT_FIRST_STAGE EQU 2
DEF PACT_LAST_STAGE EQU 5

; run_shape.asm's rows
DEF NUM_NODE_WEIGHTS EQU 5 ; wild, trainer, item, event, Center
	rsreset
DEF RUN_STAGE_LEVEL      rb
DEF RUN_STAGE_LANES_MIN  rb
DEF RUN_STAGE_LANES_MAX  rb
DEF RUN_STAGE_WEIGHTS    rb NUM_NODE_WEIGHTS
DEF RUN_STAGE_ITEM_BAND  rb
DEF RUN_STAGE_BOSS_TIER  rb
DEF RUN_STAGE_TEAM_SIZE  rb
DEF RUN_STAGE_SIDES_MIN  rb
DEF RUN_STAGE_SIDES_MAX  rb
DEF RUN_STAGE_BOSS_KIND  rb
DEF RUN_STAGE_RAID_RANK  rb
DEF RUN_STAGE_LENGTH EQU _RS

; RUN_STAGE_BOSS_KIND: what the stage's boss is
	const_def
	const RUN_BOSS_TRAINER ; one of Mew's illusions (MirageBosses)
	const RUN_BOSS_RAID    ; a boss Pokémon (MirageStageBosses), fought as a raid

; wRunNode: where the player is on the stage map (engine/events/mirage_nodes.asm)
; every Pokémon's stats are worked out as with MAX_EV in each stat (CalcMonStatC): there's
; no EV training in a run
DEF STATS_AT_MAX_EVS EQU TRUE

DEF MIRAGE_BOX_NO_ROOM EQU $ff ; MirageOpenBox's wPickCount: the Pack had no room

DEF STAGE_COLUMNS EQU 7 ; wStageNodes: the columns of a stage's map (the node map's rows), the boss in the last
DEF STAGE_SLOTS EQU 4   ; the node slots of a column

DEF RUN_NODE_COLUMN_MASK EQU %00000111
DEF RUN_NODE_SLOT_SHIFT EQU 3 ; the slot in bits 3-4
DEF RUN_NODE_AT_F EQU 7 ; at a node (else at the stage's start)
; wRunStageDone: the stage's trail, the slot taken in each column (2 bits a column)

; MirageNodeMap's wScriptVar besides a node type
DEF RUNMENU_INFO EQU $10
DEF RUNMENU_SKIP EQU $11 ; a node was taken with a Skip Ticket

; wMetaCounters
DEF META_WINS_CASUAL EQU 0 ; Champion wins, up to 255
DEF META_WINS_CLASSIC EQU 1
DEF META_RUNS_STARTED EQU 2 ; two bytes (big-endian), up to 65535
DEF META_RUNS_FINISHED EQU 4 ; runs won, lost or given up; two bytes (big-endian)
DEF META_BEST_STAGE EQU 6 ; the highest stage reached (the Champion's: CHAMPION_STAGE)
DEF META_ENDLESS_BEST EQU 7 ; the highest stage reached in an endless run
DEF META_WILD_BOSSES EQU 8 ; wild bosses beaten, up to 255
	assert META_WILD_BOSSES < META_COUNTER_BYTES

; wMilestones: a bit per milestone reached (engine/events/mirage_meta.asm)
	const_def
	const MILESTONE_FIRST_RUN      ; a run finished (won, lost or given up)
	const MILESTONE_STAGE_5        ; stage 5 reached
	const MILESTONE_WILD_BOSS      ; a wild boss beaten
	const MILESTONE_CHAMPION       ; the Champion beaten
	const MILESTONE_THREE_STARTERS ; Champion wins with CHAMPION_STARTERS_MARK different starters (a run's first starter pick)
	const MILESTONE_CLASSIC_WIN    ; the Champion beaten in classic mode
	const MILESTONE_THREE_WINS     ; three Champion wins
	const MILESTONE_FINALE         ; Mew and Celebi beaten (not awarded yet)
	const MILESTONE_DRAGONS_PATH   ; the Champion beaten on the Dragon's Path
	const MILESTONE_ENDLESS_1      ; ENDLESS_MARK_1 reached in an endless run
	const MILESTONE_ENDLESS_2      ; ENDLESS_MARK_2
DEF NUM_MILESTONES EQU const_value
DEF NO_MILESTONE EQU -1
DEF MILESTONE_TOLD_BYTE EQU MILESTONE_BYTES / 2 ; from this byte: a bit per milestone Celebi has told the player about
	assert NUM_MILESTONES <= MILESTONE_TOLD_BYTE * 8
DEF CHAMPION_STARTERS_MARK EQU 3
DEF ENDLESS_MARK_1 EQU 15
DEF ENDLESS_MARK_2 EQU 25

; the trial rank (engine/events/mirage_rank.asm; the ladder: game/constants/trial_ranks.asm)
; the points a run earns
DEF TRIAL_POINTS_BOSS EQU 1 ; a stage's boss beaten, the Champion too
DEF TRIAL_POINTS_WILD_BOSS EQU 1
DEF TRIAL_POINTS_CHAMPION EQU 3 ; more for the win
DEF TRIAL_POINTS_FINALE EQU 2
DEF TRIAL_POINTS_PAST_WIN EQU 12 ; a Champion win from before points were counted
; what a rank opens (game/data/run/rank_locks.asm): kinds of things, by
	const_def
	const LOCK_CHARM      ; CHARM_*: never offered before it
	const LOCK_ABILITY    ; ABILITY_*: an extra ability
	const LOCK_ITEM       ; an item of the pools
	const LOCK_PACT       ; RUNPACT_*
	const LOCK_EVENT      ; EVENTKIND_*
	const LOCK_THEME      ; ITEM_THEME_*: an item node's theme
	const LOCK_LEGENDS    ; 0: legendary wild bosses
DEF FIRST_START_LOCK EQU const_value ; from here on by the rank now, not the one the run started at
	const LOCK_START      ; START_PERK_*
	const LOCK_START_BOON ; RUNBOON_*: a starting boon
	const LOCK_HUB        ; HUB_*: a change of the hub shore
; what a run starts with
	const_def
	const START_PERK_BOON   ; a starting boon, one of START_BOON_OFFERS
	const START_PERK_ITEM   ; a Utility item, one of three
	const START_PERK_TOKEN  ; a Reroll Token
	const START_PERK_CHARMS ; the starting charm is one of START_CHARM_OFFERS
	const START_PERK_BOONS  ; the starting boon is one of MORE_START_BOON_OFFERS
DEF START_CHARM_OFFERS EQU 5
DEF MORE_START_BOON_OFFERS EQU 3
DEF START_CHARM_PICK EQU 5 ; MirageItemPick's wScriptVar for the starting charm
; what the hub shore gains (game/data/run/hub_changes.asm has the blocks)
	const_def
	const HUB_MEW       ; Mew stands by Celebi
	const HUB_TIDE_POOL
	const HUB_SHRINE
	const HUB_GROVE
	const HUB_TENT      ; the player's look and outfit color
	const HUB_INLAND    ; the stairs to the clearing
	const HUB_PLAZA     ; the statues in it
	const HUB_BLOOM
DEF HUB_ARRIVAL_X EQU 19 ; where the player comes back to, before Celebi
DEF HUB_ARRIVAL_Y EQU 19
DEF NUM_HUB_STATUE_BLOCKS EQU 4
DEF NUM_HUB_RESIDENTS EQU 4 ; Pokémon of the last winning team on the shore
; the rank's meter on the shrine's page
DEF RANK_METER_TILE EQU $30
DEF NUM_RANK_METER_TILES EQU 11
DEF RANK_METER_PIXELS EQU 128

; a Pokémon that joins a run with a charm or an extra ability (MirageRollJoinBonus)
DEF JOIN_BONUS_PERCENT EQU 40 ; how often one offered at a Pokémon pick node has one
DEF CATCH_BONUS_PERCENT EQU 35 ; how often a wild Pokémon caught has one
DEF JOIN_BONUS_TRIES EQU 16 ; draws for a charm that can be given

DEF NUM_RUN_STARTERS EQU 1 ; wRunStarters: a run's starter picks
; MirageStarters' parts (game/data/run/starters.asm)
DEF NUM_BASE_STARTERS   EQU 24
DEF NUM_FIRST_VARIANTS  EQU 3 ; offered after MILESTONE_CHAMPION
DEF NUM_SECOND_VARIANTS EQU 4 ; offered after MILESTONE_THREE_STARTERS
DEF NUM_POOL_STARTERS   EQU NUM_BASE_STARTERS + NUM_FIRST_VARIANTS + NUM_SECOND_VARIANTS
	assert NUM_POOL_STARTERS <= CHAMPION_STARTER_BYTES * 8
	assert NUM_POOL_STARTERS <= FAVOURITE_BYTES * 8
DEF FIRST_DRAGON_STARTER EQU NUM_POOL_STARTERS ; the Dragon's Path's
DEF NUM_DRAGON_STARTERS  EQU 4
DEF FIRST_LEGEND_STARTER EQU FIRST_DRAGON_STARTER + NUM_DRAGON_STARTERS ; a legendary start's
DEF NUM_LEGEND_STARTERS  EQU 11
DEF LEGEND_START_LEVELS  EQU 2 ; a legendary start: the bosses' levels are this much higher
DEF RUN_START_LEVEL EQU 20 ; stage 1's level (RunShape), the starters'

; wBoardFlags: Mew's challenge board, kept between runs
	const_def
	const BOARD_BOOSTS_OFF_F ; runs start without the boosts (RUN_BOOSTS_OFF_F)
	const BOARD_DRAGONS_PATH_F ; runs start on the Dragon's Path (RUN_DRAGONS_PATH_F; after MILESTONE_CLASSIC_WIN)
	const BOARD_LEGEND_START_F ; runs start with a legendary Pokémon (RUN_LEGEND_START_F; after MILESTONE_FINALE)
	const BOARD_PAST_RUNS_F ; (not a switch) the runs from before the trial points have theirs
	const BOARD_ALL_OPEN_F ; (for tests) a run's pools have everything in them, whatever the rank

; the boosts and unlocks a run takes from the milestones at its start (MirageMetaRunStarted)
DEF MORE_WILD_BOSSES EQU 1
DEF BIG_POOL_PERCENT EQU 25

; a stop (engine/events/mirage_stops.asm): wStopState bits
	const_def
	const STOP_TRAINER_1_BEATEN_F ; the stop's first trainer is beaten
	const STOP_TRAINER_2_BEATEN_F ; its second trainer is beaten
	const STOP_CAUGHT_F           ; a Pokémon was caught here (one catch a stop)
	const STOP_LOADING_F          ; a stop trainer is loaded: the next party read is theirs (MirageBossPartyDone)
	const STOP_EVENT_DONE_F       ; the stop's event is done (engine/events/mirage_events.asm)
	const STOP_TRIAL_F            ; Mew's trial: the stop trainer fights alone with TRIAL_TEAM Pokémon
	const STOP_CAUGHT_ONCE_F      ; with Second Net: the first of the stop's two catches is made

; a trainer node's param
	const_def
	const TRAINER_SINGLE
	const TRAINER_PAIR_CHARM   ; two trainers, who fight together; the pick after is a charm
	const TRAINER_PAIR_ABILITY ; the same with an ability
DEF TRAINER_PAIR_ODDS EQU 12 ; 2 trainer nodes in this many are pairs, one of each kind
DEF RUN_BOX EQU 1 ; the PC box of a run's Pokémon
DEF RUN_FALLEN_BOX EQU 2 ; a classic run's fallen Pokémon (engine/events/mirage_fallen.asm)
; a stop trainer's Pokémon (one fewer each at a pair node; 1 in the run's first battle)
DEF STOP_TEAM_EARLY EQU 2
DEF STOP_TEAM_LATE  EQU 3
DEF STOP_TEAM_LATE_STAGE EQU 5 ; the first stage with STOP_TEAM_LATE

; a stop map's objects whose sprites MirageStopSetup sets (wVariableSprites)
DEF SPRITE_STOP_TRAINER_1 EQU SPRITE_FUCHSIA_GYM_1
DEF SPRITE_STOP_TRAINER_2 EQU SPRITE_FUCHSIA_GYM_2
DEF SPRITE_STOP_NPC EQU SPRITE_FUCHSIA_GYM_3
