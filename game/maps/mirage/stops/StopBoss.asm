; Crystal Mirage's boss room: the stop the Champion's boss node leads to (the other
; stages' are the arenas of StopBossArenas.asm, which use this file's callbacks and
; scripts: MirageBossStops), drafted from the Center stop's layout. The party is
; healed on the way in (not under the pact that stops a Center's healing), the PC opens
; the boxes, the Move Reminder teaches level-up moves again at no cost, and the boss
; stands in the room: talking to it starts the fight. There is no way back to the node
; map before it.

	object_const_def
	const STOPBOSS_BOSS
	const STOPBOSS_REMINDER

StopBoss_MapScripts:
	def_scene_scripts

	def_callbacks
	callback MAPCALLBACK_NEWMAP, StopBossHealCallback
	callback MAPCALLBACK_SPRITES, StopBossSpritesCallback

StopBossHealCallback:
	special MiragePactNoHeal
	iftrue .Done
	special HealParty
.Done:
	endcallback

StopBossSpritesCallback:
	special MirageBossStopSetup
	endcallback

StopBossScript:
; the stage's boss (MirageLoadBoss, which names it): one of Mew's illusions, or a boss
; Pokémon, a raid; then a heal, the PC, a Power pick one band on, the spoils, and the
; next stage's node map
	faceplayer
	special MirageLoadBoss
	iftrue .BossRaid
	opentext
	writetext StopBossText
	waitbutton
	closetext
	winlosstext StopBossWinText, 0
	startbattle
	reloadmapafterbattle
.BossWon:
	special HealParty
	opentext
	writetext StopBossHealText
	waitbutton
	writetext StopBossPCText
	yesorno
	iffalse .NoPC
	special PokemonCenterPC
.NoPC:
	closetext
	setval 2
	special MirageItemPick
	scall MiragePickGotScript
	special MirageUndyingReturn
	iffalse .NoneBack
	opentext
	writetext StopBossUndyingText
	waitbutton
	closetext
.NoneBack:
	setval 0
	special MirageSpoilsPick
	iffalse .NoSpoils
	scall MiragePickGotScript
	special MirageMoreSpoils
	iffalse .NoSpoils
	setval 1
	special MirageSpoilsPick
	iffalse .NoSpoils
	scall MiragePickGotScript
.NoSpoils:
	; one of Mew's illusions leaves a Charm pick too
	special MirageBossGivesCharm
	iffalse .NoCharm
	setval 8 + ITEM_THEME_CHARM
	special MirageItemPick
	scall MiragePickGotScript
.NoCharm:
	opentext
	special MirageStageCleared
	iftrue .Won
	writetext StopBossStageClearedText
	waitbutton
	special MirageSlotOpened
	iffalse .NoSlot
	writetext StopBossSlotText
	waitbutton
.NoSlot:
	closetext
	setevent EVENT_RUN_CHECKPOINT_PENDING
	warp NODE_MAP, 9, 9
	end

.Won:
	writetext StopBossRunWonText
	waitbutton
	special MirageFinaleOffered
	iffalse .RunWon
	writetext StopBossFinaleOfferText
	yesorno
	iftrue .Finale
.RunWon:
	closetext
	special MirageRunWon
	setevent EVENT_RUN_CHECKPOINT_PENDING
	warp HUB_SHORE, 10, 9
	end

.Finale:
; the win is counted first, so it stays whatever comes; then Celebi alone and Mew, a raid,
; with no healing between them; then the run ends
	special MirageCountWin
	special HealParty
	writetext StopBossFinaleCelebiText
	waitbutton
	closetext
	setval 0
	special MirageLoadFinale
	startbattle
	reloadmapafterbattle
	opentext
	writetext StopBossFinaleMewText
	waitbutton
	closetext
	setval 1
	special MirageLoadFinale
	startbattle
	reloadmapafterbattle
	opentext
	writetext StopBossFinaleWonText
	waitbutton
	closetext
	special MirageFinaleWon
	special MirageEndRun
	setevent EVENT_RUN_CHECKPOINT_PENDING
	warp HUB_SHORE, 10, 9
	end

.BossRaid:
	opentext
	writetext StopBossRaidText
	waitbutton
	closetext
	startbattle
	reloadmapafterbattle
	sjump .BossWon

StopBossReminderScript:
	faceplayer
	opentext
	writetext StopBossReminderText
	promptbutton
	special MoveReminderFree
	writetext StopBossReminderByeText
	waitbutton
	closetext
	end

StopBossReminderText:
	text "I can help your"
	line "#mon remember"
	cont "moves they knew."

	para "It's free here!"
	done

StopBossReminderByeText:
	text "Good luck in"
	line "there."
	done

StopBossUndyingText:
	text "Celebi's pact:"
	line "the fallen are"
	cont "back with you!"
	done

StopBossText:
	text "Mew's illusion:"
	line "@"
	text_ram wStringBuffer3
	text "!"
	done

StopBossRaidText:
	text "A huge @"
	text_ram wStringBuffer3
	text ""
	line "bars the way!"

	para "Your first three"
	line "#mon face it"
	cont "together."
	done

StopBossWinText:
	text "You're strong!"
	line "Go on, then."
	done

StopBossHealText:
	text "Your #mon are"
	line "fully healed!"
	done

StopBossPCText:
	text "Use the PC first?"
	done

StopBossStageClearedText:
	text "Stage cleared!"
	line "The island shifts…"
	done

StopBossSlotText:
	text "Your #mon can"
	line "now have a"
	cont "@"
	text_ram wStringBuffer3
	text "!"
	done

StopBossFinaleOfferText:
	text "Celebi: Bii!"
	line "(You've come far."
	cont "Play with us one"
	cont "more time?)"
	done

StopBossFinaleCelebiText:
	text "Celebi: Bii…"
	line "(Me first. Don't"
	cont "hold back!)"
	done

StopBossFinaleMewText:
	text "Mew: Mew mew!"
	line "(My turn! No"
	cont "resting!)"
	done

StopBossFinaleWonText:
	text "Mew: Mew…"
	line "(That was the best"
	cont "game yet.)"

	para "Celebi: Bii!"
	line "(A legend may join"
	cont "you from the start"
	cont "now. Ask Mew's"
	cont "board.)"
	done

StopBossRunWonText:
	text "You beat the"
	line "Champion!"

	para "The run is won!"
	line "Celebi brings you"
	cont "back to the shore."
	done

StopBoss_MapEvents:
	db 0, 0 ; filler

	def_warp_events

	def_coord_events

	def_bg_events

	def_object_events
	object_event  4,  4, SPRITE_STOP_NPC, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, StopBossScript, -1
	object_event  7,  4, SPRITE_GRAMPS, SPRITEMOVEDATA_STANDING_DOWN, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, StopBossReminderScript, -1
