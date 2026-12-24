; Crystal Mirage's events (roguelike-m7.md): the numbers to tune.

MirageEventWeights::
; an event node's kind, by weight (EVENTKIND_* order; they add to 100)
	table_width 1
	db 25 ; EVENTKIND_TUTOR
	db 15 ; EVENTKIND_EGG
	db 15 ; EVENTKIND_GAMBLE
	db 15 ; EVENTKIND_TRIAL
	db 30 ; EVENTKIND_REST
	assert_table_length NUM_EVENTKINDS

MirageEventSprites:
; the stand-in's sprite by kind
	table_width 1
	db SPRITE_TEACHER     ; EVENTKIND_TUTOR
	db SPRITE_GRANNY      ; EVENTKIND_EGG
	db SPRITE_GENTLEMAN   ; EVENTKIND_GAMBLE
	db SPRITE_KIMONO_GIRL ; EVENTKIND_TRIAL
	db SPRITE_SAGE        ; EVENTKIND_REST
	assert_table_length NUM_EVENTKINDS

; the Egg: a rare family of the stage theme's pool this often in 100, else an uncommon one
DEF EGG_RARE_PERCENT EQU 50

MirageGambleRarity:
; the gamble's Pokémon: a Random byte below the first is from a theme's common families,
; below the second its uncommon ones, else its rare ones (20/50/30)
	db 20 * 256 / 100, 70 * 256 / 100

; the trickster trial: the stop trainer's team size and Mew's set-up (BOSS_GIMMICK_*_F
; bits that MirageBattleStart reads: Stealth Rock on the player's side, the boss type's
; side set-up)
DEF TRIAL_TEAM EQU 4
DEF TRIAL_GIMMICKS EQU 1 << BOSS_GIMMICK_HAZARDS_F | 1 << BOSS_GIMMICK_SIDE_F
