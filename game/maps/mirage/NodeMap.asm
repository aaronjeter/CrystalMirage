	object_const_def

NodeMap_MapScripts:
	def_scene_scripts
	scene_script NodeMapScreenScene, SCENE_NODEMAP_SCREEN

	def_callbacks

NodeMapScreenScene:
; The menu runs as a deferred script: a scene's own script would go on after a battle
; before the map is reloaded.
	sdefer NodeMapScreenScript
	end

NodeMapScreenScript:
; The node map (a list menu until M3). A node leads to its stop (MirageEnterStop), an
; item node to its pick; a
; wild boss to the placeholder stop until M6. The map is a saved place, so Continue after a
; checkpoint comes back here; the stage's map is rebuilt from the seed.
	special MirageBuildStage
	special MirageSetStageLevel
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
	special MirageNodeMenu
	ifequal 0, .GiveUp
	ifequal RUNMENU_INFO, .Info
	ifequal NODE_BOSS, .Boss
	special MirageCanSkip
	iffalse .Go
	writetext NodeMapSkipText
	yesorno
	iffalse .Go
	special MirageUseSkipTicket
	writetext NodeMapSkippedText
	waitbutton
	closetext
	sjump .Next

.Go:
	special MirageNodeName
	closetext
	ifequal NODE_WILD_BOSS, .WildBoss
	ifequal NODE_ITEM, .Item
	special MirageEnterStop
	end

.Item:
; an item node has no stop: its pick, then the next nodes
	setval 0
	special MirageItemPick
	farscall MiragePickGotScript
.Next:
; a node is behind the player without a stop to come back from: the party's level
	special MirageSetStageLevel
	sjump .Menu

.WildBoss:
	warp STOP_PLACEHOLDER, 9, 9
	end

.Info:
	special MirageRunInfo
	writetext NodeMapInfoText
	waitbutton
	closetext
	end

.Boss:
; a stand-in boss (MirageLoadBoss) until M6's illusions; then a heal, the PC and a
; Power pick one band on
	special MirageNodeName
	writetext NodeMapBossText
	waitbutton
	closetext
	winlosstext NodeMapBossWinText, 0
	special MirageLoadBoss
	startbattle
	reloadmapafterbattle
	special HealParty
	opentext
	writetext NodeMapBossHealText
	waitbutton
	writetext NodeMapPCText
	yesorno
	iffalse .NoPC
	special PokemonCenterPC
.NoPC:
	closetext
	setval 2
	special MirageItemPick
	farscall MiragePickGotScript
	opentext
	special MirageStageCleared
	iftrue .Won
	writetext NodeMapStageClearedText
	waitbutton
	special MirageSlotOpened
	iffalse .NoSlot
	writetext NodeMapSlotText
	waitbutton
.NoSlot:
	closetext
	setevent EVENT_RUN_CHECKPOINT_PENDING
	end

.Won:
	writetext NodeMapRunWonText
	waitbutton
	closetext
	special MirageRunWon
	setevent EVENT_RUN_CHECKPOINT_PENDING
	warp HUB_SHORE, 10, 9
	end

.GiveUp:
	writetext NodeMapGiveUpText
	yesorno
	iffalse .Stay
	writetext NodeMapRewindText
	waitbutton
	closetext
	special MirageEndRun
	setevent EVENT_RUN_CHECKPOINT_PENDING
	warp HUB_SHORE, 10, 9
	end

.Stay:
	closetext
	end

NodeMapCheckpointText:
	text "Celebi will"
	line "remember this"
	cont "moment."
	done

NodeMapWhereText:
	text "The island waits."
	line "Where to?"
	done

NodeMapSkipText:
	text "Use a Skip Ticket"
	line "to skip it?"
	done

NodeMapSkippedText:
	text "Skipped!"
	done

NodeMapInfoText:
	text_ram wStringBuffer3
	text ""
	line "@"
	text_ram wStringBuffer4
	text ""
	cont "@"
	text_ram wStringBuffer2
	text ""
	done

NodeMapBossText:
	text "The boss:"
	line "@"
	text_ram wStringBuffer3
	text "!"
	done

NodeMapBossWinText:
	text "You're strong!"
	line "Go on, then."
	done

NodeMapBossHealText:
	text "Your #mon are"
	line "fully healed!"
	done

NodeMapPCText:
	text "Use the PC first?"
	done

NodeMapStageClearedText:
	text "Stage cleared!"
	line "The island shifts…"
	done

NodeMapSlotText:
	text "Your #mon can"
	line "now have a"
	cont "@"
	text_ram wStringBuffer3
	text "!"
	done

NodeMapRunWonText:
	text "You beat the"
	line "Champion!"

	para "The run is won!"
	line "Celebi brings you"
	cont "back to the shore."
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
