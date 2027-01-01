; Crystal Mirage's node map (roguelike-m3.md, roguelike-fights.md): a stage's nodes and
; routes, from wStageNodes and wStageEdges, with the stage's start at the bottom. A column
; of wStageNodes is a row of the map; its slot s is drawn at x = 5s + 1. The screen shows
; NODEMAP_ROWS_SHOWN rows from row [wNodeMapView] up, each an icon's two tile rows under a
; row of route tiles.
;
; The tiles (gfx/mirage/node_map.png, at vTiles2): 16 icons of 2x2 tiles (icon i: tiles
; 2i and 2i + 1 over 2i + 32 and 2i + 33), then the route tiles, in groups of 8: a group's
; first tile + the lines the tile holds. A route to the same slot goes straight up between
; the icon's two tiles. A route to the next slot east leaves the node's right tile, runs
; low under the three tiles between and reaches the next node's left tile; one to the
; west leaves the left tile, runs high and reaches the right tile, so the two cross once.

DEF NODEMAP_ICON_ROW_TILES EQU 32
DEF NODEMAP_ROUTE_TILE EQU 2 * NODEMAP_ICON_ROW_TILES
; over an icon's right tile (A) and left tile (B)
DEF NODEMAP_ROUTE_A EQU NODEMAP_ROUTE_TILE
DEF NODEMAP_ROUTE_B EQU NODEMAP_ROUTE_TILE + 8
DEF NODEMAP_ROUTE_STRAIGHT EQU 1 << 0 ; its half of the line straight up
DEF NODEMAP_ROUTE_EAST     EQU 1 << 1 ; the route east: leaves A, reaches B
DEF NODEMAP_ROUTE_WEST     EQU 1 << 2 ; the route west: leaves B, reaches A
; the three tiles between two slots
DEF NODEMAP_ROUTE_M EQU NODEMAP_ROUTE_TILE + 16
DEF NODEMAP_RUN_EAST EQU 1 << 0 ; the low line (also the line the routes to the boss share)
DEF NODEMAP_RUN_WEST EQU 1 << 1 ; the high line
; under the boss, over an icon's left tile (L) and right tile (R)
DEF NODEMAP_BOSS_L EQU NODEMAP_ROUTE_TILE + 24
DEF NODEMAP_BOSS_R EQU NODEMAP_ROUTE_TILE + 32
DEF NODEMAP_BOSS_UP   EQU 1 << 0 ; from the shared line up to the boss
DEF NODEMAP_BOSS_DOWN EQU 1 << 1 ; from a node up to the shared line
DEF NODEMAP_BOSS_LINE EQU 1 << 2 ; the shared line across the tile
; two trainers' icon, in the tiles group M leaves free (its lower row 32 tiles on)
DEF NODEMAP_PAIR_TILE EQU NODEMAP_ROUTE_M + 4
DEF NUM_NODEMAP_TILES EQU NODEMAP_PAIR_TILE + NODEMAP_ICON_ROW_TILES + 2

DEF NODEMAP_SLOT_WIDTH EQU 5
	assert STAGE_SLOTS * NODEMAP_SLOT_WIDTH == SCREEN_WIDTH && STAGE_SLOTS == 4
DEF NODEMAP_ROW_HEIGHT EQU 3 ; an icon's two rows and the row of routes over them
DEF NODEMAP_TOP EQU 1 ; the map's first row on the screen (under the header)
DEF NODEMAP_HEIGHT EQU 13
DEF NODEMAP_ROWS_SHOWN EQU 4
	assert NODEMAP_ROWS_SHOWN * NODEMAP_ROW_HEIGHT < NODEMAP_HEIGHT
DEF NODEMAP_BOX_Y EQU NODEMAP_TOP + NODEMAP_HEIGHT ; the info box: two lines of text

; the icons, in the tiles' order
	const_def
	const NODEMAP_ICON_WILD
	const NODEMAP_ICON_TRAINER
	const NODEMAP_ICON_RECOVERY ; the item themes, in ITEM_THEME_* order
	const NODEMAP_ICON_EVOLUTION
	const NODEMAP_ICON_POWER
	const NODEMAP_ICON_UTILITY
	const NODEMAP_ICON_MOVES
	const NODEMAP_ICON_CHARM
	const NODEMAP_ICON_ABILITY
	const NODEMAP_ICON_CACHE
	const NODEMAP_ICON_HIDDEN ; an event or the pact
	const NODEMAP_ICON_CENTER
	const NODEMAP_ICON_WILD_BOSS
	const NODEMAP_ICON_BOSS
	const NODEMAP_ICON_CHAMPION
	const NODEMAP_ICON_PICK
	const NODEMAP_ICON_PAIR_CHARM ; the pairs' tiles are among the route tiles (NODEMAP_PAIR_TILE)
	const NODEMAP_ICON_PAIR_ABILITY
DEF NUM_NODEMAP_ICONS EQU const_value

; BG palettes (PAL_BG_TEXT: the header and the boxes)
	const_def 1
	const NODEMAP_PAL_OPEN   ; a node that can be taken now, and the routes to them
	const NODEMAP_PAL_DIM    ; every other node and route
	const NODEMAP_PAL_TRAIL  ; the nodes taken in this stage and the routes between them
	const NODEMAP_PAL_CURSOR ; the node under the cursor
	const NODEMAP_PAL_BOSS   ; the boss, in its type's colours
DEF NODEMAP_FIRST_PAL EQU NODEMAP_PAL_OPEN
DEF NUM_NODEMAP_PALS EQU const_value - NODEMAP_FIRST_PAL

; the screen's variables
DEF wNodeMapCursor EQUS "wStringBuffer5"     ; the node under the cursor (its index in wStageNodes)
DEF wNodeMapLook   EQUS "wStringBuffer5 + 1" ; TRUE: looking around (Left and Right go over every node of the row)
DEF wNodeMapPass   EQUS "wStringBuffer5 + 2" ; the palette of the routes being drawn
DEF wNodeMapAt     EQUS "wStringBuffer5 + 3" ; the node the player is at (-1 at the stage's start)
DEF wNodeMapCount  EQUS "wStringBuffer5 + 4" ; how many nodes can be taken (wRunChoices)
DEF wNodeMapLevel  EQUS "wStringBuffer5 + 5" ; a level to print
DEF wNodeMapTrail  EQUS "wStringBuffer5 + 6" ; per column, the node taken there (-1: none)
DEF wNodeMapReady  EQUS "wStringBuffer5 + 6 + STAGE_COLUMNS" ; TRUE once the screen takes input
DEF wNodeMapView   EQUS "wStringBuffer5 + 7 + STAGE_COLUMNS" ; the row of the map (a column of wStageNodes) shown lowest
	assert 8 + STAGE_COLUMNS <= STRING_BUFFER_LENGTH

DEF NODEMAP_INPUT_DELAY EQU 16 ; frames after the screen opens before it takes input

MirageNodeMap::
; special: the node map. The cursor starts on the first node the player can take; Left
; and Right go over those, Up and Down look at the other rows (then Left and Right over
; the whole row; B goes back), the view following the cursor. A takes the node under the cursor, SELECT takes it with a
; Skip Ticket (not a boss), START opens a menu: Map (closes it), the party, the Pack, the
; charms, Run info and Give up. The menu is open when the screen comes up, and again after
; the party, the Pack or the charms.
; out: wScriptVar = the type of the node taken (its position and trail are saved),
; RUNMENU_SKIP if it was taken to be skipped, RUNMENU_INFO, or 0 for Give up
	call FadeToMenu
	ld hl, hInMenu
	ld a, [hl]
	push af
	ld [hl], TRUE
.open
	xor a
	ld [wNodeMapReady], a
	inc a ; TRUE (a menu opened from here can leave it off)
	ldh [hInMenu], a
	call Mirage_FindChoices
	ld [wNodeMapCount], a
	call NodeMap_ToChoices
	call NodeMap_DrawScreen
	; a button pressed while the screen opened (to close a text, say) takes no node
	ld c, NODEMAP_INPUT_DELAY
	call DelayFrames
	call GetJoypad
	ld a, TRUE
	ld [wNodeMapReady], a
	jr .opened ; the menu is open when the screen comes up
.loop
	call JoyTextDelay
	ldh a, [hJoyPressed]
	ld b, a
	bit A_BUTTON_F, b
	jr nz, .take
	bit B_BUTTON_F, b
	jr nz, .back
	bit SELECT_F, b
	jr nz, .skip
	bit START_F, b
	jr nz, .menu
	bit D_UP_F, b
	jr nz, .up
	bit D_DOWN_F, b
	jr nz, .down
	bit D_LEFT_F, b
	jr nz, .left
	bit D_RIGHT_F, b
	jr nz, .right
	call DelayFrame
	jr .loop

.left
	ld c, -1
	jr .slot
.right
	ld c, 1
.slot
	call NodeMap_MoveSlot
	jr .moved

.down
	ld c, -1
	jr .row
.up
	ld c, 1
.row
	call NodeMap_MoveRow
	jr .moved

.back
	call NodeMap_ToChoices
.moved
	call NodeMap_Update
	jr .loop

.take
	ld a, [wNodeMapCursor]
	call NodeMap_ChoiceNumber
	jr nc, .loop
	push af
	call PlayClickSFX
	pop af
	call Mirage_TakeChoice
	jr .done

.skip
	call NodeMap_CanSkip
	jr nc, .loop
	call PlayClickSFX
	call NodeMap_AskSkip
	jr c, .moved
	ld a, [wNodeMapCursor]
	call NodeMap_ChoiceNumber
	call Mirage_TakeChoice
	ld a, RUNMENU_SKIP
	jr .result

.menu
	call PlayClickSFX
.opened
	ld hl, .MenuHeader
	call LoadMenuHeader
	; the menu's box in the text palette (closing it puts the map's back)
	hlcoord 0, 0, wAttrmap
	lb bc, 14, 11
	ld a, PAL_BG_TEXT
	farcall FillBoxCGB
	farcall ApplyAttrmap
	call VerticalMenu
	push af
	call CloseWindow
	pop af
	jr c, .moved
	ld a, [wMenuCursorY]
	dec a
	jr z, .moved ; Map
	dec a
	jr z, .party
	dec a
	jr z, .pack
	dec a
	jr z, .charms
	dec a
	ld a, RUNMENU_INFO
	jr z, .result
	xor a ; Give up
.result
	ld [wScriptVar], a
.done
	call ClearBGPalettes
	pop af
	ldh [hInMenu], a
	jmp ExitAllMenus

.party
	farcall PartyMenuFromScreen
	jmp .open
.pack
	farcall PackFromScreen
	jmp .open
.charms
	farcall CharmsMenu
	jmp .open

.MenuHeader:
	db MENU_BACKUP_TILES
	menu_coords 0, 0, 10, 13
	dw .MenuData
	db 1 ; default option

.MenuData:
	db STATICMENU_CURSOR
	db 6 ; items
	db "Map@"
	db "Party@"
	db "Pack@"
	db "Charms@"
	db "Run info@"
	db "Give up@"

; ---------------------------------------------------------------- the cursor

NodeMap_ToChoices:
; The cursor on the first node the player can take; no longer looking around. The view
; from the row the player is at (the first at a stage's start), or as near as shows the
; last row at the top.
	xor a
	ld [wNodeMapLook], a
	ld hl, wRunChoices
	call Mirage_ReadStage
	ld [wNodeMapCursor], a
	ld hl, wRunNode
	call Mirage_ReadRun
	bit RUN_NODE_AT_F, a
	jr nz, .at_node
	xor a
.at_node
	and RUN_NODE_COLUMN_MASK
	cp STAGE_COLUMNS - NODEMAP_ROWS_SHOWN
	jr c, .got_view
	ld a, STAGE_COLUMNS - NODEMAP_ROWS_SHOWN
.got_view
	ld [wNodeMapView], a
	; fallthrough
NodeMap_SetView:
; The view moves as little as shows the cursor's row.
	ld a, [wNodeMapCursor]
	rrca
	rrca
	and %111
	ld b, a
	ld hl, wNodeMapView
	cp [hl]
	jr c, .set ; under the view
	ld a, [hl]
	add NODEMAP_ROWS_SHOWN - 1
	cp b
	ret nc
	ld a, b
	sub NODEMAP_ROWS_SHOWN - 1
.set
	ld [hl], a
	ret

NodeMap_ChoiceNumber:
; carry if the player can take node a; a = its number in wRunChoices.
	ld b, a
	ld a, [wNodeMapCount]
	ld c, a
	ld hl, wRunChoices
	ld d, 0
.loop
	call Mirage_ReadStage
	cp b
	jr z, .found
	inc hl
	inc d
	dec c
	jr nz, .loop
	and a
	ret

.found
	ld a, d
	scf
	ret

NodeMap_NodeExists:
; nz if wStageNodes has a node at index a; a = its byte. Keeps bc and de.
	ld hl, wStageNodes
	call Gen_AddAToHL
	call Mirage_ReadStage
	and a
	ret

NodeMap_MoveSlot:
; The cursor c nodes (-1 or 1) on: over the nodes the player can take while it's on one
; (from the last to the first and back); looking around, over the row's nodes.
	ld a, [wNodeMapLook]
	and a
	jr nz, .column
	push bc
	ld a, [wNodeMapCursor]
	call NodeMap_ChoiceNumber
	pop bc
	jr nc, .column
	add c
	ld b, a
	ld a, [wNodeMapCount]
	ld e, a
	ld a, b
	cp -1
	jr nz, .not_before
	ld a, e
	dec a
.not_before
	cp e
	jr c, .got_choice
	xor a
.got_choice
	ld hl, wRunChoices
	call Gen_AddAToHL
	call Mirage_ReadStage
	ld [wNodeMapCursor], a
	ret

.column
	ld a, [wNodeMapCursor]
	ld d, a
.next
	; the next slot of the column
	ld a, d
	and %11
	add c
	cp STAGE_SLOTS
	ret nc ; past the column's first or last slot
	ld e, a
	ld a, d
	and %11111100
	or e
	ld d, a
	push bc
	push de
	call NodeMap_NodeExists
	pop de
	pop bc
	jr z, .next
	ld a, d
	ld [wNodeMapCursor], a
	ret

NodeMap_MoveRow:
; The cursor to the row c (-1 or 1) on (a column of wStageNodes), on its node nearest to
; the cursor's slot; the player is looking around from then on. It stays if that row has
; no node.
	ld a, [wNodeMapCursor]
	ld d, a
	rrca
	rrca
	and %111
	add c
	cp STAGE_COLUMNS
	ret nc
	add a
	add a
	ld e, a ; the column's slot 0
	ld hl, .Nearest
.try
	ld a, [hli]
	cp $80
	ret z
	push hl
	ld b, a
	ld a, d
	and %11
	add b
	cp STAGE_SLOTS
	jr nc, .skip
	or e
	ld b, a
	push de
	push bc
	call NodeMap_NodeExists
	pop bc
	pop de
	jr z, .skip
	pop hl
	ld a, b
	ld [wNodeMapCursor], a
	ld a, TRUE
	ld [wNodeMapLook], a
	ret

.skip
	pop hl
	jr .try

.Nearest:
	db 0, -1, 1, -2, 2, -3, 3, $80

NodeMap_CanSkip:
; carry if SELECT can skip the node under the cursor: the player can take it, it isn't the
; boss, and there's a Skip Ticket.
	ld a, [wNodeMapCursor]
	call NodeMap_ChoiceNumber
	ret nc
	ld a, [wNodeMapCursor]
	call NodeMap_NodeExists
	swap a
	and $f
	cp NODE_BOSS
	jr z, .no
	ld hl, wSkipTickets
	call Mirage_ReadRun
	and a
	ret z
	scf
	ret

.no
	and a
	ret

NodeMap_AskSkip:
; Asks in the info box whether to skip the node; carry if not (B).
	call NodeMap_ClearInfo
	hlcoord 1, NODEMAP_BOX_Y + 1
	ld de, .Ask
	rst PlaceString
	hlcoord 1, NODEMAP_BOX_Y + 2
	inc de
	rst PlaceString
	call WaitBGMap
.loop
	call DelayFrame
	call GetJoypad
	ldh a, [hJoyPressed]
	bit A_BUTTON_F, a
	jr nz, .yes
	bit B_BUTTON_F, a
	jr z, .loop
	scf
	ret

.yes
	call PlayClickSFX
	and a
	ret

.Ask:
	db "Use a Skip Ticket?@"
	db "A: Yes  B: No@"

; ---------------------------------------------------------------- drawing

NodeMap_DrawScreen:
	call ClearBGPalettes
	call ClearTilemap
	call ClearSprites
	call DisableLCD
	; the overworld leaves the background scrolled: the screen is drawn at (0, 0)
	xor a
	ldh [hSCX], a
	ldh [hSCY], a
	; the overworld leaves parts of the font out: the whole font and the frames
	call LoadStandardFont
	call LoadFontsExtra
	ld de, NodeMapGFX
	ld hl, vTiles2
	lb bc, BANK(NodeMapGFX), NUM_NODEMAP_TILES
	call Get2bpp
	ld b, SCGB_DIPLOMA
	call GetSGBLayout
	call NodeMap_SetPalettes
	call NodeMap_FindTrail
	; the header and the info box in the text palette
	hlcoord 0, 0, wAttrmap
	lb bc, 1, SCREEN_WIDTH
	ld a, PAL_BG_TEXT
	farcall FillBoxCGB
	hlcoord 0, NODEMAP_BOX_Y, wAttrmap
	lb bc, SCREEN_HEIGHT - NODEMAP_BOX_Y, SCREEN_WIDTH
	ld a, PAL_BG_TEXT
	farcall FillBoxCGB
	call NodeMap_DrawHeader
	hlcoord 0, NODEMAP_BOX_Y
	lb bc, 2, SCREEN_WIDTH - 2
	call Textbox
	call EnableLCD
	call NodeMap_Update
	jmp SetDefaultBGPAndOBP

NodeMap_Update:
; the parts that follow the cursor: the map's rows in view, the nodes' palettes and the
; info box
	xor a
	ldh [hBGMapMode], a
	call NodeMap_SetView
	call NodeMap_DrawMap
	call NodeMap_ColorNodes
	call NodeMap_Info
	farcall ApplyAttrmap
	farcall ApplyPals
	ld a, TRUE
	ldh [hCGBPalUpdate], a
	jmp WaitBGMap

NodeMap_FindTrail:
; wNodeMapAt and wNodeMapTrail from the saved position and trail.
	ld hl, wNodeMapTrail
	ld a, -1
	ld [wNodeMapAt], a
rept STAGE_COLUMNS
	ld [hli], a
endr
	ld hl, wRunNode
	call Mirage_ReadRun
	bit RUN_NODE_AT_F, a
	ret z
	and RUN_NODE_COLUMN_MASK
	inc a
	ld b, a ; the columns the trail covers
	ld hl, wRunStageDone
	call Mirage_ReadRun
	ld e, a
	inc hl
	call Mirage_ReadRun
	ld d, a ; de = the trail: 2 bits a column
	ld hl, wNodeMapTrail
	ld c, 0 ; the column's slot 0
.column
	ld a, e
	and %11
	or c
	push hl
	push de
	push bc
	push af
	call NodeMap_NodeExists
	pop bc ; b = the node
	jr z, .none ; (a column before the stage's first)
	ld a, b
	pop bc
	pop de
	pop hl
	ld [hl], a
	ld [wNodeMapAt], a
	jr .next
.none
	pop bc
	pop de
	pop hl
.next
	inc hl
	srl d
	rr e
	srl d
	rr e
	ld a, c
	add STAGE_SLOTS
	ld c, a
	dec b
	jr nz, .column
	ret

NodeMap_OnTrail:
; z if node a is on the trail. Keeps bc and de.
	push bc
	ld b, a
	rrca
	rrca
	and %111
	ld hl, wNodeMapTrail
	call Gen_AddAToHL
	ld a, [hl]
	cp b
	ld a, b
	pop bc
	ret

NodeMap_DrawMap:
; The map's rows for the view: the routes (the dimmed ones first: a later pass draws over
; an earlier one's tiles), the nodes, and an arrow at the right edge where rows are out of
; view. The map is in the dimmed palette (its first colour is the background's).
	hlcoord 0, NODEMAP_TOP
	lb bc, NODEMAP_HEIGHT, SCREEN_WIDTH
	call ClearBox
	hlcoord 0, NODEMAP_TOP, wAttrmap
	lb bc, NODEMAP_HEIGHT, SCREEN_WIDTH
	ld a, NODEMAP_PAL_DIM
	farcall FillBoxCGB
	ld a, NODEMAP_PAL_DIM
	call NodeMap_DrawRoutes
	ld a, NODEMAP_PAL_OPEN
	call NodeMap_DrawRoutes
	ld a, NODEMAP_PAL_TRAIL
	call NodeMap_DrawRoutes
	call NodeMap_DrawNodes
	ld a, [wNodeMapView]
	and a
	jr z, .none_under
	hlcoord SCREEN_WIDTH - 1, NODEMAP_TOP + NODEMAP_HEIGHT - 1
	ld [hl], '▼'
.none_under
	ld a, [wNodeMapView]
	cp STAGE_COLUMNS - NODEMAP_ROWS_SHOWN
	ret nc
	hlcoord SCREEN_WIDTH - 1, NODEMAP_TOP
	ld [hl], '▲'
	ret

NodeMap_Coord:
; hl = where node a's icon starts in wTilemap; carry if its row is in view. Keeps bc and de.
	push de
	ld e, a
	rrca
	rrca
	and %111
	ld hl, wNodeMapView
	sub [hl]
	jr c, .hidden
	cp NODEMAP_ROWS_SHOWN
	jr nc, .hidden
	add a
	ld hl, .Rows
	call Gen_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, e
	and %11
	ld d, a
	add a
	add a
	add d
	assert NODEMAP_SLOT_WIDTH == 5
	inc a
	call Gen_AddAToHL
	pop de
	scf
	ret

.hidden
	pop de
	and a
	ret

.Rows:
; an icon's upper row, by the rows its node is above the view's lowest
	table_width 2
for row, NODEMAP_ROWS_SHOWN
	dw wTilemap + (NODEMAP_TOP + NODEMAP_HEIGHT - 2 - row * NODEMAP_ROW_HEIGHT) * SCREEN_WIDTH
endr
	assert_table_length NODEMAP_ROWS_SHOWN

NodeMap_Icon:
; a = the icon of node byte a.
	ld b, a
	swap a
	and $f
	cp NODE_ITEM
	jr z, .item
	cp NODE_BOSS
	jr z, .boss
	cp NODE_TRAINER
	jr z, .trainer
.by_type
	ld hl, .Icons
	call Gen_AddAToHL
	ld a, [hl]
	ret

.item
	ld a, b
	and $f
	add NODEMAP_ICON_RECOVERY
	ret

.trainer
	ld a, b
	and $f
	assert TRAINER_SINGLE == 0
	ld a, NODE_TRAINER
	jr z, .by_type
	ld a, b
	and $f
	add NODEMAP_ICON_PAIR_CHARM - TRAINER_PAIR_CHARM
	ret

.boss
	ld hl, wRunStage
	call Mirage_ReadRun
	call Mirage_IsChampion
	ld a, NODEMAP_ICON_BOSS
	ret nz
	ld a, NODEMAP_ICON_CHAMPION
	ret

.Icons:
	table_width 1
	db NODEMAP_ICON_HIDDEN    ; NODE_NONE
	db NODEMAP_ICON_WILD      ; NODE_WILD
	db NODEMAP_ICON_TRAINER   ; NODE_TRAINER
	db NODEMAP_ICON_RECOVERY  ; NODE_ITEM (by theme)
	db NODEMAP_ICON_HIDDEN    ; NODE_EVENT
	db NODEMAP_ICON_CENTER    ; NODE_CENTER
	db NODEMAP_ICON_WILD_BOSS ; NODE_WILD_BOSS
	db NODEMAP_ICON_BOSS      ; NODE_BOSS
	db NODEMAP_ICON_HIDDEN    ; NODE_PACT
	db NODEMAP_ICON_PICK      ; NODE_PICK
	assert_table_length NUM_NODE_TYPES

NodeMap_DrawNodes:
; the icon of every node in view
	ld c, 0
.node
	ld a, c
	push bc
	call NodeMap_NodeExists
	pop bc
	jr z, .next
	push bc
	call NodeMap_Icon
	pop bc
	cp NODEMAP_ICON_PAIR_CHARM
	jr c, .got_icon
	ld a, NODEMAP_PAIR_TILE / 2
.got_icon
	add a
	ld b, a ; the icon's first tile
	ld a, c
	call NodeMap_Coord
	jr nc, .next
	ld a, b
	ld [hli], a
	inc a
	ld [hl], a
	ld de, SCREEN_WIDTH - 1
	add hl, de
	add NODEMAP_ICON_ROW_TILES - 1
	ld [hli], a
	inc a
	ld [hl], a
.next
	inc c
	ld a, c
	cp STAGE_COLUMNS * STAGE_SLOTS
	jr nz, .node
	ret

NodeMap_ColorNodes:
; the icon of every node in view in its palette (NodeMap_NodePal)
	ld c, 0
.node
	ld a, c
	push bc
	call NodeMap_NodeExists
	pop bc
	jr z, .next
	push bc
	ld a, c
	call NodeMap_NodePal
	pop bc
	ld b, a
	ld a, c
	call NodeMap_Coord
	jr nc, .next
	ld de, wAttrmap - wTilemap
	add hl, de
	ld a, b
	ld [hli], a
	ld [hl], a
	ld de, SCREEN_WIDTH - 1
	add hl, de
	ld [hli], a
	ld [hl], a
.next
	inc c
	ld a, c
	cp STAGE_COLUMNS * STAGE_SLOTS
	jr nz, .node
	ret

NodeMap_NodePal:
; a = the palette of node a: the cursor's, else the trail's, the boss's, the one of the
; nodes the player can take, or the dimmed one.
	ld d, a
	ld a, [wNodeMapCursor]
	cp d
	ld a, NODEMAP_PAL_CURSOR
	ret z
	ld a, d
	call NodeMap_OnTrail
	ld a, NODEMAP_PAL_TRAIL
	ret z
	ld a, d
	push de
	call NodeMap_NodeExists
	pop de
	swap a
	and $f
	cp NODE_BOSS
	ld a, NODEMAP_PAL_BOSS
	ret z
	ld a, d
	call NodeMap_ChoiceNumber
	ld a, NODEMAP_PAL_OPEN
	ret c
	ld a, NODEMAP_PAL_DIM
	ret

NodeMap_DrawRoutes:
; The routes of palette a: the trail's (both ends on it), the open ones (from the node the
; player is at), or the dimmed rest. A later call draws over an earlier one's tiles.
	ld [wNodeMapPass], a
	ld d, 0 ; the node a route starts at
.node
	ld a, d
	push de
	call NodeMap_NodeExists
	pop de
	jr z, .next_node
	ld a, d
	ld hl, wStageEdges
	call Gen_AddAToHL
	call Mirage_ReadStage
	ld b, a ; its routes: a bit per slot of the next column
	ld e, 0
.slot
	srl b
	jr nc, .next_slot
	push bc
	push de
	call .Palette
	ld hl, wNodeMapPass
	cp [hl]
	pop de
	push de
	call z, NodeMap_DrawRoute
	pop de
	pop bc
.next_slot
	inc e
	ld a, e
	cp STAGE_SLOTS
	jr nz, .slot
.next_node
	inc d
	ld a, d
	cp (STAGE_COLUMNS - 1) * STAGE_SLOTS
	jr nz, .node
	ret

.Palette:
; a = the palette of the route from node d to slot e of the next column.
	ld a, d
	call NodeMap_OnTrail
	jr nz, .not_trail
	ld a, d
	and %11111100
	add STAGE_SLOTS
	or e
	call NodeMap_OnTrail
	ld a, NODEMAP_PAL_TRAIL
	ret z
.not_trail
	ld a, [wNodeMapAt]
	cp d
	ld a, NODEMAP_PAL_OPEN
	ret z
	ld a, NODEMAP_PAL_DIM
	ret

NodeMap_DrawRoute:
; The route from node d to slot e of the next row, in palette [wNodeMapPass], if node d
; is in view. Between two rows of stops a route goes straight up or to the next slot east
; or west.
	ld a, d
	cp (STAGE_COLUMNS - 2) * STAGE_SLOTS
	jr nc, NodeMap_DrawBossRoute
	call NodeMap_Coord
	ret nc
	ld bc, -SCREEN_WIDTH
	add hl, bc ; the row of routes, over the icon's left tile
	ld a, d
	and %11
	cp e
	jr z, .straight
	jr c, .east
	lb bc, NODEMAP_ROUTE_WEST, NODEMAP_ROUTE_B
	call NodeMap_AddLines
	ld d, NODEMAP_SLOT_WIDTH - 2
.west_run
	dec hl
	lb bc, NODEMAP_RUN_WEST, NODEMAP_ROUTE_M
	call NodeMap_AddLines
	dec d
	jr nz, .west_run
	dec hl
	lb bc, NODEMAP_ROUTE_WEST, NODEMAP_ROUTE_A
	jr NodeMap_AddLines

.straight
	lb bc, NODEMAP_ROUTE_STRAIGHT, NODEMAP_ROUTE_B
	call NodeMap_AddLines
	inc hl
	lb bc, NODEMAP_ROUTE_STRAIGHT, NODEMAP_ROUTE_A
	jr NodeMap_AddLines

.east
	inc hl
	lb bc, NODEMAP_ROUTE_EAST, NODEMAP_ROUTE_A
	call NodeMap_AddLines
	ld d, NODEMAP_SLOT_WIDTH - 2
.east_run
	inc hl
	lb bc, NODEMAP_RUN_EAST, NODEMAP_ROUTE_M
	call NodeMap_AddLines
	dec d
	jr nz, .east_run
	inc hl
	lb bc, NODEMAP_ROUTE_EAST, NODEMAP_ROUTE_B
	; fallthrough
NodeMap_AddLines:
; The route tile at hl, of the group of tiles from c, gains the lines b, in palette
; [wNodeMapPass]. Keeps de and hl.
	ld a, [hl]
	cp ' '
	jr nz, .has_lines
	ld a, c
.has_lines
	or b
	ld [hl], a
	push hl
	ld bc, wAttrmap - wTilemap
	add hl, bc
	ld a, [wNodeMapPass]
	ld [hl], a
	pop hl
	ret

NodeMap_DrawBossRoute:
; The route from node d to the boss (slot e), in palette [wNodeMapPass], if node d is in
; view. Every node of the row leads there, so the routes share a line: up out of the node
; to the line, along it to the boss's slot, and up.
	ld a, d
	call NodeMap_Coord
	ret nc
	ld bc, -SCREEN_WIDTH
	add hl, bc
	ld a, d
	and %11
	sub e
	jr z, .under
	jr c, .east
	ld d, a ; the slots to the boss's
	lb bc, NODEMAP_BOSS_DOWN | NODEMAP_BOSS_LINE, NODEMAP_BOSS_L
	call NodeMap_AddLines
	inc hl
	lb bc, NODEMAP_BOSS_DOWN, NODEMAP_BOSS_R
	call NodeMap_AddLines
	dec hl
.west_slot
	ld e, NODEMAP_SLOT_WIDTH - 2
.west_run
	dec hl
	lb bc, NODEMAP_RUN_EAST, NODEMAP_ROUTE_M
	call NodeMap_AddLines
	dec e
	jr nz, .west_run
	dec hl
	dec d
	jr z, .west_boss
	lb bc, NODEMAP_BOSS_LINE, NODEMAP_BOSS_R
	call NodeMap_AddLines
	dec hl
	lb bc, NODEMAP_BOSS_LINE, NODEMAP_BOSS_L
	call NodeMap_AddLines
	jr .west_slot
.west_boss
	lb bc, NODEMAP_BOSS_UP | NODEMAP_BOSS_LINE, NODEMAP_BOSS_R
	call NodeMap_AddLines
	dec hl
	lb bc, NODEMAP_BOSS_UP, NODEMAP_BOSS_L
	jr NodeMap_AddLines

.under
	lb bc, NODEMAP_BOSS_UP | NODEMAP_BOSS_DOWN, NODEMAP_BOSS_L
	call NodeMap_AddLines
	inc hl
	lb bc, NODEMAP_BOSS_UP | NODEMAP_BOSS_DOWN, NODEMAP_BOSS_R
	jr NodeMap_AddLines

.east
	cpl
	inc a
	ld d, a
	lb bc, NODEMAP_BOSS_DOWN, NODEMAP_BOSS_L
	call NodeMap_AddLines
	inc hl
	lb bc, NODEMAP_BOSS_DOWN | NODEMAP_BOSS_LINE, NODEMAP_BOSS_R
	call NodeMap_AddLines
.east_slot
	ld e, NODEMAP_SLOT_WIDTH - 2
.east_run
	inc hl
	lb bc, NODEMAP_RUN_EAST, NODEMAP_ROUTE_M
	call NodeMap_AddLines
	dec e
	jr nz, .east_run
	inc hl
	dec d
	jr z, .east_boss
	lb bc, NODEMAP_BOSS_LINE, NODEMAP_BOSS_L
	call NodeMap_AddLines
	inc hl
	lb bc, NODEMAP_BOSS_LINE, NODEMAP_BOSS_R
	call NodeMap_AddLines
	jr .east_slot
.east_boss
	lb bc, NODEMAP_BOSS_UP | NODEMAP_BOSS_LINE, NODEMAP_BOSS_L
	call NodeMap_AddLines
	inc hl
	lb bc, NODEMAP_BOSS_UP, NODEMAP_BOSS_R
	jmp NodeMap_AddLines

NodeMap_DrawHeader:
; "Stage N" and the stage's theme; "Champion" for the last stage
	ld hl, wRunStage
	call Mirage_ReadRun
	call Mirage_IsChampion
	jr nz, .stage
	hlcoord 0, 0
	ld de, .Champion
	rst PlaceString
	ret

.stage
	push af
	hlcoord 0, 0
	ld de, .Stage
	rst PlaceString
	pop af
	farcall MirageMapStageNumber
	call Mirage_StageTheme
	add a
	ld hl, .Themes
	call Gen_AddAToHL
	ld e, [hl]
	inc hl
	ld d, [hl]
	farcall MirageMapThemeCoord
	rst PlaceString
	ret

.Stage:    db "Stage@"
.Champion: db "Champion@"

.Themes:
	table_width 2
	dw .Forest
	dw .Meadow
	dw .Coast
	dw .Cave
	dw .Volcano
	dw .Snowfield
	dw .Ruins
	dw .Peak
	assert_table_length NUM_STAGE_THEMES

.Forest:    db "Forest@"
.Meadow:    db "Meadow@"
.Coast:     db "Coast@"
.Cave:      db "Cave@"
.Volcano:   db "Volcano@"
.Snowfield: db "Snowfield@"
.Ruins:     db "Ruins@"
.Peak:      db "Peak@"

; ---------------------------------------------------------------- the info box

NodeMap_ClearInfo:
	hlcoord 1, NODEMAP_BOX_Y + 1
	lb bc, 2, SCREEN_WIDTH - 2
	jmp ClearBox

NodeMap_Info:
; The info box for the node under the cursor: its name, at the line's end the party's
; level now and once the node is done, and a line about it. The boss: its name and its
; team's level, then its type (the Champion: "Champion").
	call NodeMap_ClearInfo
	ld a, [wNodeMapCursor]
	call NodeMap_NodeExists
	ld c, a
	call NodeMap_Icon
	push af
	cp NODEMAP_ICON_HIDDEN
	jr nz, .plain
	call NodeMap_RevealedTexts
	jr c, .got_texts
.plain
	pop af
	push af
	add a
	ld hl, .Texts
	call Gen_AddAToHL
	ld e, [hl]
	inc hl
	ld d, [hl]
.got_texts
	pop af
	cp NODEMAP_ICON_BOSS
	jr z, .boss
	cp NODEMAP_ICON_CHAMPION
	jmp z, .champion
	hlcoord 1, NODEMAP_BOX_Y + 1
	rst PlaceString
	hlcoord 1, NODEMAP_BOX_Y + 2
	inc de
	rst PlaceString
	; the party's level after the node
	ld a, [wNodeMapCursor]
	rrca
	rrca
	and %111
	call Mirage_LevelPastColumn
	ld [wNodeMapLevel], a
	cp 100
	jmp nc, .level ; three digits: that level alone
	hlcoord SCREEN_WIDTH - 8, NODEMAP_BOX_Y + 1
	ld de, .Lv
	rst PlaceString
	ld h, b
	ld l, c
	ld de, wBaseLevel
	lb bc, 1, 2
	call PrintNum
	ld a, '→'
	ld [hli], a
	ld de, wNodeMapLevel
	lb bc, 1, 2
	jmp PrintNum

.boss
	; its name: a boss Pokémon's species, or the trainer's
	call Mirage_StageRaidRank
	jr nc, .trainer
	call Mirage_StageRaidSpecies
	call GetPokemonIDFromIndex
	ld [wNamedObjectIndex], a
	call GetPokemonName
	jr .named
.trainer
	call Mirage_StageBoss
	ld c, [hl]
	inc hl
	ld b, [hl]
	farcall GetTrainerName
.named
	hlcoord 1, NODEMAP_BOX_Y + 1
	ld de, wStringBuffer1
	rst PlaceString
	; its type
	ld hl, wRunStage
	call Mirage_ReadRun
	call Mirage_BossTypeOf
	ld [wNamedObjectIndex], a
	farcall GetTypeName
	hlcoord 1, NODEMAP_BOX_Y + 2
	ld de, wStringBuffer1
	rst PlaceString
	ld h, b
	ld l, c
	ld de, .Type
	rst PlaceString
	call Mirage_StageRaidRank
	ld b, 1 ; a trainer's team: a level above the party
	jr nc, .team
	inc b ; a boss Pokémon: two
	jr .team

.champion
	ld hl, wRunChampion
	call Mirage_ReadStage
	add a
	ld hl, MirageRunInfo.ChampionNames
	call Gen_AddAToHL
	ld e, [hl]
	inc hl
	ld d, [hl]
	hlcoord 1, NODEMAP_BOX_Y + 1
	rst PlaceString
	hlcoord 1, NODEMAP_BOX_Y + 2
	ld de, .Champion
	rst PlaceString
	ld b, 0
.team
	; the party's level when it gets there, and the team's levels above
	farcall MirageLegendLevels
	push bc
	ld a, [wNodeMapCursor]
	rrca
	rrca
	and %111
	dec a
	call Mirage_LevelPastColumn
	pop bc
	add b
	ld [wNodeMapLevel], a
.level
; "Lv" and [wNodeMapLevel] at the first line's end
	ld a, [wNodeMapLevel]
	cp 100
	hlcoord SCREEN_WIDTH - 5, NODEMAP_BOX_Y + 1
	lb bc, 1, 2
	jr c, .got_digits
	dec hl
	inc c
.got_digits
	push bc
	ld de, .Lv
	rst PlaceString
	ld h, b
	ld l, c
	pop bc
	ld de, wNodeMapLevel
	jmp PrintNum

.Lv:   db "Lv@"
.Type: db " type@"

.Texts:
	table_width 2
	dw .Wild
	dw .Trainer
	dw .Recovery
	dw .Evolution
	dw .Power
	dw .Utility
	dw .Moves
	dw .Charm
	dw .Ability
	dw .Cache
	dw .Hidden
	dw .Center
	dw .WildBoss
	dw .Boss
	dw .Champion
	dw .Pick
	dw .PairCharm
	dw .PairAbility
	assert_table_length NUM_NODEMAP_ICONS

; a name (up to 10 characters: the levels follow it), then a line (up to 18)
.Wild:
	db "Wild@"
	db "Catch one to join.@"
.Trainer:
	db "Trainer@"
	db "Win: pick an item.@"
.PairCharm:
	db "Trainer ×2@"
	db "Win: a charm.@"
.PairAbility:
	db "Trainer ×2@"
	db "Win: an ability.@"
.Recovery:
	db "Recovery@"
	db "Items or a rest.@"
.Evolution:
	db "Evolution@"
	db "Items to evolve.@"
.Power:
	db "Power@"
	db "Strong held items.@"
.Utility:
	db "Utility@"
	db "Niche held items.@"
.Moves:
	db "Moves@"
	db "A move to teach.@"
.Charm:
	db "Charm@"
	db "A charm to wear.@"
.Ability:
	db "Ability@"
	db "A bonus ability.@"
.Cache:
	db "Cache@"
	db "Trickster's tools.@"
.Pick:
	db "#mon@"
	db "1 of 3 joins you.@"
.Hidden:
	db "?@"
	db "Nobody knows.@"
.Center:
	db "Center@"
	db "Heal, PC, moves.@"
.WildBoss:
	db "Wild boss@"
	db "A strong wild one.@"
.Boss:
.Champion:
	db "Champion@"

; ---------------------------------------------------------------- palettes

NodeMap_RevealedTexts:
; c = a "?" node's byte: carry and de = its real texts (a name, then a line) if the run
; has Clairvoyance.
	ld a, RUNBOON_CLAIRVOYANCE
	call CheckRunBoon
	ret z ; (no carry)
	ld a, c
	swap a
	and $f
	ld de, .Pact
	cp NODE_PACT
	jr z, .yes
	cp NODE_EVENT
	jr nz, .no
	ld a, c
	and $f
	cp NUM_EVENTKINDS
	jr nc, .no
	add a
	ld hl, .Events
	call Gen_AddAToHL
	ld e, [hl]
	inc hl
	ld d, [hl]
.yes
	scf
	ret
.no
	and a
	ret

.Events:
	table_width 2
	dw .Tutor
	dw .Egg
	dw .Gamble
	dw .Trial
	dw .Rest
	assert_table_length NUM_EVENTKINDS

.Tutor:
	db "Move tutor@"
	db "Learn 1 of 3 moves@"
.Egg:
	db "Egg@"
	db "Hatches next stage@"
.Gamble:
	db "Gamble@"
	db "Swap for a mystery@"
.Trial:
	db "Mew's test@"
	db "Win: a rare tool.@"
.Rest:
	db "Rest spot@"
	db "Heal or an item.@"
.Pact:
	db "Pact@"
	db "Celebi's blessing.@"

NodeMap_SetPalettes:
; The map's palettes in wBGPals1: .Palettes, each with the stage theme's background as its
; first colour; the boss's with its type's two colours (not the Champion's).
	ld a, NODEMAP_FIRST_PAL * 4
	ld hl, .Palettes
.color
	ld e, [hl]
	inc hl
	ld d, [hl]
	inc hl
	push af
	call NodeMap_SetColor
	pop af
	inc a
	cp (NODEMAP_FIRST_PAL + NUM_NODEMAP_PALS) * 4
	jr nz, .color
	; the background
	call Mirage_StageTheme
	add a
	ld hl, .Backgrounds
	call Gen_AddAToHL
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld a, NODEMAP_FIRST_PAL * 4
.background
	push af
	call NodeMap_SetColor
	pop af
	add 4
	cp (NODEMAP_FIRST_PAL + NUM_NODEMAP_PALS) * 4
	jr nz, .background
	; the boss's type
	ld hl, wRunStage
	call Mirage_ReadRun
	call Mirage_IsChampion
	ret z
	call Mirage_BossTypeOf
	farcall TypePictureColors
	push hl
	ld a, BANK(TypePictureColors)
	call GetFarWord
	ld d, h
	ld e, l
	ld a, NODEMAP_PAL_BOSS * 4 + 1
	call NodeMap_SetColor
	pop hl
	inc hl
	inc hl
	ld a, BANK(TypePictureColors)
	call GetFarWord
	ld d, h
	ld e, l
	ld a, NODEMAP_PAL_BOSS * 4 + 2
	jr NodeMap_SetColor

.Palettes:
	table_width PAL_COLOR_SIZE * 4
	; NODEMAP_PAL_OPEN
	RGB 31, 31, 31
	RGB 31, 31, 31
	RGB 20, 20, 20
	RGB 00, 00, 00
	; NODEMAP_PAL_DIM
	RGB 31, 31, 31
	RGB 25, 25, 25
	RGB 20, 20, 20
	RGB 13, 13, 13
	; NODEMAP_PAL_TRAIL
	RGB 31, 31, 31
	RGB 19, 26, 31
	RGB 10, 17, 27
	RGB 03, 07, 18
	; NODEMAP_PAL_CURSOR
	RGB 31, 31, 31
	RGB 31, 30, 10
	RGB 31, 19, 00
	RGB 20, 00, 00
	; NODEMAP_PAL_BOSS
	RGB 31, 31, 31
	RGB 31, 24, 24
	RGB 26, 10, 10
	RGB 00, 00, 00
	assert_table_length NUM_NODEMAP_PALS

.Backgrounds:
; the map's background colour, per stage theme
	table_width PAL_COLOR_SIZE
	RGB 25, 30, 23 ; STAGE_THEME_FOREST
	RGB 28, 31, 22 ; STAGE_THEME_MEADOW
	RGB 23, 29, 31 ; STAGE_THEME_COAST
	RGB 29, 27, 23 ; STAGE_THEME_CAVE
	RGB 31, 26, 23 ; STAGE_THEME_VOLCANO
	RGB 28, 30, 31 ; STAGE_THEME_SNOWFIELD
	RGB 27, 26, 30 ; STAGE_THEME_RUINS
	RGB 28, 28, 28 ; STAGE_THEME_PEAK
	assert_table_length NUM_STAGE_THEMES

NodeMap_SetColor:
; Colour a (4 a palette) of wBGPals1 = de. Keeps hl.
	push hl
	add a
	ld hl, wBGPals1
	call Gen_AddAToHL
	ldh a, [rSVBK]
	push af
	ld a, BANK(wBGPals1)
	ldh [rSVBK], a
	ld a, e
	ld [hli], a
	ld [hl], d
	pop af
	ldh [rSVBK], a
	pop hl
	ret

NodeMapGFX:
INCBIN "gfx/mirage/node_map.2bpp"
