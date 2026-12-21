; Crystal Mirage's Center stop: one map for every theme (LBC's Johto Center layout).
; The nurse heals and the PC opens the boxes; the door leads back to the node map.

StopCenter_MapScripts:
	def_scene_scripts

	def_callbacks

StopCenterNurseScript:
	jumpstd PokecenterNurseScript

StopCenterDoorScript:
	warp NODE_MAP, 9, 9
	end

StopCenter_MapEvents:
	db 0, 0 ; filler

	def_warp_events

	def_coord_events
	coord_event  3,  7, SCENE_ALWAYS, StopCenterDoorScript
	coord_event  4,  7, SCENE_ALWAYS, StopCenterDoorScript

	def_bg_events

	def_object_events
	object_event  3,  1, SPRITE_NURSE, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, StopCenterNurseScript, -1
