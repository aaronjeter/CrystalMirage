	object_const_def

NodeMap_MapScripts:
	def_scene_scripts
	scene_script NodeMapScreenScene, SCENE_NODEMAP_SCREEN

	def_callbacks

NodeMapScreenScene:
; The node-map screen (M1 stub: a menu). The map is a saved place, so Continue
; after a checkpoint comes back here.
	checkevent EVENT_RUN_CHECKPOINT_PENDING
	iffalse .Menu
	clearevent EVENT_RUN_CHECKPOINT_PENDING
	opentext
	writetext NodeMapCheckpointText
	special MirageCheckpoint
	waitbutton
	closetext
.Menu:
	opentext
	writetext NodeMapWhereText
	loadmenu .MenuHeader
	verticalmenu
	closewindow
	ifequal 1, .NextStop
	ifequal 2, .GiveUp
	closetext
	end

.NextStop:
	closetext
	warp STOP_PLACEHOLDER, 9, 9
	end

.GiveUp:
	writetext NodeMapGiveUpText
	yesorno
	iffalse .Stay
	writetext NodeMapRewindText
	waitbutton
	closetext
	special MirageEndRun
	warp HUB_SHORE, 10, 9
	end

.Stay:
	closetext
	end

.MenuHeader:
	db MENU_BACKUP_TILES ; flags
	menu_coords 0, 6, 11, TEXTBOX_Y - 1
	dw .MenuData
	db 1 ; default option

.MenuData:
	db STATICMENU_CURSOR ; flags
	db 2 ; items
	db "Next stop@"
	db "Give up@"

NodeMapCheckpointText:
	text "Celebi will"
	line "remember this"
	cont "moment."
	done

NodeMapWhereText:
	text "The island waits."
	line "Where to?"
	done

NodeMapGiveUpText:
	text "Give up this run?"
	done

NodeMapRewindText:
	text "Celebi turns back"
	line "time…"
	done

NodeMap_MapEvents:
	db 0, 0 ; filler

	def_warp_events

	def_coord_events

	def_bg_events

	def_object_events
