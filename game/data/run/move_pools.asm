; The Moves theme's lists (roguelike-move-lists.md; Mirage_MoveOffers). A pick offers one
; move of each role: coverage, utility and build. In a list each move appears by its odds
; (pool_items); a pick draws evenly from it.

MirageCoverageMoves:
; an attacking type, then its attacks per stage band (Early, Mid, Late); -1 ends. A pick
; takes one of the types that are super effective against the boss it aims at.
	db FIRE
	dw FireMovesEarly, FireMovesMid, FireMovesLate
	db WATER
	dw WaterMovesEarly, WaterMovesMid, WaterMovesLate
	db GRASS
	dw GrassMovesEarly, GrassMovesMid, GrassMovesLate
	db ELECTRIC
	dw ElectricMovesEarly, ElectricMovesMid, ElectricMovesLate
	db ICE
	dw IceMovesEarly, IceMovesMid, IceMovesLate
	db FIGHTING
	dw FightingMovesEarly, FightingMovesMid, FightingMovesLate
	db POISON
	dw PoisonMovesEarly, PoisonMovesMid, PoisonMovesLate
	db GROUND
	dw GroundMovesEarly, GroundMovesMid, GroundMovesLate
	db FLYING
	dw FlyingMovesEarly, FlyingMovesMid, FlyingMovesLate
	db PSYCHIC_TYPE
	dw PsychicMovesEarly, PsychicMovesMid, PsychicMovesLate
	db BUG
	dw BugMovesEarly, BugMovesMid, BugMovesLate
	db ROCK
	dw RockMovesEarly, RockMovesMid, RockMovesLate
	db GHOST
	dw GhostMovesEarly, GhostMovesMid, GhostMovesLate
	db DRAGON
	dw DragonMovesEarly, DragonMovesMid, DragonMovesLate
	db DARK
	dw DarkMovesEarly, DarkMovesMid, DarkMovesLate
	db STEEL
	dw SteelMovesEarly, SteelMovesMid, SteelMovesLate
	db FAIRY
	dw FairyMovesEarly, FairyMovesMid, FairyMovesLate
	db -1

FireMovesEarly:
	db (.end - FireMovesEarly - 1) / 2
	pool_items 1, FIRE_PUNCH, FIRE_FANG, MYSTICAL_FIRE
.end
	assert .end - FireMovesEarly > 1, "an empty move pool"

FireMovesMid:
	db (.end - FireMovesMid - 1) / 2
	pool_items 1, FLAMETHROWER, FLAME_WHEEL, BLAZE_KICK, LAVA_PLUME
.end
	assert .end - FireMovesMid > 1, "an empty move pool"

FireMovesLate:
	db (.end - FireMovesLate - 1) / 2
	pool_items 3, FLAMETHROWER, FLAME_WHEEL, BLAZE_KICK, LAVA_PLUME, FIRE_BLAST
	pool_items 3, HEAT_WAVE
	pool_items 1, SACRED_FIRE
.end
	assert .end - FireMovesLate > 1, "an empty move pool"

WaterMovesEarly:
	db (.end - WaterMovesEarly - 1) / 2
	pool_items 1, BUBBLEBEAM, WATER_PULSE, OCTAZOOKA, RAZORSHELL
.end
	assert .end - WaterMovesEarly > 1, "an empty move pool"

WaterMovesMid:
	db (.end - WaterMovesMid - 1) / 2
	pool_items 1, SURF, SCALD, MUDDY_WATER, WATERFALL, AQUA_TAIL
	pool_items 1, CRABHAMMER
.end
	assert .end - WaterMovesMid > 1, "an empty move pool"

WaterMovesLate:
	db (.end - WaterMovesLate - 1) / 2
	pool_items 3, SURF, SCALD, MUDDY_WATER, WATERFALL, AQUA_TAIL
	pool_items 3, CRABHAMMER, HYDRO_PUMP
	pool_items 1, MIST_BALL
.end
	assert .end - WaterMovesLate > 1, "an empty move pool"

GrassMovesEarly:
	db (.end - GrassMovesEarly - 1) / 2
	pool_items 1, RAZOR_LEAF, NEEDLE_ARM, MAGICAL_LEAF
.end
	assert .end - GrassMovesEarly > 1, "an empty move pool"

GrassMovesMid:
	db (.end - GrassMovesMid - 1) / 2
	pool_items 1, LEAF_BLADE, GIGA_DRAIN
.end
	assert .end - GrassMovesMid > 1, "an empty move pool"

GrassMovesLate:
	db (.end - GrassMovesLate - 1) / 2
	pool_items 1, LEAF_BLADE, GIGA_DRAIN, EGG_BOMB
.end
	assert .end - GrassMovesLate > 1, "an empty move pool"

ElectricMovesEarly:
	db (.end - ElectricMovesEarly - 1) / 2
	pool_items 1, ELECTRO_WEB, SHOCK_WAVE, SPARK, THUNDERPUNCH, THUNDER_FANG
.end
	assert .end - ElectricMovesEarly > 1, "an empty move pool"

ElectricMovesMid:
	db (.end - ElectricMovesMid - 1) / 2
	pool_items 1, THUNDERBOLT, DISCHARGE
.end
	assert .end - ElectricMovesMid > 1, "an empty move pool"

ElectricMovesLate:
	db (.end - ElectricMovesLate - 1) / 2
	pool_items 1, THUNDERBOLT, DISCHARGE, THUNDER, SHOCKSLAM, VOLT_TACKLE
.end
	assert .end - ElectricMovesLate > 1, "an empty move pool"

IceMovesEarly:
	db (.end - IceMovesEarly - 1) / 2
	pool_items 1, ICY_WIND, ICE_PUNCH, ICE_FANG, FREEZE_DRY
.end
	assert .end - IceMovesEarly > 1, "an empty move pool"

IceMovesMid:
	db (.end - IceMovesMid - 1) / 2
	pool_items 1, ICE_BEAM, ICICLE_CRASH
.end
	assert .end - IceMovesMid > 1, "an empty move pool"

IceMovesLate:
	db (.end - IceMovesLate - 1) / 2
	pool_items 1, ICE_BEAM, ICICLE_CRASH, BLIZZARD
.end
	assert .end - IceMovesLate > 1, "an empty move pool"

FightingMovesEarly:
	db (.end - FightingMovesEarly - 1) / 2
	pool_items 1, ROLLING_KICK, FORCE_PALM, BRICK_BREAK
.end
	assert .end - FightingMovesEarly > 1, "an empty move pool"

FightingMovesMid:
	db (.end - FightingMovesMid - 1) / 2
	pool_items 1, AURA_SPHERE, FOCUS_PUNCH, BODY_PRESS, CROSS_CHOP, VITAL_THROW
.end
	assert .end - FightingMovesMid > 1, "an empty move pool"

FightingMovesLate:
	db (.end - FightingMovesLate - 1) / 2
	pool_items 1, AURA_SPHERE, FOCUS_PUNCH, BODY_PRESS, CROSS_CHOP, VITAL_THROW
	pool_items 1, SUBMISSION, SUPERPOWER, HI_JUMP_KICK
.end
	assert .end - FightingMovesLate > 1, "an empty move pool"

PoisonMovesEarly:
	db (.end - PoisonMovesEarly - 1) / 2
	pool_items 1, SLUDGE, POISON_FANG, POISON_TAIL
.end
	assert .end - PoisonMovesEarly > 1, "an empty move pool"

PoisonMovesMid:
	db (.end - PoisonMovesMid - 1) / 2
	pool_items 1, SLUDGE_BOMB, POISON_JAB, SLUDGE_WAVE
.end
	assert .end - PoisonMovesMid > 1, "an empty move pool"

PoisonMovesLate:
	db (.end - PoisonMovesLate - 1) / 2
	pool_items 1, SLUDGE_BOMB, POISON_JAB, SLUDGE_WAVE
.end
	assert .end - PoisonMovesLate > 1, "an empty move pool"

GroundMovesEarly:
	db (.end - GroundMovesEarly - 1) / 2
	pool_items 1, MUD_SHOT, BONE_CLUB, BULLDOZE
.end
	assert .end - GroundMovesEarly > 1, "an empty move pool"

GroundMovesMid:
	db (.end - GroundMovesMid - 1) / 2
	pool_items 1, EARTHQUAKE, EARTHPOWER
.end
	assert .end - GroundMovesMid > 1, "an empty move pool"

GroundMovesLate:
	db (.end - GroundMovesLate - 1) / 2
	pool_items 1, EARTHQUAKE, EARTHPOWER, FISSURE
.end
	assert .end - GroundMovesLate > 1, "an empty move pool"

FlyingMovesEarly:
	db (.end - FlyingMovesEarly - 1) / 2
	pool_items 1, RAZOR_WIND, AERIAL_ACE, WING_ATTACK, AIR_CUTTER
.end
	assert .end - FlyingMovesEarly > 1, "an empty move pool"

FlyingMovesMid:
	db (.end - FlyingMovesMid - 1) / 2
	pool_items 1, DRILL_PECK
.end
	assert .end - FlyingMovesMid > 1, "an empty move pool"

FlyingMovesLate:
	db (.end - FlyingMovesLate - 1) / 2
	pool_items 3, DRILL_PECK, SKY_ATTACK, HURRICANE
	pool_items 1, AEROBLAST
.end
	assert .end - FlyingMovesLate > 1, "an empty move pool"

PsychicMovesEarly:
	db (.end - PsychicMovesEarly - 1) / 2
	pool_items 1, PSYBEAM, PSYCHO_CUT
.end
	assert .end - PsychicMovesEarly > 1, "an empty move pool"

PsychicMovesMid:
	db (.end - PsychicMovesMid - 1) / 2
	pool_items 1, PSYCHIC_M, EXTRASENSORY, ZEN_HEADBUTT
.end
	assert .end - PsychicMovesMid > 1, "an empty move pool"

PsychicMovesLate:
	db (.end - PsychicMovesLate - 1) / 2
	pool_items 1, PSYCHIC_M, EXTRASENSORY, ZEN_HEADBUTT
.end
	assert .end - PsychicMovesLate > 1, "an empty move pool"

BugMovesEarly:
	db (.end - BugMovesEarly - 1) / 2
	pool_items 1, U_TURN
.end
	assert .end - BugMovesEarly > 1, "an empty move pool"

BugMovesMid:
	db (.end - BugMovesMid - 1) / 2
	pool_items 1, SIGNAL_BEAM
.end
	assert .end - BugMovesMid > 1, "an empty move pool"

BugMovesLate:
	db (.end - BugMovesLate - 1) / 2
	pool_items 1, SIGNAL_BEAM, MEGAHORN
.end
	assert .end - BugMovesLate > 1, "an empty move pool"

RockMovesEarly:
	db (.end - RockMovesEarly - 1) / 2
	pool_items 1, ROCK_THROW, ROCK_TOMB
.end
	assert .end - RockMovesEarly > 1, "an empty move pool"

RockMovesMid:
	db (.end - RockMovesMid - 1) / 2
	pool_items 1, ROCK_SLIDE, POWER_GEM
.end
	assert .end - RockMovesMid > 1, "an empty move pool"

RockMovesLate:
	db (.end - RockMovesLate - 1) / 2
	pool_items 1, ROCK_SLIDE, POWER_GEM, STONE_EDGE
.end
	assert .end - RockMovesLate > 1, "an empty move pool"

GhostMovesEarly:
	db (.end - GhostMovesEarly - 1) / 2
	pool_items 1, SHADOW_PUNCH, SHADOW_CLAW
.end
	assert .end - GhostMovesEarly > 1, "an empty move pool"

GhostMovesMid:
	db (.end - GhostMovesMid - 1) / 2
	pool_items 1, SHADOW_BALL
.end
	assert .end - GhostMovesMid > 1, "an empty move pool"

GhostMovesLate:
	db (.end - GhostMovesLate - 1) / 2
	pool_items 3, SHADOW_BALL
	pool_items 1, SHADOW_FORCE
.end
	assert .end - GhostMovesLate > 1, "an empty move pool"

DragonMovesEarly:
	db (.end - DragonMovesEarly - 1) / 2
	pool_items 1, BREAKING_SWIPE
.end
	assert .end - DragonMovesEarly > 1, "an empty move pool"

DragonMovesMid:
	db (.end - DragonMovesMid - 1) / 2
	pool_items 1, DRAGONBREATH, DRAGON_CLAW
.end
	assert .end - DragonMovesMid > 1, "an empty move pool"

DragonMovesLate:
	db (.end - DragonMovesLate - 1) / 2
	pool_items 1, DRAGONBREATH, DRAGON_CLAW, OUTRAGE
.end
	assert .end - DragonMovesLate > 1, "an empty move pool"

DarkMovesEarly:
	db (.end - DarkMovesEarly - 1) / 2
	pool_items 1, FAINT_ATTACK, THIEF
.end
	assert .end - DarkMovesEarly > 1, "an empty move pool"

DarkMovesMid:
	db (.end - DarkMovesMid - 1) / 2
	pool_items 1, CRUNCH, DARK_PULSE, NIGHT_SLASH
.end
	assert .end - DarkMovesMid > 1, "an empty move pool"

DarkMovesLate:
	db (.end - DarkMovesLate - 1) / 2
	pool_items 1, CRUNCH, DARK_PULSE, NIGHT_SLASH, BEAT_UP
.end
	assert .end - DarkMovesLate > 1, "an empty move pool"

SteelMovesEarly:
	db (.end - SteelMovesEarly - 1) / 2
	pool_items 1, CUT, STEEL_WING
.end
	assert .end - SteelMovesEarly > 1, "an empty move pool"

SteelMovesMid:
	db (.end - SteelMovesMid - 1) / 2
	pool_items 1, METEOR_MASH, VICEGRIP, FLASHCANNON
.end
	assert .end - SteelMovesMid > 1, "an empty move pool"

SteelMovesLate:
	db (.end - SteelMovesLate - 1) / 2
	pool_items 1, METEOR_MASH, VICEGRIP, FLASHCANNON, IRON_TAIL, GUILLOTINE
.end
	assert .end - SteelMovesLate > 1, "an empty move pool"

FairyMovesEarly:
	db (.end - FairyMovesEarly - 1) / 2
	pool_items 1, SWIFT, DIZZY_PUNCH
.end
	assert .end - FairyMovesEarly > 1, "an empty move pool"

FairyMovesMid:
	db (.end - FairyMovesMid - 1) / 2
	pool_items 1, MOONBLAST, PLAY_ROUGH, FAERIEGLEAM
.end
	assert .end - FairyMovesMid > 1, "an empty move pool"

FairyMovesLate:
	db (.end - FairyMovesLate - 1) / 2
	pool_items 3, MOONBLAST, PLAY_ROUGH, FAERIEGLEAM
	pool_items 1, LUSTER_PURGE
.end
	assert .end - FairyMovesLate > 1, "an empty move pool"

MirageMoveRoles:
; the lists of the two other roles (MIRAGE_ROLE_*) per stage band
	const_def
	const MIRAGE_ROLE_UTILITY
	const MIRAGE_ROLE_BUILD
	dw UtilityMovesEarly, UtilityMovesMid, UtilityMovesLate
	dw BuildMovesEarly, BuildMovesMid, BuildMovesLate

UtilityMovesEarly:
	db (.end - UtilityMovesEarly - 1) / 2
	pool_items 3, PROTECT, SUBSTITUTE, THUNDER_WAVE, WILLOWISP, TOXIC
	pool_items 3, LEECH_SEED, REFLECT, LIGHT_SCREEN
	pool_items 2, RAIN_DANCE, SUNNY_DAY, SANDSTORM, SNOWSCAPE, TAUNT
	pool_items 2, ENCORE, HAZE, RAPID_SPIN
	pool_items 1, SPIKES, STEALTH_ROCK
.end
	assert .end - UtilityMovesEarly > 1, "an empty move pool"

UtilityMovesMid:
	db (.end - UtilityMovesMid - 1) / 2
	pool_items 3, U_TURN, VOLT_SWITCH, FLIP_TURN, THUNDER_WAVE, WILLOWISP
	pool_items 3, PROTECT, SUBSTITUTE, TAUNT
	pool_items 2, RAIN_DANCE, SUNNY_DAY, SANDSTORM, SNOWSCAPE, ELECTRIC_TERRAIN
	pool_items 2, GRASSY_TERRAIN, MISTY_TERRAIN, PSYCHIC_TERRAIN, SPIKES, STEALTH_ROCK
	pool_items 2, TOXIC_SPIKES, ENCORE, YAWN
	pool_items 1, TAILWIND, STICKY_WEB, HEAL_BELL, SAFEGUARD
.end
	assert .end - UtilityMovesMid > 1, "an empty move pool"

UtilityMovesLate:
	db (.end - UtilityMovesLate - 1) / 2
	pool_items 3, U_TURN, VOLT_SWITCH, FLIP_TURN, ELECTRIC_TERRAIN, GRASSY_TERRAIN
	pool_items 3, MISTY_TERRAIN, PSYCHIC_TERRAIN, RAIN_DANCE, SUNNY_DAY, SANDSTORM
	pool_items 3, SNOWSCAPE, TAILWIND
	pool_items 2, STEALTH_ROCK, TOXIC_SPIKES, STICKY_WEB, TAUNT, ENCORE
	pool_items 2, PARTING_SHOT, HEAL_BELL
	pool_items 1, AURORA_VEIL, TRICK_ROOM
.end
	assert .end - UtilityMovesLate > 1, "an empty move pool"

BuildMovesEarly:
	db (.end - BuildMovesEarly - 1) / 2
	pool_items 3, QUICK_ATTACK, MACH_PUNCH, AQUA_JET, BULLET_PUNCH, SHADOWSNEAK
	pool_items 3, MEGA_DRAIN, DRAININGKISS, FLAME_CHARGE
	pool_items 2, FACADE, HEX, ACROBATICS, CHARGE_BEAM, METAL_CLAW
	pool_items 2, HOWL
	pool_items 1, BULK_UP, CALM_MIND, AGILITY
.end
	assert .end - BuildMovesEarly > 1, "an empty move pool"

BuildMovesMid:
	db (.end - BuildMovesMid - 1) / 2
	pool_items 3, DRAIN_PUNCH, GIGA_DRAIN, KNOCK_OFF, BULK_UP, CALM_MIND
	pool_items 3, AGILITY, FAKE_OUT, SUCKER_PUNCH
	pool_items 2, ROCK_BLAST, BULLET_SEED, ICICLE_SPEAR, PIN_MISSILE, AMNESIA
	pool_items 2, BARRIER, CURSE, ANCIENTPOWER, SILVER_WIND, SYNTHESIS
	pool_items 2, MOONLIGHT
	pool_items 1, SWORDS_DANCE, DRAGON_DANCE, RECOVER, STRENGTH_SAP
.end
	assert .end - BuildMovesMid > 1, "an empty move pool"

BuildMovesLate:
	db (.end - BuildMovesLate - 1) / 2
	pool_items 3, SWORDS_DANCE, DRAGON_DANCE, KNOCK_OFF, DRAIN_PUNCH, SUCKER_PUNCH
	pool_items 3, CALM_MIND, BULK_UP
	pool_items 2, RECOVER, SOFTBOILED, STRENGTH_SAP, AMNESIA, EXTREMESPEED
	pool_items 2, ROCK_BLAST, BULLET_SEED, ICICLE_SPEAR, PIN_MISSILE, METEOR_MASH
	pool_items 1, BELLY_DRUM, ERUPTION, WATER_SPOUT
.end
	assert .end - BuildMovesLate > 1, "an empty move pool"
