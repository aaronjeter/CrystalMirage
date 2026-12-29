; Item pick pools (roguelike-items.md): per theme and stage band, a list in which
; each item appears by its odds: common 3 times, uncommon 2, rare once. A pick draws
; evenly from the list. No vitamins, Power items or Macho Brace: stats don't read EVs
; (STATS_AT_MAX_EVS).

MACRO pool_items
; odds, items...
	DEF _odds = \1
	SHIFT
	REPT _NARG
		REPT _odds
			dw \1
		ENDR
		SHIFT
	ENDR
ENDM

MirageItemPools:
; each list (MIRAGE_POOL_*): Early, Mid, Late (Evolution: Late is Mid's; the Trickster's
; cache: one list). MIRAGE_MEGA_SLOT draws a Mega stone someone can use (stage 5 on),
; MIRAGE_BOOSTER_SLOT the item that boosts a type of a party Pokémon (once a pick),
; MIRAGE_EVOLUTION_SLOT one of the Evolution list that a party Pokémon evolves with.
	dw RecoveryPoolEarly, RecoveryPoolMid, RecoveryPoolLate
	dw PowerPoolEarly, PowerPoolMid, PowerPoolLate
	dw UtilityPoolEarly, UtilityPoolMid, UtilityPoolLate
	dw EvolutionPoolEarly, EvolutionPoolMid, EvolutionPoolMid
	dw TricksterPoolEarly, TricksterPoolEarly, TricksterPoolEarly
	dw RecoveryPPPoolEarly, RecoveryPPPoolMid, RecoveryPPPoolLate
	dw RecoveryPremiumPoolEarly, RecoveryPremiumPoolMid, RecoveryPremiumPoolLate

MiragePoolRares:
; per list of the first five in MirageItemPools: how many items at its end are rare
; (listed once)
	db 0, 0, 0 ; Recovery
	db 2, 4, 1 ; Power
	db 2, 2, 2 ; Utility
	db 0, 0, 0 ; Evolution
	db 1, 1, 1 ; Trickster

; A Recovery node offers a rest (Mirage_RecoveryOffers), an item that heals HP
; (MIRAGE_POOL_RECOVERY) or one for PP or status, and a premium one; a won trainer stop one
; of each of the first two lists.
RecoveryPoolEarly:
	db (.end - RecoveryPoolEarly - 1) / 2
	pool_items 1, SUPER_POTION, FRESH_WATER, MOOMOO_MILK
.end
	assert .end - RecoveryPoolEarly > 1, "an empty item pool"

RecoveryPoolMid:
	db (.end - RecoveryPoolMid - 1) / 2
	pool_items 1, HYPER_POTION, MOOMOO_MILK, LEMONADE
.end
	assert .end - RecoveryPoolMid > 1, "an empty item pool"

RecoveryPoolLate:
	db (.end - RecoveryPoolLate - 1) / 2
	pool_items 1, HYPER_POTION, MAX_POTION, ENERGY_ROOT
.end
	assert .end - RecoveryPoolLate > 1, "an empty item pool"

RecoveryPPPoolEarly:
	db (.end - RecoveryPPPoolEarly - 1) / 2
	pool_items 1, ETHER, FULL_HEAL
.end
	assert .end - RecoveryPPPoolEarly > 1, "an empty item pool"

RecoveryPPPoolMid:
	db (.end - RecoveryPPPoolMid - 1) / 2
	pool_items 3, MAX_ETHER, ELIXER, FULL_HEAL
	pool_items 1, PP_UP
.end
	assert .end - RecoveryPPPoolMid > 1, "an empty item pool"

RecoveryPPPoolLate:
	db (.end - RecoveryPPPoolLate - 1) / 2
	pool_items 3, MAX_ETHER, MAX_ELIXER, FULL_HEAL
	pool_items 1, PP_UP
.end
	assert .end - RecoveryPPPoolLate > 1, "an empty item pool"

RecoveryPremiumPoolEarly:
	db (.end - RecoveryPremiumPoolEarly - 1) / 2
	pool_items 5, HYPER_POTION, ENERGY_ROOT
	pool_items 1, REVIVE
.end
	assert .end - RecoveryPremiumPoolEarly > 1, "an empty item pool"

RecoveryPremiumPoolMid:
	db (.end - RecoveryPremiumPoolMid - 1) / 2
	pool_items 4, MAX_POTION, FULL_RESTORE
	pool_items 1, REVIVE, REVIVAL_HERB
.end
	assert .end - RecoveryPremiumPoolMid > 1, "an empty item pool"

RecoveryPremiumPoolLate:
	db (.end - RecoveryPremiumPoolLate - 1) / 2
	pool_items 4, FULL_RESTORE
	pool_items 1, MAX_REVIVE
.end
	assert .end - RecoveryPremiumPoolLate > 1, "an empty item pool"

MirageBundles:
; per stage band: the items a Recovery node offers more than one of (dw item, db count; 0 ends)
	dw .Early, .Mid, .Late

.Early:
	dwb SUPER_POTION, 2
	dwb FRESH_WATER, 2
	dwb ETHER, 2
	dwb FULL_HEAL, 2
	dw 0

.Mid:
	dwb HYPER_POTION, 2
	dwb MOOMOO_MILK, 2
	dwb LEMONADE, 3
	dwb FULL_HEAL, 2
	dw 0

.Late:
	dwb HYPER_POTION, 3
	dwb MAX_POTION, 2
	dwb ENERGY_ROOT, 2
	dwb MAX_ETHER, 2
	dwb FULL_HEAL, 3
	dwb FULL_RESTORE, 2
	dw 0

PowerPoolEarly:
	db (.end - PowerPoolEarly - 1) / 2
	pool_items 3, SITRUS_BERRY, MUSCLE_BAND, WISE_GLASSES, SCOPE_LENS, QUICK_CLAW, SHELL_BELL
	pool_items 2, LEFTOVERS, EXPERT_BELT, ROCKY_HELMET, LUM_BERRY
	pool_items 1, LIFE_ORB, FOCUS_SASH
.end
	assert .end - PowerPoolEarly > 1, "an empty item pool"

PowerPoolMid:
	db (.end - PowerPoolMid - 1) / 2
	pool_items 3, LEFTOVERS, EXPERT_BELT, SITRUS_BERRY, LUM_BERRY, ROCKY_HELMET, MUSCLE_BAND
	pool_items 3, WISE_GLASSES
	pool_items 2, LIFE_ORB, ASSAULT_VEST, FOCUS_SASH, CHOICE_SCARF
	pool_items 1, CHOICE_BAND, CHOICE_SPECS, WEAKNESS_POLICY, MIRAGE_MEGA_SLOT
.end
	assert .end - PowerPoolMid > 1, "an empty item pool"

PowerPoolLate:
	db (.end - PowerPoolLate - 1) / 2
	pool_items 3, LIFE_ORB, LEFTOVERS, FOCUS_SASH, ASSAULT_VEST, EXPERT_BELT, LUM_BERRY
	pool_items 2, CHOICE_BAND, CHOICE_SPECS, CHOICE_SCARF, WEAKNESS_POLICY
	pool_items 1, MIRAGE_MEGA_SLOT
.end
	assert .end - PowerPoolLate > 1, "an empty item pool"

EvolutionPoolEarly:
	db (.end - EvolutionPoolEarly - 1) / 2
	pool_items 3, FIRE_STONE, WATER_STONE, THUNDERSTONE, LEAF_STONE, MOON_STONE
.end
	assert .end - EvolutionPoolEarly > 1, "an empty item pool"

EvolutionPoolMid:
	db (.end - EvolutionPoolMid - 1) / 2
	pool_items 3, FIRE_STONE, WATER_STONE, THUNDERSTONE, LEAF_STONE, MOON_STONE
	pool_items 3, SUN_STONE, DAWN_STONE, ICE_STONE, METAL_COAT, KINGS_ROCK, DRAGON_SCALE
	pool_items 3, UP_GRADE, DRAGON_FANG
.end
	assert .end - EvolutionPoolMid > 1, "an empty item pool"

TricksterPoolEarly:
	db (.end - TricksterPoolEarly - 1) / 2
	pool_items 3, REROLL_TOKEN, SKIP_TICKET
	pool_items 2, NORMAL_BOX, CELEBI_LEAF
	pool_items 1, GORGEOUS_BOX
.end
	assert .end - TricksterPoolEarly > 1, "an empty item pool"

; Utility: the niche items some builds want. Light Ball and Thick Club need their species
; (MirageItemUsers).
UtilityPoolEarly:
	db (.end - UtilityPoolEarly - 1) / 2
	pool_items 6, MIRAGE_BOOSTER_SLOT
	pool_items 4, MIRAGE_EVOLUTION_SLOT
	pool_items 3, WIDE_LENS, BRIGHTPOWDER, FOCUS_BAND, EVIOLITE, KINGS_ROCK, BIG_ROOT
	pool_items 3, BINDING_BAND
	pool_items 2, LIECHI_BERRY, GANLON_BERRY, SALAC_BERRY, PETAYA_BERRY, APICOT_BERRY, ZOOM_LENS
	pool_items 2, METRONOME_ITEM, AIR_BALLOON, WHITE_HERB, MENTAL_HERB
	pool_items 2, ABILITY_CAPSULE
	pool_items 1, FLAME_ORB, TOXIC_ORB
.end
	assert .end - UtilityPoolEarly > 1, "an empty item pool"

UtilityPoolMid:
	db (.end - UtilityPoolMid - 1) / 2
	pool_items 4, MIRAGE_BOOSTER_SLOT, MIRAGE_EVOLUTION_SLOT
	pool_items 3, EVIOLITE, AIR_BALLOON, LIGHT_CLAY, POWER_HERB, METRONOME_ITEM, LOADED_DICE
	pool_items 3, KINGS_ROCK, SAFETY_GOGGLES, HEAVY_BOOTS, WHITE_HERB, MENTAL_HERB
	pool_items 2, FLAME_ORB, TOXIC_ORB, BLACK_SLUDGE, BIG_ROOT, BINDING_BAND, WIDE_LENS
	pool_items 2, ZOOM_LENS, FOCUS_BAND, BRIGHTPOWDER, LIECHI_BERRY, GANLON_BERRY, SALAC_BERRY
	pool_items 2, PETAYA_BERRY, APICOT_BERRY, ABSORB_BULB, CELL_BATTERY, SNOWBALL, LUMINOUS_MOSS
	pool_items 2, ABILITY_CAPSULE, ABILITY_PATCH
	pool_items 1, LIGHT_BALL, THICK_CLUB
.end
	assert .end - UtilityPoolMid > 1, "an empty item pool"

UtilityPoolLate:
	db (.end - UtilityPoolLate - 1) / 2
	pool_items 3, MIRAGE_BOOSTER_SLOT, FLAME_ORB, TOXIC_ORB, BLACK_SLUDGE, LIGHT_CLAY, POWER_HERB
	pool_items 3, LOADED_DICE, AIR_BALLOON, HEAVY_BOOTS, SAFETY_GOGGLES, METRONOME_ITEM, KINGS_ROCK
	pool_items 2, WHITE_HERB, MENTAL_HERB, BIG_ROOT, BINDING_BAND, WIDE_LENS, ZOOM_LENS
	pool_items 2, FOCUS_BAND, BRIGHTPOWDER, LIECHI_BERRY, GANLON_BERRY, SALAC_BERRY, PETAYA_BERRY
	pool_items 2, APICOT_BERRY, ABSORB_BULB, CELL_BATTERY, SNOWBALL, LUMINOUS_MOSS, ABILITY_CAPSULE
	pool_items 2, ABILITY_PATCH, MIRAGE_EVOLUTION_SLOT
	pool_items 1, LIGHT_BALL, THICK_CLUB
.end
	assert .end - UtilityPoolLate > 1, "an empty item pool"

MirageMovePools:
; the Moves theme's moves per stage band (roguelike-items.md): db count, dw moves
	dw MovePoolEarly, MovePoolMid, MovePoolLate

MovePoolEarly:
	db 39
	dw HEADBUTT, ROLLOUT, ROCK_SMASH, MUD_SLAP, ICY_WIND, SWIFT
	dw FURY_CUTTER, FIRE_FANG, ICE_FANG, THUNDER_FANG, POISON_FANG, ROCK_TOMB
	dw SHOCK_WAVE, AERIAL_ACE, BUBBLEBEAM, MAGICAL_LEAF, GRASS_KNOT, STEEL_WING
	dw DRAGONBREATH, THIEF, FACADE, HIDDEN_POWER, TOXIC, PROTECT
	dw THUNDER_WAVE, RAIN_DANCE, SUNNY_DAY, SANDSTORM, SNOWSCAPE, REST
	dw SLEEP_TALK, SUBSTITUTE, REFLECT, LIGHT_SCREEN, TAUNT, WILLOWISP
	dw ROAR, CURSE, ATTRACT

MovePoolMid:
	db 41
	dw DARK_PULSE, FLASHCANNON, SHADOW_BALL, PSYCHIC_M, ZEN_HEADBUTT, DRAIN_PUNCH
	dw BRICK_BREAK, FIRE_PUNCH, ICE_PUNCH, THUNDERPUNCH, DRAGON_CLAW, SHADOW_CLAW
	dw ROCK_SLIDE, POISON_JAB, SLUDGE_BOMB, GIGA_DRAIN, SCALD, IRON_TAIL
	dw PLAY_ROUGH, DIG, BODY_SLAM, ANCIENTPOWER, RETURN, HYPER_VOICE
	dw EARTHPOWER, SLUDGE_WAVE, DYNAMICPUNCH, ZAP_CANNON, DREAM_EATER, BULK_UP
	dw CALM_MIND, KNOCK_OFF, U_TURN, VOLT_SWITCH, AQUA_TAIL, SNARL
	dw ELECTRO_WEB, ENCORE, HEAL_BELL, AQUA_RING, SAFEGUARD

MovePoolLate:
	db 17
	dw EARTHQUAKE, THUNDER, BLIZZARD, FIRE_BLAST, SOLARBEAM, HYPER_BEAM
	dw PSYCHIC_M, SHADOW_BALL, DARK_PULSE, FLASHCANNON, SLUDGE_WAVE, EARTHPOWER
	dw FLAMETHROWER, THUNDERBOLT, ICE_BEAM, KNOCK_OFF, U_TURN
MirageBoosterItems:
; a type, the held item that boosts it (a won trainer stop offers the stage boss's)
	db FIRE
	dw CHARCOAL
	db WATER
	dw MYSTIC_WATER
	db GRASS
	dw MIRACLE_SEED
	db ELECTRIC
	dw MAGNET
	db ICE
	dw NEVERMELTICE
	db FIGHTING
	dw BLACKBELT_I
	db POISON
	dw POISON_BARB
	db GROUND
	dw SOFT_SAND
	db FLYING
	dw SHARP_BEAK
	db PSYCHIC_TYPE
	dw TWISTEDSPOON
	db BUG
	dw SILVERPOWDER
	db ROCK
	dw HARD_STONE
	db GHOST
	dw SPELL_TAG
	db DRAGON
	dw DRAGON_FANG
	db DARK
	dw BLACKGLASSES
	db STEEL
	dw METAL_COAT
	db FAIRY
	dw PINK_BOW
	db -1 ; Normal has none

MirageItemUsers:
; an item offered only when a party Pokémon is one of its species: dw item, dw species..., 0
	dw LIGHT_BALL, PICHU, PIKACHU, 0
	dw THICK_CLUB, CUBONE, MAROWAK, 0
	dw 0

; MirageItemFits' tests: a party Pokemon...
	const_def
	const MIRAGE_FIT_ANY      ; none: the item fits whenever it may be offered
	const MIRAGE_FIT_EVOLVES  ; that an Eviolite works for
	const MIRAGE_FIT_TYPE     ; of one of 3 types
	const MIRAGE_FIT_ABILITY  ; with an ability, and neither of 2 types
	const MIRAGE_FIT_EFFECT   ; with a move of one of 3 effects
	const MIRAGE_FIT_ACCURACY ; with a move less accurate than this

MACRO item_fits
; item, test, up to 3 parameters (the last one fills the rest)
	dw \1
	db \2
	DEF _last = 0
	IF _NARG >= 3
		DEF _last = \3
	ENDC
	db _last
	IF _NARG >= 4
		DEF _last = \4
	ENDC
	db _last
	IF _NARG >= 5
		DEF _last = \5
	ENDC
	db _last
ENDM

MirageItemFits:
; when a Utility item fits the party (one of a Utility pick's offers does); an item may
; have several rows
	item_fits MIRAGE_BOOSTER_SLOT, MIRAGE_FIT_ANY
	item_fits MIRAGE_EVOLUTION_SLOT, MIRAGE_FIT_ANY
	item_fits LIGHT_BALL, MIRAGE_FIT_ANY
	item_fits THICK_CLUB, MIRAGE_FIT_ANY
	item_fits EVIOLITE, MIRAGE_FIT_EVOLVES
	item_fits BLACK_SLUDGE, MIRAGE_FIT_TYPE, POISON
	item_fits FLAME_ORB, MIRAGE_FIT_ABILITY, ABILITY_GUTS, FIRE
	item_fits TOXIC_ORB, MIRAGE_FIT_ABILITY, ABILITY_GUTS, POISON, STEEL
	item_fits TOXIC_ORB, MIRAGE_FIT_ABILITY, ABILITY_POISON_HEAL, POISON, STEEL
	item_fits LIGHT_CLAY, MIRAGE_FIT_EFFECT, EFFECT_REFLECT, EFFECT_LIGHT_SCREEN, EFFECT_AURORA_VEIL
	item_fits POWER_HERB, MIRAGE_FIT_EFFECT, EFFECT_SOLARBEAM, EFFECT_FLY, EFFECT_SKULL_BASH
	item_fits BIG_ROOT, MIRAGE_FIT_EFFECT, EFFECT_LEECH_HIT, EFFECT_LEECH_SEED, EFFECT_DREAM_EATER
	item_fits LOADED_DICE, MIRAGE_FIT_EFFECT, EFFECT_MULTI_HIT
	item_fits BINDING_BAND, MIRAGE_FIT_EFFECT, EFFECT_TRAP_TARGET
	item_fits WIDE_LENS, MIRAGE_FIT_ACCURACY, 90 percent
	item_fits ZOOM_LENS, MIRAGE_FIT_ACCURACY, 90 percent
	dw 0

MirageMegaStones:
; offered (MIRAGE_MEGA_SLOT) only when a party Pokémon can Mega Evolve with it
	dw KANTOITE_X, KANTOITE_Y, JOHTOITE_X, HOENNITE_X
DEF NUM_MIRAGE_MEGA_STONES EQU (@ - MirageMegaStones) / 2
	dw 0
