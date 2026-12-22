	object_const_def
	const HUBSHORE_CELEBI

HubShore_MapScripts:
	def_scene_scripts
	scene_script HubShoreScene, SCENE_HUBSHORE_DEFAULT

	def_callbacks
	callback MAPCALLBACK_SPRITES, HubShoreSpritesCallback

HubShoreScene:
; Back from a run (won or given up): the game is saved here.
	checkevent EVENT_RUN_CHECKPOINT_PENDING
	iffalse .done
	clearevent EVENT_RUN_CHECKPOINT_PENDING
	special MirageCheckpoint
.done
	end

HubShoreSpritesCallback:
	setmonsprite SPRITE_MON_1, CELEBI
	endcallback

HubShoreCelebiScript:
	faceplayer
	opentext
	writetext HubShoreCelebiHelloText
	loadmenu .MenuHeader
	verticalmenu
	closewindow
	ifequal 1, .StartRun
	ifequal 2, .RunRecord
	sjump .Bye

.RunRecord:
	writetext HubShoreCelebiRecordText
	waitbutton
	closetext
	end

.StartRun:
	writetext HubShoreCelebiModeText
	loadmenu .ModeMenuHeader
	verticalmenu
	closewindow
	ifequal 1, .Casual
	ifequal 2, .Classic
	sjump .Bye

.Casual:
	setval 0
	sjump .Go

.Classic:
	setval 1
.Go:
	special MirageStartRun
	writetext HubShoreCelebiPartnerText
	promptbutton
	setval 0
	special MirageOfferStarters
	givepoke 0, 10 ; the species in wScriptVar, at the stage 1 level
	setval 1
	special MirageOfferStarters
	givepoke 0, 10
	setval 2
	special MirageOfferStarters
	givepoke 0, 10
	setval 3
	special MirageOfferStarters
	givepoke 0, 10
	writetext HubShoreCelebiOffYouGoText
	waitbutton
	closetext
	setevent EVENT_RUN_CHECKPOINT_PENDING
	warp NODE_MAP, 9, 9
	end

.Bye:
	writetext HubShoreCelebiByeText
	waitbutton
	closetext
	end

.MenuHeader:
	db MENU_BACKUP_TILES ; flags
	menu_coords 0, 4, 13, TEXTBOX_Y - 1
	dw .MenuData
	db 1 ; default option

.MenuData:
	db STATICMENU_CURSOR ; flags
	db 3 ; items
	db "Start a run@"
	db "Run record@"
	db "Cancel@"

.ModeMenuHeader:
	db MENU_BACKUP_TILES ; flags
	menu_coords 0, 4, 10, TEXTBOX_Y - 1
	dw .ModeMenuData
	db 1 ; default option

.ModeMenuData:
	db STATICMENU_CURSOR ; flags
	db 3 ; items
	db "Casual@"
	db "Classic@"
	db "Cancel@"

HubShoreHallOfFameStoneScript:
	jumptext HubShoreHallOfFameStoneText

HubShoreTentScript:
	jumptext HubShoreTentText

HubShoreChallengeBoardScript:
	jumptext HubShoreChallengeBoardText

HubShoreShrineScript:
	jumptext HubShoreShrineText

HubShoreCelebiHelloText:
	text "Celebi: Shall we"
	line "play?"
	done

HubShoreCelebiRecordText:
	text "Celebi: Your runs"
	line "will be written"
	cont "down here soon!"
	done

HubShoreCelebiModeText:
	text "Celebi: How do you"
	line "want to play?"
	done

HubShoreCelebiPartnerText:
	text "Celebi: Choose"
	line "four partners for"
	cont "the run!"
	done

HubShoreCelebiOffYouGoText:
	text "Celebi: Off you"
	line "go! Mew is"
	cont "waiting."
	done

HubShoreCelebiByeText:
	text "Celebi: Whenever"
	line "you're ready!"
	done

HubShoreHallOfFameStoneText:
	text "A smooth stone."
	line "Champions' names"
	cont "will shine here."
	done

HubShoreTentText:
	text "Celebi's tent."
	line "Outfits will be"
	cont "kept here."
	done

HubShoreChallengeBoardText:
	text "Mew's challenge"
	line "board. Nothing is"
	cont "posted yet!"
	done

HubShoreShrineText:
	text "A little shrine."
	line "It's quiet, for"
	cont "now."
	done

HubShore_MapEvents:
	db 0, 0 ; filler

	def_warp_events
	warp_event 10,  9, TESTROOM, 1 ; the arrival point from the Test Room (plain ground: not a door)

	def_coord_events

	def_bg_events
	bg_event  5,  5, BGEVENT_READ, HubShoreHallOfFameStoneScript
	bg_event 15,  5, BGEVENT_READ, HubShoreTentScript
	bg_event  5, 11, BGEVENT_READ, HubShoreChallengeBoardScript
	bg_event 15, 11, BGEVENT_READ, HubShoreShrineScript

	def_object_events
	object_event 10,  6, SPRITE_MON_1, SPRITEMOVEDATA_POKEMON, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, HubShoreCelebiScript, -1
