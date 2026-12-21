	object_const_def

StopPlaceholder_MapScripts:
	def_scene_scripts
	scene_script StopPlaceholderScene, SCENE_STOPPLACEHOLDER_ARRIVE

	def_callbacks

StopPlaceholderScene:
; A stop (M1 stub): it's done as soon as the player arrives.
	opentext
	writetext StopPlaceholderText
	waitbutton
	closetext
	special MirageNodeDone
	setevent EVENT_RUN_CHECKPOINT_PENDING
	warp NODE_MAP, 9, 9
	end

StopPlaceholderText:
	text "A stop! Mew has"
	line "nothing here yet."
	done

StopPlaceholder_MapEvents:
	db 0, 0 ; filler

	def_warp_events

	def_coord_events

	def_bg_events

	def_object_events
