; Crystal Mirage's boss gimmicks (engine/events/mirage_stops.asm: Mirage_RollGimmick,
; MirageBossPartyDone, MirageBattleStart).

MirageFieldTypes:
; the boss types with BOSS_GIMMICK_FIELD_F: those whose aces' types have a weather or a
; terrain (RaidTypeFields); -1 ends
	db FIRE, WATER, ICE, ROCK, GROUND, STEEL, ELECTRIC, GRASS, PSYCHIC_TYPE, FAIRY
	db -1

MirageTrickRoomTypes:
; the boss types whose BOSS_GIMMICK_SIDE_F is Trick Room; -1 ends
	db ROCK, GROUND, STEEL, GHOST
	db -1

MirageAceCharms:
; the charms of BOSS_GIMMICK_CHARM_F (one is drawn)
	db CHARM_EDGE, CHARM_FOCUS, CHARM_HASTE, CHARM_GUARD, CHARM_WILD
.End:

MirageBossTypeItems:
; a boss type, the item its ace holds with BOSS_GIMMICK_ITEM_F; -1 ends
	dbw NORMAL,       PINK_BOW
	dbw BUG,          SILVERPOWDER
	dbw GRASS,        MIRACLE_SEED
	dbw FLYING,       SHARP_BEAK
	dbw POISON,       POISON_BARB
	dbw ELECTRIC,     MAGNET
	dbw WATER,        MYSTIC_WATER
	dbw FIRE,         CHARCOAL
	dbw ROCK,         HARD_STONE
	dbw GROUND,       SOFT_SAND
	dbw FIGHTING,     BLACKBELT_I
	dbw ICE,          NEVERMELTICE
	dbw FAIRY,        POLKADOT_BOW
	dbw PSYCHIC_TYPE, TWISTEDSPOON
	dbw GHOST,        SPELL_TAG
	dbw DARK,         BLACKGLASSES
	dbw STEEL,        METAL_COAT
	dbw DRAGON,       DRAGON_FANG
	db -1
