CheckBoon::
; LBC's boons (BOON_*) are never equipped in Crystal Mirage, which has the run's own
; (CheckRunBoon): z. Preserves bc, de, hl.
	xor a
	ret

CheckRunBoon::
; nz if the run has boon a (RUNBOON_*: a bit of wRunBoons). Preserves bc, de, hl.
	push hl
	push bc
	ld c, a
	srl a
	srl a
	srl a
	add LOW(wRunBoons)
	ld l, a
	adc HIGH(wRunBoons)
	sub l
	ld h, a
	ld a, BANK(wRunBoons)
	call GetFarWRAMByte
	ld b, a
	ld a, c
	and 7
	ld c, a
	inc c
	ld a, b
.shift
	rrca
	dec c
	jr nz, .shift
	ld a, 0
	adc a
	pop bc
	pop hl
	ret
