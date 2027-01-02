; The scripts every Crystal Mirage stop map shares (engine/events/mirage_stops.asm).
; A stop map's objects, in order: two trainers, an event or pact stand-in, and
; Mew at the way out. MirageStopSetup shows the ones the node needs.

MirageStopObjectsCallback:
	special MirageStopSetup
	endcallback

MirageStopTrainer1Script:
	faceplayer
	setval 0
	sjump MirageStopTrainerScript

MirageStopTrainer2Script:
	faceplayer
	setval 1
MirageStopTrainerScript:
	special MirageStopPickTrainer
	iftrue .Beaten
	opentext
	special MirageStopIsDuo
	iftrue .Duo
	writetext MirageStopTrainerSeenText
	sjump .Seen
.Duo:
	writetext MirageStopDuoSeenText
.Seen:
	waitbutton
	closetext
	winlosstext MirageStopTrainerWinText, 0
	special MirageStopLoadTrainer
	startbattle
	reloadmapafterbattle
	special MirageStopTrainerWon
	special MirageStopCanLeave
	iffalse .End
	; every trainer is beaten: the stop's pick
	special MiragePairPick
	iftrue .PairPick
	special MirageScavenger
	iftrue .Scavenge
.Pick:
	setval 1
.PairPick:
	special MirageItemPick
	sjump MiragePickGotScript

.Scavenge:
; the Scavenger boon: the pick's theme is the player's choice
	opentext
	writetext MirageScavengerText
	loadmenu .ThemeMenuHeader
	verticalmenu
	closewindow
	closetext
	iffalse .Pick
	ifequal 1, .ScavengeRecovery
	addval 8 + ITEM_THEME_POWER - 2
	special MirageItemPick
	sjump MiragePickGotScript

.ScavengeRecovery:
	setval 8 + ITEM_THEME_RECOVERY
	special MirageItemPick
	sjump MiragePickGotScript

.ThemeMenuHeader:
	db MENU_BACKUP_TILES
	menu_coords 0, 0, 10, 9
	dw .ThemeMenuData
	db 1

.ThemeMenuData:
	db STATICMENU_CURSOR
	db 4
	db "Recovery@"
	db "Power@"
	db "Utility@"
	db "Moves@"
	assert ITEM_THEME_UTILITY == ITEM_THEME_POWER + 1 && ITEM_THEME_MOVES == ITEM_THEME_POWER + 2

.End:
	end

.Beaten:
	jumptext MirageStopTrainerAfterText

MirageStopNpcScript:
	faceplayer
	special MirageNodeName
	ifequal NODE_EVENT, .Event
; Celebi's pact
	special MirageEventKind
	ifequal NUM_EVENTKINDS, .PactDone
	opentext
	writetext MirageStopPactText
	promptbutton
	special MiragePactChoose
	iffalse .PactLater
	special MirageEventDone
	writetext MirageStopPactTakenText
	playsound SFX_KEY_ITEM
	waitsfx
	waitbutton
	special MiragePactAfter
	ifequal 1, .MirrorWorld
	ifequal 2, .Doppelganger
	closetext
	end

.MirrorWorld:
; its blessing: an Ability pick, then a Charm pick
	closetext
	setval 8 + ITEM_THEME_ABILITY
	special MirageItemPick
	scall MiragePickGotScript
	setval 8 + ITEM_THEME_CHARM
	special MirageItemPick
	sjump MiragePickGotScript

.Doppelganger:
; its blessing: a copy of a party Pokémon
	writetext MirageDoppelgangerText
	promptbutton
	special MirageDoppelganger
	iffalse .PactEnd
	writetext MirageDoppelgangerGotText
	playsound SFX_CAUGHT_MON
	waitsfx
	waitbutton
.PactEnd:
	closetext
	end

.PactLater:
	writetext MirageStopPactLaterText
	waitbutton
	closetext
	end

.PactDone:
	jumptext MirageStopPactDoneText

.Event:
	special MirageEventKind
	ifequal EVENTKIND_TUTOR, .Tutor
	ifequal EVENTKIND_EGG, .Egg
	ifequal EVENTKIND_GAMBLE, .Gamble
	ifequal EVENTKIND_TRIAL, .Trial
	ifequal EVENTKIND_REST, .Rest
	jumptext MirageEventDoneText

.Tutor:
; one of three moves of the next band's list, taught at once
	opentext
	writetext MirageEventTutorText
	yesorno
	iffalse .Close
	closetext
	special MirageEventDone
	setval 3
	special MirageItemPick
	sjump MiragePickGotScript

.Egg:
	opentext
	writetext MirageEventEggText
	yesorno
	iffalse .Close
	special MirageEventEgg
	iffalse .EggNoRoom
	special MirageEventDone
	writetext MirageEventEggGotText
	playsound SFX_KEY_ITEM
	waitsfx
	waitbutton
.Close:
	closetext
	end

.EggNoRoom:
	writetext MirageEventEggNoRoomText
	waitbutton
	closetext
	end

.Gamble:
	opentext
	writetext MirageEventGambleText
	yesorno
	iffalse .Close
	special MirageEventGamble
	iffalse .Close
	special MirageEventDone
	writetext MirageEventGambleGotText
	playsound SFX_CAUGHT_MON
	waitsfx
	waitbutton
	closetext
	end

.Trial:
; Mew's trial: a hard node (a checkpoint follows on the node map)
	opentext
	writetext MirageEventTrialText
	yesorno
	iffalse .Close
	closetext
	winlosstext MirageStopTrainerWinText, 0
	special MirageEventLoadTrial
	startbattle
	reloadmapafterbattle
	special MirageEventDone
	setevent EVENT_RUN_CHECKPOINT_PENDING
	setval 4
	special MirageItemPick
	sjump MiragePickGotScript

.Rest:
	opentext
	writetext MirageEventRestText
	loadmenu .RestMenuHeader
	verticalmenu
	closewindow
	ifequal 1, .RestHeal
	ifequal 2, .RestSearch
	sjump .Close

.RestHeal:
	special MirageEventDone
	closetext
	special FadeOutToBlack
	special HealParty
	playsound SFX_FULL_HEAL
	waitsfx
	special FadeInFromBlack
	jumptext MirageEventRestedText

.RestSearch:
	closetext
	special MirageEventDone
	setval 1
	special MirageItemPick
	sjump MiragePickGotScript

.RestMenuHeader:
	db MENU_BACKUP_TILES
	menu_coords 0, 4, 9, 11
	dw .RestMenuData
	db 1

.RestMenuData:
	db STATICMENU_CURSOR
	db 3
	db "Rest@"
	db "Search@"
	db "Leave@"

MirageJoinBonusScript::
; wScriptVar = MirageJoinBonusGive's answer: says what the Pokémon that just joined came
; with (1), or that its charm went to the player's charms (2: it went to the box), and
; goes on with the next thing it came with, until there's none (FALSE)
	iffalse .None
	opentext
	ifequal 2, .Boxed
	writetext MirageJoinBonusText
	playsound SFX_ITEM
	waitsfx
	sjump .Next
.Boxed:
	writetext MirageJoinBonusBoxedText
.Next:
	waitbutton
	closetext
	special MirageJoinBonusGive
	sjump MirageJoinBonusScript
.None:
	end

MirageJoinBonusText:
	text_ram wStringBuffer1
	text " came"
	line "with @"
	text_ram wStringBuffer2
	text "!"
	done

MirageJoinBonusBoxedText:
	text "Its @"
	text_ram wStringBuffer2
	text ""
	line "went to your"
	cont "charms."
	done

MiragePickGotScript:
; wScriptVar = the item picked and given (FALSE: the Pack had no room; MIRAGE_PICK_TAUGHT:
; a move was taught, which said so itself; MIRAGE_PICK_CHARM or MIRAGE_PICK_ABILITY: one to
; give to a party Pokémon)
	iffalse .NoRoom
	ifequal MIRAGE_PICK_TAUGHT, .Taught
	ifequal MIRAGE_PICK_RESTED, .Rested
	ifequal MIRAGE_PICK_CHARM, .Charm
	ifequal MIRAGE_PICK_ABILITY, .Ability
	ifequal MIRAGE_PICK_BOON, .Boon
	getitemname STRING_BUFFER_3, USE_SCRIPT_VAR
	opentext
	writetext MiragePickGotText
	playsound SFX_ITEM
	waitsfx
	waitbutton
	closetext
	end

.NoRoom:
	jumptext MiragePickNoRoomText

.Taught:
; the map is drawn again: walking on draws wrong tiles after the party screen without it
	reanchormap
	closetext
	end

.Rested:
	opentext
	writetext MiragePickRestedText
	playsound SFX_FULL_HEAL
	waitsfx
	waitbutton
	closetext
	end

.Charm:
	special MirageGivePickName
	opentext
	writetext MiragePickGotText
	playsound SFX_ITEM
	waitsfx
	waitbutton
	writetext MiragePickGiveNowText
	yesorno
	iffalse .Later
	closetext
	special MirageGiveCharm
	sjump .Taught

.Later:
	writetext MiragePickLaterText
	waitbutton
	closetext
	end

.Boon:
	special MirageGivePickName
	opentext
	writetext MiragePickBoonText
	playsound SFX_KEY_ITEM
	waitsfx
	waitbutton
	special MirageBoonAsksTerrain
	iffalse .BoonDone
.Terrain:
; Home Turf: its terrain
	writetext MiragePickTerrainText
	loadmenu .TerrainMenuHeader
	verticalmenu
	closewindow
	iffalse .Terrain
	special MirageSetHomeTurf
.BoonDone:
	closetext
	end

.TerrainMenuHeader:
	db MENU_BACKUP_TILES
	menu_coords 0, 2, 10, 11
	dw .TerrainMenuData
	db 1

.TerrainMenuData:
	db STATICMENU_CURSOR
	db 4
	db "Electric@"
	db "Grassy@"
	db "Misty@"
	db "Psychic@"

.Ability:
	special MirageGivePickName
	opentext
	writetext MiragePickAbilityText
	waitbutton
	closetext
	special MirageGiveAbility
	sjump .Taught

MirageStopExitScript:
	opentext
	special MirageStopCanLeave
	iffalse .Blocked
	writetext MirageStopLeaveText
	yesorno
	iffalse .Stay
	closetext
	warp NODE_MAP, 9, 9
	end

.Blocked:
	writetext MirageStopBlockedText
	waitbutton
.Stay:
	closetext
	end

MirageRunLostScript::
; the whiteout script in a run (MirageWhiteout): the run is lost, back to the hub
	warp HUB_SHORE, HUB_ARRIVAL_X, HUB_ARRIVAL_Y
	end

MirageStopTrainerSeenText:
	text "Mew dreamed me up"
	line "to test you!"
	done

MirageStopDuoSeenText:
	text "Mew dreamed us up"
	line "to test you!"

	para "We fight as a"
	line "pair!"
	done

MirageStopTrainerWinText:
	text "I'm fading back"
	line "into the mirage…"
	done

MirageStopTrainerAfterText:
	text "You beat me. The"
	line "way out is open."
	done

MiragePickGotText:
	text "<PLAYER> took the"
	line "@"
	text_ram wStringBuffer3
	text "!"
	done

MiragePickRestedText:
	text "The party took a"
	line "good rest."
	done

MiragePickGiveNowText:
	text "Give it to someone"
	line "now?"
	done

MiragePickLaterText:
	text "It's with the"
	line "charms, in the"
	cont "Start menu."
	done

MiragePickAbilityText:
	text "Who gets"
	line "@"
	text_ram wStringBuffer3
	text "?"
	done

MiragePickBoonText:
	text "<PLAYER> has the"
	line "@"
	text_ram wStringBuffer3
	text_start
	cont "boon from now on!"
	done

MiragePickTerrainText:
	text "Which terrain"
	line "will it be?"
	done

MiragePickNoRoomText:
	text "The Pack is full."
	line "It was left"
	cont "behind."
	done

MirageEventDoneText:
	text "There's nothing"
	line "more here."
	done

MirageEventTutorText:
	text "I teach moves that"
	line "are ahead of your"
	cont "time. One of"
	cont "three, for free."

	para "Shall I?"
	done

MirageEventEggText:
	text "Mew left this Egg"
	line "with me. It needs"
	cont "a good trainer."

	para "Will you take it?"
	done

MirageEventEggGotText:
	text "<PLAYER> got the"
	line "Egg!"

	para "It will hatch at"
	line "the next stage."
	done

MirageEventEggNoRoomText:
	text "Your party has no"
	line "room for it."
	done

MirageEventGambleText:
	text "Care for a trade?"
	line "One of yours for"
	cont "one of mine."

	para "You won't see"
	line "mine first."
	done

MirageEventGambleGotText:
	text_ram wStringBuffer3
	text " went."
	line "@"
	text_ram wStringBuffer1
	text_start
	cont "joined you!"
	done

MirageEventTrialText:
	text "Mew: Mew mew!"
	line "(A trial, with my"
	cont "tricks! Win it"
	cont "for a prize!)"

	para "Take the trial?"
	done

MirageEventRestText:
	text "A quiet spot."
	line "Rest here, or"
	cont "search around?"
	done

MirageEventRestedText:
	text "Your #mon are"
	line "fully healed!"
	done

MirageScavengerText:
	text "Scavenger: what"
	line "will you look for?"
	done

MirageStopPactText:
	text "Celebi: Bii!"
	line "(A pact? A gift,"
	cont "and its price.)"

	para "(Take one, or"
	line "walk away.)"
	done

MirageStopPactTakenText:
	text "The @"
	text_ram wStringBuffer3
	text_start
	line "pact is sealed!"
	done

MirageDoppelgangerText:
	text "Which #mon"
	line "shall be two?"
	done

MirageDoppelgangerGotText:
	text "A second"
	line "@"
	text_ram wStringBuffer1
	text_start
	cont "stands by you!"
	done

MirageStopPactLaterText:
	text "Celebi: Bii?"
	line "(Not now? I'll be"
	cont "here a while.)"
	done

MirageStopPactDoneText:
	text "Celebi: Bii!"
	line "(A pact is a"
	cont "pact!)"
	done

MirageStopLeaveText:
	text "Mew: Mew!"
	line "(Leave here?)"
	done

MirageStopBlockedText:
	text "Mew: Mew mew!"
	line "(Beat the trainers"
	cont "first!)"
	done
