; Crystal Mirage's Center stop: one map for every theme (LBC's Johto Center layout).
; The nurse heals, the PC opens the boxes and the Move Reminder teaches level-up moves
; again at no cost; the door leads back to the node map.

StopCenter_MapScripts:
	def_scene_scripts

	def_callbacks

StopCenterNurseScript:
	special MiragePactNoHeal
	iftrue .NoHeal
	jumpstd PokecenterNurseScript

.NoHeal:
	jumptextfaceplayer StopCenterNoHealText

StopCenterNoHealText:
	text "I'm sorry. Since"
	line "your pact, our"
	cont "machine won't heal"
	cont "your #mon."
	done

StopCenterReminderScript:
	faceplayer
	opentext
	writetext StopCenterReminderText
	promptbutton
	special MoveReminderFree
	writetext StopCenterReminderByeText
	waitbutton
	closetext
	end

StopCenterReminderText:
	text "I can help your"
	line "#mon remember"
	cont "moves they knew."

	para "It's free here!"
	done

StopCenterReminderByeText:
	text "Come back any"
	line "time."
	done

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
	object_event  7,  4, SPRITE_GRAMPS, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, StopCenterReminderScript, -1
