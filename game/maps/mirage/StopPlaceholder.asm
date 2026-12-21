	object_const_def

StopPlaceholder_MapScripts:
	def_scene_scripts
	scene_script StopPlaceholderScene, SCENE_STOPPLACEHOLDER_ARRIVE

	def_callbacks

StopPlaceholderScene:
; A wild boss node until M6: it names the node, then it's done. A wild boss is a hard
; node (a checkpoint back on the node map).
	special MirageNodeName
	opentext
	writetext StopPlaceholderText
	waitbutton
	closetext
	setevent EVENT_RUN_CHECKPOINT_PENDING
	warp NODE_MAP, 9, 9
	end

StopPlaceholderText:
	text "A stop: @"
	text_ram wStringBuffer3
	text "!"
	line "Mew has nothing"
	cont "here yet."
	done

StopPlaceholder_MapEvents:
	db 0, 0 ; filler

	def_warp_events

	def_coord_events

	def_bg_events

	def_object_events
