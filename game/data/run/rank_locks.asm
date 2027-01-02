; What the trial ranks open (MirageIsLocked): a line says which rank opens which things. What
; isn't listed is open from the first run.
;	rank_opens ID of game/constants/trial_ranks.asm, LOCK_* kind, things...
; A thing may be listed once. Every pool needs enough left open: the draws of a Recovery pool
; go on until something is found, and so do the generator's of an event and an item theme.

MACRO rank_opens
	DEF _rank EQUS "RANK_\1"
	DEF _kind EQUS "\2"
	SHIFT 2
	REPT _NARG
		db _rank, _kind
		dw \1
		SHIFT
	ENDR
	PURGE _rank, _kind
ENDM

RankLocks:
; db the rank, the kind, dw the thing
	rank_opens SKY_CHARMS,   LOCK_CHARM, CHARM_RAIN, CHARM_SUN, CHARM_SAND, CHARM_SNOW
	rank_opens FIELD_CHARMS, LOCK_CHARM, CHARM_SPARK, CHARM_MEADOW, CHARM_MISTY, CHARM_MIND
	rank_opens TRICK_CHARMS, LOCK_CHARM, CHARM_SCARE, CHARM_DAZE, CHARM_SNARE, CHARM_PAL, CHARM_LINK

	rank_opens ABILITIES_1, LOCK_ABILITY, ABILITY_PRANKSTER, ABILITY_POISON_HEAL, ABILITY_MAGIC_GUARD
	rank_opens ABILITIES_1, LOCK_ABILITY, ABILITY_VEILED, ABILITY_INVISIBLE_WALL
	rank_opens ABILITIES_2, LOCK_ABILITY, ABILITY_SHADOW_TAG, ABILITY_ARENA_TRAP, ABILITY_DEBRIS
	rank_opens ABILITIES_2, LOCK_ABILITY, ABILITY_MOLD_BREAKER, ABILITY_SHEER_FORCE

	rank_opens HERBS,   LOCK_ITEM, FLAME_ORB, TOXIC_ORB, BLACK_SLUDGE, WHITE_HERB, MENTAL_HERB, POWER_HERB
	rank_opens GADGETS, LOCK_ITEM, LIGHT_CLAY, LOADED_DICE, METRONOME_ITEM, ABSORB_BULB, CELL_BATTERY
	rank_opens GADGETS, LOCK_ITEM, SNOWBALL, LUMINOUS_MOSS

	rank_opens PACTS_1, LOCK_PACT, RUNPACT_AVARICE, RUNPACT_STORM_FRONT, RUNPACT_FORTRESS
	rank_opens PACTS_2, LOCK_PACT, RUNPACT_MIRROR_WORLD, RUNPACT_BLITZ, RUNPACT_DOPPELGANGER

	rank_opens GAMBLE,  LOCK_EVENT, EVENTKIND_GAMBLE
	rank_opens CACHE,   LOCK_THEME, ITEM_THEME_TRICKSTER
	rank_opens LEGENDS, LOCK_LEGENDS, 0

; the hub shore
	rank_opens MEW,       LOCK_HUB, HUB_MEW
	rank_opens TIDE_POOL, LOCK_HUB, HUB_TIDE_POOL
	rank_opens SHRINE,    LOCK_HUB, HUB_SHRINE
	rank_opens GROVE,     LOCK_HUB, HUB_GROVE
	rank_opens TENT,      LOCK_HUB, HUB_TENT
	rank_opens INLAND,    LOCK_HUB, HUB_INLAND
	rank_opens PLAZA,     LOCK_HUB, HUB_PLAZA
	rank_opens BLOOM,     LOCK_HUB, HUB_BLOOM

; what a run starts with, off with the boosts
	rank_opens START_BOON,   LOCK_START, START_PERK_BOON
	rank_opens START_ITEM,   LOCK_START, START_PERK_ITEM
	rank_opens START_TOKEN,  LOCK_START, START_PERK_TOKEN
	rank_opens CHARM_CHOICE, LOCK_START, START_PERK_CHARMS
	rank_opens BOON_CHOICE,  LOCK_START, START_PERK_BOONS
; (a starting boon may need a milestone too: RunStartBoons)
	rank_opens HAGGLER,      LOCK_START_BOON, RUNBOON_HAGGLER
	rank_opens CLAIRVOYANCE, LOCK_START_BOON, RUNBOON_CLAIRVOYANCE
	rank_opens PEDIGREE,     LOCK_START_BOON, RUNBOON_PEDIGREE
	db 0 ; end
