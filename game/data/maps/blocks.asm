SECTION "Map Blocks 1", ROMX

SECTION "Map Blocks 2", ROMX

SECTION "Map Blocks 3", ROMX

ENDSECTION

SECTION "Map Blocks 4", ROMX

ENDSECTION

SECTION "Map Blocks 5", ROMX

ENDSECTION

SECTION "Map Blocks 6", ROMX

ENDSECTION

SECTION "Map Blocks 7", ROMX

ENDSECTION

SECTION "Map Blocks Mt Moon", ROMX

ENDSECTION

SECTION "Map Blocks Battle Resort", ROMX

ENDSECTION

SECTION "Map Museums", ROMX

ENDSECTION

SECTION "Meteor Falls Blocks", ROMX

ENDSECTION

SECTION "Silver Town Area Blocks", ROMX

ENDSECTION

SECTION "Weather Duo Blocks", ROMX

ENDSECTION

SECTION "Kanto Legendary Dungeon Blocks", ROMX

ENDSECTION

SECTION "Map Blocks LZ 1", ROMX
; maps with LZ-compressed blocks (see MAP_BLOCKS_LZ): each label needs its DEF <Map>_BLOCKS_LZ line

; one-off house rooms on the region house tilesets

SECTION "Map Blocks LZ 2", ROMX
; maps with LZ-compressed blocks (see MAP_BLOCKS_LZ): each label needs its DEF <Map>_BLOCKS_LZ line

SECTION "Map Blocks LZ 3", ROMX
; maps with LZ-compressed blocks (see MAP_BLOCKS_LZ): each label needs its DEF <Map>_BLOCKS_LZ line

SECTION "Map Blocks LZ 4", ROMX
; maps with LZ-compressed blocks (see MAP_BLOCKS_LZ): each label needs its DEF <Map>_BLOCKS_LZ line

SECTION "Map Blocks LZ 5", ROMX
; maps with LZ-compressed blocks (see MAP_BLOCKS_LZ): each label needs its DEF <Map>_BLOCKS_LZ line

	TestRoom_Blocks:
	DEF TestRoom_BLOCKS_LZ EQU 1
	INCBIN "game/maps/hoenn/TestRoom.ablk.lz"

	HubShore_Blocks:
	DEF HubShore_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/HubShore.ablk.lz"

	NodeMap_Blocks:
	DEF NodeMap_BLOCKS_LZ EQU 1
	INCBIN "game/maps/hoenn/TestRoom.ablk.lz"

	StopPlaceholder_Blocks:
	DEF StopPlaceholder_BLOCKS_LZ EQU 1
	INCBIN "game/maps/hoenn/TestRoom.ablk.lz"

SECTION "Map Blocks LZ 6", ROMX
; maps with LZ-compressed blocks (see MAP_BLOCKS_LZ): each label needs its DEF <Map>_BLOCKS_LZ line

; the Challenge Halls (intermediate and hard) share one layout

SECTION "Map Blocks LZ 7", ROMX
; maps with LZ-compressed blocks (see MAP_BLOCKS_LZ): each label needs its DEF <Map>_BLOCKS_LZ line

