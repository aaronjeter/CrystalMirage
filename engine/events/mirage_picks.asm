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
	call Picks_AddAToHL
	ld a, [hl]
	farcall MirageStarterEvolvedID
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
	call Picks_AddAToHL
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
	call Picks_AddAToHL
	ld a, b
	inc a
	farjp Mirage_WriteRun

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
	farcall MirageSeedStream
	ld b, 0 ; drawn so far (wStringBuffer1: their table indexes)
.draw
	farcall MirageDrawStarter
	ld e, a
	call .Type
	ld d, a
	call .CanOffer
	jr c, .draw
	ld hl, wStringBuffer1
	ld a, b
	call Picks_AddAToHL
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

.Type:
; a = the first type of MirageStarters entry a. Keeps bc, de and hl.
	farjp MirageStarterType

; scratch while a pick is made (wStringBuffer1 holds the drawn 16-bit indexes)
DEF wMiragePickStart  EQUS "wStringBuffer1 + 2 * MAX_PICK_OPTIONS"     ; Mirage_PartyEvolutionItem's first entry
DEF wMiragePickKind   EQUS "wStringBuffer1 + 2 * MAX_PICK_OPTIONS + 1" ; 0 item node, 1 trainer stop
DEF wMiragePickTries  EQUS "wStringBuffer1 + 2 * MAX_PICK_OPTIONS + 2"
DEF wMiragePickBandUp EQUS "wStringBuffer1 + 2 * MAX_PICK_OPTIONS + 3" ; TRUE: pools one band on
DEF wMiragePickBundles EQUS "wStringBuffer1 + 2 * MAX_PICK_OPTIONS + 4" ; TRUE: the options come in their bundles (MirageBundles)
DEF wMiragePickOnce   EQUS "wStringBuffer1 + 2 * MAX_PICK_OPTIONS + 5" ; TRUE: the pick has its one type booster or type charm
	assert 2 * MAX_PICK_OPTIONS + 6 <= STRING_BUFFER_LENGTH
	assert 2 * MAX_PICK_OPTIONS + 4 <= STRING_BUFFER_LENGTH
DEF MIRAGE_CHARM_TRIES EQU 128 ; the same for charms and abilities (many may be owned)
DEF MIRAGE_FIT_TRIES EQU 64 ; draws for a Utility item that fits the party
DEF MIRAGE_COVERAGE_TRIES EQU 6 ; types drawn for a coverage move
DEF MIRAGE_MOVE_ROUNDS EQU 3 ; times a utility and a build move are looked for
DEF MIRAGE_PICK_TRIES EQU 32 ; draws before a pool gives up (a usable item may not exist)

MirageItemPick::
; special: the pick at an item node ([wScriptVar] = 0), after a trainer stop is won (1),
; after a boss is beaten (2: Power items, one stage band on), a move tutor's (3: moves of
; the next band's list), after Mew's trial (4: the Trickster's cache), a run's first charm
; (START_CHARM_PICK: START_CHARM_OFFERS with START_PERK_CHARMS) or of a theme the
; player chose (8 + ITEM_THEME_*: the Scavenger boon, the Mirror World pact),
; from the NODE stream (the stage, the node; another key once the pick is rerolled), so a
; node's offers stay the same. An item node offers ITEM_PICK_OFFERS from its theme (the
; Moves theme: moves a party member can learn, taught at once; the Recovery theme: a rest
; among them); a trainer stop an item that heals HP, one for PP or status, and an item a
; party member evolves with or the boss type's booster item (a Utility item if there's
; neither). No cancel; Select rerolls once if the player has a Reroll Token.
; out: wScriptVar = the chosen 8-bit item ID, given (a Reroll Token or Skip Ticket is
; counted, not put in the Pack); MIRAGE_PICK_TAUGHT for a move, MIRAGE_PICK_RESTED for the
; rest (the party is healed), MIRAGE_PICK_CHARM or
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
	ld [wMiragePickBundles], a
	ld [wMiragePickOnce], a
	ld a, [wMiragePickKind]
	cp 2
	jmp z, .boss
	cp 3
	jr z, .tutor
	cp 4
	jr z, .trial
	cp START_CHARM_PICK
	jr z, .start_charm
	cp 8
	jr nc, .chosen_theme
	and a
	jmp nz, .trainer

	; an item node: its theme
	farcall Mirage_CurrentNode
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

.start_charm
	ld a, ITEM_THEME_CHARM
	jr .theme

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
	ld c, MIRAGE_POOL_TRICKSTER
	cp ITEM_THEME_TRICKSTER
	jr z, .got_pool
	cp ITEM_THEME_RECOVERY
	jr z, .recovery
	ld c, MIRAGE_POOL_POWER
	cp ITEM_THEME_POWER
	jr z, .got_pool
	ld c, MIRAGE_POOL_UTILITY
	jr .got_pool
.got_pool
	ld a, c
	cp MIRAGE_POOL_UTILITY
	push bc
	call z, Mirage_FittingOffer
	pop bc
	ld a, c
	call Mirage_FillFromPool
	ld a, MIRAGE_POOL_UTILITY ; the rest, if any
.fill
	call Mirage_FillFromPool
	jmp .show

.recovery
	call Mirage_RecoveryOffers
	jr .show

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
	ld a, MIRAGE_POOL_RECOVERY_PP
	call Mirage_PoolPointer
	call Mirage_DrawOne
.no_recovery
	; half the time an item someone evolves with, else the boss type's booster
	farcall MirageRandom
	rrca
	jr c, .booster
	call Mirage_PartyEvolutionItem
	jr nc, .booster
	call Mirage_AddPickItem
	jr .fill_utility
.booster
	call Mirage_BossBooster
	jr c, .fill_utility
	call Mirage_AddPickItem
	ld a, TRUE
	ld [wMiragePickOnce], a
.fill_utility
	ld a, MIRAGE_POOL_UTILITY
	call Mirage_FillFromPool

.show
	call Mirage_SetOptions
	call Mirage_SetBundles
	ld a, [wMiragePickBundles]
	and a
	ld a, PICK_NO_CANCEL | PICK_RETURN_ID
	jr z, .got_flags
	ld a, PICK_NO_CANCEL | PICK_RETURN_ID | PICK_MIXED ; (the rest isn't an item)
.got_flags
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
	cp PICK_REST
	jr z, .rest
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
	; the option's count (wPickBonus; 0: one)
	ld a, [wPickCursor]
	ld hl, wPickBonus
	call Picks_AddAToHL
	ld a, [hl]
	and a
	jr nz, .got_count
	inc a
.got_count
	ld [wItemQuantityChange], a
	ld hl, wNumItems
	call ReceiveItem
	ret c
	xor a ; FALSE
	ld [wScriptVar], a
	ret

.rest
	ld b, REST_HEAL_PERCENT
	farcall MirageHealStanding
	ld a, MIRAGE_PICK_RESTED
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
	farcall Mirage_WriteStage
	ld a, b
	ld [wScriptVar], a
	ret

.count
	ld h, d
	ld l, e
	farcall Mirage_ReadRun
	inc a
	ret z ; (255 at most)
	farjp Mirage_WriteRun

.teach
	; the party menu until a party member learns it: any of them can (MirageTeachesAny)
	ld a, TRUE
	ld hl, wRunTeachAny
	farcall Mirage_WriteStage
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
	farcall Mirage_WriteStage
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
	farcall Mirage_ReadRun
	bit RUN_BIG_POOL_F, a
	ret z
	ld c, 100
	farcall MirageRandomRange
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
	farcall Mirage_ReadStage
	ld c, a
	ld b, RUN_STREAM_NODE
	farjp MirageSeedStream

Mirage_RerollBit:
; nz if this node's pick was rerolled (wRunRerolls: a bit per column of the stage, the
; boss's too; one node of a column is taken). hl = the byte, a = the bit's mask, e = the
; node's index.
	farcall Mirage_CurrentNode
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
	farcall Mirage_ReadRun
	and c
	ld a, c
	ret

Mirage_CanReroll:
; carry if the player has a Reroll Token and this node's pick wasn't rerolled.
	ld hl, wRerollTokens
	farcall Mirage_ReadRun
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
	farcall Mirage_ReadRun
	or c
	farcall Mirage_WriteRun
	ld hl, wRerollTokens
	farcall Mirage_ReadRun
	dec a
	farjp Mirage_WriteRun

Mirage_SetOptions:
; The drawn indexes in wStringBuffer1 become the options' 8-bit IDs (items, or moves
; with PICK_MOVES), each locked as it is made. An option's kind goes in wPickParams (read
; with PICK_MIXED): MIRAGE_REST_SLOT's is PICK_REST, the others' [wPickMode].
	ld c, 0
.option
	ld a, [wPickCount]
	cp c
	ret z
	ld hl, wStringBuffer1
	ld a, c
	add a
	call Picks_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	push bc
	ld a, h
	cp HIGH(MIRAGE_REST_SLOT)
	jr z, .rest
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
	ld a, [wPickMode]
	ld e, a
.set
	push bc
	farcall Pick_SetOption
	pop bc
	inc c
	jr .option

.rest
	pop bc
	ld a, [wPickMode]
	push af
	ld a, PICK_REST
	ld [wPickMode], a ; (no ID to lock)
	lb de, 1, PICK_REST
	push bc
	farcall Pick_SetOption
	pop bc
	pop af
	ld [wPickMode], a
	inc c
	jr .option

Mirage_PoolPointer:
; hl = item pool a (MIRAGE_POOL_*) for the stage band. Keeps b.
	push bc
	ld c, a
	call Mirage_PickBand
	assert BAND_LATE == 2
	add c
	add c
	add c ; + the pool * 3 bands
	add a
	ld hl, MirageItemPools
	call Picks_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	pop bc
	ret

Mirage_PickBand:
; a = the stage's item band, one band on with wMiragePickBandUp. Keeps bc and de.
	call Picks_StageBand
	ld l, a
	ld a, [wMiragePickBandUp]
	and a
	ld a, l
	ret z
	cp BAND_LATE
	ret z
	inc a
	ret

Picks_StageBand:
; a = the stage's item band (its RunShape row). Keeps bc and de.
	push bc
	farcall Mirage_StageRow
	ld bc, RUN_STAGE_ITEM_BAND
	add hl, bc
	ld a, BANK(RunShape)
	call GetFarByte
	pop bc
	ret

Mirage_RecoveryOffers:
; A Recovery node's options: a rest, an item that heals HP or one for PP or status, and a
; premium item; with the Avarice pact two more. The items come in their bundles. Which of
; the two kinds goes by the stage and the node, and a reroll turns it around.
	ld a, TRUE
	ld [wMiragePickBundles], a
	ld hl, MIRAGE_REST_SLOT
	call Mirage_AddPickItem
	call Mirage_RerollBit
	ld d, 0
	jr z, .not_rerolled
	inc d
.not_rerolled
	; the parity of the stage + the column + the slot
	ld a, e
	and %11
	add d
	ld d, a
	ld a, e
	rrca
	rrca
	and %111
	add d
	ld d, a
	ld hl, wRunStage
	farcall Mirage_ReadRun
	add d
	rrca
	ld hl, .HPPools
	jr c, .loop
	ld hl, .PPPools
.loop
	ld a, [wPickCount]
	call Mirage_CpOffers
	ret nc
	ld a, [hli]
	push hl
	call Mirage_PoolPointer
	call Mirage_DrawOne
	pop hl
	jr .loop

.HPPools:
	db MIRAGE_POOL_RECOVERY, MIRAGE_POOL_RECOVERY_PREMIUM
	db MIRAGE_POOL_RECOVERY_PP, MIRAGE_POOL_RECOVERY
	assert @ - .HPPools == PACT_AVARICE_OFFERS - 1
.PPPools:
	db MIRAGE_POOL_RECOVERY_PP, MIRAGE_POOL_RECOVERY_PREMIUM
	db MIRAGE_POOL_RECOVERY, MIRAGE_POOL_RECOVERY_PP
	assert @ - .PPPools == PACT_AVARICE_OFFERS - 1

Mirage_SetBundles:
; With wMiragePickBundles, each option's count (wPickBonus) is its bundle's in the
; band's MirageBundles list, if it has one.
	ld a, [wMiragePickBundles]
	and a
	ret z
	call Mirage_PickBand
	add a
	ld hl, MirageBundles
	call Picks_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
.entry
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	or e
	ret z
	ld a, [hli]
	ld b, a ; the count
	push hl
	ld c, 0
.option
	ld a, [wPickCount]
	cp c
	jr z, .next
	ld hl, wStringBuffer1
	ld a, c
	add a
	call Picks_AddAToHL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call Mirage_HLIsDE
	jr nz, .other
	ld hl, wPickBonus
	ld a, c
	call Picks_AddAToHL
	ld [hl], b
.other
	inc c
	jr .option
.next
	pop hl
	jr .entry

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

Mirage_FittingOffer:
; Draws from the Utility pool until one item that fits the party (Mirage_ItemFits) is
; added, MIRAGE_FIT_TRIES times at most.
	ld a, MIRAGE_POOL_UTILITY
	call Mirage_PoolPointer
	ld a, MIRAGE_FIT_TRIES
.loop
	ld [wMiragePickTries], a
	push hl
	call Mirage_DrawPoolEntry
	call Mirage_ItemFits
	call c, Mirage_TryAddItem
	pop hl
	ret c
	ld a, [wMiragePickTries]
	dec a
	jr nz, .loop
	ret

Mirage_DrawOne:
; Draws from pool hl until one item is added.
	call Mirage_DrawPoolItem
	jr nc, Mirage_DrawOne
	ret

Mirage_DrawPoolItem:
; Draws an item from pool hl (db count, dw indexes) and adds it as the next option
; (Mirage_TryAddItem). Carry if added. Keeps hl.
	push hl
	call Mirage_DrawPoolEntry
	call Mirage_TryAddItem
	pop hl
	ret

Mirage_DrawPoolEntry:
; de = an entry of pool hl (db count, dw indexes), drawn at random.
	ld c, [hl]
	farcall MirageRandomRange
	inc hl
	add a
	call Picks_AddAToHL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ret

Mirage_TryAddItem:
; Adds item de as the next option (Mirage_AddPickItem); MIRAGE_MEGA_SLOT is a Mega stone
; someone can use. Carry if added; no carry for a repeat, an item nobody can use
; (Mirage_ItemUsable), or a Revive classic turned down.
	ld a, d
	inc a
	jr nz, .not_slot
	ld a, e
	inc a
	jr z, .mega
	assert MIRAGE_MEGA_SLOT == $ffff && HIGH(MIRAGE_BOOSTER_SLOT) == $ff && HIGH(MIRAGE_EVOLUTION_SLOT) == $ff
	cp LOW(MIRAGE_EVOLUTION_SLOT) + 1
	jr z, .evolution
	call Mirage_PartyBooster
	ret nc
	jr .slot_item
.evolution
	call Mirage_PartyEvolutionItem
	ret nc
	jr .slot_item
.mega
	call Mirage_MegaStone
	ret nc
.slot_item
	ld d, h
	ld e, l
.not_slot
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
	farcall Mirage_ReadRun
	pop de
	bit RUN_CLASSIC_F, a
	jr z, .add
	farcall MirageRandom
	rrca
	ccf
	ret nc
.add
	ld h, d
	ld l, e
	jr Mirage_AddPickItem

Picks_AddAToHL:
; hl += a
	add l
	ld l, a
	ret nc
	inc h
	ret

Picks_RandomWeighted:
; MirageRandomWeighted for weights in this bank: a = an index 0 to c - 1 into the c
; weights at hl, chosen by weight (their total at most 255; a 0 total returns 0). Keeps
; bc, de and hl.
	push de
	push hl
	push bc
	ld b, c
	xor a
.sum
	add [hl]
	inc hl
	dec b
	jr nz, .sum
	pop bc
	pop hl
	push hl
	push bc
	and a
	jr z, .zero
	ld c, a
	farcall MirageRandomRange
	ld d, a ; the roll, 0 to total - 1
	pop bc
	push bc
	ld e, 0 ; the index
.find
	ld a, d
	sub [hl]
	jr c, .found
	ld d, a
	inc hl
	inc e
	jr .find

.found
	ld a, e
	jr .done

.zero
	xor a
.done
	pop bc
	pop hl
	pop de
	ret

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
; Ball, Thick Club) needs a party
; Pokémon it works for, and the run's trial rank has to open it. Keeps de.
	push bc
	ld b, LOCK_ITEM
	farcall MirageIsLocked
	pop bc
	ccf
	ret nc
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
	jmp Mirage_PartyCanEvolveWith
.not_mega
	scf
	ret

Mirage_ItemFits:
; carry if Utility pool entry de fits the party: one of its MirageItemFits rows does. Keeps
; de.
	ld hl, MirageItemFits
.row
	ld a, [hli]
	ld c, a
	ld a, [hli]
	ld b, a
	or c
	ret z ; (no carry)
	ld a, c
	cp e
	jr nz, .next
	ld a, b
	cp d
	jr nz, .next
	push hl
	push de
	call Mirage_PartyFits
	pop de
	pop hl
	ret c
.next
	inc hl
	inc hl
	inc hl
	inc hl
	jr .row

Mirage_PartyFits:
; carry if a party Pokémon passes the test at hl (db MIRAGE_FIT_*, then its 3 parameters).
	ld a, [hli]
	and a
	assert MIRAGE_FIT_ANY == 0
	scf
	ret z
	ld b, a
	ld a, [hli]
	ld c, a
	ld a, [hli]
	ld d, a
	ld e, [hl]
	ld a, [wCurPartyMon]
	push af
	xor a
.mon
	ld [wCurPartyMon], a
	ld hl, wPartyCount
	cp [hl]
	jr nc, .none
	push bc
	push de
	call .Test
	pop de
	pop bc
	jr c, .fits
	ld a, [wCurPartyMon]
	inc a
	jr .mon

.fits
	pop af
	ld [wCurPartyMon], a
	scf
	ret

.none
	pop af
	ld [wCurPartyMon], a
	and a
	ret

.Test:
; carry if party Pokémon wCurPartyMon passes test b with the parameters c, d and e.
	ld a, [wCurPartyMon]
	ld hl, wPartySpecies
	call Picks_AddAToHL
	ld a, [hl]
	cp EGG
	ret z ; (no carry)
	ld [wCurSpecies], a
	dec b
	assert MIRAGE_FIT_EVOLVES == 1
	jr nz, .not_evolves
	farjp EvioliteSpecies

.not_evolves
	dec b
	assert MIRAGE_FIT_TYPE == 2
	jr z, .IsType
	dec b
	assert MIRAGE_FIT_ABILITY == 3
	jr z, .HasAbility
	; its moves
	ld a, MON_MOVES
	call GetPartyParamLocation
	dec b
	assert MIRAGE_FIT_EFFECT == 4 && MIRAGE_FIT_ACCURACY == 5
	ld b, NUM_MOVES
	jr z, .effect
.accuracy
	; a move less accurate than c
	ld a, [hli]
	and a
	ret z
	push hl
	ld l, a
	ld a, MOVE_ACC
	call GetMoveAttribute
	pop hl
	cp c
	ret c
	dec b
	jr nz, .accuracy
	ret ; (no carry)

.effect
	; a move with effect c, d or e
	ld a, [hli]
	and a
	ret z
	push hl
	ld l, a
	ld a, MOVE_EFFECT
	call GetMoveAttribute
	pop hl
	call .IsOneOf
	ret c
	dec b
	jr nz, .effect
	ret ; (no carry)

.IsOneOf:
; carry if a is c, d or e
	cp c
	jr z, .yes
	cp d
	jr z, .yes
	cp e
	jr z, .yes
	and a
	ret
.yes
	scf
	ret

.IsType:
; carry if one of its types is c, d or e
	push de
	push bc
	call GetBaseData
	pop bc
	pop de
	ld a, [wBaseType1]
	call .IsOneOf
	ret c
	ld a, [wBaseType2]
	jr .IsOneOf

.HasAbility:
; carry if ability c is its own or an extra one, and none of its types is d or e
	push de
	push bc
	ld a, MON_SPECIES
	call GetPartyParamLocation
	farcall GetMonAbility
	pop bc
	cp c
	jr z, .ability_found
	push bc
	farcall GetMonExtras
	ld a, b
	ld h, c
	pop bc
	cp c
	jr z, .ability_found
	ld a, h
	cp c
	jr z, .ability_found
	pop de
	and a
	ret
.ability_found
	pop de
	ld c, d
	call .IsType
	ccf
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
	farcall Mirage_ReadStage
	cp MEGA_PICK_STAGE
	ccf
	ret nc
	ld c, NUM_MIRAGE_MEGA_STONES
	farcall MirageRandomRange
	ld b, NUM_MIRAGE_MEGA_STONES
.try
	push af
	push bc
	ld hl, MirageMegaStones
	add a
	call Picks_AddAToHL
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
; The Moves theme: ITEM_PICK_OFFERS different moves that a party Pokémon doesn't know yet,
; as PICK_MOVES options' indexes in wStringBuffer1: an attack that is super effective
; against the boss that picks aim at (Mirage_CoverageOffer), then in turns a utility and a
; build move of the stage band's lists (MirageMoveRoles; the next band's with
; wMiragePickBandUp).
	ld a, PICK_MOVES
	ld [wPickMode], a
	call Mirage_CoverageOffer
	ld b, MIRAGE_MOVE_ROUNDS
.round
	push bc
	ld a, MIRAGE_ROLE_UTILITY
	call .Role
	ld a, MIRAGE_ROLE_BUILD
	call .Role
	pop bc
	dec b
	jr nz, .round
	ret

.Role:
; Adds a move of role a's list, if another option is due and one is found.
	ld b, a
	ld a, [wPickCount]
	call Mirage_CpOffers
	ret nc
	call Mirage_PickBand ; (keeps bc)
	add b
	add b
	add b ; + the role * 3 bands
	assert NUM_ITEM_BANDS == 3
	add a
	ld hl, MirageMoveRoles
	call Picks_AddAToHL
	; fallthrough
Mirage_DrawMoveOf:
; Draws from the move list at pointer [hl] (db count, dw indexes) until one is added as the
; next option, MIRAGE_PICK_TRIES times at most. Carry if one was.
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, MIRAGE_PICK_TRIES
.try
	ld [wMiragePickTries], a
	push hl
	call Mirage_DrawPoolEntry
	call Mirage_TryAddMove
	pop hl
	ret c
	ld a, [wMiragePickTries]
	dec a
	jr nz, .try
	ret ; (no carry)

Mirage_TryAddMove:
; Adds move de as the next option if a party Pokémon can learn it and it isn't one yet.
; Carry if added.
	push de
	ld h, d
	ld l, e
	call GetMoveIDFromIndex
	ld [wPutativeTMHMMove], a
	call Mirage_PartyCanLearn
	pop hl
	ret nc
	jmp Mirage_AddPickItem

Mirage_CoverageOffer:
; Adds an attack of the stage band's MirageCoverageMoves as an option: one of the types that
; are super effective against the boss that picks aim at (Mirage_AimType), then a move of
; it. Any type's, if there is no such boss or MIRAGE_COVERAGE_TRIES types had no move that
; could be added.
	farcall Mirage_AimType
	ld e, a
	jr c, .aimed
.any
	ld e, -1
.aimed
	ld b, MIRAGE_COVERAGE_TRIES
.try
	push bc
	push de
	call .DrawType
	call Mirage_DrawMoveOf
	pop de
	pop bc
	ret c
	dec b
	jr nz, .try
	inc e
	ret z ; (it was any type's)
	jr .any

.DrawType:
; hl = where the band's list pointer is in the row of a type that beats type e (-1: of any
; type), drawn evenly.
	ld c, 0
	ld hl, MirageCoverageMoves
.count
	ld a, [hl]
	cp -1
	jr z, .counted
	call .Beats
	jr nc, .count_next
	inc c
.count_next
	call .NextRow
	jr .count

.counted
	ld a, c
	and a
	jr nz, .draw
	ld e, -1 ; (nothing beats it)
	jr .DrawType
.draw
	push de
	farcall MirageRandomRange
	pop de
	ld c, a
	ld hl, MirageCoverageMoves
.find
	ld a, [hl]
	call .Beats
	jr nc, .find_next
	ld a, c
	and a
	jr z, .found
	dec c
.find_next
	call .NextRow
	jr .find

.found
	inc hl
	call .Band
	add a
	jmp Picks_AddAToHL

.Band:
	push hl
	call Mirage_PickBand
	pop hl
	ret

.NextRow:
	ld a, 1 + 2 * NUM_ITEM_BANDS
	jmp Picks_AddAToHL

.Beats:
; carry if type a beats type e, or e is -1. Keeps bc, de and hl.
	ld d, a
	ld a, e
	inc a
	scf
	ret z
	push hl
	push bc
	farcall Mirage_BeatsType
	pop bc
	pop hl
	ret

Mirage_CharmOffers:
; The Charm theme: up to ITEM_PICK_OFFERS different charms the player doesn't own, by the
; stage band's weights (MirageCharmOdds), as PICK_CHARMS options' indexes in
; wStringBuffer1. None once the owned list is full.
	ld a, PICK_CHARMS
	ld [wPickMode], a
	farcall CountOwnedCharms
	cp MAX_CHARMS_OWNED
	ret nc
	call Mirage_BossCharm
	call Mirage_CharmOddsOfBand
	ld a, MIRAGE_CHARM_TRIES
	ld [wMiragePickTries], a
.loop
	call Mirage_PickTry
	ret nc
	ld c, NUM_MIRAGE_CHARMS
	call Picks_RandomWeighted
	add FIRST_MIRAGE_CHARM
	push hl
	ld b, a
	call .IsTypeCharm
	jr nc, .may_offer
	ld a, [wMiragePickOnce]
	and a
	jr nz, .next
.may_offer
	call Mirage_CharmFree
	jr nc, .next
	ld l, b
	ld h, 0
	push bc
	call Mirage_AddPickItem
	pop bc
	jr nc, .next
	call .IsTypeCharm
	jr nc, .next
	ld a, TRUE
	ld [wMiragePickOnce], a
.next
	pop hl
	jr .loop

.IsTypeCharm:
; carry if charm b is a type's charm. Keeps bc.
	ld a, b
	assert FIRST_MIRAGE_CHARM == CHARM_NORMAL
	cp CHARM_FAIRY + 1
	ret

Mirage_BossCharm:
; Adds a charm that stops the attacks of the type of the boss that picks aim at
; (Mirage_AimType; MirageBossCharms) as an option, if there is one the player doesn't own.
	farcall Mirage_AimType
	ret nc
	ld b, a
	ld hl, MirageBossCharms
.find
	ld a, [hli]
	cp -1
	ret z
	ld e, [hl]
	inc hl
	ld d, [hl]
	inc hl
	cp b
	jr nz, .find
	; either of the two first
	farcall MirageRandom
	rrca
	jr c, .try
	ld a, d
	ld d, e
	ld e, a
.try
	ld a, d
	call .Add
	ret c
	ld a, e
.Add:
	push de
	ld b, a
	call Mirage_CharmFree
	jr nc, .owned
	ld l, b
	ld h, 0
	call Mirage_AddPickItem
	pop de
	ret
.owned
	pop de
	and a
	ret

Mirage_CharmFree:
; carry if charm b can be offered: the player doesn't own it and the run's trial rank opens
; it. Keeps b.
	push bc
	ld e, b
	ld d, 0
	ld b, LOCK_CHARM
	farcall MirageIsLocked
	pop bc
	ccf
	ret nc
	ld a, b
	push bc
	farcall IsCharmOwned
	pop bc
	ccf
	ret

Mirage_CharmOddsOfBand:
; hl = the stage band's charm weights (MirageCharmOdds).
	call Picks_StageBand
	add a
	ld hl, MirageCharmOdds
	call Picks_AddAToHL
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
	farcall MirageRandomRange
	ld hl, MirageAbilityPicks
	call Picks_AddAToHL
	ld e, [hl]
	ld d, 0
	ld b, LOCK_ABILITY
	farcall MirageIsLocked
	jr c, .loop
	ld l, e
	ld h, d
	call Mirage_AddPickItem
	jr .loop

Mirage_CpOffers:
; cp a with the number of options an item pick offers: ITEM_PICK_OFFERS, or
; PACT_AVARICE_OFFERS with the Avarice pact, or START_CHARM_OFFERS for the run's first charm
; with START_PERK_CHARMS. Keeps bc, de and hl.
	push bc
	ld b, a
	ld a, [wMiragePickKind]
	cp START_CHARM_PICK
	jr nz, .not_start
	ld a, START_PERK_CHARMS
	farcall Rank_StartPerk
	jr nc, .not_start
	ld a, b
	pop bc
	cp START_CHARM_OFFERS
	ret
.not_start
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
	call Picks_AddAToHL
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
	farcall Mirage_ReadStage
	farcall Mirage_BossTypeOf
	; fallthrough
Mirage_BoosterOfType:
; hl = the item that boosts type a (MirageBoosterItems); carry if the type has none.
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

Mirage_PartyEvolutionItem:
; hl = an item of the band's Evolution list that a party Pok�mon evolves with: the first one
; from a random entry on, around the list's end. Carry if there is one.
	ld a, MIRAGE_POOL_EVOLUTION
	call Mirage_PoolPointer
	ld c, [hl]
	inc hl
	farcall MirageRandomRange
	ld [wMiragePickStart], a
	ld b, a ; the entry
.entry
	push hl
	ld a, b
	add a
	call Picks_AddAToHL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	push bc
	call Mirage_PartyCanEvolveWith
	pop bc
	pop hl
	jr c, .found
	inc b
	ld a, b
	cp c
	jr nz, .no_wrap
	ld b, 0
.no_wrap
	ld a, [wMiragePickStart]
	cp b
	jr nz, .entry
	and a
	ret
.found
	ld h, d
	ld l, e
	scf
	ret

Mirage_PartyBooster:
; hl = the item that boosts a type of a party Pok�mon drawn at random, once a pick
; (wMiragePickOnce). Carry if there is one.
	ld a, [wMiragePickOnce]
	and a
	ret nz
	ld a, [wPartyCount]
	and a
	ret z
	ld c, a
	farcall MirageRandomRange
	ld hl, wPartySpecies
	call Picks_AddAToHL
	ld a, [hl]
	cp EGG
	jr z, .none
	ld [wCurSpecies], a
	call GetBaseData
	farcall MirageRandom
	rrca
	ld a, [wBaseType1]
	jr c, .got_type
	ld a, [wBaseType2]
.got_type
	call Mirage_BoosterOfType
	ccf
	ret nc
	ld a, TRUE
	ld [wMiragePickOnce], a
	scf
	ret
.none
	and a
	ret

MirageTeachesAny::
; carry while a run's move pick is being taught: any Pok�mon can learn it (CanLearnTMHMMove).
	ld hl, wRunTeachAny
	farcall Mirage_ReadStage
	and a
	ret z
	scf
	ret

MirageUseSkipTicket::
; special: a Skip Ticket is used (the node taken with it on the node map counts as done).
	ld hl, wSkipTickets
	farcall Mirage_ReadRun
	dec a
	farjp Mirage_WriteRun

MirageOpenBox::
; A run's Mystery Box (c = 0: a random item from the Recovery, Power or Utility pool one
; band on; Late stays Late) or Gorgeous Box (c = 1: one of the rare items, listed once at
; the end of its pool (MiragePoolRares), of the stage band). The item is given.
; out: wPickCount = 1 if one was given (its name in wStringBuffer1, its index in
; wStringBuffer2), 0 if none was drawn, MIRAGE_BOX_NO_ROOM if the Pack had no room for it
; wCurItem is kept (the box being used).
	xor a
	ld [wPickCount], a
	ld [wMiragePickOnce], a
	ld b, MIRAGE_PICK_TRIES
.draw
	push bc
	push bc
	ld c, MIRAGE_POOL_UTILITY + 1
	farcall MirageRandomRange
	ld e, a ; the pool
	call Picks_StageBand
	ld d, a ; the band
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
	call Picks_AddAToHL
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
	call Picks_AddAToHL
	ld c, [hl]
	pop hl
	ld a, c
	and a
	jr z, .drawn ; none (no carry)
	farcall MirageRandomRange
	ld b, a
	ld a, [hl] ; the list's length
	sub c
	add b
	inc hl
	add a
	call Picks_AddAToHL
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
	ld [wNamedObjectIndex], a
	ld b, a
	ld a, [wCurItem]
	push af
	ld a, b
	ld [wCurItem], a
	ld a, 1
	ld [wItemQuantityChange], a
	ld hl, wNumItems
	call ReceiveItem
	pop bc
	ld a, b
	ld [wCurItem], a
	jmp c, GetItemName
	ld a, MIRAGE_BOX_NO_ROOM
	ld [wPickCount], a
	ret

INCLUDE "game/data/run/item_pools.asm"
INCLUDE "game/data/run/move_pools.asm"
INCLUDE "game/data/run/charm_rounds.asm"
