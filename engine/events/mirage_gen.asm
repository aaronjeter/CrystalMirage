; Crystal Mirage's stage map generator (roguelike-m2.md §3).
; A stage's map is rebuilt from the run seed (RUN_STREAM_MAP, keyed by the stage), so it
; isn't saved. tools/emu_tests/test_run_gen.py keeps a Python copy of every step, in
; the same order, and checks the two match byte for byte.
;
; The map is STAGE_COLUMNS columns x 4 slots: the first GEN_STOPS columns are stops, the
; last is the boss (slot 1). The node map draws a column as a row, slot 0 at the left.
; Slots 0-2 are lanes; slot 3 is a wild boss side node beside them.
; wStageNodes[column * 4 + slot]: a node byte (type << 4 | param), 0 for no node.
; wStageEdges[column * 4 + slot]: a bit per slot of the next column the node links to.

DEF GEN_SIDE_SLOT EQU 3
DEF GEN_STOPS EQU STAGE_COLUMNS - 1 ; the columns of stops
DEF GEN_LAST_STOP EQU GEN_STOPS - 1
DEF GEN_BOSS_NODE EQU GEN_STOPS * STAGE_SLOTS + 1
	assert STAGE_SLOTS == 4 && GEN_STOPS <= 7 ; (a column's nodes: index * 4; Gen_Sides keeps a bit per column)

MirageGenerateStage::
; Builds stage a's map (1 to NUM_RUN_STAGES) into wStageNodes and wStageEdges.
; Also remakes the run's own rolls (MirageRollRun), which it needs.
	push af
	call MirageRollRun
	pop bc
	farcall MirageEndlessRoll
	ldh a, [rSVBK]
	push af
	ld a, BANK(wStageNodes)
	ldh [rSVBK], a
	ld a, b
	ld [wStageNumber], a
	call _MirageGenerateStage
	pop af
	ldh [rSVBK], a
	ret

MirageBuildStage::
; special: builds the map of stage [wRunStage].
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRunStage)
	ldh [rSVBK], a
	ld a, [wRunStage]
	ld b, a
	pop af
	ldh [rSVBK], a
	ld a, b
	jr MirageGenerateStage

_MirageGenerateStage:
	ld a, [wStageNumber]
	ld c, a
	ld b, RUN_STREAM_MAP
	ld de, 0
	call MirageSeedStream
	ld hl, wStageNodes
	ld bc, wStageEdges + STAGE_SLOTS * STAGE_COLUMNS - wStageNodes
	xor a
	rst ByteFill
	call Gen_Row
	ld bc, RUN_STAGE_LANES_MAX
	add hl, bc
	ld a, [hl]
	and a
	jr nz, .stops
; the Champion's stage: a Center, then the boss
	ld a, NODE_CENTER << 4
	ld [wStageNodes + GEN_LAST_STOP * STAGE_SLOTS + 1], a
	ld a, 1 << 1
	ld [wStageEdges + GEN_LAST_STOP * STAGE_SLOTS + 1], a
	jr .boss

.stops
	call Gen_Columns
	call Gen_Edges
	call Gen_Pact
	call Gen_Stage1Wild
	call Gen_Sides
	call Gen_OneCenterPerLane
	call Gen_ItemOnEveryRoute
.boss
	ld a, NODE_BOSS << 4
	ld [wStageNodes + GEN_BOSS_NODE], a
	ret

; ---- the steps

Gen_Columns:
; Each stop column gets lanes min-max nodes (2: slots 0 and 2; 3: slots 0-2), each a
; type rolled from the row's node weights, then its param.
	ld e, 0 ; the column
.column
	call Gen_Row
	inc hl ; RUN_STAGE_LANES_MIN
	ld a, [hli]
	ld b, a
	ld a, [hl]
	sub b
	inc a
	ld c, a
	call MirageRandomRange
	add b
	ld hl, .SlotMasks
	call Gen_AddAToHL
	ld d, [hl] ; the slots
	ld b, 0 ; the slot
.slot
	srl d
	jr nc, .next
	push de
	push bc
	call Gen_Row
	ld bc, RUN_STAGE_WEIGHTS
	add hl, bc
	ld c, NUM_NODE_WEIGHTS
	call MirageRandomWeighted
	inc a ; NODE_WILD is 1
	call Gen_MakeNode
	pop bc
	pop de
	push af
	ld a, e
	add a
	add a
	add b
	call Gen_NodeAddr
	pop af
	ld [hl], a
.next
	inc b
	ld a, b
	cp 3
	jr nz, .slot
	inc e
	ld a, e
	cp GEN_STOPS
	jr nz, .column
	ret

.SlotMasks:
	db %000, %010, %101, %111

Gen_Edges:
; Links each stop column to the next: each node to the lane straight across (or a
; random neighbouring one), sometimes a second neighbouring lane; then crossings are
; removed and every node left without a way in gets one. The last column of stops links
; to the boss.
	ld e, 0 ; the column
.column
	ld a, e
	inc a
	call Gen_LaneMask
	ld [wGenNextMask], a
	ld d, 0 ; the slot
.slot
	ld a, e
	call Gen_LaneMask
	ld b, d
	call Gen_TestBit
	jr z, .next_slot
	; the candidates: the next column's lanes next to this one
	ld a, d
	ld hl, Gen_Neighbours
	call Gen_AddAToHL
	ld a, [wGenNextMask]
	and [hl]
	ld c, a ; the candidates
	ld a, [wGenNextMask]
	ld b, d
	call Gen_TestBit
	ld a, d
	jr nz, .got_primary
	ld a, c
	call Gen_PickBit
.got_primary
	call Gen_Bit
	ld b, a ; the edges
	push bc
	ld c, 2
	call MirageRandomRange
	pop bc
	and a
	jr z, .store
	ld a, b
	cpl
	and c
	jr z, .store
	call Gen_PickBit
	call Gen_Bit
	or b
	ld b, a
.store
	call Gen_EdgeAddrED
	ld [hl], b
.next_slot
	inc d
	ld a, d
	cp 3
	jr nz, .slot
	call Gen_Uncross
	call Gen_Cover
	inc e
	ld a, e
	cp GEN_LAST_STOP
	jr nz, .column
; the last column of stops to the boss
	ld e, GEN_LAST_STOP
	ld d, 0
.boss_links
	ld a, GEN_LAST_STOP
	call Gen_LaneMask
	ld b, d
	call Gen_TestBit
	jr z, .no_node
	call Gen_EdgeAddrED
	ld [hl], 1 << 1
.no_node
	inc d
	ld a, d
	cp 3
	jr nz, .boss_links
	ret

Gen_Uncross:
; Column e: for each pair of nodes next to each other (top a, bottom b), while a's
; lowest-reaching edge goes below b's highest, drop a's lower edge if it has two,
; else b's upper one.
	ld a, e
	call Gen_LaneMask
	ld [wGenMask], a
	ld d, 0 ; a
.pair
	ld a, [wGenMask]
	ld b, d
	call Gen_TestBit
	jr z, .next
	; b = the next node below a
	ld c, d
.find_b
	inc c
	ld a, c
	cp 3
	ret z
	ld a, [wGenMask]
	ld b, c
	call Gen_TestBit
	jr z, .find_b
.fix
	call Gen_EdgeAddrED
	ld a, [hl]
	call Gen_HighBit
	ld b, a ; a's highest target
	push bc
	push hl
	ld a, e
	add a
	add a
	add c
	call Gen_EdgeAddr
	ld a, [hl]
	call Gen_LowBit
	pop hl
	pop bc
	cp b
	jr nc, .next ; no crossing
	ld a, [hl]
	call Gen_Popcount
	cp 2
	jr nz, .drop_b
	ld a, b
	call Gen_Bit
	cpl
	and [hl]
	ld [hl], a
	jr .fix

.drop_b
	ld a, e
	add a
	add a
	add c
	call Gen_EdgeAddr
	ld a, [hl]
	call Gen_LowBit
	call Gen_Bit
	cpl
	and [hl]
	ld [hl], a
	jr .fix

.next
	inc d
	ld a, d
	cp 3
	jr nz, .pair
	ret

Gen_Cover:
; Column e + 1: each lane node nothing links to gets a link from a random node next
; to it in column e.
	ld a, e
	call Gen_LaneMask
	ld [wGenMask], a
	ld a, e
	inc a
	call Gen_LaneMask
	ld [wGenNextMask], a
	ld d, 0 ; the target lane
.target
	ld a, [wGenNextMask]
	ld b, d
	call Gen_TestBit
	jr z, .next
	ld a, e
	call Gen_Incoming
	ld b, d
	call Gen_TestBit
	jr nz, .next
	ld a, d
	ld hl, Gen_Neighbours
	call Gen_AddAToHL
	ld a, [wGenMask]
	and [hl]
	call Gen_PickBit
	push de
	ld d, a
	call Gen_EdgeAddrED
	pop de
	ld a, d
	call Gen_Bit
	or [hl]
	ld [hl], a
.next
	inc d
	ld a, d
	cp 3
	jr nz, .target
	ret

Gen_Pact:
; In the pact's stage, a random lane node of a column of stops that isn't the first or the
; last becomes the pact.
	ld a, [wRunPactStage]
	ld b, a
	ld a, [wStageNumber]
	cp b
	ret nz
	ld c, GEN_STOPS - 2
	call MirageRandomRange
	inc a
	ld e, a
	call Gen_LaneMask
	call Gen_PickBit
	ld d, a
	call Gen_EdgeAddrED
	ld bc, wStageNodes - wStageEdges
	add hl, bc
	ld [hl], NODE_PACT << 4
	ret

Gen_Stage1Wild:
; Stage 1's first column is all Pokémon picks, its second all wild.
	ld a, [wStageNumber]
	cp 1
	ret nz
	ld hl, wStageNodes
	ld c, NODE_PICK << 4
	call .column
	ld c, NODE_WILD << 4
.column
	ld b, 4
.loop
	ld a, [hl]
	and a
	jr z, .next
	ld [hl], c
.next
	inc hl
	dec b
	jr nz, .loop
	ret

Gen_Sides:
; Sides min-max wild boss side nodes, each in its own column of stops (not the first):
; reached from the
; bottom lane of the column before, linking on to the bottom lane of the column after
; (or the boss).
	call Gen_Row
	ld bc, RUN_STAGE_SIDES_MIN
	add hl, bc
	ld a, [hli]
	ld b, a
	ld a, [hl]
	and a
	ret z
	ld d, a ; the most
	sub b
	inc a
	ld c, a
	call MirageRandomRange
	add b
	ld b, a ; the count
	; more of them once a wild boss was ever beaten, up to the stage's most
	ld hl, wRunFlags
	call Mirage_ReadRun
	bit RUN_MORE_WILD_BOSSES_F, a
	jr z, .got_count
	ld a, b
	add MORE_WILD_BOSSES
	cp d
	jr c, .more
	ld a, d
.more
	ld b, a
.got_count
	push bc
	ld c, GEN_STOPS - 1
	call MirageRandomRange
	inc a
	ld e, a
	call .Place
	pop bc
	ld a, b
	cp 2
	ret c
	ld a, e
	call Gen_Bit
	cpl
	and (1 << GEN_STOPS) - 2 ; the columns of stops but the first
	call Gen_PickBit
	ld e, a
.Place:
; a side node in column e
	ld d, GEN_SIDE_SLOT
	call Gen_EdgeAddrED
	push hl
	ld bc, wStageNodes - wStageEdges
	add hl, bc
	ld [hl], NODE_WILD_BOSS << 4
	pop hl
	ld a, e
	cp GEN_LAST_STOP
	ld a, 1 << 1
	jr z, .got_link
	ld a, e
	inc a
	call Gen_LaneMask
	call Gen_HighBit
	call Gen_Bit
.got_link
	ld [hl], a
	; the bottom lane of column e - 1 links to it
	ld a, e
	dec a
	call Gen_LaneMask
	call Gen_HighBit
	ld d, a
	dec e
	call Gen_EdgeAddrED
	inc e
	set GEN_SIDE_SLOT, [hl]
	ret

Gen_OneCenterPerLane:
; No lane has two Centers: from the last column of stops back, a lane keeps its first
; Center; the
; others become item picks.
	ld d, 0 ; the lane
.lane
	ld c, 0 ; a Center was kept
	ld e, GEN_LAST_STOP
.column
	call Gen_NodeAddrED
	ld a, [hl]
	and $f0
	cp NODE_CENTER << 4
	jr nz, .next
	ld a, c
	and a
	ld c, 1
	jr z, .next
	ld a, NODE_ITEM
	call Gen_MakeNode
	ld [hl], a
.next
	dec e
	bit 7, e
	jr z, .column
	inc d
	ld a, d
	cp 3
	jr nz, .lane
	ret

Gen_ItemOnEveryRoute:
; While a route from column 0 to the boss has no item pick, one node on such a route
; becomes one: a random one that isn't a Center, the pact, a wild boss or one of
; stage 1's first two columns (if there's none, a Center that isn't in the last column of
; stops).
.loop
	call Gen_ItemFreeRoutes
	ret z
	; wGenFree = the candidates
	ld hl, wGenBad
	ld de, wGenFree
	ld b, 0 ; the count
	ld c, 0 ; the node
.strict
	ld a, [hli]
	and a
	jr z, .not_strict
	push hl
	ld a, c
	call Gen_NodeAddr
	ld a, [hl]
	pop hl
	and $f0
	cp NODE_CENTER << 4
	jr z, .not_strict
	cp NODE_PACT << 4
	jr z, .not_strict
	cp NODE_WILD_BOSS << 4
	jr z, .not_strict
	ld a, [wStageNumber]
	cp 1
	jr nz, .candidate
	ld a, c
	cp 2 * 4
	jr c, .not_strict
.candidate
	ld a, 1
	inc b
	jr .store

.not_strict
	xor a
.store
	ld [de], a
	inc de
	inc c
	ld a, c
	cp GEN_STOPS * STAGE_SLOTS
	jr nz, .strict
	ld a, b
	and a
	jr nz, .pick
; none: the Centers on such a route, but those of the last column of stops
	ld hl, wGenBad
	ld de, wGenFree
	ld c, 0
.loose
	ld a, [hli]
	and a
	jr z, .not_loose
	push hl
	ld a, c
	call Gen_NodeAddr
	ld a, [hl]
	pop hl
	and $f0
	cp NODE_CENTER << 4
	jr nz, .not_loose
	ld a, 1
	inc b
	jr .store_loose

.not_loose
	xor a
.store_loose
	ld [de], a
	inc de
	inc c
	ld a, c
	cp GEN_LAST_STOP * STAGE_SLOTS
	jr nz, .loose
.pick
	ld c, b
	call MirageRandomRange
	ld b, a
	ld hl, wGenFree
	ld c, -1
.find
	inc c
	ld a, [hli]
	and a
	jr z, .find
	ld a, b
	and a
	jr z, .found
	dec b
	jr .find

.found
	ld a, c
	call Gen_NodeAddr
	ld a, NODE_ITEM
	call Gen_MakeNode
	ld [hl], a
	jmp .loop

Gen_ItemFreeRoutes:
; wGenFree[n] = node n can be reached from column 0 without an item pick (itself not
; one); wGenBad[n] = it's also on such a route that reaches the boss. Returns nz if
; any node is.
	ld e, 0
.free_column
	ld d, 0
.free_slot
	call Gen_NodeAddrED
	ld a, [hl]
	and a
	jr z, .not_free
	and $f0
	cp NODE_ITEM << 4
	jr z, .not_free
	ld a, e
	and a
	jr z, .free
	; free if a free node of column e - 1 links to it
	push de
	dec e
	ld a, e
	add a
	add a
	ld c, a
	ld b, 4
.pred
	ld a, c
	ld hl, wGenFree
	call Gen_AddAToHL
	ld a, [hl]
	and a
	jr z, .pred_next
	ld a, c
	call Gen_EdgeAddr
	ld a, [hl]
	push bc
	ld b, d
	call Gen_TestBit
	pop bc
	jr nz, .pred_found
.pred_next
	inc c
	dec b
	jr nz, .pred
	pop de
	jr .not_free

.pred_found
	pop de
.free
	ld a, 1
	jr .store_free

.not_free
	xor a
.store_free
	push af
	call Gen_IndexED
	ld hl, wGenFree
	call Gen_AddAToHL
	pop af
	ld [hl], a
	inc d
	ld a, d
	cp 4
	jr nz, .free_slot
	inc e
	ld a, e
	cp GEN_STOPS
	jr nz, .free_column

	ld c, 0 ; any
	ld e, GEN_LAST_STOP
.bad_column
	ld d, 0
.bad_slot
	call Gen_IndexED
	ld hl, wGenFree
	call Gen_AddAToHL
	ld a, [hl]
	and a
	jr z, .store_bad
	ld a, e
	cp GEN_LAST_STOP
	jr z, .bad
	; bad if it links to a bad node of column e + 1
	call Gen_EdgeAddrED
	ld b, [hl]
	ld a, e
	inc a
	add a
	add a
	ld hl, wGenBad
	call Gen_AddAToHL
	ld a, 4
.succ
	srl b
	jr nc, .succ_next
	bit 0, [hl]
	jr nz, .bad
.succ_next
	inc hl
	dec a
	jr nz, .succ
	xor a
	jr .store_bad

.bad
	ld a, 1
	ld c, a
.store_bad
	push af
	call Gen_IndexED
	ld hl, wGenBad
	call Gen_AddAToHL
	pop af
	ld [hl], a
	inc d
	ld a, d
	cp 4
	jr nz, .bad_slot
	dec e
	bit 7, e
	jr z, .bad_column
	ld a, c
	and a
	ret

; ---- helpers

Gen_Row:
; hl = the stage's RunShape row. Keeps bc and de.
	push bc
	ld a, [wStageNumber]
	call Mirage_RowOfStage
	pop bc
	ret

Gen_MakeNode:
; a = a node type; returns a = its node byte, with a rolled param. Keeps bc, de and hl.
	push bc
	ld b, a
	call Gen_RollParam
	ld c, a
	ld a, b
	swap a
	or c
	pop bc
	ret

Gen_RollParam:
; a = a node type; returns a = a rolled param: an item theme for an item pick (by the
; row's band), an event kind for an event, a pair (TRAINER_PAIR_*) or a single trainer for
; a trainer, else 0.
; Keeps bc, de and hl.
	cp NODE_ITEM
	jr z, .item
	cp NODE_EVENT
	jr z, .event
	cp NODE_TRAINER
	jr z, .trainer
	xor a
	ret

.trainer
	push bc
	ld c, TRAINER_PAIR_ODDS
	call MirageRandomRange
	pop bc
	inc a
	cp TRAINER_PAIR_ABILITY + 1
	ret c
	xor a ; TRAINER_SINGLE
	ret

.event
	push bc
	push hl
.draw_event
	ld hl, MirageEventWeights
	ld c, NUM_EVENTKINDS
	call MirageRandomWeighted
	ld b, LOCK_EVENT
	call .IsLocked
	jr c, .draw_event
	pop hl
	pop bc
	ret

.IsLocked:
; carry if thing a of kind b isn't open yet (MirageIsLocked). Keeps a and de.
	push de
	ld e, a
	ld d, 0
	farcall MirageIsLocked
	ld a, e
	pop de
	ret

.item
	push bc
	push de
	push hl
	call Gen_Row
	ld bc, RUN_STAGE_ITEM_BAND
	add hl, bc
	ld a, [hl]
	ld hl, ItemThemeWeights
	ld bc, NUM_ITEM_THEMES
	rst AddNTimes
	ld de, wGenWeights
	ld bc, NUM_ITEM_THEMES
	rst CopyBytes
.draw_theme
	ld hl, wGenWeights
	ld c, NUM_ITEM_THEMES
	call MirageRandomWeighted
	ld b, LOCK_THEME
	call .IsLocked
	jr c, .draw_theme
	pop hl
	pop de
	pop bc
	ret

Gen_IndexED:
; a = column e * 4 + slot d.
	ld a, e
	add a
	add a
	add d
	ret

Gen_NodeAddrED:
	call Gen_IndexED
Gen_NodeAddr:
; hl = wStageNodes + a. Keeps bc and de.
	ld hl, wStageNodes
	jr Gen_AddAToHL

Gen_EdgeAddrED:
	call Gen_IndexED
Gen_EdgeAddr:
; hl = wStageEdges + a. Keeps bc and de.
	ld hl, wStageEdges
Gen_AddAToHL:
	add l
	ld l, a
	ret nc
	inc h
	ret

Gen_LaneMask:
; a = the lanes (slots 0-2) of column a that have a node, a bit each. Keeps bc, de, hl.
	push bc
	push hl
	add a
	add a
	call Gen_NodeAddr
	ld b, 0
	ld c, 1
.loop
	ld a, [hli]
	and a
	jr z, .next
	ld a, b
	or c
	ld b, a
.next
	sla c
	bit 3, c
	jr z, .loop
	ld a, b
	pop hl
	pop bc
	ret

Gen_Incoming:
; a = the slots of column a + 1 that the nodes of column a link to. Keeps bc, de.
	push bc
	add a
	add a
	call Gen_EdgeAddr
	xor a
	ld b, 4
.loop
	or [hl]
	inc hl
	dec b
	jr nz, .loop
	pop bc
	ret

Gen_TestBit:
; nz if bit b of a is set. Keeps bc, de and hl.
	push bc
	inc b
.loop
	dec b
	jr z, .test
	srl a
	jr .loop

.test
	bit 0, a
	pop bc
	ret

Gen_Bit:
; a = 1 << a. Keeps bc, de and hl.
	push bc
	ld b, a
	ld a, 1
	inc b
.loop
	dec b
	jr z, .done
	add a
	jr .loop

.done
	pop bc
	ret

Gen_Popcount:
; a = the number of bits set in a. Keeps bc, de and hl.
	push bc
	ld b, 0
.loop
	and a
	jr z, .done
	srl a
	jr nc, .loop
	inc b
	jr .loop

.done
	ld a, b
	pop bc
	ret

Gen_LowBit:
; a = the index of a's lowest set bit (a nonzero). Keeps bc, de and hl.
	push bc
	ld b, 0
.loop
	srl a
	jr c, .done
	inc b
	jr .loop

.done
	ld a, b
	pop bc
	ret

Gen_HighBit:
; a = the index of a's highest set bit (a nonzero). Keeps bc, de and hl.
	push bc
	ld b, 7
.loop
	add a
	jr c, .done
	dec b
	jr .loop

.done
	ld a, b
	pop bc
	ret

Gen_PickBit:
; a = the index of a random set bit of a (a nonzero): the k-th from the bottom, k
; rolled from the count. Keeps bc, de and hl.
	push bc
	ld b, a
	call Gen_Popcount
	ld c, a
	call MirageRandomRange
	ld c, a ; k
	ld a, b
	ld b, 0
.loop
	srl a
	jr nc, .next
	dec c
	bit 7, c
	jr nz, .done
.next
	inc b
	jr .loop

.done
	ld a, b
	pop bc
	ret

Gen_Neighbours:
; the lanes next to (or at) each lane
	db %011, %111, %110
