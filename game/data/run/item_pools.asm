; Item pick pools (claude/roguelike-items.md): per theme and stage band, a list in which
; each item appears by its odds: common 3 times, uncommon 2, rare once. A pick draws
; evenly from the list. Mega stones, Light Ball and Thick Club (party-only) come later.
; Generated from the tables in roguelike-items.md; edit the lists here. No vitamins, Power
; items or Macho Brace: stats don't read EVs (STATS_AT_MAX_EVS).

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
; each theme with a list (MIRAGE_POOL_*): Early, Mid, Late (Evolution: Late is Mid's; the
; Trickster's cache: one list). MIRAGE_MEGA_SLOT draws a Mega stone someone can use (stage 5 on).
	dw RecoveryPoolEarly, RecoveryPoolMid, RecoveryPoolLate
	dw PowerPoolEarly, PowerPoolMid, PowerPoolLate
	dw UtilityPoolEarly, UtilityPoolMid, UtilityPoolLate
	dw EvolutionPoolEarly, EvolutionPoolMid, EvolutionPoolMid
	dw TricksterPoolEarly, TricksterPoolEarly, TricksterPoolEarly

MiragePoolRares:
; per list in MirageItemPools: how many items at its end are rare (listed once)
	db 1, 2, 2 ; Recovery
	db 1, 4, 3 ; Power
	db 0, 0, 2 ; Utility
	db 0, 0, 0 ; Evolution
	db 1, 1, 1 ; Trickster

RecoveryPoolEarly:
	db (.end - RecoveryPoolEarly - 1) / 2
	pool_items 3, POTION, SUPER_POTION, ANTIDOTE, PARLYZ_HEAL, BURN_HEAL, AWAKENING
	pool_items 3, ICE_HEAL, ORAN_BERRY, FRESH_WATER
	pool_items 2, FULL_HEAL, ETHER, SITRUS_BERRY, ENERGY_ROOT, MOOMOO_MILK
	pool_items 1, REVIVE
.end
	assert .end - RecoveryPoolEarly > 1, "an empty item pool"

RecoveryPoolMid:
	db (.end - RecoveryPoolMid - 1) / 2
	pool_items 3, SUPER_POTION, HYPER_POTION, FULL_HEAL, SITRUS_BERRY, ETHER
	pool_items 2, MAX_ETHER, ELIXER, LEMONADE, LUM_BERRY, ENERGY_ROOT
	pool_items 1, REVIVE, REVIVAL_HERB
.end
	assert .end - RecoveryPoolMid > 1, "an empty item pool"

RecoveryPoolLate:
	db (.end - RecoveryPoolLate - 1) / 2
	pool_items 3, HYPER_POTION, MAX_POTION, FULL_HEAL, MAX_ETHER
	pool_items 2, FULL_RESTORE, ELIXER, MAX_ELIXER, LUM_BERRY
	pool_items 1, MAX_REVIVE, REVIVE
.end
	assert .end - RecoveryPoolLate > 1, "an empty item pool"

PowerPoolEarly:
	db (.end - PowerPoolEarly - 1) / 2
	pool_items 3, LEFTOVERS, SHELL_BELL, QUICK_CLAW, SCOPE_LENS, FOCUS_BAND, MUSCLE_BAND
	pool_items 3, WISE_GLASSES
	pool_items 2, EXPERT_BELT, ROCKY_HELMET, EVIOLITE
	pool_items 1, LIFE_ORB
.end
	assert .end - PowerPoolEarly > 1, "an empty item pool"

PowerPoolMid:
	db (.end - PowerPoolMid - 1) / 2
	pool_items 3, LEFTOVERS, EXPERT_BELT, MUSCLE_BAND, WISE_GLASSES, ROCKY_HELMET, FOCUS_SASH
	pool_items 3, EVIOLITE
	pool_items 2, LIFE_ORB, ASSAULT_VEST, CHOICE_SCARF
	pool_items 1, CHOICE_BAND, CHOICE_SPECS, WEAKNESS_POLICY, MIRAGE_MEGA_SLOT
.end
	assert .end - PowerPoolMid > 1, "an empty item pool"

PowerPoolLate:
	db (.end - PowerPoolLate - 1) / 2
	pool_items 3, LIFE_ORB, LEFTOVERS, FOCUS_SASH, ASSAULT_VEST, EXPERT_BELT
	pool_items 2, CHOICE_BAND, CHOICE_SPECS, CHOICE_SCARF, WEAKNESS_POLICY, LOADED_DICE
	pool_items 1, MIRAGE_MEGA_SLOT, LIGHT_BALL, THICK_CLUB
.end
	assert .end - PowerPoolLate > 1, "an empty item pool"

EvolutionPoolEarly:
	db (.end - EvolutionPoolEarly - 1) / 2
	pool_items 3, FIRE_STONE, WATER_STONE, THUNDERSTONE, LEAF_STONE, MOON_STONE, EVERSTONE
.end
	assert .end - EvolutionPoolEarly > 1, "an empty item pool"

EvolutionPoolMid:
	db (.end - EvolutionPoolMid - 1) / 2
	pool_items 3, FIRE_STONE, WATER_STONE, THUNDERSTONE, LEAF_STONE, MOON_STONE, EVERSTONE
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

UtilityPoolEarly:
	db (.end - UtilityPoolEarly - 1) / 2
	pool_items 3, CHARCOAL, MYSTIC_WATER, MIRACLE_SEED, MAGNET, NEVERMELTICE, BLACKBELT_I
	pool_items 3, POISON_BARB, SOFT_SAND, SHARP_BEAK, TWISTEDSPOON, SILVERPOWDER, HARD_STONE
	pool_items 3, SPELL_TAG, DRAGON_FANG, BLACKGLASSES, METAL_COAT, PINK_BOW, LIECHI_BERRY
	pool_items 3, GANLON_BERRY, SALAC_BERRY, PETAYA_BERRY, APICOT_BERRY, CHERI_BERRY, CHESTO_BERRY
	pool_items 3, PECHA_BERRY, RAWST_BERRY, ASPEAR_BERRY, PERSIM_BERRY, BRIGHTPOWDER, WIDE_LENS
	pool_items 3, ZOOM_LENS
.end
	assert .end - UtilityPoolEarly > 1, "an empty item pool"

UtilityPoolMid:
	db (.end - UtilityPoolMid - 1) / 2
	pool_items 3, CHARCOAL, MYSTIC_WATER, MIRACLE_SEED, MAGNET, NEVERMELTICE, BLACKBELT_I
	pool_items 3, POISON_BARB, SOFT_SAND, SHARP_BEAK, TWISTEDSPOON, SILVERPOWDER, HARD_STONE
	pool_items 3, SPELL_TAG, DRAGON_FANG, BLACKGLASSES, METAL_COAT, PINK_BOW, LUM_BERRY
	pool_items 3, SITRUS_BERRY, LIECHI_BERRY, GANLON_BERRY, SALAC_BERRY, PETAYA_BERRY, APICOT_BERRY
	pool_items 3, WHITE_HERB, MENTAL_HERB, POWER_HERB, AIR_BALLOON, LIGHT_CLAY, SAFETY_GOGGLES
	pool_items 3, BIG_ROOT, BINDING_BAND, METRONOME_ITEM, ABSORB_BULB, CELL_BATTERY, SNOWBALL
	pool_items 3, LUMINOUS_MOSS
.end
	assert .end - UtilityPoolMid > 1, "an empty item pool"

UtilityPoolLate:
	db (.end - UtilityPoolLate - 1) / 2
	pool_items 3, CHARCOAL, MYSTIC_WATER, MIRACLE_SEED, MAGNET, NEVERMELTICE, BLACKBELT_I
	pool_items 3, POISON_BARB, SOFT_SAND, SHARP_BEAK, TWISTEDSPOON, SILVERPOWDER, HARD_STONE
	pool_items 3, SPELL_TAG, DRAGON_FANG, BLACKGLASSES, METAL_COAT, PINK_BOW, LUM_BERRY
	pool_items 3, SITRUS_BERRY, LIECHI_BERRY, GANLON_BERRY, SALAC_BERRY, PETAYA_BERRY, APICOT_BERRY
	pool_items 3, WHITE_HERB, MENTAL_HERB, POWER_HERB, AIR_BALLOON, LIGHT_CLAY, SAFETY_GOGGLES
	pool_items 3, BIG_ROOT, BINDING_BAND, METRONOME_ITEM, ABSORB_BULB, CELL_BATTERY, SNOWBALL
	pool_items 3, LUMINOUS_MOSS
	pool_items 2, ABILITY_CAPSULE
	pool_items 1, ABILITY_PATCH, PP_UP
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

MirageMegaStones:
; offered (MIRAGE_MEGA_SLOT) only when a party Pokémon can Mega Evolve with it
	dw KANTOITE_X, KANTOITE_Y, JOHTOITE_X, HOENNITE_X
DEF NUM_MIRAGE_MEGA_STONES EQU (@ - MirageMegaStones) / 2
	dw 0
