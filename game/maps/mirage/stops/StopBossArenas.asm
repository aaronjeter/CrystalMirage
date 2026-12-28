; Crystal Mirage's boss arenas: the boss room of each stage theme (MirageBossStops), drafted
; from the theme's first stop map with its middle cleared. They share the boss room's
; callbacks and scripts (StopBoss.asm): the party is healed on the way in, the boss stands
; at the top, the Move Reminder and Mew, who opens the boxes, wait near the way in.

MACRO boss_arena
\1_MapScripts:
	def_scene_scripts

	def_callbacks
	callback MAPCALLBACK_NEWMAP, StopBossHealCallback
	callback MAPCALLBACK_OBJECTS, StopBossObjectsCallback

\1_MapEvents:
	db 0, 0 ; filler

	def_warp_events

	def_coord_events

	def_bg_events

	def_object_events
	object_event BOSS_ARENA_BOSS_X, BOSS_ARENA_BOSS_Y, SPRITE_STOP_NPC, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, StopBossScript, -1
	object_event  6, 12, SPRITE_GRAMPS, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, StopBossReminderScript, -1
	object_event 13, 12, SPRITE_MEW, SPRITEMOVEDATA_POKEMON, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, StopBossBoxesScript, -1
ENDM

DEF BOSS_ARENA_BOSS_X EQU 9
DEF BOSS_ARENA_BOSS_Y EQU 6

	boss_arena StopBossForest
	boss_arena StopBossMeadow
	boss_arena StopBossCoast
	boss_arena StopBossCave
	boss_arena StopBossVolcano
	boss_arena StopBossSnowfield
	boss_arena StopBossRuins
	boss_arena StopBossPeak

StopBossBoxesScript:
	faceplayer
	opentext
	writetext StopBossBoxesText
	yesorno
	iffalse .No
	special PokemonCenterPC
.No:
	closetext
	end

StopBossBoxesText:
	text "Mew: Mew?"
	line "(Change your team"
	cont "before the fight?)"
	done
