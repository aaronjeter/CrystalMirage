; Crystal Mirage's seeded RNG: an xorshift32 keyed by the run seed and a stream key,
; used for the run's generation and offers only (the game's Random is left alone).
; Every roll here is rebuilt from wRunSeed, so a reload gives the same run.

MACRO _mrng_shl5_xor
; \1 ^= (\2 << 5 | \3 >> 3): the high byte of the pair \2:\3 shifted left 5
	ld a, \3
	swap a
	rlca
	and %00011111
	ld l, a
	ld a, \2
	swap a
	rlca
	and %11100000
	or l
	xor \1
	ld \1, a
ENDM

MirageRandom::
; Returns the seeded RNG's next byte in a. Keeps bc, de and hl.
	push hl
	push de
	push bc
	ldh a, [rSVBK]
	push af
	ld a, BANK(wMirageRNG)
	ldh [rSVBK], a
	call _MirageRNG_Step
	ld b, a
	pop af
	ldh [rSVBK], a
	ld a, b
	pop bc
	pop de
	pop hl
	ret

_MirageRNG_Step:
; One xorshift32 step on wMirageRNG (WRAM bank 2 switched in); a = the new top byte.
; The state x is b:c:d:e (b the top byte).
	ld hl, wMirageRNG
	ld e, [hl]
	inc hl
	ld d, [hl]
	inc hl
	ld c, [hl]
	inc hl
	ld b, [hl]
; x ^= x << 13 (a byte up, then 5 bits)
	_mrng_shl5_xor b, c, d
	_mrng_shl5_xor c, d, e
	ld a, e
	swap a
	rlca
	and %11100000
	xor d
	ld d, a
; x ^= x >> 17 (two bytes down, then 1 bit)
	ld a, c
	srl a
	ld l, a
	ld a, b
	rrca
	and %10000000
	or l
	xor e
	ld e, a
	ld a, b
	srl a
	xor d
	ld d, a
; x ^= x << 5
	_mrng_shl5_xor b, b, c
	_mrng_shl5_xor c, c, d
	_mrng_shl5_xor d, d, e
	ld a, e
	swap a
	rlca
	and %11100000
	xor e
	ld e, a
; store
	ld hl, wMirageRNG
	ld a, e
	ld [hli], a
	ld a, d
	ld [hli], a
	ld a, c
	ld [hli], a
	ld a, b
	ld [hl], a
	ret

MirageSeedStream::
; Seeds the RNG for one stream: b = stream (RUN_STREAM_*), c = stage, d = node, e = extra
; (an attempt or a reroll count). The state starts as wRunSeed; each key byte is mixed
; in (xored into the low byte, then a step), then three more steps.
	ldh a, [rSVBK]
	push af
	push de
	push bc
	ld a, BANK(wRunSeed)
	ldh [rSVBK], a
	ld hl, wRunSeed
	ld e, [hl]
	inc hl
	ld d, [hl]
	inc hl
	ld c, [hl]
	inc hl
	ld b, [hl]
	ld a, BANK(wMirageRNG)
	ldh [rSVBK], a
	ld hl, wMirageRNG
	ld a, e
	ld [hli], a
	ld a, d
	ld [hli], a
	ld a, c
	ld [hli], a
	ld [hl], b
	pop bc
	ld a, b
	call .Mix
	ld a, c
	call .Mix
	pop de
	ld a, d
	call .Mix
	ld a, e
	call .Mix
	push de
	call _MirageRNG_Step
	call _MirageRNG_Step
	call _MirageRNG_Step
	pop de
	pop af
	ldh [rSVBK], a
	ret

.Mix:
; xors a into the state's low byte (an all-zero state becomes 1), then steps.
	push bc
	push de
	ld hl, wMirageRNG
	xor [hl]
	ld [hli], a
	or [hl]
	inc hl
	or [hl]
	inc hl
	or [hl]
	jr nz, .not_zero
	ld a, 1
	ld [wMirageRNG], a
.not_zero
	call _MirageRNG_Step
	pop de
	pop bc
	ret

MirageRandomRange::
; Returns a = 0 to c - 1 (c > 0), from the seeded RNG: rolls under the smallest
; all-ones mask that covers c - 1 until the roll is below c. Keeps bc, de and hl.
	push bc
	ld a, c
	dec a
	ld b, a
	or a
	jr z, .done ; c = 1
; b = c - 1 with every bit below its top bit set
	ld a, b
	srl a
	or b
	ld b, a
	srl a
	srl a
	or b
	ld b, a
	swap a
	and $0f
	or b
	ld b, a
.roll
	call MirageRandom
	and b
	cp c
	jr nc, .roll
.done
	pop bc
	ret

MirageRandomWeighted::
; Returns a = an index 0 to c - 1 into the c weights at hl, chosen by weight (their
; total at most 255; a 0 total returns 0). Keeps bc, de and hl.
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
	call MirageRandomRange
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
