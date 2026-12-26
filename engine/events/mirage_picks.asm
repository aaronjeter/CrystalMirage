; Crystal Mirage's picks (M5, roguelike-m5.md): the starter, and the item
; picks at item nodes and after trainer stops.

DEF STARTER_OFFERS EQU 3
DEF STARTER_KEY EQU $53 ; the RUN stream's extra key byte for the starter draw
DEF ITEM_PICK_OFFERS EQU 3
DEF ITEM_PICK_KEY EQU $10    ; the NODE stream's extra key byte: an item node's pick
DEF TRAINER_PICK_KEY EQU $20 ; a won trainer stop's pick
DEF BOSS_PICK_KEY EQU $30    ; a beaten boss's Power pick

MirageOfferStarters::
; special: pick [wScriptVar] + 1 of a run's starters (0: the first): STARTER_OFFERS
; starters from MirageStarters on the pick-one screen (no cancel), at the stage 1 level.
; Each has a different first type, none was offered at an earlier pick, and none has the
; first type of a starter chosen before (the party, in order). All the offers so far are
; drawn again from the RUN stream, so a run's offers follow from its seed and the choices
; made. A starter is given evolved along its level evolutions as far as the stage 1 level
; allows, and is offered so. The one chosen is noted as the run's starter of that pick
; (wRunStarters, for the first NUM_RUN_STARTERS picks).
; out: wScriptVar = the chosen 8-bit species ID
	ld a, [wScriptVar]
	push af ; the pick
	call .Draw

	; the options (the last STARTER_OFFERS drawn), each species ID locked as it is made
	ld a, PICK_MONS
	ld [wPickMode], a
	ld a, STARTER_OFFERS
	ld [wPickCount], a
	ld a, b
	sub STARTER_OFFERS
	ld b, a
	ld c, 0
.option
	push bc
	ld a, b
	add c
	ld hl, wStringBuffer1
	call Gen_AddAToHL
	ld a, [hl]
	call MirageStarterEvolvedID
	ld d, a
	ld e, RUN_START_LEVEL
	pop bc
	push bc
	farcall Pick_SetOption
	pop bc
	inc c
	ld a, c
	cp STARTER_OFFERS
	jr nz, .option
	ld a, PICK_NO_CANCEL | PICK_RETURN_ID
	ld [wPickFlags], a
	; the offers' entries, kept through the screen
	ld hl, wStringBuffer1
	ld a, b
	call Gen_AddAToHL
	ld a, [hli]
	ld d, a
	ld a, [hli]
	ld e, a
	ld c, [hl]
	assert STARTER_OFFERS == 3
	push de
	push bc
	farcall PickOneShow
	pop bc
	pop de
	ld a, [wPickCursor]
	and a
	ld b, d
	jr z, .got_entry
	dec a
	ld b, e
	jr z, .got_entry
	ld b, c
.got_entry
	pop af ; the pick
	cp NUM_RUN_STARTERS
	ret nc
	ld hl, wRunStarters
	call Gen_AddAToHL
	ld a, b
	inc a
	jmp Mirage_WriteRun

.Draw:
; The offers of the picks up to pick a, drawn in wStringBuffer1 (MirageStarters entries);
; b = how many (the last STARTER_OFFERS are pick a's).
	inc a
	ld c, a
	assert STARTER_OFFERS == 3
	add a
	add c
	ld [wStringBuffer2 + 2], a ; the offers to draw
	xor a
	ld [wStringBuffer2], a ; the pick being drawn
	ld [wStringBuffer2 + 1], a ; its first offer
	ld b, RUN_STREAM_RUN
	ld c, 0
	ld d, 0
	ld e, STARTER_KEY
	call MirageSeedStream
	ld b, 0 ; drawn so far (wStringBuffer1: their table indexes)
.draw
	ld c, NUM_MIRAGE_STARTERS
	call MirageRandomRange
	ld e, a
	call .Type
	ld d, a
	call .CanOffer
	jr c, .draw
	ld hl, wStringBuffer1
	ld a, b
	call Gen_AddAToHL
	ld [hl], e
	inc b
	; after a pick's last offer, the next pick's
	ld a, [wStringBuffer2 + 1]
	add STARTER_OFFERS
	cp b
	jr nz, .same_pick
	ld [wStringBuffer2 + 1], a
	ld hl, wStringBuffer2
	inc [hl]
.same_pick
	ld a, [wStringBuffer2 + 2]
	cp b
	jr nz, .draw
	ret

.CanOffer:
; carry if MirageStarters entry e (its first type in d) can't be offered now, with b
; offers drawn. Keeps b and de.
	ld hl, wStringBuffer1
	ld c, 0
.offered
	ld a, c
	cp b
	jr z, .chosen
	ld a, [hli]
	cp e
	jr z, .no
	; one of this pick's offers: another type
	push hl
	ld hl, wStringBuffer2 + 1
	ld a, c
	cp [hl]
	pop hl
	jr c, .next_offered
	dec hl
	ld a, [hli]
	call .Type
	cp d
	jr z, .no
.next_offered
	inc c
	jr .offered

.chosen
	ld a, [wStringBuffer2]
	and a
	ret z
	ld c, a
	ld hl, wPartySpecies
.chosen_loop
	ld a, [hli]
	cp -1
	jr z, .yes
	ld [wCurSpecies], a
	call GetBaseData
	ld a, [wBaseType1]
	cp d
	jr z, .no
	dec c
	jr nz, .chosen_loop
.yes
	and a
	ret

.no
	scf
	ret

.Entry:
; hl = MirageStarters entry a. Keeps bc and de.
	push bc
	ld hl, MirageStarters
	ld bc, 3
	rst AddNTimes
	pop bc
	ret

.Type:
; a = the first type of MirageStarters entry a. Keeps bc, de and hl.
	push hl
	call .Entry
	inc hl
	inc hl
	ld a, [hl]
	pop hl
	ret

; scratch while a pick is made (wStringBuffer1 holds the drawn 16-bit indexes)
DEF wMiragePickFilter EQUS "wStringBuffer1 + 2 * MAX_PICK_OPTIONS"     ; TRUE: Evolution items only if usable
DEF wMiragePickKind   EQUS "wStringBuffer1 + 2 * MAX_PICK_OPTIONS + 1" ; 0 item node, 1 trainer stop
DEF wMiragePickTries  EQUS "wStringBuffer1 + 2 * MAX_PICK_OPTIONS + 2"
DEF wMiragePickBandUp EQUS "wStringBuffer1 + 2 * MAX_PICK_OPTIONS + 3" ; TRUE: pools one band on
	assert 2 * MAX_PICK_OPTIONS + 4 <= STRING_BUFFER_LENGTH
DEF MIRAGE_CHARM_TRIES EQU 128 ; the same for charms and abilities (many may be owned)
DEF MIRAGE_PICK_TRIES EQU 32 ; draws before a pool gives up (a usable item may not exist)

MirageItemPick::
; special: the pick at an item node ([wScriptVar] = 0), after a trainer stop is won (1),
; after a boss is beaten (2: Power items, one stage band on), a move tutor's (3: moves of
; the next band's list), after Mew's trial (4: the Trickster's cache) or of a theme the
; player chose (8 + ITEM_THEME_*: the Scavenger boon, the Mirror World pact),
; from the NODE stream (the stage, the node; another key once the pick is rerolled), so a
; node's offers stay the same. An item node offers ITEM_PICK_OFFERS from its theme (the
; Moves theme: moves a party member can learn, taught at once); a trainer stop a
; Recovery item, the boss type's booster item (a Utility item if the type has none) and
; a Utility item. No cancel; Select rerolls once if the player has a Reroll Token.
; out: wScriptVar = the chosen 8-bit item ID, given (a Reroll Token or Skip Ticket is
; counted, not put in the Pack); MIRAGE_PICK_TAUGHT for a move, MIRAGE_PICK_CHARM or
; MIRAGE_PICK_ABILITY (wGivePick); FALSE if the Pack had no room
	ld a, [wScriptVar]
	ld [wMiragePickKind], a
	xor a
	ld [wMiragePickBandUp], a
.draw
	call Mirage_PickSeed
	call Mirage_BigPool
	ld a, PICK_ITEMS
	ld [wPickMode], a
	xor a
	ld [wPickCount], a
	ld [wMiragePickFilter], a
	ld a, [wMiragePickKind]
	cp 2
	jmp z, .boss
	cp 3
	jr z, .tutor
	cp 4
	jr z, .trial
	cp 8
	jr nc, .chosen_theme
	and a
	jmp nz, .trainer

	; an item node: its theme
	call Mirage_CurrentNode
	and $f
	jr .theme

.tutor
	ld a, TRUE
	ld [wMiragePickBandUp], a
	call Mirage_MoveOffers
	xor a
	ld [wMiragePickBandUp], a
	ld a, [wPickCount]
	and a
	jmp nz, .show
	ld a, PICK_ITEMS ; nothing to teach: Utility items
	ld [wPickMode], a
	ld a, MIRAGE_POOL_UTILITY
	jmp .fill

.trial
	ld a, MIRAGE_POOL_TRICKSTER
	call Mirage_FillFromPool
	ld a, MIRAGE_POOL_UTILITY
	jmp .fill

.chosen_theme
	sub 8
.theme
	farcall MiragePickTheme ; (Undying: no Recovery)
	ld hl, Mirage_MoveOffers
	cp ITEM_THEME_MOVES
	jr z, .not_items
	ld hl, Mirage_CharmOffers
	cp ITEM_THEME_CHARM
	jr z, .not_items
	ld hl, Mirage_AbilityOffers
	cp ITEM_THEME_ABILITY
	jr nz, .items
.not_items
	call _hl_
	ld a, [wPickCount]
	and a
	jmp nz, .show
	ld a, PICK_ITEMS ; nothing to offer: Utility items
	ld [wPickMode], a
	ld a, MIRAGE_POOL_UTILITY
	jr .fill
.items
	ld c, MIRAGE_POOL_EVOLUTION
	cp ITEM_THEME_EVOLUTION
	jr z, .evolution
	ld c, MIRAGE_POOL_TRICKSTER
	cp ITEM_THEME_TRICKSTER
	jr z, .got_pool
	ld c, MIRAGE_POOL_RECOVERY
	cp ITEM_THEME_RECOVERY
	jr z, .got_pool
	ld c, MIRAGE_POOL_POWER
	cp ITEM_THEME_POWER
	jr z, .got_pool
	ld c, MIRAGE_POOL_UTILITY
	jr .got_pool
.evolution
	ld a, TRUE
	ld [wMiragePickFilter], a
.got_pool
	ld a, c
	call Mirage_FillFromPool
	xor a
	ld [wMiragePickFilter], a
	ld a, MIRAGE_POOL_UTILITY ; Evolution: the rest from Utility
.fill
	call Mirage_FillFromPool
	jmp .show

.boss
	ld a, TRUE
	ld [wMiragePickBandUp], a
	ld a, MIRAGE_POOL_POWER
	call Mirage_FillFromPool
	xor a
	ld [wMiragePickBandUp], a
	jmp .show

.trainer
	ld a, ITEM_THEME_RECOVERY
	farcall MiragePickTheme
	cp ITEM_THEME_RECOVERY
	jr nz, .no_recovery
	ld a, MIRAGE_POOL_RECOVERY
	call Mirage_PoolPointer
	call Mirage_DrawOne
	call Mirage_BossBooster
	call nc, Mirage_AddPickItem
.no_recovery
	ld a, MIRAGE_POOL_UTILITY
	call Mirage_FillFromPool

.show
	call Mirage_SetOptions
	ld a, PICK_NO_CANCEL | PICK_RETURN_ID
	ld [wPickFlags], a
	call Mirage_CanReroll
	jr nc, .no_reroll
	ld hl, wPickFlags
	set PICK_REROLL_F, [hl]
.no_reroll
	farcall PickOneShow
	ld a, [wScriptVar]
	cp PICK_REROLLED
	jr nz, .chosen
	call Mirage_UseReroll
	jmp .draw

.chosen
	ld a, [wPickMode]
	ld b, MIRAGE_PICK_CHARM
	cp PICK_CHARMS
	jr z, .charm
	ld b, MIRAGE_PICK_ABILITY
	cp PICK_ABILITIES
	jr z, .give_pick
	cp PICK_MOVES
	jr z, .teach
	ld a, [wScriptVar]
	call GetItemIndexFromID
	ld de, REROLL_TOKEN
	call Mirage_HLIsDE
	ld de, wRerollTokens
	jr z, .count
	ld de, SKIP_TICKET
	call Mirage_HLIsDE
	ld de, wSkipTickets
	jr z, .count
	ld a, [wScriptVar]
	ld [wCurItem], a
	ld a, 1
	ld [wItemQuantityChange], a
	ld hl, wNumItems
	call ReceiveItem
	ret c
	xor a ; FALSE
	ld [wScriptVar], a
	ret

.charm
	push bc
	ld a, [wScriptVar]
	farcall AddOwnedCharm
	pop bc
.give_pick
	ld a, [wScriptVar]
	ld hl, wGivePick
	call Mirage_WriteStage
	ld a, b
	ld [wScriptVar], a
	ret

.count
	ld h, d
	ld l, e
	call Mirage_ReadRun
	inc a
	ret z ; (255 at most)
	jmp Mirage_WriteRun

.teach
	; the party menu until a party member learns it: any of them can (MirageTeachesAny)
	ld a, TRUE
	ld hl, wRunTeachAny
	call Mirage_WriteStage
.teach_again
	ld a, [wScriptVar]
	push af
	farcall MoveTutorTeach
	pop bc
	ld a, [wScriptVar]
	and a
	ld a, b
	ld [wScriptVar], a
	jr nz, .teach_again
	xor a
	ld hl, wRunTeachAny
	call Mirage_WriteStage
	ld a, MIRAGE_PICK_TAUGHT
	ld [wScriptVar], a
	ret

Mirage_BigPool:
; A pick starts (the NODE stream is seeded): pools aren't one band on, unless the run has
; the bigger item pool (RUN_BIG_POOL_F) and this pick draws it, BIG_POOL_PERCENT times in
; 100 (from the stream, so a node's pick stays the same).
	xor a
	ld [wMiragePickBandUp], a
	ld hl, wRunFlags
	call Mirage_ReadRun
	bit RUN_BIG_POOL_F, a
	ret z
	ld c, 100
	call MirageRandomRange
	cp BIG_POOL_PERCENT
	ret nc
	ld a, TRUE
	ld [wMiragePickBandUp], a
	ret

Mirage_PickSeed:
; Seeds the NODE stream for this node's pick: the stage, the node, the kind's key (+1
; once this node's pick was rerolled).
	call Mirage_RerollBit
	ld d, e ; the node's index
	ld e, ITEM_PICK_KEY
	jr z, .key
	inc e
.key
	ld a, [wMiragePickKind]
	and a
	jr z, .got_key
	ld a, e
	add TRAINER_PICK_KEY - ITEM_PICK_KEY
	ld e, a
	ld a, [wMiragePickKind]
	dec a
	jr z, .got_key
	ld a, e
	add BOSS_PICK_KEY - TRAINER_PICK_KEY
	ld e, a
.got_key
	ld hl, wStageNumber
	call Mirage_ReadStage
	ld c, a
	ld b, RUN_STREAM_NODE
	jmp MirageSeedStream

Mirage_RerollBit:
; nz if this node's pick was rerolled (wRunRerolls: a bit per column of the stage, the
; boss's too; one node of a column is taken). hl = the byte, a = the bit's mask, e = the
; node's index.
	call Mirage_CurrentNode
	ld a, e
	srl a
	srl a
	assert STAGE_SLOTS == 4 && STAGE_COLUMNS <= 8
	ld hl, wRunRerolls
	ld c, a
	ld a, 1
	inc c
.shift
	dec c
	jr z, .got_mask
	add a
	jr .shift
.got_mask
	ld c, a
	call Mirage_ReadRun
	and c
	ld a, c
	ret

Mirage_CanReroll:
; carry if the player has a Reroll Token and this node's pick wasn't rerolled.
	ld hl, wRerollTokens
	call Mirage_ReadRun
	and a
	ret z
	call Mirage_RerollBit
	ret nz
	scf
	ret

Mirage_UseReroll:
; A Reroll Token is used on this node's pick.
	call Mirage_RerollBit
	ld c, a
	call Mirage_ReadRun
	or c
	call Mirage_WriteRun
	ld hl, wRerollTokens
	call Mirage_ReadRun
	dec a
	jmp Mirage_WriteRun

Mirage_SetOptions:
; The drawn indexes in wStringBuffer1 become the options' 8-bit IDs (items, or moves
; with PICK_MOVES), each locked as it is made.
	ld c, 0
.option
	ld a, [wPickCount]
	cp c
	ret z
	ld hl, wStringBuffer1
	ld a, c
	add a
	call Gen_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	push bc
	ld a, [wPickMode]
	cp PICK_CHARMS
	ld a, l
	jr nc, .got_id
	ld a, [wPickMode]
	cp PICK_MOVES
	jr z, .move
	call GetItemIDFromIndex
	jr .got_id
.move
	call GetMoveIDFromIndex
.got_id
	pop bc
	ld d, a
	ld e, 0
	push bc
	farcall Pick_SetOption
	pop bc
	inc c
	jr .option

Mirage_PoolPointer:
; hl = item pool a (MIRAGE_POOL_*) for the stage band. Keeps b.
	push bc
	ld c, a
	push bc
	call Mirage_StageRow
	ld bc, RUN_STAGE_ITEM_BAND
	add hl, bc
	pop bc
	ld a, [wMiragePickBandUp]
	and a
	ld a, [hl] ; the band
	jr z, .got_band
	cp BAND_LATE
	jr z, .got_band
	inc a ; one band on
.got_band
	assert BAND_LATE == 2
	add c
	add c
	add c ; + the pool * 3 bands
	add a
	ld hl, MirageItemPools
	call Gen_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	pop bc
	ret

Mirage_FillFromPool:
; Draws from item pool a until there are ITEM_PICK_OFFERS options or MIRAGE_PICK_TRIES
; draws are spent.
	call Mirage_PoolPointer
	ld a, MIRAGE_PICK_TRIES
	ld [wMiragePickTries], a
.loop
	ld a, [wPickCount]
	call Mirage_CpOffers
	ret nc
	ld a, [wMiragePickTries]
	and a
	ret z
	dec a
	ld [wMiragePickTries], a
	call Mirage_DrawPoolItem
	jr .loop

Mirage_DrawOne:
; Draws from pool hl until one item is added.
	call Mirage_DrawPoolItem
	jr nc, Mirage_DrawOne
	ret

Mirage_DrawPoolItem:
; Draws an item from pool hl (db count, dw indexes) and adds it as the next option
; (Mirage_TryAddItem). Carry if added. Keeps hl.
	push hl
	ld c, [hl]
	call MirageRandomRange
	inc hl
	add a
	call Gen_AddAToHL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	call Mirage_TryAddItem
	pop hl
	ret

Mirage_TryAddItem:
; Adds item de as the next option (Mirage_AddPickItem); MIRAGE_MEGA_SLOT is a Mega stone
; someone can use. Carry if added; no carry for a repeat, an item nobody can use
; (Mirage_ItemUsable), or a Revive classic turned down.
	ld a, d
	and e
	inc a
	jr nz, .not_mega
	call Mirage_MegaStone
	ret nc
	ld d, h
	ld e, l
.not_mega
	call Mirage_ItemUsable
	ret nc
	; classic draws Revives at half odds
	ld hl, REVIVE
	call Mirage_HLIsDE
	jr z, .revive
	ld hl, MAX_REVIVE
	call Mirage_HLIsDE
	jr nz, .add
.revive
	push de
	ld hl, wRunFlags
	call Mirage_ReadRun
	pop de
	bit RUN_CLASSIC_F, a
	jr z, .add
	call MirageRandom
	rrca
	ccf
	ret nc
.add
	ld h, d
	ld l, e
	jr Mirage_AddPickItem

Mirage_HLIsDE:
; z if hl = de. Keeps bc, de and hl.
	ld a, h
	cp d
	ret nz
	ld a, l
	cp e
	ret

Mirage_AddPickItem:
; Adds 16-bit index hl as the next option (in wStringBuffer1) unless it's already one.
; Carry if added.
	ld a, [wPickCount]
	ld c, a
	ld de, wStringBuffer1
.check
	ld a, c
	and a
	jr z, .new
	ld a, [de]
	inc de
	cp l
	ld a, [de]
	inc de
	jr nz, .next
	cp h
	ret z ; a repeat (no carry)
.next
	dec c
	jr .check
.new
	ld a, l
	ld [de], a
	inc de
	ld a, h
	ld [de], a
	ld hl, wPickCount
	inc [hl]
	scf
	ret

Mirage_ItemUsable:
; carry if item de may be offered: an item for some species only (a Mega stone, Light
; Ball, Thick Club; an evolution item when wMiragePickFilter is TRUE) needs a party
; Pokémon it works for. Keeps de.
	ld hl, MirageItemUsers
.users
	ld a, [hli]
	ld c, a
	ld a, [hli]
	ld b, a
	or c
	jr z, .not_users
	ld a, c
	cp e
	jr nz, .skip_users
	ld a, b
	cp d
	jr z, .users_found
.skip_users
	ld a, [hli]
	or [hl]
	inc hl
	jr nz, .skip_users
	jr .users
.users_found
	; hl = its species (dw, 0-ended): one of them in the party
	ld a, [hli]
	ld c, a
	ld a, [hli]
	ld b, a
	or c
	ret z ; none (no carry)
	push hl
	call Mirage_PartyHasIndex
	pop hl
	jr nc, .users_found
	ret

.not_users
	ld hl, MirageMegaStones
.mega
	ld a, [hli]
	ld c, a
	ld a, [hli]
	ld b, a
	or c
	jr z, .not_mega
	ld a, c
	cp e
	jr nz, .mega
	ld a, b
	cp d
	jr nz, .mega
	jr Mirage_PartyCanEvolveWith
.not_mega
	ld a, [wMiragePickFilter]
	and a
	jr z, .ok
	ld hl, EVERSTONE
	call Mirage_HLIsDE
	jr nz, Mirage_PartyCanEvolveWith
.ok
	scf
	ret

Mirage_PartyHasIndex:
; carry if a party Pokémon is species bc (a 16-bit index). Keeps de.
	push de
	ld hl, wPartySpecies
.loop
	ld a, [hli]
	cp -1
	jr z, .no
	push hl
	push bc
	call GetPokemonIndexFromID
	pop bc
	ld a, h
	cp b
	jr nz, .next
	ld a, l
	cp c
	jr z, .yes
.next
	pop hl
	jr .loop
.yes
	pop hl
	pop de
	scf
	ret
.no
	pop de
	and a
	ret

Mirage_PartyCanEvolveWith:
; carry if a party Pokémon evolves with item de (its EVOLVE_ITEM entries; Mega stones
; are listed so too). Keeps de.
	ld hl, wPartySpecies
.mon
	ld a, [hli]
	cp -1
	jr z, .no
	push hl
	push de
	call GetPokemonIndexFromID
	ld b, h
	ld c, l
	ld hl, EvosAttacksPointers
	ld a, BANK(EvosAttacksPointers)
	call LoadDoubleIndirectPointer
	ld b, a
	pop de
.entry
	ld a, b
	call GetFarByte
	inc hl
	and a
	jr z, .next_mon
	cp EVOLVE_ITEM
	jr z, .item
	cp EVOLVE_LEVEL
	jr z, .skip_3
	cp EVOLVE_HAPPINESS
	jr z, .skip_3
	inc hl ; EVOLVE_TRADE, EVOLVE_STAT: 4 bytes
.skip_3
	inc hl
	inc hl
	inc hl
	jr .entry
.item
	ld a, b
	call GetFarByte
	inc hl
	cp e
	jr nz, .not_it
	ld a, b
	call GetFarByte
	cp d
	jr z, .yes
.not_it
	inc hl
	inc hl
	inc hl
	jr .entry
.next_mon
	pop hl
	jr .mon
.yes
	pop hl
	scf
	ret
.no
	and a
	ret

Mirage_MegaStone:
; From MEGA_PICK_STAGE: hl = a Mega stone a party Pokémon can use (the first from a
; random start in MirageMegaStones), carry; none: no carry.
	ld hl, wStageNumber
	call Mirage_ReadStage
	cp MEGA_PICK_STAGE
	ccf
	ret nc
	ld c, NUM_MIRAGE_MEGA_STONES
	call MirageRandomRange
	ld b, NUM_MIRAGE_MEGA_STONES
.try
	push af
	push bc
	ld hl, MirageMegaStones
	add a
	call Gen_AddAToHL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	call Mirage_PartyCanEvolveWith
	pop bc
	jr c, .found
	pop af
	inc a
	cp NUM_MIRAGE_MEGA_STONES
	jr c, .next
	xor a
.next
	dec b
	jr nz, .try
	and a
	ret
.found
	pop af
	ld h, d
	ld l, e
	scf
	ret

Mirage_MoveOffers:
; The Moves theme: up to ITEM_PICK_OFFERS different moves from the stage band's list
; (MirageMovePools; the next band's with wMiragePickBandUp) that a party Pokémon doesn't know yet, as PICK_MOVES
; options' indexes in wStringBuffer1.
	ld a, PICK_MOVES
	ld [wPickMode], a
	call Mirage_StageRow
	ld bc, RUN_STAGE_ITEM_BAND
	add hl, bc
	ld a, [wMiragePickBandUp]
	add [hl]
	cp NUM_ITEM_BANDS
	jr c, .got_band
	ld a, NUM_ITEM_BANDS - 1
.got_band
	add a
	ld hl, MirageMovePools
	call Gen_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, MIRAGE_PICK_TRIES
	ld [wMiragePickTries], a
.loop
	ld a, [wPickCount]
	call Mirage_CpOffers
	ret nc
	ld a, [wMiragePickTries]
	and a
	ret z
	dec a
	ld [wMiragePickTries], a
	push hl
	ld c, [hl]
	call MirageRandomRange
	inc hl
	add a
	call Gen_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	push hl
	call GetMoveIDFromIndex
	ld [wPutativeTMHMMove], a
	call Mirage_PartyCanLearn
	pop hl
	call c, Mirage_AddPickItem
	pop hl
	jr .loop

Mirage_CharmOffers:
; The Charm theme: up to ITEM_PICK_OFFERS different charms the player doesn't own, by the
; stage band's weights (MirageCharmOdds), as PICK_CHARMS options' indexes in
; wStringBuffer1. None once the owned list is full.
	ld a, PICK_CHARMS
	ld [wPickMode], a
	farcall CountOwnedCharms
	cp MAX_CHARMS_OWNED
	ret nc
	call Mirage_CharmOddsOfBand
	ld a, MIRAGE_CHARM_TRIES
	ld [wMiragePickTries], a
.loop
	call Mirage_PickTry
	ret nc
	ld c, NUM_MIRAGE_CHARMS
	call MirageRandomWeighted
	add FIRST_MIRAGE_CHARM
	push hl
	push af
	farcall IsCharmOwned
	pop bc
	ld l, b
	ld h, 0
	call nc, Mirage_AddPickItem
	pop hl
	jr .loop

Mirage_CharmOddsOfBand:
; hl = the stage band's charm weights (MirageCharmOdds).
	call Mirage_StageRow
	ld bc, RUN_STAGE_ITEM_BAND
	add hl, bc
	ld a, [hl]
	add a
	ld hl, MirageCharmOdds
	call Gen_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ret

Mirage_AbilityOffers:
; The Ability theme: ITEM_PICK_OFFERS different abilities of MirageAbilityPicks, as
; PICK_ABILITIES options' indexes in wStringBuffer1.
	ld a, PICK_ABILITIES
	ld [wPickMode], a
	ld a, MIRAGE_CHARM_TRIES
	ld [wMiragePickTries], a
.loop
	call Mirage_PickTry
	ret nc
	ld c, MirageAbilityPicksEnd - MirageAbilityPicks
	call MirageRandomRange
	ld hl, MirageAbilityPicks
	call Gen_AddAToHL
	ld l, [hl]
	ld h, 0
	call Mirage_AddPickItem
	jr .loop

Mirage_CpOffers:
; cp a with the number of options an item pick offers: ITEM_PICK_OFFERS, or
; PACT_AVARICE_OFFERS with the Avarice pact. Keeps bc, de and hl.
	push bc
	ld b, a
	ld a, RUNPACT_AVARICE
	call CheckRunBoon
	ld a, b
	pop bc
	jr nz, .avarice
	cp ITEM_PICK_OFFERS
	ret
.avarice
	cp PACT_AVARICE_OFFERS
	ret

Mirage_PickTry:
; carry if another draw is due: fewer than ITEM_PICK_OFFERS options, and wMiragePickTries
; (one less) not spent. Keeps bc, de and hl.
	ld a, [wPickCount]
	call Mirage_CpOffers
	ret nc
	ld a, [wMiragePickTries]
	sub 1
	ccf
	ret nc
	ld [wMiragePickTries], a
	ret

Mirage_PartyCanLearn:
; carry if a party Pokémon (not an Egg) doesn't know move [wPutativeTMHMMove] (in a run
; any Pokémon can be taught a pick's move): the party menu can't be left until one learns
; the move chosen.
	ld c, 0
.loop
	ld a, [wPartyCount]
	cp c
	jr z, .no
	ld hl, wPartySpecies
	ld a, c
	call Gen_AddAToHL
	ld a, [hl]
	cp EGG
	jr z, .next
	ld [wCurPartySpecies], a
	push bc
	ld hl, wPartyMon1Moves
	ld a, c
	call GetPartyLocation
	pop bc
	ld a, [wPutativeTMHMMove]
	ld b, NUM_MOVES
.known
	cp [hl]
	jr z, .next
	inc hl
	dec b
	jr nz, .known
	jr .yes
.next
	inc c
	jr .loop

.yes
	scf
	ret

.no
	and a
	ret

Mirage_BossBooster:
; hl = the item that boosts the stage boss's type (MirageBoosterItems); carry if the
; type has none.
	ld hl, wStageNumber
	call Mirage_ReadStage
	dec a
	ld hl, wRunBossTypes
	call Gen_AddAToHL
	call Mirage_ReadStage
	ld c, a
	ld hl, MirageBoosterItems
.find
	ld a, [hli]
	cp -1
	jr z, .none
	cp c
	jr z, .found
	inc hl
	inc hl
	jr .find
.found
	ld a, [hli]
	ld h, [hl]
	ld l, a
	and a
	ret
.none
	scf
	ret

MirageStarterID::
; a = the 8-bit ID of MirageStarters entry a's species.
	call Mirage_StarterIndex
	jmp GetPokemonIDFromIndex

MirageStarterEvolvedID::
; a = the 8-bit ID of MirageStarters entry a's species as a run gives it: evolved along its
; level evolutions as far as RUN_START_LEVEL allows.
	call Mirage_StarterIndex
	ld d, h
	ld e, l
	ld c, RUN_START_LEVEL
	farcall WonderTradeLevelEvolve
	jmp GetPokemonIDFromIndex

Mirage_StarterIndex:
; hl = the species of MirageStarters entry a.
	ld l, a
	ld h, 0
	ld d, h
	ld e, l
	add hl, hl
	add hl, de
	ld de, MirageStarters
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ret

MirageTeachesAny::
; carry while a run's move pick is being taught: any Pok�mon can learn it (CanLearnTMHMMove).
	ld hl, wRunTeachAny
	call Mirage_ReadStage
	and a
	ret z
	scf
	ret

MirageUseSkipTicket::
; special: a Skip Ticket is used (the node taken with it on the node map counts as done).
	ld hl, wSkipTickets
	call Mirage_ReadRun
	dec a
	jmp Mirage_WriteRun

MirageOpenBox::
; A run's Mystery Box (c = 0: a random item from the Recovery, Power or Utility pool one
; band on; Late stays Late) or Gorgeous Box (c = 1: one of the rare items, listed once at
; the end of its pool (MiragePoolRares), of the stage band). The item is given.
; out: wPickCount = 1 if one was given (its name in wStringBuffer1, its index in
; wStringBuffer2), 0 if none was drawn, MIRAGE_BOX_NO_ROOM if the Pack had no room for it
	xor a
	ld [wPickCount], a
	ld [wMiragePickFilter], a
	ld b, MIRAGE_PICK_TRIES
.draw
	push bc
	push bc
	ld c, MIRAGE_POOL_UTILITY + 1
	call MirageRandomRange
	ld e, a ; the pool
	call Mirage_StageRow
	ld bc, RUN_STAGE_ITEM_BAND
	add hl, bc
	ld d, [hl] ; the band
	pop bc
	ld a, c
	and a
	jr nz, .got_band
	ld a, d
	cp BAND_LATE
	jr z, .got_band
	inc d
.got_band
	ld a, e
	add a
	add e ; * 3 bands
	add d
	ld e, a ; the list's number
	add a
	ld hl, MirageItemPools
	call Gen_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, c
	and a
	jr nz, .rare
	call Mirage_DrawPoolItem
	jr .drawn

.rare
	; a Gorgeous Box: one of the list's last (rare) entries
	push hl
	ld a, e
	ld hl, MiragePoolRares
	call Gen_AddAToHL
	ld c, [hl]
	pop hl
	ld a, c
	and a
	jr z, .drawn ; none (no carry)
	call MirageRandomRange
	ld b, a
	ld a, [hl] ; the list's length
	sub c
	add b
	inc hl
	add a
	call Gen_AddAToHL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	call Mirage_TryAddItem
.drawn
	pop bc
	jr c, .give
	dec b
	jr nz, .draw
	ret

.give
	ld hl, wStringBuffer1
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, l
	ld [wStringBuffer2], a
	ld a, h
	ld [wStringBuffer2 + 1], a
	call GetItemIDFromIndex
	ld [wCurItem], a
	ld [wNamedObjectIndex], a
	ld a, 1
	ld [wItemQuantityChange], a
	ld hl, wNumItems
	call ReceiveItem
	jmp c, GetItemName
	ld a, MIRAGE_BOX_NO_ROOM
	ld [wPickCount], a
	ret

INCLUDE "game/data/run/starters.asm"
INCLUDE "game/data/run/item_pools.asm"
INCLUDE "game/data/run/charm_rounds.asm"
