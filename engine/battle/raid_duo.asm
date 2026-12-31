; Raids against two bosses at once (wRaidDuo isn't 0). They're OT party mons 0 and 1, in
; BATTLER_SLOT_E1 and E2, and E3 stays empty; neither can call an ally. Each has its own
; record, bars, actions, guard and turn flags: the wBoss* variables and wRaidFlags are those
; of the boss that is loaded, and the other one's wait in wRaidOtherBoss (RaidDuoLoaded
; exchanges them), so the rest of the boss code handles one boss as always.
; Once either has two actions or more, the two share one extra action a turn, in turns. When
; one is down for good, the other's record gives it one more phase (BOSS_DUO in its flags),
; and it has all of its own actions. The battle is won when both are down.
; To start one: SetRaidPartner, then the first boss as for any raid.

SetRaidPartner::
; The next raid has a second boss: species b (an ID) at level c, with the boss record e.
	ld hl, wWildDoublePartner
	ld a, b
	call SetWildDoubleByte
	inc hl
	ld a, c
	call SetWildDoubleByte
	inc hl
	xor a ; not a map object
	call SetWildDoubleByte
	ld hl, wRaidPartnerBoss
	ld a, e
	jmp SetWildDoubleByte

RaidDuoStart::
; InitWildDouble, a raid's first boss made: carry if it has a partner (wRaidPartnerBoss, used
; up here). Then the first boss's state waits, and the wBoss* variables are the partner's.
; Preserves bc.
	ld hl, wRaidPartnerBoss
	call GetWildDoubleByte
	and a
	ret z
	ld e, a
	xor a
	call SetWildDoubleByte
	ld a, 1 << RAID_DUO_F
	ld [wRaidDuo], a
	push bc
	push de
	call RaidDuoExchange
	pop de
	ld a, e
	ld [wBossID], a
	xor a
	ld [wBossBreakMove], a
	ld [wBossBreakMove + 1], a
	inc a
	ld [wBossActions], a
	ld a, BOSS_NO_GUARD
	ld [wBossGuard], a
	ld a, RAID_BATTLE
	ld [wRaidFlags], a
	farcall BossSetBars
	pop bc
	scf
	ret

RaidHasPartner::
; nz if this battle is a raid with two bosses, or is about to be.
	ld a, [wRaidDuo]
	and a
	ret nz
	ld hl, wRaidPartnerBoss
	call GetWildDoubleByte
	and a
	ret

RaidDuoLoaded::
; BattlerSlotCopy (c: its flags): the wBoss* variables follow the enemy battler that was just
; loaded in its own side's area.
	ld a, [wRaidDuo]
	and a
	ret z
	ld a, c
	and 1 << 7 | 1 << 5 | 1 << 4
	cp 1 << 7 | 1 << 4
	ret nz
	ld a, [wCurOTMon]
	cp 2
	ret nc
	assert RAID_DUO_SECOND_F == 1
	add a
	ld b, a
	ld a, [wRaidDuo]
	xor b
	bit RAID_DUO_SECOND_F, a
	ret z
	; fallthrough

RaidDuoExchange::
; Exchange the loaded boss's state with the other one's. What's true of the whole battle stays
; as it is in wRaidFlags.
	ld hl, wRaidDuo
	ld a, [hl]
	xor 1 << RAID_DUO_SECOND_F
	ld [hl], a
	ld a, [wRaidFlags]
	and RAID_WHOLE_BATTLE
	push af
	ldh a, [rSVBK]
	push af
	ld a, BANK(wRaidOtherBoss)
	ldh [rSVBK], a
	ld hl, .State
	ld de, wRaidOtherBoss
.loop
	ld a, [hli]
	ld c, a
	ld a, [hli]
	ld b, a
	or c
	jr z, .done
	push hl
	ld h, b
	ld l, c
	ld b, [hl]
	ld a, [de]
	ld [hl], a
	ld a, b
	ld [de], a
	inc de
	pop hl
	jr .loop
.done
	pop af
	ldh [rSVBK], a
	pop bc ; b = the whole battle's flags
	ld hl, wRaidFlags
	ld a, [hl]
	and ~RAID_WHOLE_BATTLE & $ff
	or b
	ld [hl], a
	ret

.State:
	dw wBossID
	dw wBossBarsLeft
	dw wBossBarsTotal
	dw wBossActions
	dw wBossGuard
	dw wBossBreakMove
	dw wBossBreakMove + 1
	dw wRaidFlags
	dw 0
	assert BANK(wBossID) == 0 && BANK(wRaidFlags) == 0

RaidOtherState:
; a = byte hl (wRaidOther*) of the boss that isn't loaded. Preserves bc, de and hl.
	jmp GetWildDoubleByte ; (the same WRAM bank)
	assert BANK(wRaidOtherBoss) == BANK("Wild Double RAM")

RaidDuoSlotState::
; What the panel of the boss in slot a shows, whichever of the two is loaded: b = extra bars
; left, c = in all, d = the percentage of damage it takes, e = its actions a turn (1 while the
; other one is out: their extra one is shared), and nz if it lost a bar this turn.
	push hl
	sub BATTLER_SLOT_E1
	assert RAID_DUO_SECOND_F == 1
	add a
	ld b, a
	ld a, [wRaidDuo]
	xor b
	bit RAID_DUO_SECOND_F, a
	jr nz, .stored
	ld hl, wBossBarsLeft
	ld a, [hl]
	ld b, a
	ld a, [wBossBarsTotal]
	ld c, a
	ld a, [wBossGuard]
	ld d, a
	call RaidBossActions
	ld e, a
	ld a, [wRaidFlags]
	jr .got_state
.stored
	ld hl, wRaidOtherBarsLeft
	call RaidOtherState
	ld b, a
	inc hl
	call RaidOtherState ; wRaidOtherBarsTotal
	ld c, a
	inc hl
	call RaidOtherState ; wRaidOtherActions
	ld e, a
	inc hl
	call RaidOtherState ; wRaidOtherGuard
	ld d, a
	ld hl, wRaidOtherFlags
	call RaidOtherState
.got_state
	ld h, a
	ld a, [wEmptyBattlerSlots]
	and 1 << BATTLER_SLOT_E1 | 1 << BATTLER_SLOT_E2
	jr nz, .alone
	ld e, 1
.alone
	bit RAID_BAR_LOST_F, h
	pop hl
	ret

RaidLoadedSlot:
; a = the slot of the raid boss that is loaded (the only one's in a raid with one). Preserves
; bc, de and hl.
	ld a, [wRaidDuo]
	and a
	ld a, RAID_BOSS_SLOT
	ret z
	ld a, [wRaidDuo]
	bit RAID_DUO_SECOND_F, a
	ld a, BATTLER_SLOT_E1
	ret z
	inc a ; BATTLER_SLOT_E2
	ret

RaidExtraSlot:
; a = the slot of the raid boss that has this turn's extra actions. Preserves bc, de and hl.
	ld a, [wRaidDuo]
	and a
	ld a, RAID_BOSS_SLOT
	ret z
	ld a, [wRaidDuo]
	bit RAID_DUO_EXTRA_SECOND_F, a
	ld a, BATTLER_SLOT_E1
	ret z
	inc a ; BATTLER_SLOT_E2
	ret

RaidDuoExtra:
; RaidExtraAction, for the empty slot c: choose the boss whose extra action takes its place and
; load it; d = which extra action it is. Carry if there's none. Preserves bc and hl.
	bit BATTLER_SLOT_ENEMY_F, c
	scf
	ret z ; (slot 3 isn't used)
	push hl
	push bc
	ld d, 1
	ld hl, wRaidDuo
	ld a, [wEmptyBattlerSlots]
	bit BATTLER_SLOT_E1, a
	jr nz, .second_alone
	bit BATTLER_SLOT_E2, a
	jr nz, .first_alone
; both are out: one extra action if either has more than one, the other boss's than last time
	ld a, [wBossActions]
	cp 2
	jr nc, .shared
	push hl
	ld hl, wRaidOtherActions
	call RaidOtherState
	pop hl
	cp 2
	jr c, .none
.shared
	ld a, [hl]
	xor 1 << RAID_DUO_EXTRA_SECOND_F
	ld [hl], a
	call .Load
	jr .yes

.second_alone
	set RAID_DUO_EXTRA_SECOND_F, [hl]
	jr .alone
.first_alone
	res RAID_DUO_EXTRA_SECOND_F, [hl]
.alone
	ld a, c
	cp BATTLER_SLOT_E3
	jr nz, .got_extra
	inc d ; the fallen one's slot has the first
.got_extra
	call .Load
	call RaidBossActions
	dec a
	cp d
	jr c, .none
.yes
	and a
	jr .done
.none
	scf
.done
	pop bc
	pop hl
	ret

.Load:
	push de
	call RaidExtraSlot
	farcall SwapInBattlerSlot
	pop de
	ret

RaidTurnStart::
; A new turn, slot c's battler loaded: what lasts a turn is over in a boss's flags.
	bit BATTLER_SLOT_ENEMY_F, c
	ret z
	ld hl, wRaidFlags
	ld a, [hl]
	and RAID_BATTLE | RAID_CAN_LOSE
	ld [hl], a
	ret

RaidDuoDefeated::
; z if both bosses are down (the slot of the one that just fainted is marked empty). If one is
; left, its last phase comes when the action is over (RaidDuoAlone).
	ld a, [wEmptyBattlerSlots]
	cpl
	and 1 << BATTLER_SLOT_E1 | 1 << BATTLER_SLOT_E2
	ret z
	ld hl, wRaidDuo
	set RAID_DUO_FELL_F, [hl]
	ret

RaidDuoAlone:
; RaidBreakAttack: the other boss just went down for good: the one left starts its last phase.
; Not while it's at 0 HP itself (its faint or its next bar comes first).
	ld hl, wRaidDuo
	bit RAID_DUO_FELL_F, [hl]
	ret z
	ld a, [wEmptyBattlerSlots]
	bit BATTLER_SLOT_E1, a
	ld a, BATTLER_SLOT_E1
	jr z, .got_slot
	inc a ; BATTLER_SLOT_E2
.got_slot
	farcall SwapInBattlerSlot
	ld hl, wEnemyMonHP
	ld a, [hli]
	or [hl]
	ret z
	ld hl, wRaidDuo
	res RAID_DUO_FELL_F, [hl]
	farjp BossAlonePhase

BossAuras::
; WildBossDoublesSetup: the aura of the wild boss loaded, or of each of a raid's two.
	ld a, [wRaidDuo]
	and a
	jr z, .one
	ld a, BATTLER_SLOT_E1
	farcall SwapInBattlerSlot
	farcall BossAura
	ld a, BATTLER_SLOT_E2
	farcall SwapInBattlerSlot
.one
	farjp BossAura
