MACRO map_attributes
;\1: map name
;\2: map id
;\3: border block
;\4: connections: combo of NORTH, SOUTH, WEST, and/or EAST, or 0 for none
	DEF CURRENT_MAP_WIDTH = \2_WIDTH
	DEF CURRENT_MAP_HEIGHT = \2_HEIGHT
\1_MapAttributes::
	db \3
	db CURRENT_MAP_HEIGHT, CURRENT_MAP_WIDTH
	db BANK(\1_Blocks)
	if DEF(\1_BLOCKS_LZ)
		assert STRFIND(SECTION(\1_Blocks), "Map Blocks LZ ") == 0, "\1: has a _BLOCKS_LZ flag but its blocks aren't in a \"Map Blocks LZ\" section"
		assert (\4) == 0, "\1: maps with LZ-compressed blocks can't have connections"
		assert CURRENT_MAP_WIDTH * CURRENT_MAP_HEIGHT <= MAP_BLOCKS_BUFFER_SIZE, "\1: too big for wMapBlocksBuffer"
		dw \1_Blocks | MAP_BLOCKS_LZ
	else
		assert STRFIND(SECTION(\1_Blocks), "Map Blocks LZ ") == -1, "\1: its blocks are in a \"Map Blocks LZ\" section but it has no _BLOCKS_LZ flag"
		dw \1_Blocks
	endc
	db BANK(\1_MapScripts) ; aka BANK(\1_MapEvents)
	dw \1_MapScripts
	dw \1_MapEvents
	db \4
ENDM

; Connections go in order: north, south, west, east
MACRO connection
;\1: direction
;\2: map name
;\3: map id
;\4: offset of the target map relative to the current map
;    (x offset for east/west, y offset for north/south)

	; LEGACY: Support for old connection macro
	if _NARG == 6
		connection \1, \2, \3, (\4) - (\5)
	else

		; Calculate tile offsets for source (current) and target maps
		DEF _src = 0
		DEF _tgt = (\4) + MAP_CONNECTION_PADDING_WIDTH
		if _tgt < 0
			DEF _src = -_tgt
			DEF _tgt = 0
		endc

		if !STRCMP("\1", "north")
			DEF _blk = \3_WIDTH * (\3_HEIGHT - MAP_CONNECTION_PADDING_WIDTH) + _src
			DEF _map = _tgt
			DEF _win = (\3_WIDTH + MAP_CONNECTION_PADDING_WIDTH * 2) * \3_HEIGHT + 1
			DEF _y = \3_HEIGHT * 2 - 1
			DEF _x = (\4) * -2
			DEF _len = CURRENT_MAP_WIDTH + MAP_CONNECTION_PADDING_WIDTH - (\4)
			if _len > \3_WIDTH
				DEF _len = \3_WIDTH
			endc

		elif !STRCMP("\1", "south")
			DEF _blk = _src
			DEF _map = (CURRENT_MAP_WIDTH + MAP_CONNECTION_PADDING_WIDTH * 2) * (CURRENT_MAP_HEIGHT + MAP_CONNECTION_PADDING_WIDTH) + _tgt
			DEF _win = \3_WIDTH + MAP_CONNECTION_PADDING_WIDTH * 2 + 1
			DEF _y = 0
			DEF _x = (\4) * -2
			DEF _len = CURRENT_MAP_WIDTH + MAP_CONNECTION_PADDING_WIDTH - (\4)
			if _len > \3_WIDTH
				DEF _len = \3_WIDTH
			endc

		elif !STRCMP("\1", "west")
			DEF _blk = (\3_WIDTH * _src) + \3_WIDTH - MAP_CONNECTION_PADDING_WIDTH
			DEF _map = (CURRENT_MAP_WIDTH + MAP_CONNECTION_PADDING_WIDTH * 2) * _tgt
			DEF _win = (\3_WIDTH + MAP_CONNECTION_PADDING_WIDTH * 2) * 2 - MAP_CONNECTION_PADDING_WIDTH * 2
			DEF _y = (\4) * -2
			DEF _x = \3_WIDTH * 2 - 1
			DEF _len = CURRENT_MAP_HEIGHT + MAP_CONNECTION_PADDING_WIDTH - (\4)
			if _len > \3_HEIGHT
				DEF _len = \3_HEIGHT
			endc

		elif !STRCMP("\1", "east")
			DEF _blk = (\3_WIDTH * _src)
			DEF _map = (CURRENT_MAP_WIDTH + MAP_CONNECTION_PADDING_WIDTH * 2) * _tgt + CURRENT_MAP_WIDTH + MAP_CONNECTION_PADDING_WIDTH
			DEF _win = \3_WIDTH + MAP_CONNECTION_PADDING_WIDTH * 2 + 1
			DEF _y = (\4) * -2
			DEF _x = 0
			DEF _len = CURRENT_MAP_HEIGHT + MAP_CONNECTION_PADDING_WIDTH - (\4)
			if _len > \3_HEIGHT
				DEF _len = \3_HEIGHT
			endc

		else
			fail "Invalid direction for 'connection'."
		endc

	map_id \3
	assert !DEF(\2_BLOCKS_LZ), "\2: a connected map's blocks can't be LZ-compressed"
	dw \2_Blocks + _blk
	dw wOverworldMapBlocks + _map
	db _len - _src
	db \3_WIDTH
	db _y, _x
	dw wOverworldMapBlocks + _win

	endc
ENDM


	map_attributes TestRoom, TESTROOM, $00, 0
	map_attributes HubShore, HUB_SHORE, $8f, 0
	map_attributes NodeMap, NODE_MAP, $00, 0
	map_attributes StopPlaceholder, STOP_PLACEHOLDER, $00, 0
	map_attributes StopForestA, STOP_FOREST_A, $05, 0
	map_attributes StopForestB, STOP_FOREST_B, $05, 0
	map_attributes StopMeadowA, STOP_MEADOW_A, $05, 0
	map_attributes StopMeadowB, STOP_MEADOW_B, $05, 0
	map_attributes StopCoastA, STOP_COAST_A, $05, 0
	map_attributes StopCoastB, STOP_COAST_B, $05, 0
	map_attributes StopCaveA, STOP_CAVE_A, $09, 0
	map_attributes StopCaveB, STOP_CAVE_B, $00, 0
	map_attributes StopVolcanoA, STOP_VOLCANO_A, $05, 0
	map_attributes StopVolcanoB, STOP_VOLCANO_B, $00, 0
	map_attributes StopSnowfieldA, STOP_SNOWFIELD_A, $19, 0
	map_attributes StopSnowfieldB, STOP_SNOWFIELD_B, $19, 0
	map_attributes StopRuinsA, STOP_RUINS_A, $00, 0
	map_attributes StopRuinsB, STOP_RUINS_B, $05, 0
	map_attributes StopPeakA, STOP_PEAK_A, $16, 0
	map_attributes StopPeakB, STOP_PEAK_B, $16, 0
	map_attributes StopCenter, STOP_CENTER, $00, 0
	map_attributes StopBoss, STOP_BOSS, $00, 0
	map_attributes StopBossForest, STOP_BOSS_FOREST, $05, 0
	map_attributes StopBossMeadow, STOP_BOSS_MEADOW, $05, 0
	map_attributes StopBossCoast, STOP_BOSS_COAST, $05, 0
	map_attributes StopBossCave, STOP_BOSS_CAVE, $09, 0
	map_attributes StopBossVolcano, STOP_BOSS_VOLCANO, $05, 0
	map_attributes StopBossSnowfield, STOP_BOSS_SNOWFIELD, $19, 0
	map_attributes StopBossRuins, STOP_BOSS_RUINS, $05, 0
	map_attributes StopBossPeak, STOP_BOSS_PEAK, $16, 0
	map_attributes StopFinale, STOP_FINALE, $05, 0
