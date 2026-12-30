; Crystal Mirage's wild stops: each stage theme's families by rarity
; (roguelike-wild-pools.md). A wild stop's spawns draw a rarity by the stage's
; band, then a family, evolved to fit the stage level. The pseudo-legendaries are rare
; only from the mid band on.

MACRO wild_pool
; common, uncommon, rare, rare from the mid band on
	dw \1, \2, \3, \4
ENDM

MirageWildPools:
	table_width 2 * 4
	wild_pool .ForestCommon, .ForestUncommon, .ForestRare, .ForestRareLate
	wild_pool .MeadowCommon, .MeadowUncommon, .MeadowRare, .MeadowRareLate
	wild_pool .CoastCommon, .CoastUncommon, .CoastRare, .CoastRareLate
	wild_pool .CaveCommon, .CaveUncommon, .CaveRare, .CaveRareLate
	wild_pool .VolcanoCommon, .VolcanoUncommon, .VolcanoRare, .VolcanoRareLate
	wild_pool .SnowfieldCommon, .SnowfieldUncommon, .SnowfieldRare, .SnowfieldRareLate
	wild_pool .RuinsCommon, .RuinsUncommon, .RuinsRare, .RuinsRareLate
	wild_pool .PeakCommon, .PeakUncommon, .PeakRare, .PeakRareLate
	assert_table_length NUM_STAGE_THEMES

.ForestCommon:
	db 15
	dw CATERPIE, WEEDLE, ODDISH, BELLSPROUT, PARAS, VENONAT
	dw LEDYBA, SPINARAK, HOPPIP, SUNKERN, WURMPLE, SEEDOT
	dw SHROOMISH, PINECO, HOOTHOOT

.ForestUncommon:
	db 13
	dw EXEGGCUTE, TANGELA, ROSELIA, SCYTHER, PINSIR, HERACROSS
	dw YANMA, VOLBEAT, ILLUMISE, LOTAD, TEDDIURSA, EKANS
	dw HVOLTORB

.ForestRare:
	db 4
	dw SCYTHER2, EXEGGCUTE2, YANMA2, HANAMOLE

.ForestRareLate:
	db 0

.MeadowCommon:
	db 14
	dw PIDGEY, RATTATA, SPEAROW, SENTRET, ZIGZAGOON, TAILLOW
	dw DODUO, AIPOM, SKITTY, IGGLYBUFF, CLEFFA, NATU
	dw MAREEP, PICHU

.MeadowUncommon:
	db 18
	dw PONYTA, GPONYTA, TAUROS, MILTANK, STANTLER, GIRAFARIG
	dw SNUBBULL, TOGEPI, EEVEE, FARFETCH_D, SWABLU, SPINDA
	dw ZANGOOSE, LICKITUNG, MUNCHLAX, PLUSLE, MINUN, AZURILL

.MeadowRare:
	db 6
	dw KANGASKHAN, CHANSEY, DITTO, SMEARGLE, DUNSPARCE, RALTS

.MeadowRareLate:
	db 0

.CoastCommon:
	db 17
	dw TENTACOOL, WINGULL, PSYDUCK, POLIWAG, GOLDEEN, MAGIKARP
	dw KRABBY, SHELLDER, STARYU, HORSEA, WOOPER, CORPHISH
	dw BARBOACH, SURSKIT, REMORAID, CHINCHOU, SLOWPOKE

.CoastUncommon:
	db 12
	dw SEEL, SPHEAL, WAILMER, CARVANHA, QWILFISH, CORSOLA
	dw MANTINE, CLAMPERL, LUVDISC, AZURILL, TENTACOOL2, SUNBOU

.CoastRare:
	db 7
	dw LAPRAS, FEEBAS, RELICANTH, OMANYTE, KABUTO, HANEEI
	dw ASHIBOMB

.CoastRareLate:
	db 0

.CaveCommon:
	db 13
	dw ZUBAT, GEODUDE, DIGLETT, SANDSHREW, ONIX, MACHOP
	dw MAKUHITA, MANKEY, NOSEPASS, ARON, PHANPY, CUBONE
	dw TYROGUE

.CaveUncommon:
	db 13
	dw RHYHORN, GLIGAR, SUDOWOODO, SHUCKLE, MEDITITE, SABLEYE
	dw MAWILE, TRAPINCH, BALTOY, LUNATONE, SOLROCK, ADIGLETT
	dw AGEODUDE

.CaveRare:
	db 4
	dw AERODACTYL, LILEEP, ANORITH, HANAMOLE

.CaveRareLate:
	db 1
	dw LARVITAR

.VolcanoCommon:
	db 11
	dw SLUGMA, NUMEL, MAGBY, PONYTA, GROWLITHE, VULPIX
	dw HOUNDOUR, KOFFING, GRIMER, SANDSHREW, SPINDA

.VolcanoUncommon:
	db 9
	dw TORKOAL, HGROWLITHE, TRAPINCH, CACNEA, SKARMORY, GEODUDE
	dw CUBONE, GULPIN, AGRIMER

.VolcanoRare:
	db 2
	dw ASHIBOMB, AERODACTYL

.VolcanoRareLate:
	db 1
	dw LARVITAR

.SnowfieldCommon:
	db 10
	dw SWINUB, SNORUNT, SNEASEL, DELIBIRD, SMOOCHUM, SEEL
	dw SPHEAL, SHELLDER, ASANDSHREW, AVULPIX

.SnowfieldUncommon:
	db 7
	dw STANTLER, TEDDIURSA, CLAMPERL, ABSOL, MAREEP, WOOPER
	dw MURKROW

.SnowfieldRare:
	db 2
	dw LAPRAS, SKARMORY2

.SnowfieldRareLate:
	db 0

.RuinsCommon:
	db 13
	dw GASTLY, MISDREAVUS, SHUPPET, DUSKULL, ABRA, DROWZEE
	dw NATU, SPOINK, UNOWN, MURKROW, POOCHYENA, HOUNDOUR
	dw BALTOY

.RuinsUncommon:
	db 14
	dw RALTS, GIRAFARIG, WYNAUT, CHIMECHO, SABLEYE, ABSOL
	dw MR__MIME, LUNATONE, SOLROCK, CUBONE, GPONYTA, AGRIMER
	dw SNEASEL, EKANS

.RuinsRare:
	db 3
	dw PORYGON, KECLEON, HANEEI

.RuinsRareLate:
	db 1
	dw BELDUM

.PeakCommon:
	db 12
	dw MAREEP, ELECTRIKE, MAGNEMITE, VOLTORB, ELEKID, ARON
	dw SPEAROW, SWABLU, NOSEPASS, AGEODUDE, HVOLTORB, VOLTORB2

.PeakUncommon:
	db 10
	dw SKARMORY, GLIGAR, PLUSLE, MINUN, PORYGON, MAWILE
	dw ASANDSHREW, ADIGLETT, MURKROW, TRAPINCH

.PeakRare:
	db 3
	dw EXEGGCUTE2, SKARMORY2, AERODACTYL

.PeakRareLate:
	db 3
	dw DRATINI, BAGON, BELDUM

MirageWildRarity:
; per band: a Random byte below the first is common, below the second uncommon,
; else rare (Early 70/25/5, Mid 50/35/15, Late 35/40/25)
	table_width 2
	db 70 * 256 / 100, 95 * 256 / 100 ; BAND_EARLY
	db 50 * 256 / 100, 85 * 256 / 100 ; BAND_MID
	db 35 * 256 / 100, 75 * 256 / 100 ; BAND_LATE
	assert_table_length NUM_ITEM_BANDS

MACRO wild_strength
; ceiling, a sure bonus below, two bonuses below
	dw \1, \2, \3
ENDM

DEF NO_CEILING EQU $ffff

MirageWildStrength:
; per stage, by the base stat total of a wild (or picked) Pokémon as it arrives, evolved to
; fit the stage: one above the ceiling is drawn again; one below the second figure is sure
; to come with something, one below the third with two things (Mirage_SureBonuses). The
; last row is the Champion's stage's and every endless stage's past it.
	table_width 3 * 2
	wild_strength        475, 290,   0 ; 1
	wild_strength        490, 305,   0 ; 2
	wild_strength        515, 400, 350 ; 3
	wild_strength NO_CEILING, 455, 400 ; 4
	wild_strength NO_CEILING, 470, 440 ; 5
	wild_strength NO_CEILING, 485, 455 ; 6
	wild_strength NO_CEILING, 500, 460 ; 7
	wild_strength NO_CEILING, 510, 470 ; 8
	wild_strength NO_CEILING, 510, 470 ; 9 and on
	assert_table_length CHAMPION_STAGE
