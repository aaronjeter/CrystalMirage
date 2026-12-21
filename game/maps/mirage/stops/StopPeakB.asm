; A Crystal Mirage stop (peak theme), drafted from LBC's Route47.
; The objects are the same on every stop map (game/maps/mirage/stops/StopCommon.asm):
; two trainers, an item, event or pact stand-in, and Mew at the way out.

StopPeakB_MapScripts:
	def_scene_scripts

	def_callbacks
	callback MAPCALLBACK_OBJECTS, MirageStopObjectsCallback

StopPeakB_MapEvents:
	db 0, 0 ; filler

	def_warp_events

	def_coord_events

	def_bg_events

	def_object_events
	object_event 11,  9, SPRITE_STOP_TRAINER_1, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, MirageStopTrainer1Script, EVENT_STOP_TRAINER_1_GONE
	object_event 12,  4, SPRITE_STOP_TRAINER_2, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, MirageStopTrainer2Script, EVENT_STOP_TRAINER_2_GONE
	object_event 14,  1, SPRITE_STOP_NPC, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, MirageStopNpcScript, EVENT_STOP_NPC_GONE
	object_event 19,  1, SPRITE_MEW, SPRITEMOVEDATA_POKEMON, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, MirageStopExitScript, -1
