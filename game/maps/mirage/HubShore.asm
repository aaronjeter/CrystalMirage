	object_const_def
	const HUBSHORE_CELEBI
	const HUBSHORE_MEW
	const HUBSHORE_RESIDENT_1
	const HUBSHORE_RESIDENT_2
	const HUBSHORE_RESIDENT_3
	const HUBSHORE_RESIDENT_4

HubShore_MapScripts:
	def_scene_scripts
	scene_script HubShoreScene, SCENE_HUBSHORE_DEFAULT

	def_callbacks
	callback MAPCALLBACK_TILES, HubShoreTilesCallback
	callback MAPCALLBACK_OBJECTS, HubShoreObjectsCallback

HubShoreScene:
; Back from a run (won, lost or given up): Celebi tells of the trial points it earned, and of
; each rank and milestone newly reached, then the game is saved here.
	special MirageHubStuck
	iffalse .placed
	warp HUB_SHORE, HUB_ARRIVAL_X, HUB_ARRIVAL_Y
	end

.placed
	checkevent EVENT_RUN_CHECKPOINT_PENDING
	iffalse .done
	clearevent EVENT_RUN_CHECKPOINT_PENDING
	special MirageRunPoints
	iffalse .rank
	opentext
	special MirageRunPointsText
	waitbutton
	closetext
.rank
	special MirageNextRank
	iffalse .milestone
	opentext
	special MirageRankText
	waitbutton
	closetext
	sjump .rank
.milestone
	special MirageNextMilestone
	iffalse .save
	opentext
	special MirageMilestoneText
	waitbutton
	closetext
	sjump .milestone
.save
	special MirageCheckpoint
.done
	end

HubShoreTilesCallback:
	special MirageHubBlocks
	endcallback

HubShoreObjectsCallback:
; Mew once it lives here, and the last winning team's Pokémon (an object is hidden by its event)
	setmonsprite SPRITE_MON_1, CELEBI
	setval HUB_MEW
	special MirageHubOpen
	iftrue .Mew
	setevent EVENT_TEMPORARY_UNTIL_MAP_RELOAD_1
.Mew:
	special MirageHubResidents
	ifgreater 0, .Resident1
	setevent EVENT_TEMPORARY_UNTIL_MAP_RELOAD_2
.Resident1:
	ifgreater 1, .Resident2
	setevent EVENT_TEMPORARY_UNTIL_MAP_RELOAD_3
.Resident2:
	ifgreater 2, .Resident3
	setevent EVENT_TEMPORARY_UNTIL_MAP_RELOAD_4
.Resident3:
	ifgreater 3, .Resident4
	setevent EVENT_TEMPORARY_UNTIL_MAP_RELOAD_5
.Resident4:
	endcallback

HubShoreMewScript:
	faceplayer
	opentext
	writetext HubShoreMewText
	cry MEW
	waitbutton
	closetext
	end

HubShoreResident1Script:
	setval 0
	sjump HubShoreResidentScript
HubShoreResident2Script:
	setval 1
	sjump HubShoreResidentScript
HubShoreResident3Script:
	setval 2
	sjump HubShoreResidentScript
HubShoreResident4Script:
	setval 3
HubShoreResidentScript:
	faceplayer
	opentext
	special MirageResidentText
	waitbutton
	closetext
	end

HubShoreStatue1Script:
	setval STAGE_THEME_FOREST
	sjump HubShoreStatueScript
HubShoreStatue2Script:
	setval STAGE_THEME_MEADOW
	sjump HubShoreStatueScript
HubShoreStatue3Script:
	setval STAGE_THEME_COAST
	sjump HubShoreStatueScript
HubShoreStatue4Script:
	setval STAGE_THEME_CAVE
	sjump HubShoreStatueScript
HubShoreStatue5Script:
	setval STAGE_THEME_VOLCANO
	sjump HubShoreStatueScript
HubShoreStatue6Script:
	setval STAGE_THEME_SNOWFIELD
	sjump HubShoreStatueScript
HubShoreStatue7Script:
	setval STAGE_THEME_RUINS
	sjump HubShoreStatueScript
HubShoreStatue8Script:
	setval STAGE_THEME_PEAK
HubShoreStatueScript:
	opentext
	special MirageStatueText
	waitbutton
	closetext
	end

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
	special MirageRunRecord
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
	scall .TrialOrEndless
	sjump .Go

.Classic:
	scall .TrialOrEndless
	addval 1
.Go:
	special MirageStartRun
	special MirageStartBoonPick
	iffalse .NoBoon
	closetext
	farscall MiragePickGotScript
	opentext
.NoBoon:
	writetext HubShoreCelebiPartnerText
	promptbutton
	; the first partner may be a favourite
	special MirageHasFavourites
	iffalse .FirstOffer
	writetext HubShoreCelebiFavouriteText
	yesorno
	iffalse .FirstOffer
	special MirageFavouritePick
	iftrue .FirstGiven
.FirstOffer:
	setval 0
	special MirageOfferStarters
.FirstGiven:
	givepoke 0, RUN_START_LEVEL ; the species in wScriptVar, at the stage 1 level
	setval RUNBOON_TWIN_START
	special MirageHasBoon
	iffalse .NoTwin
	special MirageOfferTwin
	givepoke 0, RUN_START_LEVEL
.NoTwin:
	setevent EVENT_RUN_START_CHARM
	clearevent EVENT_RUN_START_ITEM
	setval START_PERK_ITEM
	special MirageStartPerk
	iffalse .NoItem
	setevent EVENT_RUN_START_ITEM
.NoItem:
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

.TrialOrEndless:
; once the Champion was beaten: the trial, or an endless run. wScriptVar = 0 or 2
; (MirageStartRun).
	special MirageEndlessUnlocked
	iffalse .Trial
	writetext HubShoreCelebiEndlessText
	loadmenu .EndlessMenuHeader
	verticalmenu
	closewindow
	ifequal 2, .Endless
.Trial:
	setval 0
	end

.Endless:
	setval 2
	end

.EndlessMenuHeader:
	db MENU_BACKUP_TILES ; flags
	menu_coords 0, 6, 11, TEXTBOX_Y - 1
	dw .EndlessMenuData
	db 1 ; default option

.EndlessMenuData:
	db STATICMENU_CURSOR ; flags
	db 2 ; items
	db "The trial@"
	db "Endless@"

HubShoreHallOfFameStoneScript:
	special MirageHallOfFame
	iftrue .Shown
	jumptext HubShoreHallOfFameStoneText
.Shown:
	end

HubShoreTentScript:
	setval HUB_TENT
	special MirageHubOpen
	iffalse .NoTent
	opentext
	writetext HubShoreTentText
	yesorno
	iffalse .Close
	special MirageTent
.Close:
	closetext
.NoTent:
	end

HubShoreChallengeBoardScript:
; Mew's board: its switches in a list (kept between runs; a run takes them at its start).
	opentext
	writetext HubShoreChallengeBoardText
	promptbutton
	special MirageBoardMenu
	closetext
	end

HubShoreShrineRightScript:
; only the building is this wide
	setval HUB_SHRINE
	special MirageHubOpen
	iffalse HubShoreNothing
HubShoreShrineScript:
	opentext
	writetext HubShoreShrineText
	promptbutton
	special MirageShrinePage
	closetext
	end

HubShoreNothing:
	end

HubShoreCelebiHelloText:
	text "Celebi: Shall we"
	line "play?"
	done

HubShoreCelebiEndlessText:
	text "Celebi: The trial,"
	line "or a run with no"
	cont "end?"
	done

HubShoreCelebiFavouriteText:
	text "Celebi: Start with"
	line "a favourite of"
	cont "yours?"
	done

HubShoreCelebiModeText:
	text "Celebi: How do you"
	line "want to play?"
	done

HubShoreCelebiPartnerText:
	text "Celebi: Choose a"
	line "partner for the"
	cont "run!"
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
	text "Celebi's tent,"
	line "full of outfits!"
	cont "Try some on?"
	done

HubShoreMewText:
	text "Mew: Mew! Mew mew!"
	line "(It can't wait to"
	cont "see your next run."
	cont "It has plans…)"
	done

HubShoreChallengeBoardText:
	text "Mew's challenge"
	line "board: switches"
	cont "for the runs you"
	cont "start."
	done

HubShoreShrineText:
	text "A little shrine."
	line "It keeps a mark"
	cont "for each feat."
	done

HubShore_MapEvents:
	db 0, 0 ; filler

	def_warp_events
	warp_event HUB_ARRIVAL_X, HUB_ARRIVAL_Y, TESTROOM, 1 ; the arrival point from the Test Room (plain ground: not a door)

	def_coord_events

	def_bg_events
	bg_event 15, 16, BGEVENT_READ, HubShoreHallOfFameStoneScript
	bg_event 24, 16, BGEVENT_READ, HubShoreChallengeBoardScript
	bg_event 24, 21, BGEVENT_READ, HubShoreShrineScript
	bg_event 25, 21, BGEVENT_READ, HubShoreShrineRightScript
	bg_event  8, 19, BGEVENT_READ, HubShoreTentScript
	bg_event  9, 19, BGEVENT_READ, HubShoreTentScript
	bg_event 14,  4, BGEVENT_READ, HubShoreStatue1Script
	bg_event 15,  4, BGEVENT_READ, HubShoreStatue2Script
	bg_event 16,  4, BGEVENT_READ, HubShoreStatue3Script
	bg_event 17,  4, BGEVENT_READ, HubShoreStatue4Script
	bg_event 22,  4, BGEVENT_READ, HubShoreStatue5Script
	bg_event 23,  4, BGEVENT_READ, HubShoreStatue6Script
	bg_event 24,  4, BGEVENT_READ, HubShoreStatue7Script
	bg_event 25,  4, BGEVENT_READ, HubShoreStatue8Script

	def_object_events
	object_event 19, 17, SPRITE_MON_1, SPRITEMOVEDATA_POKEMON, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, HubShoreCelebiScript, -1
	object_event 22, 17, SPRITE_MEW, SPRITEMOVEDATA_POKEMON, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, HubShoreMewScript, EVENT_TEMPORARY_UNTIL_MAP_RELOAD_1
	object_event 12, 18, SPRITE_MON_2, SPRITEMOVEDATA_WANDER, 1, 1, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, HubShoreResident1Script, EVENT_TEMPORARY_UNTIL_MAP_RELOAD_2
	object_event 31, 23, SPRITE_MON_3, SPRITEMOVEDATA_WANDER, 1, 1, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, HubShoreResident2Script, EVENT_TEMPORARY_UNTIL_MAP_RELOAD_3
	object_event 16, 12, SPRITE_MON_4, SPRITEMOVEDATA_WANDER, 1, 1, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, HubShoreResident3Script, EVENT_TEMPORARY_UNTIL_MAP_RELOAD_4
	object_event 23, 11, SPRITE_MON_5, SPRITEMOVEDATA_WANDER, 1, 1, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, HubShoreResident4Script, EVENT_TEMPORARY_UNTIL_MAP_RELOAD_5
