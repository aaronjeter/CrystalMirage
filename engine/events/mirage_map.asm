; Crystal Mirage's node map (M3, roguelike-m3.md): a stage's nodes and routes on one screen,
; from wStageNodes and wStageEdges. Column c's nodes are drawn at x = 4c + 1, slot s's at
; the row NodeMap_Coord gives it; the two columns of tiles between hold the routes.
;
; The tiles (gfx/mirage/node_map.png, at vTiles2): 16 icons of 2x2 tiles (icon i: tiles
; 2i and 2i + 1 over 2i + 32 and 2i + 33), then a row of route tiles: 8 for the routes to
; the boss (NODEMAP_LINE_TILE + the lines a tile holds, NODEMAP_LINE_*), and from the 17th
; the tiles between two columns of stops (NODEMAP_LANE_TILE, NODEMAP_TILE_*). A route
; leaves and reaches a node at the bottom edge of the node's upper row.

DEF NODEMAP_ICON_ROW_TILES EQU 32
DEF NODEMAP_LINE_TILE EQU 2 * NODEMAP_ICON_ROW_TILES
DEF NODEMAP_LINE_W EQU 1 << 0 ; from the left edge to the middle
DEF NODEMAP_LINE_E EQU 1 << 1 ; from the middle to the right edge
DEF NODEMAP_LINE_N EQU 1 << 2 ; from the top edge down to the bottom
DEF NUM_NODEMAP_TILES EQU NODEMAP_LINE_TILE + NODEMAP_ICON_ROW_TILES
; between two columns of stops, a lane row's tiles: NODEMAP_LANE_TILE + its lines
DEF NODEMAP_LANE_TILE EQU NODEMAP_LINE_TILE + 16
DEF NODEMAP_LANE_ACROSS EQU 1 << 0 ; a route across
DEF NODEMAP_LANE_UP     EQU 1 << 1 ; the first tile: the start of a route to the lane above
DEF NODEMAP_LANE_DOWN   EQU 1 << 2 ; the second tile: the end of a route from the lane above
; and the tiles of a route to the next lane, in the two rows between: the upper row's,
DEF NODEMAP_TILE_DOWN_1 EQU NODEMAP_LINE_TILE + 22 ; the first tile: a route down
DEF NODEMAP_TILE_UP_3   EQU NODEMAP_LINE_TILE + 23 ; the second tile: a route up
; and the lower row's first and second tile + the routes through it (two can cross there)
DEF NODEMAP_MID_A_TILE EQU NODEMAP_LINE_TILE + 24
DEF NODEMAP_MID_B_TILE EQU NODEMAP_LINE_TILE + 28
DEF NODEMAP_MID_DOWN EQU 1 << 0
DEF NODEMAP_MID_UP   EQU 1 << 1

DEF NODEMAP_COLUMN_WIDTH EQU 4
	assert STAGE_COLUMNS * NODEMAP_COLUMN_WIDTH == SCREEN_WIDTH && STAGE_SLOTS == 4
DEF NODEMAP_LANE_HEIGHT EQU 3 ; rows from a slot to the next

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
DEF wNodeMapLook   EQUS "wStringBuffer5 + 1" ; TRUE: looking around (Up and Down go over every node of the column)
DEF wNodeMapPass   EQUS "wStringBuffer5 + 2" ; the palette of the routes being drawn
DEF wNodeMapAt     EQUS "wStringBuffer5 + 3" ; the node the player is at (-1 at the stage's start)
DEF wNodeMapCount  EQUS "wStringBuffer5 + 4" ; how many nodes can be taken (wRunChoices)
DEF wNodeMapLevel  EQUS "wStringBuffer5 + 5" ; a level to print
DEF wNodeMapTrail  EQUS "wStringBuffer5 + 6" ; per column, the node taken there (-1: none)
DEF wNodeMapReady  EQUS "wStringBuffer5 + 6 + STAGE_COLUMNS" ; TRUE once the screen takes input
	assert 7 + STAGE_COLUMNS <= STRING_BUFFER_LENGTH

DEF NODEMAP_INPUT_DELAY EQU 16 ; frames after the screen opens before it takes input

MirageNodeMap::
; special: the node map. The cursor starts on the first node the player can take; Up and
; Down go over those, Left and Right look at the other columns (then Up and Down over the
; whole column; B goes back). A takes the node under the cursor, SELECT takes it with a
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
	jmp .opened ; the menu is open when the screen comes up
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

.up
	ld c, -1
	jr .vertical
.down
	ld c, 1
.vertical
	call NodeMap_MoveVertical
	jr .moved

.left
	ld c, -1
	jr .horizontal
.right
	ld c, 1
.horizontal
	call NodeMap_MoveHorizontal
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
	jmp c, .moved
	ld a, [wMenuCursorY]
	dec a
	jmp z, .moved ; Map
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
; The cursor on the first node the player can take; no longer looking around.
	xor a
	ld [wNodeMapLook], a
	ld hl, wRunChoices
	call Mirage_ReadStage
	ld [wNodeMapCursor], a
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

NodeMap_MoveVertical:
; The cursor c nodes (-1 or 1) on: over the nodes the player can take while it's on one
; (from the last to the first and back); looking around, over the column's nodes.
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

NodeMap_MoveHorizontal:
; The cursor to the column c (-1 or 1) on, on its node nearest to the cursor's row; the
; player is looking around from then on. It stays if that column has no node.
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
	hlcoord 1, 13
	ld de, .Ask
	rst PlaceString
	hlcoord 1, 14
	inc de
	rst PlaceString
	hlcoord 1, 16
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
	db "Use a Skip Ticket@"
	db "to skip this node?@"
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
	; the header and the info box in the text palette, the map in the dimmed one (its
	; first colour is the background's)
	hlcoord 0, 0, wAttrmap
	lb bc, 1, SCREEN_WIDTH
	ld a, PAL_BG_TEXT
	farcall FillBoxCGB
	hlcoord 0, 1, wAttrmap
	lb bc, 11, SCREEN_WIDTH
	ld a, NODEMAP_PAL_DIM
	farcall FillBoxCGB
	call NodeMap_DrawHeader
	ld a, NODEMAP_PAL_DIM
	call NodeMap_DrawRoutes
	ld a, NODEMAP_PAL_OPEN
	call NodeMap_DrawRoutes
	ld a, NODEMAP_PAL_TRAIL
	call NodeMap_DrawRoutes
	call NodeMap_DrawNodes
	hlcoord 0, 12
	lb bc, 4, SCREEN_WIDTH - 2
	call Textbox
	call EnableLCD
	call NodeMap_Update
	jmp SetDefaultBGPAndOBP

NodeMap_Update:
; the parts that follow the cursor: the nodes' palettes and the info box
	xor a
	ldh [hBGMapMode], a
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

NodeMap_Coord:
; hl = where node a's icon starts in wTilemap. Keeps bc and de.
	push de
	ld e, a
	and %11
	add a
	ld hl, .Rows
	call Gen_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, e
	and %11111100 ; NODEMAP_COLUMN_WIDTH a column
	inc a
	call Gen_AddAToHL
	pop de
	ret

.Rows:
	table_width 2
for slot, STAGE_SLOTS
	dw wTilemap + (1 + slot * NODEMAP_LANE_HEIGHT) * SCREEN_WIDTH
endr
	assert_table_length STAGE_SLOTS

NodeMap_Icon:
; a = the icon of node byte a.
	ld b, a
	swap a
	and $f
	cp NODE_ITEM
	jr z, .item
	cp NODE_BOSS
	jr z, .boss
	ld hl, .Icons
	call Gen_AddAToHL
	ld a, [hl]
	ret

.item
	ld a, b
	and $f
	add NODEMAP_ICON_RECOVERY
	ret

.boss
	ld hl, wRunStage
	call Mirage_ReadRun
	cp CHAMPION_STAGE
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
; every node's icon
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
	add a
	ld b, a ; the icon's first tile
	ld a, c
	call NodeMap_Coord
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
; every node's icon in its palette (NodeMap_NodePal)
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
; The route from node d to slot e of the next column, in palette [wNodeMapPass]. Between
; two columns of stops a route goes across, or to the next lane up or down (a slanted
; line), so no two routes share more than an end; a route up and a route down between the
; same two lanes cross.
	ld a, d
	cp (STAGE_COLUMNS - 2) * STAGE_SLOTS
	jr nc, NodeMap_DrawBossRoute
	call NodeMap_Coord
	inc hl
	inc hl
	ld a, d
	and %11
	cp e
	jr z, .across
	jr c, .down
	; up: from this row's first tile to the second tile two rows up
	ld b, NODEMAP_LANE_UP
	call NodeMap_AddLaneLines
	ld bc, -SCREEN_WIDTH
	add hl, bc
	lb bc, NODEMAP_MID_UP, NODEMAP_MID_A_TILE
	call NodeMap_AddLines.add
	inc hl
	lb bc, NODEMAP_MID_UP, NODEMAP_MID_B_TILE
	call NodeMap_AddLines.add
	ld bc, -SCREEN_WIDTH
	add hl, bc
	ld a, NODEMAP_TILE_UP_3
	jr NodeMap_PutRoute

.across
	ld b, NODEMAP_LANE_ACROSS
	call NodeMap_AddLaneLines
	inc hl
	ld b, NODEMAP_LANE_ACROSS
	jr NodeMap_AddLaneLines

.down
	; from the next row's first tile to the second tile of the lane below
	ld bc, SCREEN_WIDTH
	add hl, bc
	ld a, NODEMAP_TILE_DOWN_1
	call NodeMap_PutRoute
	ld bc, SCREEN_WIDTH
	add hl, bc
	lb bc, NODEMAP_MID_DOWN, NODEMAP_MID_A_TILE
	call NodeMap_AddLines.add
	inc hl
	lb bc, NODEMAP_MID_DOWN, NODEMAP_MID_B_TILE
	call NodeMap_AddLines.add
	ld bc, SCREEN_WIDTH
	add hl, bc
	ld b, NODEMAP_LANE_DOWN
	; fallthrough
NodeMap_AddLaneLines:
; The lane row's route tile at hl gains the lines b (NODEMAP_LANE_*).
	ld c, NODEMAP_LANE_TILE
	jr NodeMap_AddLines.add

NodeMap_AddLines:
; The route tile at hl, before the boss, gains the lines b (NODEMAP_LINE_*).
	ld c, NODEMAP_LINE_TILE
.add
; (the tile at hl, of the tiles from c, gains the lines b)
	ld a, [hl]
	cp ' '
	jr nz, .has_lines
	ld a, c
.has_lines
	or b
	; fallthrough
NodeMap_PutRoute:
; The route tile at hl = a, in palette [wNodeMapPass]. Keeps de and hl.
	ld [hl], a
	push hl
	ld bc, wAttrmap - wTilemap
	add hl, bc
	ld a, [wNodeMapPass]
	ld [hl], a
	pop hl
	ret

NodeMap_DrawBossRoute:
; The route from node d to the boss (slot e), in palette [wNodeMapPass]. Every node of
; the column leads there, so the routes share a line: out of the node to the middle of
; the first tile, up or down that tile's column to the boss's row, and across the second
; tile.
	ld a, d
	and %11111100
	or e
	call NodeMap_Coord
	inc hl
	inc hl
	ld b, NODEMAP_LINE_E
	call NodeMap_AddLines
	inc hl
	ld b, NODEMAP_LINE_W | NODEMAP_LINE_E
	call NodeMap_AddLines
	dec hl
	push hl ; the first tile's column, at the boss's row
	ld a, d
	call NodeMap_Coord
	inc hl
	inc hl
	ld b, NODEMAP_LINE_W
	call NodeMap_AddLines
	pop bc
	; from the upper of the two rows down to the lower one
	ld a, d
	and %11
	sub e
	ret z
	jr nc, .rows ; the boss's row is the upper one
	ld b, h
	ld c, l
	cpl
	inc a
.rows
	ld h, b
	ld l, c
	ld c, a
	add a
	add c
	ld c, a
	assert NODEMAP_LANE_HEIGHT == 3
.row
	push bc
	ld bc, SCREEN_WIDTH
	add hl, bc
	ld b, NODEMAP_LINE_N
	call NodeMap_AddLines
	pop bc
	dec c
	jr nz, .row
	ret

NodeMap_DrawHeader:
; "Stage N" and the stage's theme; "Champion" for the last stage
	ld hl, wRunStage
	call Mirage_ReadRun
	cp CHAMPION_STAGE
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
	add '0'
	hlcoord 6, 0
	ld [hl], a
	call Mirage_StageTheme
	add a
	ld hl, .Themes
	call Gen_AddAToHL
	ld e, [hl]
	inc hl
	ld d, [hl]
	hlcoord 8, 0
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
	hlcoord 1, 13
	lb bc, 4, SCREEN_WIDTH - 2
	jmp ClearBox

NodeMap_Info:
; The info box for the node under the cursor: its name, two lines about it, and the party's
; level now and once the node is done. The boss: its name, its type (the Champion: the
; name) and its team's level.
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
	hlcoord 1, 13
	rst PlaceString
	pop af
	cp NODEMAP_ICON_BOSS
	jr z, .boss
	cp NODEMAP_ICON_CHAMPION
	jmp z, .champion
	hlcoord 1, 14
	inc de
	rst PlaceString
	hlcoord 1, 15
	inc de
	rst PlaceString
	; the party's level after the node
	ld a, [wNodeMapCursor]
	rrca
	rrca
	and %111
	call Mirage_LevelPastColumn
	ld [wNodeMapLevel], a
	hlcoord 1, 16
	ld de, .Party
	rst PlaceString
	ld h, b
	ld l, c
	ld de, wBaseLevel
	lb bc, 1, 2
	call PrintNum
	ld de, .To
	rst PlaceString
	ld h, b
	ld l, c
	jmp .number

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
	hlcoord 1, 14
	ld de, wStringBuffer1
	rst PlaceString
	; its type
	ld hl, wRunStage
	call Mirage_ReadRun
	dec a
	ld hl, wRunBossTypes
	call Gen_AddAToHL
	call Mirage_ReadStage
	ld [wNamedObjectIndex], a
	farcall GetTypeName
	hlcoord 1, 15
	ld de, wStringBuffer1
	rst PlaceString
	ld h, b
	ld l, c
	ld de, .Type
	rst PlaceString
	call Mirage_StageRaidRank
	lb bc, 1, FALSE ; a trainer's team: a level above the party
	jr nc, .team
	lb bc, 2, TRUE ; a boss Pokémon: two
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
	hlcoord 1, 14
	rst PlaceString
	lb bc, 2, FALSE
.team
	; the party's level when it gets there, and the team's levels above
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
	hlcoord 1, 16
	ld de, .Team
	dec c
	jr nz, .got_label
	ld de, .Level
.got_label
	rst PlaceString
	ld h, b
	ld l, c
.number
	ld de, wNodeMapLevel
	lb bc, 1, 2
	jmp PrintNum

.Party: db "Party: Lv@"
.To:    db " to @"
.Team:  db "Its team: Lv@"
.Level: db "Its level: Lv@"
.Type:  db " type@"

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
	assert_table_length NUM_NODEMAP_ICONS

; a name, then two lines (up to 18 characters each)
.Wild:
	db "Wild #mon@"
	db "Catch one with the@"
	db "Trial Ball.@"
.Trainer:
	db "Trainer@"
	db "Win for a pick of@"
	db "three items.@"
.Recovery:
	db "Recovery@"
	db "Pick 1 of 3@"
	db "healing items.@"
.Evolution:
	db "Evolution@"
	db "Pick 1 of 3 items@"
	db "to evolve with.@"
.Power:
	db "Power@"
	db "Pick 1 of 3 strong@"
	db "held items.@"
.Utility:
	db "Utility@"
	db "Pick 1 of 3 useful@"
	db "held items.@"
.Moves:
	db "Moves@"
	db "Pick 1 of 3 moves@"
	db "to teach at once.@"
.Charm:
	db "Charm@"
	db "Pick 1 of 3 charms@"
	db "to wear.@"
.Ability:
	db "Ability@"
	db "Pick 1 of 3 bonus@"
	db "abilities.@"
.Cache:
	db "Trickster's cache@"
	db "Pick 1 of 3 rare@"
	db "tools.@"
.Pick:
	db "#mon@"
	db "Pick 1 of 3 to@"
	db "join you.@"
.Hidden:
	db "?@"
	db "Nobody knows what@"
	db "waits here.@"
.Center:
	db "#mon Center@"
	db "Heal, use the PC,@"
	db "relearn moves.@"
.WildBoss:
	db "Wild boss@"
	db "A strong wild@"
	db "#mon.@"
.Boss:
	db "Boss@"
.Champion:
	db "Champion@"

; ---------------------------------------------------------------- palettes

NodeMap_RevealedTexts:
; c = a "?" node's byte: carry and de = its real texts (a name, then two lines) if the run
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
	db "at once.@"
.Egg:
	db "Egg@"
	db "An Egg to hatch at@"
	db "the next stage.@"
.Gamble:
	db "Gamble@"
	db "Swap a #mon for@"
	db "a mystery one.@"
.Trial:
	db "Mew's trial@"
	db "Win its fight for@"
	db "a rare tool.@"
.Rest:
	db "Rest spot@"
	db "Heal the party or@"
	db "look for an item.@"
.Pact:
	db "Celebi's pact@"
	db "A blessing with a@"
	db "price, or walk on.@"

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
	cp CHAMPION_STAGE
	ret nc
	dec a
	ld hl, wRunBossTypes
	call Gen_AddAToHL
	call Mirage_ReadStage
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
	jmp NodeMap_SetColor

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
