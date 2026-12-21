; Map and wild data indexes that belong to the game: fish groups, spawn points,
; fly points. (The map structure constants are in constants/map_data_constants.asm.)

; FishGroups indexes (see game/data/wild/fish.asm)
	const_def
	const FISHGROUP_NONE
	const FISHGROUP_SHORE
	const FISHGROUP_OCEAN
	const FISHGROUP_LAKE
	const FISHGROUP_POND
	const FISHGROUP_DRATINI
	const FISHGROUP_QWILFISH_SWARM
	const FISHGROUP_REMORAID_SWARM
	const FISHGROUP_GYARADOS
	const FISHGROUP_DRATINI_2
	const FISHGROUP_WHIRL_ISLANDS
	const FISHGROUP_QWILFISH
	const FISHGROUP_REMORAID
	const FISHGROUP_QWILFISH_NO_SWARM
	const FISHGROUP_HOENN_SHORE
	const FISHGROUP_HOENN_OCEAN
	const FISHGROUP_HOENN_LAKE
	const FISHGROUP_HOENN_POND
	const FISHGROUP_HOENN_CAVE
	const FISHGROUP_HOENN_RIVER
DEF NUM_FISHGROUPS EQU const_value - 1

; SpawnPoints indexes (see game/data/maps/spawn_points.asm)
	const_def
	const SPAWN_HOME  ; the hub
	const SPAWN_DEBUG ; the Test Room
DEF NUM_SPAWNS EQU const_value
DEF NUM_SAVED_SPAWNS EQU 64 ; wVisitedSpawns: room for spawns added later
	assert NUM_SPAWNS <= NUM_SAVED_SPAWNS

DEF SPAWN_N_A EQU -1

; Flypoints indexes (see game/data/maps/flypoints.asm): none in this game
DEF JOHTO_FLYPOINT EQU 0
DEF KANTO_FLYPOINT EQU 0
DEF HOENN_FLYPOINT EQU 0
DEF NUM_FLYPOINTS EQU 0
