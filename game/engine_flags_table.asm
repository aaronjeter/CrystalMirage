MACRO engine_flag
; location, bit
; (all locations are in WRAM bank 1)
	dwb \1 + (\2 / 8), 1 << (\2 % 8)
ENDM

EngineFlags:
; entries correspond to ENGINE_* constants
	table_width 3

	; pokegear
	engine_flag wPokegearFlags, POKEGEAR_RADIO_CARD_F
	engine_flag wPokegearFlags, POKEGEAR_MAP_CARD_F
	engine_flag wPokegearFlags, POKEGEAR_PHONE_CARD_F
	engine_flag wPokegearFlags, POKEGEAR_EXPN_CARD_F
	engine_flag wPokegearFlags, POKEGEAR_OBTAINED_F

	; day-care
	engine_flag wDayCareMan, DAYCAREMAN_HAS_EGG_F
	engine_flag wDayCareMan, DAYCAREMAN_HAS_MON_F
	engine_flag wDayCareLady, DAYCARELADY_HAS_MON_F

	engine_flag wMomSavingMoney, MOM_SAVING_SOME_MONEY_F
	engine_flag wMomSavingMoney, MOM_ACTIVE_F

	engine_flag wUnusedTwoDayTimerOn, 0 ; unused, possibly related to a 2-day timer

	engine_flag wStatusFlags, STATUSFLAGS_POKEDEX_F
	engine_flag wStatusFlags, STATUSFLAGS_UNOWN_DEX_F
	engine_flag wStatusFlags, STATUSFLAGS_ROCKET_SIGNAL_F
	engine_flag wStatusFlags, STATUSFLAGS_HALL_OF_FAME_F
	engine_flag wStatusFlags, STATUSFLAGS_MAIN_MENU_MOBILE_CHOICES_F

	engine_flag wStatusFlags2, STATUSFLAGS2_BUG_CONTEST_TIMER_F
	engine_flag wStatusFlags2, STATUSFLAGS2_SAFARI_GAME_F
	engine_flag wStatusFlags2, STATUSFLAGS2_ROCKETS_IN_RADIO_TOWER_F
	engine_flag wStatusFlags2, STATUSFLAGS2_BIKE_SHOP_CALL_F
	engine_flag wStatusFlags2, STATUSFLAGS2_UNUSED_5_F
	engine_flag wStatusFlags2, STATUSFLAGS2_REACHED_GOLDENROD_F
	engine_flag wStatusFlags2, STATUSFLAGS2_ROCKETS_IN_MAHOGANY_F

	engine_flag wBikeFlags, BIKEFLAGS_STRENGTH_ACTIVE_F
	engine_flag wBikeFlags, BIKEFLAGS_ALWAYS_ON_BIKE_F
	engine_flag wBikeFlags, BIKEFLAGS_DOWNHILL_F

	engine_flag wJohtoBadges, ZEPHYRBADGE
	engine_flag wJohtoBadges, HIVEBADGE
	engine_flag wJohtoBadges, PLAINBADGE
	engine_flag wJohtoBadges, FOGBADGE
	engine_flag wJohtoBadges, MINERALBADGE
	engine_flag wJohtoBadges, STORMBADGE
	engine_flag wJohtoBadges, GLACIERBADGE
	engine_flag wJohtoBadges, RISINGBADGE

	engine_flag wKantoBadges, BOULDERBADGE
	engine_flag wKantoBadges, CASCADEBADGE
	engine_flag wKantoBadges, THUNDERBADGE
	engine_flag wKantoBadges, RAINBOWBADGE
	engine_flag wKantoBadges, SOULBADGE
	engine_flag wKantoBadges, MARSHBADGE
	engine_flag wKantoBadges, VOLCANOBADGE
	engine_flag wKantoBadges, EARTHBADGE

	engine_flag wHoennBadges, STONEBADGE
	engine_flag wHoennBadges, KNUCKLEBADGE
	engine_flag wHoennBadges, DYNAMOBADGE
	engine_flag wHoennBadges, HEATBADGE
	engine_flag wHoennBadges, BALANCEBADGE
	engine_flag wHoennBadges, FEATHERBADGE
	engine_flag wHoennBadges, MINDBADGE
	engine_flag wHoennBadges, RAINBADGE

	; unown sets (see game/data/wild/unlocked_unowns.asm)
	engine_flag wUnlockedUnowns, UNLOCKED_UNOWNS_A_TO_K_F
	engine_flag wUnlockedUnowns, UNLOCKED_UNOWNS_L_TO_R_F
	engine_flag wUnlockedUnowns, UNLOCKED_UNOWNS_S_TO_W_F
	engine_flag wUnlockedUnowns, UNLOCKED_UNOWNS_X_TO_Z_F
	engine_flag wUnlockedUnowns, 4 ; unused
	engine_flag wUnlockedUnowns, 5 ; unused
	engine_flag wUnlockedUnowns, 6 ; unused
	engine_flag wUnlockedUnowns, 7 ; unused

	; fly
	engine_flag wVisitedSpawns, SPAWN_HOME
	engine_flag wVisitedSpawns, SPAWN_DEBUG
	engine_flag wVisitedSpawns, 2 ; unused (was SPAWN_PALLET in LBC)
	engine_flag wVisitedSpawns, 3 ; unused (was SPAWN_VIRIDIAN in LBC)
	engine_flag wVisitedSpawns, 4 ; unused (was SPAWN_PEWTER in LBC)
	engine_flag wVisitedSpawns, 5 ; unused (was SPAWN_CERULEAN in LBC)
	engine_flag wVisitedSpawns, 6 ; unused (was SPAWN_ROCK_TUNNEL in LBC)
	engine_flag wVisitedSpawns, 7 ; unused (was SPAWN_VERMILION in LBC)
	engine_flag wVisitedSpawns, 8 ; unused (was SPAWN_LAVENDER in LBC)
	engine_flag wVisitedSpawns, 9 ; unused (was SPAWN_SAFFRON in LBC)
	engine_flag wVisitedSpawns, 10 ; unused (was SPAWN_CELADON in LBC)
	engine_flag wVisitedSpawns, 11 ; unused (was SPAWN_FUCHSIA in LBC)
	engine_flag wVisitedSpawns, 12 ; unused (was SPAWN_CINNABAR in LBC)
	engine_flag wVisitedSpawns, 13 ; unused (was SPAWN_INDIGO in LBC)
	engine_flag wVisitedSpawns, 14 ; unused (was SPAWN_NEW_BARK in LBC)
	engine_flag wVisitedSpawns, 15 ; unused (was SPAWN_CHERRYGROVE in LBC)
	engine_flag wVisitedSpawns, 16 ; unused (was SPAWN_VIOLET in LBC)
	engine_flag wVisitedSpawns, 17 ; unused (was SPAWN_AZALEA in LBC)
	engine_flag wVisitedSpawns, 18 ; unused (was SPAWN_CIANWOOD in LBC)
	engine_flag wVisitedSpawns, 19 ; unused (was SPAWN_GOLDENROD in LBC)
	engine_flag wVisitedSpawns, 20 ; unused (was SPAWN_OLIVINE in LBC)
	engine_flag wVisitedSpawns, 21 ; unused (was SPAWN_ECRUTEAK in LBC)
	engine_flag wVisitedSpawns, 22 ; unused (was SPAWN_MAHOGANY in LBC)
	engine_flag wVisitedSpawns, 23 ; unused (was SPAWN_LAKE_OF_RAGE in LBC)
	engine_flag wVisitedSpawns, 24 ; unused (was SPAWN_BLACKTHORN in LBC)
	engine_flag wVisitedSpawns, 25 ; unused (was SPAWN_SILVER_TOWN in LBC)
	engine_flag wVisitedSpawns, 26 ; unused (was SPAWN_LITTLEROOT in LBC)
	engine_flag wVisitedSpawns, 27 ; unused (was SPAWN_OLDALE in LBC)
	engine_flag wVisitedSpawns, 28 ; unused (was SPAWN_PETALBURG in LBC)
	engine_flag wVisitedSpawns, 29 ; unused (was SPAWN_RUSTBORO in LBC)
	engine_flag wVisitedSpawns, 30 ; unused (was SPAWN_DEWFORD in LBC)
	engine_flag wVisitedSpawns, 31 ; unused (was SPAWN_SLATEPORT in LBC)
	engine_flag wVisitedSpawns, 32 ; unused (was SPAWN_MAUVILLE in LBC)
	engine_flag wVisitedSpawns, 33 ; unused (was SPAWN_VERDANTURF in LBC)
	engine_flag wVisitedSpawns, 34 ; unused (was SPAWN_LAVARIDGE in LBC)
	engine_flag wVisitedSpawns, 35 ; unused (was SPAWN_FALLARBOR in LBC)
	engine_flag wVisitedSpawns, 36 ; unused (was SPAWN_FORTREE in LBC)
	engine_flag wVisitedSpawns, 37 ; unused (was SPAWN_LILYCOVE in LBC)
	engine_flag wVisitedSpawns, 38 ; unused (was SPAWN_MOSSDEEP in LBC)
	engine_flag wVisitedSpawns, 39 ; unused (was SPAWN_SOOTOPOLIS in LBC)
	engine_flag wVisitedSpawns, 40 ; unused (was SPAWN_PACIFIDLOG in LBC)
	engine_flag wVisitedSpawns, 41 ; unused (was SPAWN_EVERGRANDE in LBC)
	engine_flag wVisitedSpawns, 42 ; unused (was SPAWN_SILVER_CAVE in LBC)
	engine_flag wVisitedSpawns, 43 ; unused (was SPAWN_BATTLE_RESORT in LBC)
	engine_flag wVisitedSpawns, NUM_SPAWNS ; unused

	engine_flag wLuckyNumberShowFlag, LUCKYNUMBERSHOW_GAME_OVER_F

	engine_flag wStatusFlags2, STATUSFLAGS2_BRIDGE_UPPER_F

	engine_flag wDailyFlags1, DAILYFLAGS1_KURT_MAKING_BALLS_F
	engine_flag wDailyFlags1, DAILYFLAGS1_BUG_CONTEST_F
	engine_flag wDailyFlags1, DAILYFLAGS1_FISH_SWARM_F
	engine_flag wDailyFlags1, DAILYFLAGS1_TIME_CAPSULE_F
	engine_flag wDailyFlags1, DAILYFLAGS1_ALL_FRUIT_TREES_F
	engine_flag wDailyFlags1, DAILYFLAGS1_GOT_SHUCKIE_TODAY_F
	engine_flag wDailyFlags1, DAILYFLAGS1_GOLDENROD_UNDERGROUND_BARGAIN_F
	engine_flag wDailyFlags1, DAILYFLAGS1_TRAINER_HOUSE_F

	engine_flag wDailyFlags2, DAILYFLAGS2_MT_MOON_SQUARE_CLEFAIRY_F
	engine_flag wDailyFlags2, DAILYFLAGS2_UNION_CAVE_LAPRAS_F
	engine_flag wDailyFlags2, DAILYFLAGS2_GOLDENROD_UNDERGROUND_GOT_HAIRCUT_F
	engine_flag wDailyFlags2, DAILYFLAGS2_GOLDENROD_DEPT_STORE_TM27_RETURN_F
	engine_flag wDailyFlags2, DAILYFLAGS2_DAISYS_GROOMING_F
	engine_flag wDailyFlags2, DAILYFLAGS2_INDIGO_PLATEAU_RIVAL_FIGHT_F
	engine_flag wDailyFlags2, DAILYFLAGS2_MOVE_TUTOR_F
	engine_flag wDailyFlags2, DAILYFLAGS2_BUENAS_PASSWORD_F

	engine_flag wSwarmFlags, SWARMFLAGS_BUENAS_PASSWORD_F
	engine_flag wSwarmFlags, SWARMFLAGS_GOLDENROD_DEPT_STORE_SALE_F

	engine_flag wGameTimerPaused, GAME_TIMER_MOBILE_F

	engine_flag wPlayerGender, PLAYERGENDER_FEMALE_F

	engine_flag wCelebiEvent, CELEBIEVENT_FOREST_IS_RESTLESS_F

	engine_flag wPlayerSpriteSetupFlags, PLAYERSPRITESETUP_FEMALE_TO_MALE_F

	engine_flag wSwarmFlags, SWARMFLAGS_DUNSPARCE_SWARM_F
	engine_flag wSwarmFlags, SWARMFLAGS_YANMA_SWARM_F
	engine_flag wSwarmFlags, SWARMFLAGS_MOSSDEEP_STONE_F

	assert_table_length NUM_ENGINE_FLAGS
