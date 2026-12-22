; Crystal Mirage's stand-in bosses (M5, until M6's illusions): a boss type's leader class
; with a team from its stage theme's list, 4, 5 or 6 Pokémon by stage band (parties
; BOSS_<CLASS>_4 to _6), and the Champions (CHAMP_<CLASS>, 6 Pokémon).

MirageBossStandins:
; a boss type, its class, its 4-Pokémon party (the 5 and 6 follow)
	db NORMAL, WHITNEY, BOSS_WHITNEY_4
	db BUG, BUGSY, BOSS_BUGSY_4
	db GRASS, ERIKA, BOSS_ERIKA_4
	db FLYING, FALKNER, BOSS_FALKNER_4
	db POISON, JANINE, BOSS_JANINE_4
	db ELECTRIC, LT_SURGE, BOSS_LT_SURGE_4
	db WATER, MISTY, BOSS_MISTY_4
	db FIRE, BLAINE, BOSS_BLAINE_4
	db ROCK, BROCK, BOSS_BROCK_4
	db GROUND, HIKER, BOSS_HIKER_4
	db FIGHTING, CHUCK, BOSS_CHUCK_4
	db ICE, PRYCE, BOSS_PRYCE_4
	db FAIRY, BEAUTY, BOSS_BEAUTY_4
	db PSYCHIC_TYPE, SABRINA, BOSS_SABRINA_4
	db GHOST, MORTY, BOSS_MORTY_4
	db DARK, KAREN, BOSS_KAREN_4
	db STEEL, JASMINE, BOSS_JASMINE_4
	db DRAGON, CLAIR, BOSS_CLAIR_4
	db -1

MirageChampionStandins:
; per Champion (wRunChampion): its class, its party
	table_width 2
	db CHAMPION, CHAMP_CHAMPION
	db AGATHA, CHAMP_AGATHA
	db STEVEN, CHAMP_STEVEN
	db RED, CHAMP_RED
	db GREEN, CHAMP_GREEN
	db WALLY, CHAMP_WALLY
	assert_table_length NUM_CHAMPIONS
