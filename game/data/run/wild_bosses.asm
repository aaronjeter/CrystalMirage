; Crystal Mirage's wild bosses (roguelike-wild-pools.md): each stage theme's species
; before the late band and from it, and its legendary Pokémon, which take the place of a
; late band's wild boss LEGENDARY_WILD_BOSS_PERCENT times in 100
; (engine/events/mirage_stops.asm, MirageLoadWildBoss).

DEF LEGENDARY_WILD_BOSS_PERCENT EQU 5
DEF WILD_BOSS_PACK_PERCENT EQU 25 ; from the mid band on: a pack leader, whatever its species

MirageWildBosses:
	table_width 6
	dw .ForestMid, .ForestLate, .ForestLegend
	dw .MeadowMid, .MeadowLate, .MeadowLegend
	dw .CoastMid, .CoastLate, .CoastLegend
	dw .CaveMid, .CaveLate, .CaveLegend
	dw .VolcanoMid, .VolcanoLate, .VolcanoLegend
	dw .SnowfieldMid, .SnowfieldLate, .SnowfieldLegend
	dw .RuinsMid, .RuinsLate, .RuinsLegend
	dw .PeakMid, .PeakLate, .PeakLegend
	assert_table_length NUM_STAGE_THEMES

; a count, then the species
.ForestMid:
	db 4
	dw HERACROSS, SCYTHER, VILEPLUME, VENOMOTH
.ForestLate:
	db 4
	dw TANGROWTH, YANMEGA, EXEGGUTOR2, KLEAVOR
.MeadowMid:
	db 4
	dw TAUROS, MILTANK, KANGASKHAN, URSARING
.MeadowLate:
	db 3
	dw SNORLAX, BLISSEY, URSALUNA
.CoastMid:
	db 4
	dw GYARADOS, LAPRAS, WAILORD, OCTILLERY
.CoastLate:
	db 3
	dw KINGDRA, MILOTIC, GYARADOS
.CaveMid:
	db 4
	dw STEELIX, GOLEM, MACHAMP, HARIYAMA
.CaveLate:
	db 3
	dw TYRANITAR, RHYPERIOR, AERODACTYL
.VolcanoMid:
	db 4
	dw MAGCARGO, CAMERUPT, ARCANINE, HOUNDOOM
.VolcanoLate:
	db 3
	dw MAGMORTAR, HARCANINE, TORKOAL
.SnowfieldMid:
	db 3
	dw PILOSWINE, GLALIE, WALREIN
.SnowfieldLate:
	db 3
	dw MAMOSWINE, WEAVILE, LAPRAS
.RuinsMid:
	db 3
	dw HYPNO, MISMAGIUS, BANETTE
.RuinsLate:
	db 3
	dw GENGAR, DUSKNOIR, ALAKAZAM
.PeakMid:
	db 3
	dw AMPHAROS, MAGNETON, SKARMORY
.PeakLate:
	db 4
	dw DRAGONITE, SALAMENCE, METAGROSS, MAGNEZONE
.ForestLegend:
	db 1
	dw LATIAS
.MeadowLegend:
	db 1
	dw LATIOS
.CoastLegend:
	db 1
	dw SUICUNE
.CaveLegend:
	db 1
	dw REGIROCK
.VolcanoLegend:
	db 2
	dw MOLTRES, ENTEI
.SnowfieldLegend:
	db 2
	dw ARTICUNO, REGICE
.RuinsLegend:
	db 1
	dw REGISTEEL
.PeakLegend:
	db 2
	dw ZAPDOS, RAIKOU
