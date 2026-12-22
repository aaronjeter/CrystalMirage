; Charms (engine/battle/charms.asm): one slot per party Pokémon (MON_CHARM), worn
; only in the party. In battle a charm adds a passive held effect or an ability to
; its wearer. The run's charm rounds give them (engine/events/mirage_charms.asm).

DEF CHARM_INDEX_MASK EQU %01111111 ; MON_CHARM: the charm (bit 7 is spare)

; Charms entry kinds
	const_def
	const CHARMKIND_NONE
	const CHARMKIND_HELD    ; a passive held effect: HELD_*, its parameter
	const CHARMKIND_ABILITY ; an extra ability: ABILITY_*
	const CHARMKIND_STAB_TYPE  ; the same-type bonus for the moves of a type
	const CHARMKIND_STAB_MOVES ; the same-type bonus for the moves with a MOVEFLAG_*
; damage factors: the damage is multiplied by the first parameter over the second
	const CHARMKIND_ATTACK   ; the wearer's physical moves
	const CHARMKIND_SP_ATK   ; the wearer's special moves
	const CHARMKIND_DEFENSES ; the moves that hit the wearer
	const CHARMKIND_SUPER_EFFECTIVE ; the wearer's super-effective moves
	const CHARMKIND_SPEED ; the wearer's Speed (CharmSpeed; no parameters)

DEF CHARM_ENTRY_LENGTH EQU 3 ; kind, two parameters

; charm constants (0: none)
; indexes for:
; - Charms (see data/items/charms.asm)
; - CharmNames (see data/charms/names.asm)
; - CharmDescriptions (see data/charms/descriptions.asm)
; - CharmPictures (see data/charms/pictures.asm)
; - MirageCharmOdds (see game/data/run/charm_rounds.asm)
	const_def 1
if DEF(_CHARM_TEST)
; test builds only (tools/claude_emu/test_charms.py)
	const CHARM_TEST_LEFTOVERS
	const CHARM_TEST_MACHO_BRACE
	const CHARM_TEST_ASSAULT_VEST
	const CHARM_TEST_CHOICE_SCARF
	const CHARM_TEST_LEVITATE
	const CHARM_TEST_INTIMIDATE
	const CHARM_TEST_POWER_BRACER
	const CHARM_TEST_SAFETY_GOGGLES
endc
DEF FIRST_MIRAGE_CHARM EQU const_value
	const CHARM_NORMAL
	const CHARM_FIGHTING
	const CHARM_FLYING
	const CHARM_POISON
	const CHARM_GROUND
	const CHARM_ROCK
	const CHARM_BUG
	const CHARM_GHOST
	const CHARM_STEEL
	const CHARM_FIRE
	const CHARM_WATER
	const CHARM_GRASS
	const CHARM_ELECTRIC
	const CHARM_PSYCHIC
	const CHARM_ICE
	const CHARM_DRAGON
	const CHARM_DARK
	const CHARM_FAIRY
	const CHARM_FIST
	const CHARM_FANG
	const CHARM_BLADE
	const CHARM_ECHO
	const CHARM_WILD
	const CHARM_EDGE
	const CHARM_FOCUS
	const CHARM_HASTE
	const CHARM_GUARD
	const CHARM_FLOAT
	const CHARM_SOAK
	const CHARM_VOLT
	const CHARM_FLAME
	const CHARM_SAP
	const CHARM_ROD
	const CHARM_DRAIN
	const CHARM_AWAKE
	const CHARM_CALM
	const CHARM_RAIN
	const CHARM_SUN
	const CHARM_SAND
	const CHARM_SNOW
	const CHARM_SPARK
	const CHARM_MEADOW
	const CHARM_MISTY
	const CHARM_MIND
	const CHARM_SCARE
	const CHARM_DAZE
	const CHARM_SNARE
	const CHARM_PAL
	const CHARM_LINK
DEF NUM_CHARMS EQU const_value - 1
DEF NUM_MIRAGE_CHARMS EQU const_value - FIRST_MIRAGE_CHARM
	assert NUM_CHARMS <= CHARM_INDEX_MASK
