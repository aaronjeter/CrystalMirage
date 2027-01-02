; How the hub shore changes with the trial ranks (MirageHubBlocks). The map has two block
; files of the same size: HubShore.ablk, the bare shore, and HubShoreFull.ablk, with everything
; in place. Each line below, in order, puts a rectangle of blocks in place once its HUB_* thing
; is open (the rank that opens it: rank_locks.asm):
;	hub_copy HUB_*, x, y, width, height          - the rectangle from HubShoreFull.ablk
;	hub_fill HUB_*, x, y, width, height, block   - the rectangle with one block
; x and y are in blocks, from 0.

MACRO hub_copy
	db \1, \2, \3, \4, \5, 0
ENDM

MACRO hub_fill
	db \1, \2, \3, \4, \5, \6
ENDM

HubChanges:
	hub_copy HUB_TIDE_POOL, 13,  8,  3, 3
	hub_copy HUB_SHRINE,    12, 10,  1, 1
	hub_copy HUB_GROVE,      3,  5,  4, 2
	hub_copy HUB_TENT,       4,  9,  1, 1
	hub_copy HUB_INLAND,     5,  1, 10, 4 ; the clearing and the stairs to it
	hub_fill HUB_INLAND,     7,  2,  6, 2, $02 ; (grass where the plaza will be)
	hub_copy HUB_PLAZA,      7,  2,  6, 2
	hub_copy HUB_BLOOM,     13,  5,  4, 2
	hub_copy HUB_BLOOM,      8,  5,  1, 1
	hub_copy HUB_BLOOM,     11,  5,  1, 1
	hub_copy HUB_BLOOM,      3,  8,  1, 1
	db -1 ; end

HubStatues:
; the plaza's statues, two to a block: the block's x and y, the themes of its left and right
; statue (STAGE_THEME_*), and its four blocks: both pedestals empty, the left statue, the
; right one, both
	table_width 8
	db  7, 2, STAGE_THEME_FOREST,  STAGE_THEME_MEADOW,    $1a, $1f, $23, $3b
	db  8, 2, STAGE_THEME_COAST,   STAGE_THEME_CAVE,      $45, $4b, $50, $51
	db 11, 2, STAGE_THEME_VOLCANO, STAGE_THEME_SNOWFIELD, $56, $5a, $5b, $6e
	db 12, 2, STAGE_THEME_RUINS,   STAGE_THEME_PEAK,      $6f, $74, $75, $78
	assert_table_length NUM_HUB_STATUE_BLOCKS

HubShoreFullBlocks:
	INCBIN "game/maps/mirage/HubShoreFull.ablk"
	assert @ - HubShoreFullBlocks == HUB_SHORE_WIDTH * HUB_SHORE_HEIGHT, "HubShoreFull.ablk isn't the map's size"
