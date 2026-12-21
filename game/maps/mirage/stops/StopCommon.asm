; The scripts every Crystal Mirage stop map shares (engine/events/mirage_stops.asm).
; A stop map's objects, in order: two trainers, an item, event or pact stand-in, and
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
	writetext MirageStopTrainerSeenText
	waitbutton
	closetext
	winlosstext MirageStopTrainerWinText, 0
	special MirageStopLoadTrainer
	startbattle
	reloadmapafterbattle
	special MirageStopTrainerWon
	end

.Beaten:
	jumptext MirageStopTrainerAfterText

MirageStopNpcScript:
	faceplayer
	special MirageNodeName
	ifequal NODE_ITEM, .Item
	ifequal NODE_EVENT, .Event
	jumptext MirageStopPactText

.Item:
	jumptext MirageStopItemText

.Event:
	jumptext MirageStopEventText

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
	warp HUB_SHORE, 10, 9
	end

MirageStopTrainerSeenText:
	text "Mew dreamed me up"
	line "to test you!"
	done

MirageStopTrainerWinText:
	text "I'm fading back"
	line "into the mirage…"
	done

MirageStopTrainerAfterText:
	text "You beat me. The"
	line "way out is open."
	done

MirageStopItemText:
	text "An item was meant"
	line "to be here."

	para "Mew hasn't made"
	line "it yet."
	done

MirageStopEventText:
	text "This is the"
	line "@"
	text_ram wStringBuffer3
	text "."

	para "Mew hasn't made"
	line "it yet."
	done

MirageStopPactText:
	text "Celebi's pact"
	line "will be offered"
	cont "here one day."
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
