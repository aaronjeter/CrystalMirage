MACRO map
;\1: map name: for the MapAttributes pointer (see game/data/maps/attributes.asm)
;\2: tileset: a TILESET_* constant
;\3: environment: TOWN, ROUTE, INDOOR, CAVE, ENVIRONMENT_5, GATE, or DUNGEON
;\4: location: a LANDMARK_* constant
;\5: music: a MUSIC_* constant
;\6: phone service flag: TRUE to prevent phone calls
;\7: time of day: a PALETTE_* constant
;\8: fishing group: a FISHGROUP_* constant
	db BANK(\1_MapAttributes), \2, \3
	dw \1_MapAttributes
	db \4, \5
	dn \6, \7
	db \8
ENDM

MapGroupPointers::
; pointers to the first map of each map group
	table_width 2
	dw MapGroup_Mirage ; 1
	assert_table_length NUM_MAP_GROUPS

MapGroup_Mirage:
	table_width MAP_LENGTH
	map TestRoom, TILESET_LAB, INDOOR, LANDMARK_TRIAL_ISLAND, MUSIC_DRAGONS_DEN, TRUE, PALETTE_NITE, FISHGROUP_NONE
	map HubShore, TILESET_KANTO, TOWN, LANDMARK_TRIAL_ISLAND, MUSIC_CHERRYGROVE_CITY, TRUE, PALETTE_AUTO, FISHGROUP_NONE
	map NodeMap, TILESET_LAB, INDOOR, LANDMARK_TRIAL_ISLAND, MUSIC_DRAGONS_DEN, TRUE, PALETTE_DAY, FISHGROUP_NONE
	map StopPlaceholder, TILESET_LAB, INDOOR, LANDMARK_TRIAL_ISLAND, MUSIC_DRAGONS_DEN, TRUE, PALETTE_DAY, FISHGROUP_NONE
	assert_table_length NUM_MIRAGE_MAPS
