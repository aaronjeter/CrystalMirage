; Crystal Mirage's boss Pokémon: the species a stage's boss can be when it's a raid
; (RUN_BOSS_RAID in game/data/run/run_shape.asm), by the stage's boss type
; (engine/events/mirage_stops.asm, Mirage_StageRaidSpecies).

MACRO stage_bosses
; a boss type, then its species
	db \1, _NARG - 1
	rept _NARG - 1
		shift
		dw \1
	endr
ENDM

MirageStageBosses:
; -1 ends
	; the early tier
	stage_bosses NORMAL,       FURRET, RATICATE, STANTLER
	stage_bosses BUG,          BUTTERFREE, BEEDRILL, ARIADOS
	stage_bosses GRASS,        BAYLEEF, GLOOM, SUNFLORA
	stage_bosses FLYING,       PIDGEOTTO, FEAROW, NOCTOWL
	stage_bosses POISON,       ARBOK, GOLBAT, KOFFING
	stage_bosses ELECTRIC,     RAICHU, FLAAFFY, MAGNEMITE
	; the mid tier
	stage_bosses WATER,        STARMIE, QUAGSIRE, LANTURN
	stage_bosses FIRE,         MAGMAR, RAPIDASH, NINETALES
	stage_bosses ROCK,         GOLEM, SUDOWOODO, OMASTAR
	stage_bosses GROUND,       DONPHAN, SANDSLASH, MAROWAK
	stage_bosses FIGHTING,     PRIMEAPE, HITMONLEE, POLIWRATH
	stage_bosses ICE,          JYNX, DEWGONG, PILOSWINE
	stage_bosses FAIRY,        CLEFABLE, WIGGLYTUFF, TOGETIC
	; the late tier
	stage_bosses PSYCHIC_TYPE, ALAKAZAM, ESPEON, XATU
	stage_bosses GHOST,        GENGAR, MISMAGIUS, DUSKNOIR
	stage_bosses DARK,         UMBREON, HOUNDOOM, HONCHKROW
	stage_bosses STEEL,        STEELIX, SCIZOR, SKARMORY
	stage_bosses DRAGON,       DRAGONITE, KINGDRA, SALAMENCE
	db -1
