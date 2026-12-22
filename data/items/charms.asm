MACRO charm_held
; HELD_* effect, its parameter (as the item with the effect has in ItemAttributes)
	db CHARMKIND_HELD, \1, \2
ENDM

MACRO charm_ability
; ABILITY_*
	db CHARMKIND_ABILITY, \1, 0
ENDM

MACRO charm_stab_type
; type
	db CHARMKIND_STAB_TYPE, \1, 0
ENDM

MACRO charm_stab_moves
; MOVEFLAG_*
	db CHARMKIND_STAB_MOVES, \1, 0
ENDM

MACRO charm_factor
; CHARMKIND_*, the factor's top, its bottom
	db \1, \2, \3
ENDM

Charms::
; indexed by charm constant (constants/charm_constants.asm). A held-effect charm counts as
; the effect once: with an item that has the same effect too, it still applies once.
	table_width CHARM_ENTRY_LENGTH
if DEF(_CHARM_TEST)
	charm_held HELD_LEFTOVERS, 10      ; CHARM_TEST_LEFTOVERS
	charm_held HELD_MACHO_BRACE, 0     ; CHARM_TEST_MACHO_BRACE
	charm_held HELD_ASSAULT_VEST, 0    ; CHARM_TEST_ASSAULT_VEST
	charm_held HELD_CHOICE_SCARF, 0    ; CHARM_TEST_CHOICE_SCARF
	charm_ability ABILITY_LEVITATE     ; CHARM_TEST_LEVITATE
	charm_ability ABILITY_INTIMIDATE   ; CHARM_TEST_INTIMIDATE
	charm_held HELD_POWER_ITEM, 1      ; CHARM_TEST_POWER_BRACER (as Power Bracer)
	charm_held HELD_SAFETY_GOGGLES, 0  ; CHARM_TEST_SAFETY_GOGGLES
endc
	charm_stab_type NORMAL                         ; CHARM_NORMAL
	charm_stab_type FIGHTING                       ; CHARM_FIGHTING
	charm_stab_type FLYING                         ; CHARM_FLYING
	charm_stab_type POISON                         ; CHARM_POISON
	charm_stab_type GROUND                         ; CHARM_GROUND
	charm_stab_type ROCK                           ; CHARM_ROCK
	charm_stab_type BUG                            ; CHARM_BUG
	charm_stab_type GHOST                          ; CHARM_GHOST
	charm_stab_type STEEL                          ; CHARM_STEEL
	charm_stab_type FIRE                           ; CHARM_FIRE
	charm_stab_type WATER                          ; CHARM_WATER
	charm_stab_type GRASS                          ; CHARM_GRASS
	charm_stab_type ELECTRIC                       ; CHARM_ELECTRIC
	charm_stab_type PSYCHIC_TYPE                   ; CHARM_PSYCHIC
	charm_stab_type ICE                            ; CHARM_ICE
	charm_stab_type DRAGON                         ; CHARM_DRAGON
	charm_stab_type DARK                           ; CHARM_DARK
	charm_stab_type FAIRY                          ; CHARM_FAIRY
	charm_stab_moves MOVEFLAG_PUNCH                ; CHARM_FIST
	charm_stab_moves MOVEFLAG_BITE                 ; CHARM_FANG
	charm_stab_moves MOVEFLAG_SLICING              ; CHARM_BLADE
	charm_stab_moves MOVEFLAG_SOUND                ; CHARM_ECHO
	charm_factor CHARMKIND_SUPER_EFFECTIVE, 11, 10 ; CHARM_WILD
	charm_factor CHARMKIND_ATTACK, 23, 20          ; CHARM_EDGE
	charm_factor CHARMKIND_SP_ATK, 23, 20          ; CHARM_FOCUS
	charm_factor CHARMKIND_SPEED, 0, 0             ; CHARM_HASTE
	charm_factor CHARMKIND_DEFENSES, 10, 11        ; CHARM_GUARD
	charm_ability ABILITY_LEVITATE                 ; CHARM_FLOAT
	charm_ability ABILITY_WATER_ABSORB             ; CHARM_SOAK
	charm_ability ABILITY_VOLT_ABSORB              ; CHARM_VOLT
	charm_ability ABILITY_FLASH_FIRE               ; CHARM_FLAME
	charm_ability ABILITY_SAP_SIPPER               ; CHARM_SAP
	charm_ability ABILITY_LIGHTNING_ROD            ; CHARM_ROD
	charm_ability ABILITY_STORM_DRAIN              ; CHARM_DRAIN
	charm_ability ABILITY_INSOMNIA                 ; CHARM_AWAKE
	charm_ability ABILITY_OWN_TEMPO                ; CHARM_CALM
	charm_ability ABILITY_DRIZZLE                  ; CHARM_RAIN
	charm_ability ABILITY_DROUGHT                  ; CHARM_SUN
	charm_ability ABILITY_SAND_STREAM              ; CHARM_SAND
	charm_ability ABILITY_SNOW_WARNING             ; CHARM_SNOW
	charm_ability ABILITY_ELECTRIC_SURGE           ; CHARM_SPARK
	charm_ability ABILITY_GRASSY_SURGE             ; CHARM_MEADOW
	charm_ability ABILITY_MISTY_SURGE              ; CHARM_MISTY
	charm_ability ABILITY_PSYCHIC_SURGE            ; CHARM_MIND
	charm_ability ABILITY_INTIMIDATE               ; CHARM_SCARE
	charm_ability ABILITY_MYSTIFY                  ; CHARM_DAZE
	charm_ability ABILITY_SNARE                    ; CHARM_SNARE
	charm_ability ABILITY_FRIEND_GUARD             ; CHARM_PAL
	charm_ability ABILITY_TELEPATHY                ; CHARM_LINK
	assert_table_length NUM_CHARMS
