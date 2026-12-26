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
; The node map (MirageNodeMap). A node leads to its stop (MirageEnterStop), an
; item node to its pick; a
; wild boss to its raid. The map is a saved place, so Continue after a
; checkpoint comes back here; the stage's map is rebuilt from the seed.
	special MirageBattleMarkCheck
	iftrue .BattleLeft
	special MirageBuildStage
	checkevent EVENT_RUN_START_ITEM
	iffalse .Arrive
	clearevent EVENT_RUN_START_ITEM
	setval 8 + ITEM_THEME_UTILITY
	special MirageItemPick
	farscall MiragePickGotScript
.Arrive:
	special MirageHatchEggs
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
	special MirageNodeMap
	ifequal 0, .GiveUp
	ifequal RUNMENU_INFO, .Info
	ifequal RUNMENU_SKIP, .Skip
	ifequal NODE_BOSS, .Boss
	ifequal NODE_WILD_BOSS, .WildBoss
	ifequal NODE_ITEM, .Item
	ifequal NODE_PICK, .Pick
	special MirageEnterStop
	end

.BattleLeft:
; a classic run was left in the middle of a battle: it is lost
	opentext
	writetext NodeMapBattleLeftText
	waitbutton
	closetext
	special MirageWhiteout
	farsjump MirageRunLostScript

.Skip:
; the node taken on the map is skipped with a Skip Ticket
	special MirageUseSkipTicket
	opentext
	writetext NodeMapSkippedText
	waitbutton
	closetext
	sjump .Next

.Item:
; an item node has no stop: its pick, then the next nodes
	setval 0
	special MirageItemPick
	farscall MiragePickGotScript
	sjump .Next

.Pick:
; a Pokémon pick node has no stop: one of three joins (the party, or the box), given at
; the run's first level and raised with the party at .Next
	special MiragePokemonPick
	givepoke 0, RUN_START_LEVEL
.Next:
; a node is behind the player without a stop to come back from: the party's level
	special MirageSetStageLevel
	sjump .Menu

.WildBoss:
; the node's wild boss (MirageLoadWildBoss, which names it): a raid; then a checkpoint
	special MirageLoadWildBoss
	opentext
	writetext NodeMapWildBossText
	waitbutton
	closetext
	startbattle
	reloadmapafterbattle
	special MirageMetaWildBoss
	setevent EVENT_RUN_CHECKPOINT_PENDING
	sjump .Arrive

.BossRaid:
	opentext
	writetext NodeMapBossRaidText
	waitbutton
	closetext
	startbattle
	reloadmapafterbattle
	sjump .BossWon

.Info:
	special MirageRunPage
	end

.Boss:
; the stage's boss (MirageLoadBoss, which names it): one of Mew's illusions, or a boss
; Pokémon, a raid; then a heal, the PC and a Power pick one band on
	special MirageLoadBoss
	iftrue .BossRaid
	opentext
	writetext NodeMapBossText
	waitbutton
	closetext
	winlosstext NodeMapBossWinText, 0
	startbattle
	reloadmapafterbattle
.BossWon:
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
	special MirageUndyingReturn
	iffalse .NoneBack
	opentext
	writetext NodeMapUndyingText
	waitbutton
	closetext
.NoneBack:
	setval 0
	special MirageSpoilsPick
	iffalse .NoSpoils
	farscall MiragePickGotScript
	special MirageMoreSpoils
	iffalse .NoSpoils
	setval 1
	special MirageSpoilsPick
	iffalse .NoSpoils
	farscall MiragePickGotScript
.NoSpoils:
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
	opentext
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

NodeMapUndyingText:
	text "Celebi's pact:"
	line "the fallen are"
	cont "back with you!"
	done

NodeMapBattleLeftText:
	text "Celebi: You left"
	line "in the middle of"
	cont "a battle…"

	para "In a classic run,"
	line "that battle is"
	cont "lost."
	done

NodeMapCheckpointText:
	text "Celebi will"
	line "remember this"
	cont "moment."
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
	text "Mew's illusion:"
	line "@"
	text_ram wStringBuffer3
	text "!"
	done

NodeMapWildBossText:
	text "A wild @"
	text_ram wStringBuffer3
	text ""
	line "blocks the way!"

	para "Your first three"
	line "#mon face it"
	cont "together."
	done

NodeMapBossRaidText:
	text "A huge @"
	text_ram wStringBuffer3
	text ""
	line "bars the way!"

	para "Your first three"
	line "#mon face it"
	cont "together."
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
