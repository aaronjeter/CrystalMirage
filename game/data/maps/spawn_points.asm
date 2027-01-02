MACRO spawn
; map, x, y
	map_id \1
	db \2, \3
ENDM

SpawnPoints:
; entries correspond to SPAWN_* constants
	table_width 4

	spawn HUB_SHORE,                 HUB_ARRIVAL_X, HUB_ARRIVAL_Y
	spawn TESTROOM,                  18, 17

	spawn N_A,                        -1, -1

	assert_table_length NUM_SPAWNS + 1
