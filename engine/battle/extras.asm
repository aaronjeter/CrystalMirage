; A Pokémon's extras: two extra abilities and a second charm (its first charm is its party
; struct's MON_CHARM). They live in wRunExtras, RUN_EXTRA_* entries; a Pokémon's entry
; (1 to NUM_RUN_EXTRAS; 0: none) is in its MON_FLAGS (MON_EXTRAS_MASK), which boxes store,
; so the entry follows it between the party and the box. An entry is taken when a Pokémon
; first gets an extra (RUN_EXTRA_USED_F) and freed when it's released.
; In battle the player's battler's entry is copied to wBattleMonExtras when it's sent out;
; wEnemyMonExtras is the enemy battler's (always none for now). In a double or triple
; battle or a raid each battler slot keeps its own in wSlotExtras (SlotExtrasCopy). The ability checks (home/battle_vars.asm) read them through VarHasExtraAbility
; and NthExtraAbility.

VarHasExtraAbility::
; z if ability b is a charm's or an extra ability of the battler whose ability variable
; (wBattleMonAbility or wEnemyMonAbility) is at hl. Preserves b, de and hl.
	push hl
	push de
	call .Check
	pop de
	pop hl
	ret

.Check:
	call VarExtras
	ret nz
	ld a, d
	call CharmAbility
	cp b
	ret z
	call ReadExtras
	ld a, c
	cp b
	ret z
	ld a, d
	cp b
	ret z
	ld a, e
	call CharmAbility
	cp b
	ret

NthExtraAbility::
; a = ability a (1: its charm's; 2: its second charm's; 3 and 4: its extra abilities) of
; the battler whose ability variable is at hl; z if it has none there. Preserves bc and de.
	push bc
	push de
	ld b, a
	call VarExtras
	jr nz, .none
	dec b
	ld a, d
	jr z, .charm
	call ReadExtras
	dec b
	ld a, e
	jr z, .charm
	dec b
	ld a, c
	jr z, .got
	ld a, d
	jr .got

.charm
	call CharmAbility
.got
	and a
	jr .done

.none
	xor a
.done
	pop de
	pop bc
	ret

VarExtras:
; For the battler whose ability variable is at hl: z, d = its charm (MON_CHARM byte) and
; hl = its extras (wBattleMonExtras or wEnemyMonExtras). nz for any other address.
; Preserves bc.
	ld a, l
	cp LOW(wBattleMonAbility)
	jr nz, .enemy
	ld a, h
	cp HIGH(wBattleMonAbility)
	jr nz, .enemy
	ld a, [wBattleMonCharm]
	ld d, a
	ld hl, wBattleMonExtras
	ret

.enemy
	ld a, l
	cp LOW(wEnemyMonAbility)
	ret nz
	ld a, h
	cp HIGH(wEnemyMonAbility)
	ret nz
	ld a, [wEnemyMonCharm]
	ld d, a
	ld hl, wEnemyMonExtras
	ret

ReadExtras:
; c and d = the two extra abilities, e = the second charm of the extras at hl (in
; wBattleMonExtras' bank). Preserves b.
	ldh a, [rSVBK]
	push af
	ld a, BANK(wBattleMonExtras)
	ldh [rSVBK], a
	assert RUN_EXTRA_ABILITY_1 == 0 && RUN_EXTRA_ABILITY_2 == 1 && RUN_EXTRA_CHARM == 2
	ld a, [hli]
	ld c, a
	ld a, [hli]
	ld d, a
	ld e, [hl]
	pop af
	ldh [rSVBK], a
	ret

BattlerCharms:
; b and c = the first and second charm of the battler on side a (0: the player's).
; Preserves de.
	and a
	ld hl, wBattleMonExtras + RUN_EXTRA_CHARM
	ld a, [wBattleMonCharm]
	jr z, .got_side
	ld hl, wEnemyMonExtras + RUN_EXTRA_CHARM
	ld a, [wEnemyMonCharm]
.got_side
	ld b, a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wBattleMonExtras)
	ldh [rSVBK], a
	ld c, [hl]
	pop af
	ldh [rSVBK], a
	ret

BattlerCharmKind:
; carry if the battler on side a wears a charm of kind d (CHARMKIND_*); then b and c = its
; parameters. Preserves de.
	call BattlerCharms
	push bc
	ld a, b
	call GetCharm
	cp d
	jr z, .first
	pop bc
	ld a, c
	call GetCharm
	cp d
	scf
	ret z
	and a
	ret

.first
	inc sp
	inc sp
	scf
	ret

StabBonusApplies::
; BattleCommand_Stab: carry if the attacker's ability or a charm gives the current move
; the same-type bonus: Elemental Fist (punching moves), Elemental Fang (biting moves),
; Elemental Blade (slicing moves), a charm of the move's type (wCurType) or of one of its
; MOVEFLAG_* groups.
	ld hl, .Ability
	call ForEachUserAbility
	ret c
	ldh a, [hBattleTurn]
	call BattlerCharms
	push bc
	ld a, b
	call .Charm
	pop bc
	ret c
	ld a, c
.Charm:
	call GetCharm
	cp CHARMKIND_STAB_MOVES
	jr z, .flag
	cp CHARMKIND_STAB_TYPE
	jr nz, .no
	ld a, [wCurType]
	cp b
	scf
	ret z
.no
	and a
	ret

.Ability:
	ld b, MOVEFLAG_PUNCH
	cp ABILITY_ELEMENTAL_FIST
	jr z, .flag
	ld b, MOVEFLAG_BITE
	cp ABILITY_ELEMENTAL_FANG
	jr z, .flag
	ld b, MOVEFLAG_SLICING
	cp ABILITY_ELEMENTAL_BLADE
	jr nz, .no
.flag
; carry if the current move has a flag in b
	push bc
	ld a, BATTLE_VARS_MOVE_ANIM
	call GetBattleVar
	farcall GetMoveFlags
	pop bc
	and b
	ret z
	scf
	ret

CharmDamageBoost::
; HeldItemDamageBoost: the attacker's Attack or Sp. Atk charm, and the target's Guard one,
; as factors on wCurDamage.
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVar
	and STATUS
	ld d, CHARMKIND_ATTACK
	cp PHYSICAL
	jr z, .got_kind
	ld d, CHARMKIND_SP_ATK
.got_kind
	ldh a, [hBattleTurn]
	call CharmFactor
	ld d, CHARMKIND_DEFENSES
	ldh a, [hBattleTurn]
	xor 1
CharmFactor:
; wCurDamage times the factor of side a's charm of kind d, if it wears one.
	call BattlerCharmKind
	ret nc
	farjp MultiplyCurDamage

CharmSuperEffective::
; ExpertBeltBoost, for a super-effective hit: the attacker's Wild Charm.
	ld d, CHARMKIND_SUPER_EFFECTIVE
	ldh a, [hBattleTurn]
	jr CharmFactor

CharmSpeed::
; bc = the Speed of hBattleTurn's battler: x1.15 (1/8 and 1/32 more) with a Speed charm.
; Preserves de and hl.
	push hl
	push de
	push bc
	ld d, CHARMKIND_SPEED
	ldh a, [hBattleTurn]
	call BattlerCharmKind
	pop bc
	jr nc, .done
	ld h, b
	ld l, c
	ld d, b
	ld e, c
rept 3
	srl d
	rr e
endr
	add hl, de
	srl d
	rr e
	srl d
	rr e
	add hl, de
	ld b, h
	ld c, l
.done
	pop de
	pop hl
	ret

SlotExtrasCopy::
; BattlerSlotCopy's part for a battler's extras. c: the slot in bits 0-2; bit 7 set: the
; slot's stored extras (wSlotExtras) to the live ones of the side in bit 4, else the live
; ones to the slot's. Preserves bc.
	push bc
	ld a, c
	call SlotExtrasAddress
	ld de, wBattleMonExtras
	bit 4, c
	jr z, .got_live
	ld de, wEnemyMonExtras
.got_live
	bit 7, c
	jr nz, .copy
	push hl
	ld h, d
	ld l, e
	pop de
.copy
	ldh a, [rSVBK]
	push af
	ld a, BANK(wSlotExtras)
	ldh [rSVBK], a
	ld b, RUN_EXTRA_LENGTH
.loop
	ld a, [hli]
	ld [de], a
	inc de
	dec b
	jr nz, .loop
	pop af
	ldh [rSVBK], a
	pop bc
	ret

SlotExtrasAddress:
; hl = the stored extras of slot a (flags above the slot are ignored). Preserves bc, de.
	slot_bits
	cp BATTLER_SLOT_E1
	jr c, .got_index
	dec a ; (no slot between the sides)
.got_index
	ld l, a
	add a
	add l
	assert RUN_EXTRA_LENGTH == 3
	add LOW(wSlotExtras)
	ld l, a
	adc HIGH(wSlotExtras)
	sub l
	ld h, a
	ret

SlotExtras:
; hl = the extras of the battler in slot c: the live ones of the area it's loaded in, else
; its stored ones. Preserves bc and de.
	ld a, c
	slot_bits
	ld hl, wAreaSlots
	cp [hl]
	ld hl, wBattleMonExtras
	ret z
	ld hl, wAreaSlots + 1
	cp [hl]
	ld hl, wEnemyMonExtras
	ret z
	jr SlotExtrasAddress

SlotHasExtraAbility::
; z if ability b is the second charm's or an extra ability of the battler in slot c (not
; an empty slot). Preserves bc, de and hl.
	push hl
	push de
	push bc
	call SlotExtras
	call ReadExtras
	ld a, c
	cp b
	jr z, .done
	ld a, d
	cp b
	jr z, .done
	ld a, e
	call CharmAbility
	cp b
.done
	pop bc
	pop de
	pop hl
	ret

SlotNthExtraAbility::
; a = ability a (2: its second charm's; 3 and 4: its extra abilities) of the battler in
; slot c (not an empty slot), or NO_ABILITY. Preserves bc, de and hl.
	push hl
	push de
	push bc
	ld b, a
	call SlotExtras
	call ReadExtras
	ld a, b
	cp 3
	ld a, c
	jr z, .done
	ld a, d
	jr nc, .done
	ld a, e
	call CharmAbility
.done
	pop bc
	pop de
	pop hl
	ret

LoadBattleExtras::
; wBattleMonExtras = the extras of party Pokémon wCurPartyMon, which is being sent out.
; Preserves bc, de and hl.
	push hl
	push de
	push bc
	call PartyMonExtrasEntry
	ld de, wBattleMonExtras
	call CopyExtrasEntry
	pop bc
	pop de
	pop hl
	ret

ClearEnemyExtras::
; The enemy battler has no extras. Preserves every register.
	push af
	push hl
	push de
	xor a
	ld de, wEnemyMonExtras
	call CopyExtrasEntry
	pop de
	pop hl
	pop af
	ret

CopyExtrasEntry:
; Copies extras entry a (none: zeroes) to de (in wRunExtras' bank), without
; RUN_EXTRA_USED_F.
	ld c, a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRunExtras)
	ldh [rSVBK], a
	assert BANK(wBattleMonExtras) == BANK(wRunExtras)
	ld a, c
	call ExtrasEntryAddress
	jr nc, .none
	ld a, [hli]
	ld [de], a
	inc de
	ld a, [hli]
	ld [de], a
	inc de
	ld a, [hl]
	and CHARM_INDEX_MASK
	ld [de], a
	jr .done

.none
	xor a
	ld [de], a
	inc de
	ld [de], a
	inc de
	ld [de], a
.done
	pop af
	ldh [rSVBK], a
	ret

ExtrasEntryAddress:
; carry and hl = extras entry a (1 to NUM_RUN_EXTRAS) in wRunExtras; no carry for any
; other a. Preserves de.
	dec a
	cp NUM_RUN_EXTRAS
	ret nc
	ld c, a
	add a
	add c
	assert RUN_EXTRA_LENGTH == 3
	ld c, a
	ld b, 0
	ld hl, wRunExtras
	add hl, bc
	scf
	ret

PartyMonExtrasEntry:
; a = the extras entry of party Pokémon wCurPartyMon (0: none), hl = its MON_FLAGS.
	ld a, MON_FLAGS
	call GetPartyParamLocation
	ld a, [hl]
	; fallthrough
FlagsExtrasEntry:
; a = the extras entry in MON_FLAGS byte a.
	and MON_EXTRAS_MASK
	assert MON_EXTRAS_MASK == %00111110
	rrca
	ret

GetFlagsExtras::
; GetMonExtras for the Pokémon whose MON_FLAGS byte is a.
	call FlagsExtrasEntry
	jr GetEntryExtras

GetMonExtras::
; b and c = the extra abilities, d = the second charm of party Pokémon wCurPartyMon (0s
; without any).
	call PartyMonExtrasEntry
GetEntryExtras:
	ld c, a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRunExtras)
	ldh [rSVBK], a
	ld a, c
	call ExtrasEntryAddress
	ld bc, 0
	ld d, b
	jr nc, .done
	ld a, [hli]
	ld b, a
	ld a, [hli]
	ld c, a
	ld a, [hl]
	and CHARM_INDEX_MASK
	ld d, a
.done
	pop af
	ldh [rSVBK], a
	ret

SetMonExtra::
; Party Pokémon wCurPartyMon's extra e (RUN_EXTRA_ABILITY_1, RUN_EXTRA_ABILITY_2 or
; RUN_EXTRA_CHARM) = d (0: none). It gets an extras entry if it has none. Carry if no
; entry is free (there's one for each Pokémon of the party and the run box).
	push de
	call PartyMonExtrasEntry
	pop de
	jr SetExtraOfEntry

SetBufferMonExtra::
; SetMonExtra for the Pokémon in wBufferMon.
	ld hl, wBufferMonFlags
	ld a, [hl]
	call FlagsExtrasEntry
	; fallthrough
SetExtraOfEntry:
; Extra e of entry a (0: a new one, noted in MON_FLAGS byte hl) = d.
	and a
	jr nz, .got_entry
	push hl
	call .Take
	pop hl
	ret c
	ld b, a
	ld a, [hl]
	and LOW(~MON_EXTRAS_MASK)
	ld c, a
	ld a, b
	add a
	or c
	ld [hl], a
	ld a, b
.got_entry
	ld c, a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRunExtras)
	ldh [rSVBK], a
	ld a, c
	push de
	call ExtrasEntryAddress
	pop de
	ccf
	jr c, .done ; (an entry out of range)
	ld a, e
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	ld a, e
	cp RUN_EXTRA_CHARM
	ld a, d
	jr nz, .write
	or 1 << RUN_EXTRA_USED_F
.write
	ld [hl], a
	and a
.done
	pop bc
	ld a, b
	ldh [rSVBK], a
	ret

.Take:
; a = the first free extras entry, now taken and empty; carry if there's none. Preserves de.
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRunExtras)
	ldh [rSVBK], a
	push de
	ld hl, wRunExtras + RUN_EXTRA_CHARM
	ld de, RUN_EXTRA_LENGTH
	ld c, 0
.find
	inc c
	bit RUN_EXTRA_USED_F, [hl]
	jr z, .found
	add hl, de
	ld a, c
	cp NUM_RUN_EXTRAS
	jr c, .find
	scf
	jr .taken

.found
	assert RUN_EXTRA_CHARM == RUN_EXTRA_LENGTH - 1
	ld [hl], 1 << RUN_EXTRA_USED_F
	dec hl
	xor a
	ld [hld], a
	ld [hl], a
.taken
	pop de
	pop hl
	ld a, h
	ldh [rSVBK], a
	ld a, c
	ret

FreeBufferMonExtras::
; The Pokémon in wBufferMon is leaving for good (released): its extras entry is free again.
; Preserves bc and de.
	ld a, [wBufferMonFlags]
	call FlagsExtrasEntry
	jr FreeExtrasEntry

FreeMonExtras::
; Party Pokémon wCurPartyMon loses its extras: its entry is free again. Preserves bc and de.
	call PartyMonExtrasEntry
	push af
	ld a, [hl]
	and LOW(~MON_EXTRAS_MASK)
	ld [hl], a
	pop af
	; fallthrough
FreeExtrasEntry:
; Frees extras entry a (0: nothing to free). Preserves bc and de.
	push bc
	push de
	call .Clear
	pop de
	pop bc
	ret

.Clear:
	ld c, a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRunExtras)
	ldh [rSVBK], a
	ld a, c
	call ExtrasEntryAddress
	jr nc, .done
	xor a
	ld [hli], a
	ld [hli], a
	ld [hl], a
.done
	pop af
	ldh [rSVBK], a
	ret

DropBoxedCharms::
; A Pokémon that leaves the party for the box drops its second charm, as it does its first
; (the box doesn't store MON_CHARM): entries no party Pokémon has lose theirs.
	ld c, NUM_RUN_EXTRAS
.entry
	ld a, [wPartyCount]
	ld b, a
	ld hl, wPartyMon1Flags
.mon
	ld a, b
	and a
	jr z, .boxed
	ld a, [hl]
	call FlagsExtrasEntry
	cp c
	jr z, .next
	ld de, PARTYMON_STRUCT_LENGTH
	add hl, de
	dec b
	jr .mon

.boxed
	push bc
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRunExtras)
	ldh [rSVBK], a
	ld a, c
	call ExtrasEntryAddress
	inc hl
	inc hl
	assert RUN_EXTRA_CHARM == 2
	ld a, [hl]
	and 1 << RUN_EXTRA_USED_F
	ld [hl], a
	pop af
	ldh [rSVBK], a
	pop bc
.next
	dec c
	jr nz, .entry
	ret

ExtraSlotOpen::
; carry if extras slot e (RUN_EXTRA_*) is open at the run's stage: the first extra
; ability from the start, the second charm from stage 2, the second extra ability from
; stage 3; all with the Fortress pact. Preserves de.
	ld a, RUNPACT_FORTRESS
	call CheckRunBoon
	scf
	ret nz
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRunStage)
	ldh [rSVBK], a
	ld a, [wRunStage]
	ld c, a
	pop af
	ldh [rSVBK], a
	ld hl, .Stages
	ld a, e
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	ld a, c
	cp [hl]
	ccf
	ret

.Stages:
	table_width 1
	db 1 ; RUN_EXTRA_ABILITY_1
	db 3 ; RUN_EXTRA_ABILITY_2
	db 2 ; RUN_EXTRA_CHARM
	assert_table_length RUN_EXTRA_LENGTH

INCLUDE "data/items/charms.asm"
