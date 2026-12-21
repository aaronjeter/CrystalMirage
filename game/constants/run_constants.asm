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
	const RUN_FLAGS_SPARE_6_F
	const RUN_FLAGS_SPARE_7_F

; wRunExtras: one entry per Pokémon that has extras (its MON_FLAGS holds the entry's index, 1-26)
DEF NUM_RUN_EXTRAS EQU PARTY_LENGTH + 20 ; the party and the run box
	rsreset
DEF RUN_EXTRA_ABILITY_1 rb ; an ability ID
DEF RUN_EXTRA_ABILITY_2 rb ; an ability ID
DEF RUN_EXTRA_CHARM     rb ; a charm index (the first charm is in the party struct)
DEF RUN_EXTRA_LENGTH EQU _RS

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
