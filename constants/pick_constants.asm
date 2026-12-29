; The pick-one screen (engine/menus/pick_one.asm): the player chooses one of up to
; MAX_PICK_OPTIONS Pokemon or items.

; pickone options' mode byte
	const_def
	const PICK_MONS  ; a big picture of the highlighted one, a row of menu icons
	const PICK_ITEMS ; item pictures side by side (cards, or a row past PICK_MAX_CARDS)
	const PICK_MOVES ; as PICK_ITEMS, with each move's TM disc in its type's colours
	const PICK_CHARMS    ; as PICK_ITEMS: charm indexes (engine/events/mirage_charms.asm)
	const PICK_ABILITIES ; as PICK_ITEMS: abilities
	const PICK_BOONS     ; as PICK_ITEMS: a run's boons (RUNBOON_*, engine/events/mirage_boons.asm)
	const PICK_REST      ; as PICK_ITEMS: a run's rest (it heals the party at once)

; pickone options' flags byte
	const_def
	const PICK_NO_CANCEL_F ; B doesn't cancel
	const PICK_RETURN_ID_F ; wScriptVar = the chosen option's 8-bit ID, not its number
	const PICK_SHOP_F      ; a shop (monshop, itemshop): prices, the balance, buying
	const PICK_VENDING_F   ; a shop that is a vending machine
	const PICK_REROLL_F    ; Select ends the screen with PICK_REROLLED (the caller redraws)
	const PICK_MIXED_F     ; each option has its own kind (PICK_ITEMS to PICK_REST) in wPickParams
DEF PICK_NO_CANCEL EQU 1 << PICK_NO_CANCEL_F
DEF PICK_RETURN_ID EQU 1 << PICK_RETURN_ID_F
DEF PICK_SHOP      EQU 1 << PICK_SHOP_F
DEF PICK_VENDING   EQU 1 << PICK_VENDING_F
DEF PICK_REROLL    EQU 1 << PICK_REROLL_F
DEF PICK_MIXED     EQU 1 << PICK_MIXED_F
DEF PICK_REROLLED  EQU $ff ; wScriptVar after Select with PICK_REROLL

; Pokemon and item shops (monshop, itemshop; engine/events/mon_shop.asm): what the
; prices are paid in
	const_def
	const MONSHOP_MONEY ; up to MAX_MONEY
	const MONSHOP_COINS ; up to MAX_COINS
	const MONSHOP_BP    ; Battle Points, up to 65535
DEF NUM_MONSHOP_CURRENCIES EQU const_value
DEF MONSHOP_ITEMS EQU 1 << 7 ; or'd with the currency in the header: an item shop
DEF MONSHOP_VENDING EQU 1 << 6 ; or'd with the currency: a vending machine (item shops)
DEF MONSHOP_CAP_GAP EQU 3 ; a level-0 entry: this many levels under the level cap
DEF MONSHOP_ENTRY_LENGTH EQU 8 ; dw species or item, db level, 3-byte price, dw one-time flag

DEF MAX_PICK_OPTIONS EQU 6 ; BG palettes: text, the big picture and one per option
DEF PICK_MAX_CARDS   EQU 4 ; item cards 5 tiles wide; more items go in a row of pictures
