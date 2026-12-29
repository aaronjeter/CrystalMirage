"""Crystal Mirage's stage map generator (engine/events/mirage_gen.asm).

gen_stage() is a Python copy of the generator, step for step in the same order (the same
RNG draws), so the game's maps can be checked byte for byte. The test:
  - the game against the model, and the game against itself (a stage rebuilt twice),
    for SAMPLE seeds x 9 stages;
  - every rule (roguelike-m2.md §3) on the game's maps and on the model's for
    SEEDS seeds x 9 stages: the shape, the edges (reachable, 1-2 out, neighbouring lanes,
    no crossings), stage 1's Pokemon pick and wild columns, one
    Center per lane, an item pick on every route, the side nodes, one pact per run in
    its stage, the Champion's stage;
  - and prints the node mix.

usage: test_run_gen.py ROM SYM STATE [SEEDS [SAMPLE]]
"""
import os
import random
import re
import sys
from collections import Counter

from harness import H
from test_run_rng import Rng, roll_run, load_tiers, callasm

STREAM_MAP = 2
COLUMNS = 7  # STAGE_COLUMNS: the columns of stops, then the boss
STOPS, LAST = COLUMNS - 1, COLUMNS - 2  # the columns of stops, the last of them
NODES, STOP_NODES, BOSS_NODE = COLUMNS * 4, STOPS * 4, STOPS * 4 + 1
NONE, WILD, TRAINER, ITEM, EVENT, CENTER, WILD_BOSS, BOSS, PACT, PICK = range(10)
TYPE_NAMES = ['-', 'Wild', 'Trainer', 'Item', 'Event', 'Center', 'WildBoss', 'Boss', 'Pact', 'Pick']
ITEM_THEMES = ['Recovery', 'Evolution', 'Power', 'Utility', 'Moves', 'Charm', 'Ability', 'Trickster']
def load_event_weights():
    """MirageEventWeights (game/data/run/events.asm): tutor, egg, gamble, trial, rest."""
    src = open(os.environ.get('CSE', '/root/mirage') + '/game/data/run/events.asm').read()
    return [int(n) for n in re.findall(r'^\tdb (\d+) ; EVENTKIND_', src, re.M)]


EVENT_WEIGHTS = load_event_weights()
EVENT_NAMES = ['Tutor', 'Egg', 'Gamble', 'Trial', 'Rest']
PAIR_ODDS = 12  # TRAINER_PAIR_ODDS
SLOTS = {1: [1], 2: [0, 2], 3: [0, 1, 2]}
RESULTS = []


def start_level():
    src = open(os.environ.get('CSE', '/root/mirage') + '/game/constants/run_constants.asm', encoding='latin1').read()
    return int(re.search(r'RUN_START_LEVEL EQU (\d+)', src).group(1))


def check(name, ok, info=''):
    RESULTS.append((name, ok))
    print(('PASS ' if ok else 'FAIL ') + name + (f'  [{info}]' if info else ''), flush=True)


def load_shape():
    """run_shape.asm's rows and item bands, read from the file."""
    src = open(os.environ.get('CSE', '/root/mirage') + '/game/data/run/run_shape.asm').read()
    bands = {'BAND_EARLY': 0, 'BAND_MID': 1, 'BAND_LATE': 2}
    rows, items = [], []
    for line in src.split('\n'):
        line = line.split(';')[0].strip()
        m = re.match(r'run_stage\s+(.*)', line)
        if m:
            v = [x.strip() for x in m.group(1).split(',')]
            rows.append(dict(level=start_level() if v[0] == 'RUN_START_LEVEL' else int(v[0]), lmin=int(v[1]), lmax=int(v[2]), weights=[int(x) for x in v[3:8]],
                             band=bands[v[8]], smin=int(v[11]), smax=int(v[12])))
        m = re.match(r'item_band\s+(.*)', line)
        if m:
            items.append([int(x) for x in m.group(1).split(',')])
    return rows, items


# ---- the model
def gen_stage(seed, stage, rows, bands, pact_stage, trace=None):
    r = Rng(seed, STREAM_MAP, stage)
    mark = (lambda: trace.append(r.x)) if trace is not None else (lambda: None)
    nodes, edges = [0] * NODES, [0] * NODES
    row = rows[stage - 1]
    if row['lmax'] == 0:
        nodes[LAST * 4 + 1], edges[LAST * 4 + 1], nodes[BOSS_NODE] = CENTER << 4, 2, BOSS << 4
        return nodes, edges

    def param(t):
        if t == ITEM:
            return r.weighted(list(bands[row['band']]))
        if t == EVENT:
            return r.weighted(EVENT_WEIGHTS)
        if t == TRAINER:  # a pair (1: a charm after it, 2: an ability) twice in PAIR_ODDS
            k = r.range(PAIR_ODDS)
            return k + 1 if k < 2 else 0
        return 0

    def node(t):
        return t << 4 | param(t)

    def lanes(c):
        return [s for s in range(3) if nodes[c * 4 + s]]

    def bits(m):
        return [b for b in range(8) if m >> b & 1]

    for c in range(STOPS):
        n = row['lmin'] + r.range(row['lmax'] - row['lmin'] + 1)
        for s in SLOTS[n]:
            nodes[c * 4 + s] = node(1 + r.weighted(row['weights']))
    mark()
    for c in range(LAST):
        S, T = lanes(c), lanes(c + 1)
        for s in S:
            cand = [t for t in T if abs(t - s) <= 1]
            p = s if s in T else cand[r.range(len(cand))]
            e = 1 << p
            if r.range(2):
                others = [t for t in cand if t != p]
                if others:
                    e |= 1 << others[r.range(len(others))]
            edges[c * 4 + s] = e
        for a, b in zip(S, S[1:]):
            while max(bits(edges[c * 4 + a])) > min(bits(edges[c * 4 + b])):
                if len(bits(edges[c * 4 + a])) == 2:
                    edges[c * 4 + a] &= ~(1 << max(bits(edges[c * 4 + a])))
                else:
                    edges[c * 4 + b] &= ~(1 << min(bits(edges[c * 4 + b])))
        for t in T:
            if not any(edges[c * 4 + s] >> t & 1 for s in range(4)):
                src = [s for s in S if abs(s - t) <= 1]
                edges[c * 4 + src[r.range(len(src))]] |= 1 << t
    for s in lanes(LAST):
        edges[LAST * 4 + s] = 2
    mark()
    if stage == pact_stage:
        c = 1 + r.range(STOPS - 2)
        P = lanes(c)
        nodes[c * 4 + P[r.range(len(P))]] = PACT << 4
    if stage == 1:
        for i in range(8):
            if nodes[i]:
                nodes[i] = (PICK if i < 4 else WILD) << 4
    if row['smax']:
        k = row['smin'] + r.range(row['smax'] - row['smin'] + 1)
        cols = [1 + r.range(STOPS - 1)]
        if k == 2:
            others = [x for x in range(1, STOPS) if x != cols[0]]
            cols.append(others[r.range(len(others))])
        for c in cols:
            nodes[c * 4 + 3] = WILD_BOSS << 4
            edges[c * 4 + 3] = 2 if c == LAST else 1 << max(lanes(c + 1))
            edges[(c - 1) * 4 + max(lanes(c - 1))] |= 8
    mark()
    for s in range(3):
        kept = False
        for c in range(LAST, -1, -1):
            i = c * 4 + s
            if nodes[i] >> 4 == CENTER:
                if kept:
                    nodes[i] = node(ITEM)
                kept = True
    while True:
        free, bad = item_free(nodes, edges)
        if not any(bad):
            break
        elig = [i for i in range(STOP_NODES) if bad[i] and nodes[i] >> 4 not in (CENTER, PACT, WILD_BOSS)
                and not (stage == 1 and i < 8)]
        if not elig:
            elig = [i for i in range(LAST * 4) if bad[i] and nodes[i] >> 4 == CENTER]
        k = r.range(len(elig))  # before the param, as the game draws them
        nodes[elig[k]] = node(ITEM)
    nodes[BOSS_NODE] = BOSS << 4
    return nodes, edges


def item_free(nodes, edges):
    free = [False] * STOP_NODES
    for c in range(STOPS):
        for s in range(4):
            i = c * 4 + s
            if not nodes[i] or nodes[i] >> 4 == ITEM:
                continue
            free[i] = c == 0 or any(free[(c - 1) * 4 + p] and edges[(c - 1) * 4 + p] >> s & 1 for p in range(4))
    bad = [False] * STOP_NODES
    for c in range(LAST, -1, -1):
        for s in range(4):
            i = c * 4 + s
            if free[i]:
                bad[i] = c == LAST or any(bad[(c + 1) * 4 + t] and edges[i] >> t & 1 for t in range(4))
    return free, bad


# ---- the rules
def routes(nodes, edges):
    """Every route: the node indexes from column 0 to the boss."""
    out = []

    def walk(i, path):
        c = i // 4
        if c == STOPS:
            out.append(path)
            return
        for t in range(4):
            if edges[i] >> t & 1:
                walk((c + 1) * 4 + t, path + [(c + 1) * 4 + t])
    for s in range(4):
        if nodes[s]:
            walk(s, [s])
    return out


def rule_errors(nodes, edges, stage, row):
    err = []
    typ = [n >> 4 for n in nodes]
    if nodes[BOSS_NODE] != BOSS << 4:
        err.append('no boss')
    if row['lmax'] == 0:
        if [i for i in range(NODES) if nodes[i]] != [LAST * 4 + 1, BOSS_NODE] or typ[LAST * 4 + 1] != CENTER \
                or edges[LAST * 4 + 1] != 2:
            err.append('Champion stage shape')
        return err
    for c in range(STOPS):
        ls = [s for s in range(3) if nodes[c * 4 + s]]
        if ls not in ([0, 2], [0, 1, 2]) or not row['lmin'] <= len(ls) <= row['lmax']:
            err.append(f'column {c} lanes {ls}')
        if c == 0 and nodes[3]:
            err.append('a side node in column 0')
    sides = [c for c in range(1, STOPS) if nodes[c * 4 + 3]]
    if not row['smin'] <= len(sides) <= row['smax'] or any(typ[c * 4 + 3] != WILD_BOSS for c in sides):
        err.append(f'side nodes {sides}')
    for c in range(STOPS):
        for s in range(4):
            i = c * 4 + s
            if not nodes[i]:
                if edges[i]:
                    err.append(f'edges from no node {i}')
                continue
            e = edges[i]
            tgt = [t for t in range(4) if e >> t & 1]
            if c == LAST:
                if e != 2:
                    err.append(f'last column node {i} not to the boss')
                continue
            lane_t = [t for t in tgt if t < 3]
            if s < 3 and not 1 <= len(lane_t) <= 2:
                err.append(f'node {i} has {len(lane_t)} lane links')
            if s == 3 and len(tgt) != 1:
                err.append(f'side {i} links {tgt}')
            for t in tgt:
                j = (c + 1) * 4 + t
                if not nodes[j]:
                    err.append(f'{i} links to no node {j}')
                if s < 3 and t < 3 and abs(t - s) > 1:
                    err.append(f'{i} -> {j} skips a lane')
            if 3 in tgt and not (s < 3 and s == max(x for x in range(3) if nodes[c * 4 + x])):
                err.append(f'{i} links to the side node but isn\'t the bottom lane')
        # no crossings between lane nodes
        ls = [s for s in range(3) if nodes[c * 4 + s]]
        if c < LAST:
            for a, b in zip(ls, ls[1:]):
                ta = [t for t in range(3) if edges[c * 4 + a] >> t & 1]
                tb = [t for t in range(3) if edges[c * 4 + b] >> t & 1]
                if ta and tb and max(ta) > min(tb):
                    err.append(f'column {c}: {a} and {b} cross')
    for c in range(1, STOPS):
        for s in range(4):
            i = c * 4 + s
            if nodes[i] and not any(edges[(c - 1) * 4 + p] >> s & 1 for p in range(4)):
                err.append(f'node {i} unreachable')
    if stage == 1 and any(typ[i] != (PICK if i < 4 else WILD) for i in range(8) if nodes[i]):
        err.append("stage 1's first column not all Pokemon picks, or its second not all wild")
    for s in range(3):
        if sum(typ[c * 4 + s] == CENTER for c in range(STOPS)) > 1:
            err.append(f'lane {s} has two Centers')
    rs = routes(nodes, edges)
    if not rs:
        err.append('no routes')
    for rt in rs:
        if not any(typ[i] == ITEM for i in rt):
            err.append(f'route {rt} has no item pick')
            break
    for i in range(NODES):
        t, p = typ[i], nodes[i] & 15
        if t == ITEM and p >= 8:
            err.append(f'item param {p} at {i}')
        if t == EVENT and p >= len(EVENT_WEIGHTS):
            err.append(f'event param {p} at {i}')
        if t == TRAINER and p > 2:
            err.append(f'trainer param {p} at {i}')
        if t not in (ITEM, EVENT, TRAINER) and p:
            err.append(f'param {p} on type {t}')
    return err


def show(nodes, edges):
    def name(n):
        t, p = n >> 4, n & 15
        if t == ITEM:
            return 'I:' + ITEM_THEMES[p][:5]
        if t == EVENT:
            return 'E:' + EVENT_NAMES[p][:5]
        return TYPE_NAMES[t][:7] if n else '.'
    lines = []
    for s in range(4):
        cells = []
        for c in range(COLUMNS):
            i = c * 4 + s
            e = edges[i]
            arrow = ''.join('^-v'[t - s + 1] if t < 3 and abs(t - s) <= 1 else 's' for t in range(4) if e >> t & 1) if c < STOPS else ''
            cells.append(f'{name(nodes[i]):<8}{arrow:<3}')
        lines.append('    ' + ' '.join(cells))
    return '\n'.join(lines)


def main():
    rom, sym, state = sys.argv[1:4]
    nseeds = int(sys.argv[4]) if len(sys.argv) > 4 else 2000
    nsample = int(sys.argv[5]) if len(sys.argv) > 5 else 60
    rows, bands = load_shape()
    g = H(rom, None, sym)
    g.load(state)
    tiers = load_tiers()
    rnd = random.Random(7)

    # the game: against the model, against itself, and the rules
    mism, unstable, game_err, pacts_bad = [], [], [], []
    frames = []
    for k in range(nsample):
        seed = [rnd.randrange(256) for _ in range(4)]
        g.wr('wRunSeed', seed)
        pact_stage = roll_run(seed, tiers)[1]
        pacts = []
        for stage in range(1, 10):
            f0 = g.frames_run if hasattr(g, 'frames_run') else 0
            callasm(g, f'\tld a, {stage}\n\tfarcall MirageGenerateStage\n')
            got = (list(g.rd('wStageNodes', NODES)), list(g.rd('wStageEdges', NODES)))
            want = gen_stage(seed, stage, rows, bands, pact_stage)
            if got != want and len(mism) < 3:
                mism.append((seed, stage, '\n' + show(*got) + '\n  model:\n' + show(*want)))
            callasm(g, f'\tld a, {stage}\n\tfarcall MirageGenerateStage\n')
            if (list(g.rd('wStageNodes', NODES)), list(g.rd('wStageEdges', NODES))) != got:
                unstable.append((seed, stage))
            e = rule_errors(*got, stage, rows[stage - 1])
            if e and len(game_err) < 3:
                game_err.append((seed, stage, e[:3], '\n' + show(*got)))
            pacts += [stage for n in got[0] if n >> 4 == PACT]
        if pacts != [pact_stage]:
            pacts_bad.append((seed, pacts, pact_stage))
    check(f'the game matches the model ({nsample} seeds x 9 stages)', not mism, mism[:1])
    check('a stage rebuilt twice is byte for byte the same', not unstable, unstable[:3])
    check('the game\'s maps keep every rule', not game_err, game_err[:1])
    check('the game: exactly one pact per run, in its stage', not pacts_bad, pacts_bad[:3])

    # the model, many seeds
    errs, pact_err = [], []
    mix, themes, events, items_per, sides = Counter(), Counter(), Counter(), Counter(), Counter()
    route_fights, stage_least, stage1_fights = Counter(), Counter(), Counter()
    for k in range(nseeds):
        seed = list(k.to_bytes(4, 'little')) if k % 2 else [rnd.randrange(256) for _ in range(4)]
        pact_stage = roll_run(seed, tiers)[1]
        pacts = []
        for stage in range(1, 10):
            nodes, edges = gen_stage(seed, stage, rows, bands, pact_stage)
            e = rule_errors(nodes, edges, stage, rows[stage - 1])
            if e and len(errs) < 3:
                errs.append((seed, stage, e[:3], '\n' + show(nodes, edges)))
            pacts += [stage for n in nodes if n >> 4 == PACT]
            if stage < 9:
                for n in nodes[:STOP_NODES]:
                    if n:
                        mix['Pair' if n >> 4 == TRAINER and n & 15 else TYPE_NAMES[n >> 4]] += 1
                        if n >> 4 == ITEM:
                            themes[ITEM_THEMES[n & 15]] += 1
                        if n >> 4 == EVENT:
                            events[EVENT_NAMES[n & 15]] += 1
                items_per[sum(n >> 4 == ITEM for n in nodes)] += 1
                sides[sum(1 for c in range(1, STOPS) if nodes[c * 4 + 3])] += 1
                fights = [sum(nodes[i] >> 4 == TRAINER for i in rt) for rt in routes(nodes, edges)]
                route_fights.update(fights)
                stage_least[min(fights)] += 1
                if stage == 1:
                    stage1_fights.update(fights)
        if pacts != [pact_stage]:
            pact_err.append((seed, pacts, pact_stage))
    check(f'the model\'s maps keep every rule ({nseeds} seeds x 9 stages)', not errs, errs[:1])
    check('the model: exactly one pact per run, in its stage', not pact_err, pact_err[:3])

    total = sum(mix.values())
    print('node mix (stages 1-8):', ', '.join(f'{k} {100 * v / total:.0f}%' for k, v in mix.most_common()))
    print('item themes:', ', '.join(f'{k} {v}' for k, v in themes.most_common()))
    print('events:', dict(events))
    print('item picks per stage:', dict(sorted(items_per.items())))
    print('side nodes per stage:', dict(sorted(sides.items())))
    n = sum(route_fights.values())
    print(f'trainer nodes on a route (stages 1-8): fewest {min(route_fights)}, average '
          f'{sum(k * v for k, v in route_fights.items()) / n:.2f}, most {max(route_fights)}; '
          + ', '.join(f'{k}: {100 * v / n:.0f}%' for k, v in sorted(route_fights.items())))
    n1 = sum(stage1_fights.values())
    print(f'  stage 1 alone: average {sum(k * v for k, v in stage1_fights.items()) / n1:.2f}')
    print(f'stages with a route without a trainer: {100 * stage_least[0] / sum(stage_least.values()):.1f}%')
    seed = [0x4D, 0x3C, 0x2B, 0x1A]
    print('seed 1A2B3C4D, stage 1:\n' + show(*gen_stage(seed, 1, rows, bands, roll_run(seed, tiers)[1])))
    print('stage 4:\n' + show(*gen_stage(seed, 4, rows, bands, roll_run(seed, tiers)[1])))

    bad = [n for n, ok in RESULTS if not ok]
    print(f'{len(RESULTS) - len(bad)}/{len(RESULTS)} passed')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
