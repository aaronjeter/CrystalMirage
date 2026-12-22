; The starters Celebi offers (roguelike.md, base pool): a run starts with four picks of one
; from 3 (MirageOfferStarters), each offer of a different first type (the species' own
; first type, as in its base data). The unlockable and challenge lists come in M8.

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
DEF NUM_MIRAGE_STARTERS EQU (@ - MirageStarters) / 3
