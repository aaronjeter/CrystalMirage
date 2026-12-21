; The boss types by tier (roguelike-plan.md, boss roster): stages 1-3 draw from the
; early tier, 4-6 the middle, 7-8 the late; a run's 8 boss types are all different.

BossTierTypes::
; pointers to the tiers' type lists (TIER_CHAMP has none: the Champion isn't typed)
	table_width 2
	dw .Early
	dw .Mid
	dw .Late
	assert_table_length TIER_CHAMP

.Early:
	db 6 ; count
	db NORMAL, BUG, GRASS, FLYING, POISON, ELECTRIC
.Mid:
	db 7
	db WATER, FIRE, ROCK, GROUND, FIGHTING, ICE, FAIRY
.Late:
	db 5
	db PSYCHIC_TYPE, GHOST, DARK, STEEL, DRAGON

BossTypeThemes::
; a boss type, then its stage's theme (roguelike-plan.md, the theme table); -1 ends
	db GRASS,        STAGE_THEME_FOREST
	db BUG,          STAGE_THEME_FOREST
	db POISON,       STAGE_THEME_FOREST
	db NORMAL,       STAGE_THEME_MEADOW
	db FAIRY,        STAGE_THEME_MEADOW
	db FLYING,       STAGE_THEME_MEADOW
	db WATER,        STAGE_THEME_COAST
	db ROCK,         STAGE_THEME_CAVE
	db GROUND,       STAGE_THEME_CAVE
	db FIGHTING,     STAGE_THEME_CAVE
	db FIRE,         STAGE_THEME_VOLCANO
	db ICE,          STAGE_THEME_SNOWFIELD
	db GHOST,        STAGE_THEME_RUINS
	db PSYCHIC_TYPE, STAGE_THEME_RUINS
	db DARK,         STAGE_THEME_RUINS
	db DRAGON,       STAGE_THEME_PEAK
	db STEEL,        STAGE_THEME_PEAK
	db ELECTRIC,     STAGE_THEME_PEAK
	db -1
