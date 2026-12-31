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

	StopForestA_Blocks:
	DEF StopForestA_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopForestA.ablk.lz"

	StopForestB_Blocks:
	DEF StopForestB_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopForestB.ablk.lz"

	StopMeadowA_Blocks:
	DEF StopMeadowA_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopMeadowA.ablk.lz"

	StopMeadowB_Blocks:
	DEF StopMeadowB_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopMeadowB.ablk.lz"

	StopCoastA_Blocks:
	DEF StopCoastA_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopCoastA.ablk.lz"

	StopCoastB_Blocks:
	DEF StopCoastB_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopCoastB.ablk.lz"

	StopCaveA_Blocks:
	DEF StopCaveA_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopCaveA.ablk.lz"

	StopCaveB_Blocks:
	DEF StopCaveB_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopCaveB.ablk.lz"

	StopVolcanoA_Blocks:
	DEF StopVolcanoA_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopVolcanoA.ablk.lz"

	StopVolcanoB_Blocks:
	DEF StopVolcanoB_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopVolcanoB.ablk.lz"

	StopSnowfieldA_Blocks:
	DEF StopSnowfieldA_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopSnowfieldA.ablk.lz"

	StopSnowfieldB_Blocks:
	DEF StopSnowfieldB_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopSnowfieldB.ablk.lz"

	StopRuinsA_Blocks:
	DEF StopRuinsA_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopRuinsA.ablk.lz"

	StopRuinsB_Blocks:
	DEF StopRuinsB_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopRuinsB.ablk.lz"

	StopPeakA_Blocks:
	DEF StopPeakA_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopPeakA.ablk.lz"

	StopPeakB_Blocks:
	DEF StopPeakB_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopPeakB.ablk.lz"

	StopCenter_Blocks:
	DEF StopCenter_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopCenter.ablk.lz"

	StopBoss_Blocks:
	DEF StopBoss_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopBoss.ablk.lz"

	StopBossForest_Blocks:
	DEF StopBossForest_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopBossForest.ablk.lz"

	StopBossMeadow_Blocks:
	DEF StopBossMeadow_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopBossMeadow.ablk.lz"

	StopBossCoast_Blocks:
	DEF StopBossCoast_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopBossCoast.ablk.lz"

	StopBossCave_Blocks:
	DEF StopBossCave_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopBossCave.ablk.lz"

	StopBossVolcano_Blocks:
	DEF StopBossVolcano_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopBossVolcano.ablk.lz"

	StopBossSnowfield_Blocks:
	DEF StopBossSnowfield_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopBossSnowfield.ablk.lz"

	StopBossRuins_Blocks:
	DEF StopBossRuins_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopBossRuins.ablk.lz"

	StopBossPeak_Blocks:
	DEF StopBossPeak_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopBossPeak.ablk.lz"

	StopFinale_Blocks:
	DEF StopFinale_BLOCKS_LZ EQU 1
	INCBIN "game/maps/mirage/stops/StopFinale.ablk.lz"

SECTION "Map Blocks LZ 6", ROMX
; maps with LZ-compressed blocks (see MAP_BLOCKS_LZ): each label needs its DEF <Map>_BLOCKS_LZ line

; the Challenge Halls (intermediate and hard) share one layout

SECTION "Map Blocks LZ 7", ROMX
; maps with LZ-compressed blocks (see MAP_BLOCKS_LZ): each label needs its DEF <Map>_BLOCKS_LZ line

