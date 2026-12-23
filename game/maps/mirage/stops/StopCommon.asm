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
	setval 1
	special MirageItemPick
	sjump MiragePickGotScript

.End:
	end

.Beaten:
	jumptext MirageStopTrainerAfterText

MirageStopNpcScript:
	faceplayer
	special MirageNodeName
	ifequal NODE_EVENT, .Event
	jumptext MirageStopPactText

.Event:
	jumptext MirageStopEventText

MiragePickGotScript:
; wScriptVar = the item picked and given (FALSE: the Pack had no room; MIRAGE_PICK_TAUGHT:
; a move was taught, which said so itself; MIRAGE_PICK_CHARM or MIRAGE_PICK_ABILITY: one to
; give to a party Pokémon)
	iffalse .NoRoom
	ifequal MIRAGE_PICK_TAUGHT, .Taught
	ifequal MIRAGE_PICK_CHARM, .Charm
	ifequal MIRAGE_PICK_ABILITY, .Ability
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
	end

.Later:
	writetext MiragePickLaterText
	waitbutton
	closetext
	end

.Ability:
	special MirageGivePickName
	opentext
	writetext MiragePickAbilityText
	waitbutton
	closetext
	special MirageGiveAbility
	end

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

MiragePickNoRoomText:
	text "The Pack is full."
	line "It was left"
	cont "behind."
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
