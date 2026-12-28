"""Crystal Mirage's seeded RNG and the run's own rolls (engine/events/mirage_rng.asm,
MirageRollRun in engine/events/mirage_run.asm).

A Python model of the RNG (xorshift32, MirageSeedStream's key mixing, MirageRandomRange,
MirageRandomWeighted) is checked against the game byte for byte, then used to check the
run rolls for many seeds: 8 different boss types, each from its stage's tier, the pact's
stage (2-5) and the Champion (0-5). The model is the reference the generator test
(M2 session 2) builds on.

usage: test_run_rng.py ROM SYM STATE [seeds]   (STATE: an overworld state, as boot.py makes)
"""
import os
import random
import re
import sys

from harness import H
from battle_test import assemble_block, SCRIPT_ORG

RESULTS = []
M = 0xFFFFFFFF
STREAM_RUN = 1
TIERS = ['NORMAL, BUG, GRASS, FLYING, POISON, ELECTRIC', 'WATER, FIRE, ROCK, GROUND, FIGHTING, ICE, FAIRY',
         'PSYCHIC_TYPE, GHOST, DARK, STEEL, DRAGON']
STAGE_TIERS = [0, 0, 0, 1, 1, 1, 2, 2]  # run_shape.asm


def check(name, ok, info=''):
    RESULTS.append((name, ok))
    print(('PASS ' if ok else 'FAIL ') + name + (f'  [{info}]' if info else ''), flush=True)


# ---- the model
class Rng:
    def __init__(self, seed, stream, stage=0, node=0, extra=0):
        self.x = int.from_bytes(bytes(seed), 'little')
        for k in (stream, stage, node, extra):
            self.x ^= k
            if self.x == 0:
                self.x = 1
            self.next()
        for _ in range(3):
            self.next()

    def next(self):
        x = self.x
        x ^= (x << 13) & M
        x ^= x >> 17
        x ^= (x << 5) & M
        self.x = x
        return x >> 24

    def range(self, c):
        m = c - 1
        m |= m >> 1
        m |= m >> 2
        m |= m >> 4
        if c == 1:
            return 0
        while True:
            r = self.next() & m
            if r < c:
                return r

    def weighted(self, weights):
        total = sum(weights)
        if not total:
            return 0
        r = self.range(total)
        for i, w in enumerate(weights):
            if r < w:
                return i
            r -= w


THEMES = {}  # a type's value -> its stage theme, from boss_types.asm (main fills it)


def roll_run(seed, tiers):
    r = Rng(seed, STREAM_RUN)
    types = []
    for stage in range(8):
        tier = tiers[STAGE_TIERS[stage]]
        while True:
            t = tier[r.range(len(tier))]
            if t not in types and not (types and THEMES[t] == THEMES[types[-1]]):
                break
        types.append(t)
    pact = 2 + r.range(4)
    champ = r.range(6)
    return types, pact, champ


def load_tiers():
    """The boss tiers' type values, and THEMES filled from boss_types.asm."""
    tiers = [list(assemble_block(f'\tdb {t}', 0, SCRIPT_ORG)) for t in TIERS]
    pairs = []
    for line in open(os.environ.get('CSE', '/root/mirage') + '/game/data/run/boss_types.asm'):
        p = line.split(';')[0].split()
        if len(p) == 3 and p[0] == 'db' and p[2].startswith('STAGE_THEME_'):
            pairs.append((p[1].rstrip(','), p[2]))
    vals = assemble_block('\tdb ' + ', '.join(f'{a}, {b}' for a, b in pairs), 0, SCRIPT_ORG)
    THEMES.update({vals[i]: vals[i + 1] for i in range(0, len(vals), 2)})
    return tiers


# ---- the game
def callasm(g, code):
    for lab in ('MirageGenerateStage', 'MirageRollRun', 'MirageSeedStream', 'MirageRandomRange', 'MirageRandomWeighted', 'MirageRandom'):
        b, a = g.sym[lab]
        code = code.replace(f'\tfarcall {lab}\n', f'\trst $08\n\tdb {b}\n\tdw {a}\n')
    for lab in ('wStringBuffer1', 'wStringBuffer2', 'ItemThemeWeights'):
        code = code.replace(lab, str(g.sym[lab][1]))
    g.run_script(f'TestScript:\n\tcallasm .code\n\tend\n.code\n{code}\tret\n')
    g.frames(8)
    for _ in range(200):
        if not g.rd('wScriptRunning'):
            break
        g.frames(4)


def game_stream(g, seed, key, n=16, ranges=None):
    g.wr('wRunSeed', list(seed))
    stream, stage, node, extra = key
    draw = '\tfarcall MirageRandom\n'
    code = (f'\tld b, {stream}\n\tld c, {stage}\n\tld d, {node}\n\tld e, {extra}\n\tfarcall MirageSeedStream\n'
            f'\tld hl, wStringBuffer1\n')
    if ranges is None:
        code += f'\tld b, {n}\n.loop\n\tpush hl\n\tpush bc\n{draw}\tpop bc\n\tpop hl\n\tld [hli], a\n\tdec b\n\tjr nz, .loop\n'
        callasm(g, code)
        return g.rd('wStringBuffer1', n)
    g.wr('wStringBuffer2', ranges)  # the ranges, read in turn
    code += (f'\tld de, wStringBuffer2\n\tld b, {len(ranges)}\n.loop\n\tld a, [de]\n\tinc de\n\tld c, a\n'
             '\tpush bc\n\tfarcall MirageRandomRange\n\tpop bc\n\tld [hli], a\n\tdec b\n\tjr nz, .loop\n')
    callasm(g, code)
    return g.rd('wStringBuffer1', len(ranges))


def main():
    ROM, SYM, STATE = sys.argv[1:4]
    NSEEDS = int(sys.argv[4]) if len(sys.argv) > 4 else 300
    g = H(ROM, None, SYM)
    g.load(STATE)
    rnd = random.Random(1)

    # the raw stream
    bad = []
    for i in range(12):
        seed = [rnd.randrange(256) for _ in range(4)] if i else [0, 0, 0, 0]
        key = (rnd.randrange(1, 6), rnd.randrange(10), rnd.randrange(20), rnd.randrange(256)) if i else (0, 0, 0, 0)
        got = list(game_stream(g, seed, key))
        r = Rng(seed, *key)
        want = [r.next() for _ in range(16)]
        if got != want:
            bad.append((seed, key, got[:4], want[:4]))
    check('MirageRandom matches the xorshift32 model (12 keys x 16 bytes, an all-zero seed too)', not bad, bad[:2])

    # ranges
    ranges = [1, 2, 3, 5, 6, 7, 8, 13, 100, 101, 128, 200, 255]
    seed = [9, 8, 7, 6]
    got = list(game_stream(g, seed, (2, 3, 4, 5), ranges=ranges))
    r = Rng(seed, 2, 3, 4, 5)
    want = [r.range(c) for c in ranges]
    check('MirageRandomRange matches the model', got == want, (got, want))

    # weighted (ItemThemeWeights' first band) through the model, many rolls
    band = re.search(r'item_band\s+([\d,\s]+);', open(os.environ.get('CSE', '/root/mirage') + '/game/data/run/run_shape.asm').read()).group(1)
    w = [int(x) for x in band.split(',')]
    g.wr('wRunSeed', [1, 2, 3, 4])
    code = ('\tld b, 2\n\tld c, 1\n\tld de, 0\n\tfarcall MirageSeedStream\n\tld hl, wStringBuffer1\n\tld b, 30\n'
            '.loop\n\tpush hl\n\tpush bc\n\tld hl, ItemThemeWeights\n\tld c, NUM_ITEM_THEMES\n'
            '\tfarcall MirageRandomWeighted\n\tpop bc\n\tpop hl\n\tld [hli], a\n\tdec b\n\tjr nz, .loop\n')
    callasm(g, code)
    got = list(g.rd('wStringBuffer1', 30))
    r = Rng([1, 2, 3, 4], 2, 1)
    want = [r.weighted(w) for _ in range(30)]
    check('MirageRandomWeighted matches the model (ItemThemeWeights, 30 rolls)', got == want, (got, want))

    # the run rolls
    tiers = load_tiers()
    mism = []
    for i in range(8):
        seed = [rnd.randrange(256) for _ in range(4)]
        g.wr('wRunSeed', seed)
        callasm(g, '\tfarcall MirageRollRun\n')
        got = (list(g.rd('wRunBossTypes', 8)), g.rd('wRunPactStage'), g.rd('wRunChampion'))
        if got != roll_run(seed, tiers):
            mism.append((seed, got, roll_run(seed, tiers)))
    check('MirageRollRun matches the model (8 seeds)', not mism, mism[:1])

    ok, pacts, champs, firsts = True, set(), set(), {}
    info = ''
    for s in range(NSEEDS):
        seed = list(s.to_bytes(4, 'little')) if s % 2 else [rnd.randrange(256) for _ in range(4)]
        types, pact, champ = roll_run(seed, tiers)
        good = (len(set(types)) == 8 and all(t in tiers[STAGE_TIERS[i]] for i, t in enumerate(types))
                and all(THEMES[a] != THEMES[b] for a, b in zip(types, types[1:]))
                and 2 <= pact <= 5 and 0 <= champ < 6)
        if not good and ok:
            ok, info = False, (seed, types, pact, champ)
        pacts.add(pact)
        champs.add(champ)
        firsts[types[0]] = firsts.get(types[0], 0) + 1
    check(f'{NSEEDS} seeds: 8 different boss types, each from its tier, no theme twice in a row; pact 2-5; Champion 0-5', ok, info)
    check('every pact stage and Champion comes up', pacts == {2, 3, 4, 5} and champs == set(range(6)), (pacts, champs))
    check('every early type comes up as stage 1', len(firsts) == 6, firsts)
    r1, r2 = roll_run([5, 5, 5, 5], tiers), roll_run([5, 5, 5, 5], tiers)
    check('the same seed gives the same rolls; seed 1 vs 2 differ',
          r1 == r2 and roll_run([1, 0, 0, 0], tiers) != roll_run([2, 0, 0, 0], tiers))

    bad = [n for n, ok in RESULTS if not ok]
    print(f'{len(RESULTS) - len(bad)}/{len(RESULTS)} passed')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
