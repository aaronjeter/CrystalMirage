; The starters Celebi offers: a run's first Pokémon is one of 3 (MirageOfferStarters), each
; offer of a different first type (the species' own first type, as in its base data). The
; base pool, then the variants the milestones add (MirageDrawStarter), then the lists of
; the Dragon's Path and of a legendary start. The first NUM_POOL_STARTERS entries have a
; bit each in wChampionStarters and wFavourites.

MACRO starter
; species, its first type
	dw \1
	db \2
ENDM

MirageStarters:
	starter BULBASAUR,  GRASS
	starter CHARMANDER, FIRE
	starter SQUIRTLE,   WATER
	starter CHIKORITA,  GRASS
	starter CYNDAQUIL,  FIRE
	starter TOTODILE,   WATER
	starter TREECKO,    GRASS
	starter TORCHIC,    FIRE
	starter MUDKIP,     WATER
	starter PICHU,      ELECTRIC
	starter MACHOP,     FIGHTING
	starter GEODUDE,    ROCK
	starter GASTLY,     GHOST
	starter ABRA,       PSYCHIC_TYPE
	starter GROWLITHE,  FIRE
	starter MAREEP,     ELECTRIC
	starter HOUNDOUR,   DARK
	starter RALTS,      PSYCHIC_TYPE
	starter ARON,       STEEL
	starter TRAPINCH,   GROUND
	starter SWINUB,     ICE
	starter EEVEE,      NORMAL
	starter KURUSU,     WATER
	starter HONOBEA,    FIRE
	assert (@ - MirageStarters) / 3 == NUM_BASE_STARTERS
	; with MILESTONE_CHAMPION
	starter CYNDAQUIL2, FIRE
	starter TOTODILE2,  WATER
	starter CHIKORITA2, GRASS
	assert (@ - MirageStarters) / 3 == NUM_BASE_STARTERS + NUM_FIRST_VARIANTS
	; with MILESTONE_THREE_STARTERS
	starter KOTORA,     ELECTRIC
	starter ABRA2,      PSYCHIC_TYPE
	starter VULPIX2,    FIRE
	starter PONYTA2,    FIRE
	assert (@ - MirageStarters) / 3 == NUM_POOL_STARTERS
	; the Dragon's Path
	starter DRATINI,    DRAGON
	starter LARVITAR,   ROCK
	starter BAGON,      DRAGON
	starter BELDUM,     STEEL
	assert (@ - MirageStarters) / 3 == FIRST_LEGEND_STARTER
	; a legendary start
	starter ARTICUNO,   ICE
	starter ZAPDOS,     ELECTRIC
	starter MOLTRES,    FIRE
	starter RAIKOU,     ELECTRIC
	starter ENTEI,      FIRE
	starter SUICUNE,    WATER
	starter REGIROCK,   ROCK
	starter REGICE,     ICE
	starter REGISTEEL,  STEEL
	starter LATIAS,     DRAGON
	starter LATIOS,     DRAGON
	assert (@ - MirageStarters) / 3 == FIRST_LEGEND_STARTER + NUM_LEGEND_STARTERS
