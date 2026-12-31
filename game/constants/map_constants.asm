MACRO newgroup
;\1: group id
	const_skip
	DEF MAPGROUP_\1 EQU const_value
	DEF CURRENT_NUM_MAPGROUP_MAPS EQUS "NUM_\1_MAPS"
	DEF __map_value__ = 1
ENDM

MACRO map_const
;\1: map id
;\2: width: in blocks
;\3: height: in blocks
	DEF GROUP_\1 EQU const_value
	DEF MAP_\1 EQU __map_value__
	DEF __map_value__ += 1
	DEF \1_WIDTH EQU \2
	DEF \1_HEIGHT EQU \3
ENDM

MACRO endgroup
	DEF {CURRENT_NUM_MAPGROUP_MAPS} EQU __map_value__ - 1
	PURGE CURRENT_NUM_MAPGROUP_MAPS
ENDM

; map group ids
; `newgroup` indexes are for:
; - MapGroupPointers (see game/data/maps/maps.asm)
; - MapGroupRoofs (see game/data/maps/roofs.asm)
; - OutdoorSprites (see data/maps/outdoor_sprites.asm)
; - RoofPals (see gfx/tilesets/roofs.pal)
; `map_const` indexes are for the sub-tables of MapGroupPointers (see game/data/maps/maps.asm)
; Each map also has associated data:
; - attributes (see game/data/maps/attributes.asm)
; - blocks (see game/data/maps/blocks.asm)
; - scripts and events (see game/data/maps/scripts.asm)
	const_def

	newgroup MIRAGE                                               ;  1
	map_const TESTROOM,                                    10, 10 ;  1
	map_const HUB_SHORE,                                   10,  9 ;  2
	map_const NODE_MAP,                                    10, 10 ;  3
	map_const STOP_PLACEHOLDER,                            10, 10 ;  4
	map_const STOP_FOREST_A,                                 10,  9 ;  5
	map_const STOP_FOREST_B,                                 10,  9 ;  6
	map_const STOP_MEADOW_A,                                 10,  9 ;  7
	map_const STOP_MEADOW_B,                                 10,  9 ;  8
	map_const STOP_COAST_A,                                  10,  9 ;  9
	map_const STOP_COAST_B,                                  10,  9 ; 10
	map_const STOP_CAVE_A,                                   10,  9 ; 11
	map_const STOP_CAVE_B,                                   10,  9 ; 12
	map_const STOP_VOLCANO_A,                                10,  9 ; 13
	map_const STOP_VOLCANO_B,                                10,  9 ; 14
	map_const STOP_SNOWFIELD_A,                              10,  9 ; 15
	map_const STOP_SNOWFIELD_B,                              10,  9 ; 16
	map_const STOP_RUINS_A,                                  10,  9 ; 17
	map_const STOP_RUINS_B,                                  10,  9 ; 18
	map_const STOP_PEAK_A,                                   10,  9 ; 19
	map_const STOP_PEAK_B,                                   10,  9 ; 20
	map_const STOP_CENTER,                                    5,  4 ; 21
	map_const STOP_BOSS,                                      5,  4 ; 22
	map_const STOP_BOSS_FOREST,                        10,  9 ; 23
	map_const STOP_BOSS_MEADOW,                        10,  9 ; 24
	map_const STOP_BOSS_COAST,                         10,  9 ; 25
	map_const STOP_BOSS_CAVE,                          10,  9 ; 26
	map_const STOP_BOSS_VOLCANO,                       10,  9 ; 27
	map_const STOP_BOSS_SNOWFIELD,                     10,  9 ; 28
	map_const STOP_BOSS_RUINS,                         10,  9 ; 29
	map_const STOP_BOSS_PEAK,                          10,  9 ; 30
	map_const STOP_FINALE,                             10,  9 ; 31
	endgroup

DEF NUM_MAP_GROUPS EQU const_value ; 1
