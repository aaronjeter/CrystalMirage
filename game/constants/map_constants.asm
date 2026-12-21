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
	map_const HUB_SHORE,                                   10, 10 ;  2
	map_const NODE_MAP,                                    10, 10 ;  3
	map_const STOP_PLACEHOLDER,                            10, 10 ;  4
	endgroup

DEF NUM_MAP_GROUPS EQU const_value ; 1
