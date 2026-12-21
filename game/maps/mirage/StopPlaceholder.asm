	object_const_def

StopPlaceholder_MapScripts:
	def_scene_scripts
	scene_script StopPlaceholderScene, SCENE_STOPPLACEHOLDER_ARRIVE

	def_callbacks

StopPlaceholderScene:
; A stop (M2 stub): it names the node, then it's done. A Center heals; a wild boss is
; a hard node (a checkpoint back on the node map).
	special MirageNodeName
	opentext
	writetext StopPlaceholderText
	waitbutton
	ifequal NODE_CENTER, .Center
	ifequal NODE_WILD_BOSS, .WildBoss
	sjump .Leave

.Center:
	special HealParty
	writetext StopPlaceholderHealText
	waitbutton
	sjump .Leave

.WildBoss:
	setevent EVENT_RUN_CHECKPOINT_PENDING
.Leave:
	closetext
	warp NODE_MAP, 9, 9
	end

StopPlaceholderText:
	text "A stop: @"
	text_ram wStringBuffer3
	text "!"
	line "Mew has nothing"
	cont "here yet."
	done

StopPlaceholderHealText:
	text "Your team is"
	line "fully healed!"
	done

StopPlaceholder_MapEvents:
	db 0, 0 ; filler

	def_warp_events

	def_coord_events

	def_bg_events

	def_object_events
