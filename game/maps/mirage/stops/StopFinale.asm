; The finale's arena: Celebi and Mew's garden, with every season's trees around it. The
; player comes here from the Champion's room (StopBoss.asm) once Celebi's offer is accepted,
; the win already counted; the party is healed on the way in. Talking to either starts the
; fight against both at once; there is no way back before it. A loss ends the run as any
; other, a win too, with the finale's milestone.

	object_const_def
	const STOPFINALE_CELEBI
	const STOPFINALE_MEW

StopFinale_MapScripts:
	def_scene_scripts

	def_callbacks
	callback MAPCALLBACK_NEWMAP, StopBossHealCallback
	callback MAPCALLBACK_SPRITES, StopFinaleSpritesCallback

StopFinaleSpritesCallback:
	setmonsprite SPRITE_MON_1, CELEBI
	endcallback

StopFinaleScript:
	opentext
	writetext StopFinaleReadyText
	yesorno
	iffalse .NotYet
	writetext StopFinaleStartText
	waitbutton
	closetext
	special MirageLoadFinale
	startbattle
	reloadmapafterbattle
	opentext
	writetext StopFinaleWonText
	waitbutton
	closetext
	special MirageFinaleWon
	special MirageEndRun
	setevent EVENT_RUN_CHECKPOINT_PENDING
	warp HUB_SHORE, HUB_ARRIVAL_X, HUB_ARRIVAL_Y
	end

.NotYet:
	writetext StopFinaleNotYetText
	waitbutton
	closetext
	end

StopFinaleShrineScript:
	jumptext StopFinaleShrineText

StopFinaleReadyText:
	text "Celebi: Bii?"
	line "(Both of us, and"
	cont "your first three."
	cont "Ready?)"
	done

StopFinaleStartText:
	text "Mew: Mew mew!"
	line "(No holding back!)"
	done

StopFinaleNotYetText:
	text "Celebi: Bii."
	line "(We have all the"
	cont "time there is.)"
	done

StopFinaleWonText:
	text "Mew: Mew…"
	line "(That was the best"
	cont "game yet.)"

	para "Celebi: Bii!"
	line "(A legend may join"
	cont "you from the start"
	cont "now. Ask Mew's"
	cont "board.)"
	done

StopFinaleShrineText:
	text "A small shrine."
	line "It hums, as if"
	cont "time ran through"
	cont "it."
	done

StopFinale_MapEvents:
	db 0, 0 ; filler

	def_warp_events

	def_coord_events

	def_bg_events
	bg_event  8,  2, BGEVENT_READ, StopFinaleShrineScript

	def_object_events
	object_event  7,  4, SPRITE_MON_1, SPRITEMOVEDATA_POKEMON, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, StopFinaleScript, -1
	object_event  9,  4, SPRITE_MEW, SPRITEMOVEDATA_POKEMON, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, StopFinaleScript, -1
