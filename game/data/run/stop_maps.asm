; Crystal Mirage's stops (engine/events/mirage_stops.asm, claude/roguelike-m4.md).

MACRO stop_map
; map, the player's x, y on arrival
	map_id \1
	db \2, \3
ENDM

MirageStopMaps:
; each stage theme's two stop maps (a stop's map is picked from the seed)
	table_width 2 * 4
	stop_map STOP_FOREST_A, 10, 13
	stop_map STOP_FOREST_B, 10, 17
	stop_map STOP_MEADOW_A, 10, 17
	stop_map STOP_MEADOW_B, 10, 17
	stop_map STOP_COAST_A, 9, 17
	stop_map STOP_COAST_B, 18, 13
	stop_map STOP_CAVE_A, 10, 17
	stop_map STOP_CAVE_B, 10, 17
	stop_map STOP_VOLCANO_A, 13, 17
	stop_map STOP_VOLCANO_B, 10, 16
	stop_map STOP_SNOWFIELD_A, 10, 17
	stop_map STOP_SNOWFIELD_B, 10, 16
	stop_map STOP_RUINS_A, 10, 17
	stop_map STOP_RUINS_B, 12, 17
	stop_map STOP_PEAK_A, 10, 17
	stop_map STOP_PEAK_B, 10, 17
	assert_table_length NUM_STAGE_THEMES

MirageCenterStop:
	stop_map STOP_CENTER, 3, 6

MACRO stop_trainers
; two trainer classes and their overworld sprites; each class has parties
; STOP_<class>_2 to _4 (2-4 Pokémon)
	db \1, STOP_\1_2, \2
	db \3, STOP_\3_2, \4
ENDM

MirageStopTrainers:
; each stage theme's two stop trainer classes (data/trainers/parties.asm)
	table_width 6
	stop_trainers BUG_CATCHER, SPRITE_BUG_CATCHER, RANGERM, SPRITE_COOLTRAINER_M ; forest
	stop_trainers PICNICKER, SPRITE_LASS, BIRD_KEEPER, SPRITE_YOUNGSTER ; meadow
	stop_trainers SWIMMERF, SPRITE_SWIMMER_GIRL, FISHER, SPRITE_FISHER ; coast
	stop_trainers HIKER, SPRITE_POKEFAN_M, BLACKBELT_T, SPRITE_BLACK_BELT ; cave
	stop_trainers FIREBREATHER, SPRITE_ROCKER, BIKER, SPRITE_BIKER ; volcano
	stop_trainers SKIER, SPRITE_COOLTRAINER_F, BOARDER, SPRITE_COOLTRAINER_M ; snowfield
	stop_trainers MEDIUM, SPRITE_GRANNY, PSYCHIC_T, SPRITE_SAGE ; ruins
	stop_trainers COOLTRAINERF, SPRITE_COOLTRAINER_F, SUPER_NERD, SPRITE_SUPER_NERD ; peak
	assert_table_length NUM_STAGE_THEMES

MirageStopWeathers:
; each stage theme's overworld weather on its stop maps (OW_WEATHER_*)
	table_width 1
	db OW_WEATHER_MIST ; forest
	db OW_WEATHER_NONE ; meadow
	db OW_WEATHER_RAIN ; coast
	db OW_WEATHER_NONE ; cave
	db OW_WEATHER_ASH ; volcano
	db OW_WEATHER_SNOW ; snowfield
	db OW_WEATHER_FOG ; ruins
	db OW_WEATHER_RAIN ; peak
	assert_table_length NUM_STAGE_THEMES
