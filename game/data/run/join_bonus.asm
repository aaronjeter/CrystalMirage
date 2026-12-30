; What a Pokémon joining a run comes with (MirageRollJoinBonus).

DEF JOIN_ABILITY_PERCENT EQU 60 ; one thing: how often it's an ability,
DEF JOIN_CHARM_PERCENT   EQU 20 ; a charm; else an item

MirageJoinItems:
; the held items, by strength
	table_width 2
	dw SCOPE_LENS
	dw QUICK_CLAW
	dw SHELL_BELL
	dw SITRUS_BERRY
	dw MUSCLE_BAND
	dw WISE_GLASSES
	dw LEFTOVERS
	dw LUM_BERRY
	dw EXPERT_BELT
	dw ROCKY_HELMET
	dw LIFE_ORB
	dw ASSAULT_VEST
	dw FOCUS_SASH
DEF NUM_JOIN_ITEMS EQU 13
	assert_table_length NUM_JOIN_ITEMS

MirageJoinItemBands:
; per stage band: its first item in MirageJoinItems, and how many
	table_width 2
	db 0, 7 ; BAND_EARLY
	db 3, 8 ; BAND_MID
	db 6, 7 ; BAND_LATE
	assert_table_length NUM_ITEM_BANDS
