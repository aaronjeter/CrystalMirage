"""The trial rank (roguelike-progression.md, engine/events/mirage_rank.asm).

  - points: a trainer battle won gives a run its first point only; a stage's boss, a wild
    boss, the Champion and the finale their own; never over the last rank's;
  - back on the hub Celebi tells of the run's points and each new rank, once;
  - an old save's past runs get points once, and only the last rank they reach is told;
  - what the ranks open (game/data/run/rank_locks.asm): every thing listed is locked up to its
    rank; at rank 0 no pick, join bonus, pact, event or item node has one of them; a run keeps
    what its first rank opened;
  - the starting charm is 1 of 3, later 1 of 5;
  - the shrine: the rank, what the next one costs and gives, the later ones not told; Left
    and Right to the feats and back; B leaves.

usage: test_run_rank.py ROM SYM STATE [--shots]
"""
import re
import sys

from harness import H
import test_run_hub as hub
import battle_test as bt
import test_run_loop as loop
import test_run_picks as picks
import test_run_startboons as sb
import test_run_stops as stops
from test_run_loop import check

ROM, SYM, STATE = sys.argv[1:4]
COUNTED = 1 << 3  # BOARD_PAST_RUNS_F
COSTS = [int(row[1]) for row in sb.LADDER]
TOTAL = sum(COSTS)
NAMES = [None] + [row[2].replace("'s", '') for row in sb.LADDER]  # by rank
LATER = [None] + [bool(row[5]) for row in sb.LADDER]
SHOWN = next(r for r in range(7, len(COSTS)) if LATER[r] and not LATER[r + 1])  # the rank looked at


def points(g, n, run=0, told=0, board=COUNTED):
    g.wr('wTrialPoints', n)
    g.wr('wRunTrialPoints', run)
    g.wr('wTrialRankTold', told)
    g.wr('wBoardFlags', board)


def now(g):
    return g.rd('wTrialPoints'), g.rd('wRunTrialPoints')


def call(g, routine):
    stops.asm(g, f'\tfarcall {routine}\n', farcalls=(routine,))


def back_on_hub(g):
    """The hub after a run: the texts seen until the game is saved."""
    g.run_script('TestScript:\n\tsetevent EVENT_RUN_CHECKPOINT_PENDING\n\twarp HUB_SHORE, 19, 19\n\tend\n')
    said, last = [], ''
    for i in range(200):
        g.frames(40)
        t = hub.text(g)
        if 'Celebi' in t or '!' in t or 'gift' in t:
            if t != last:
                said.append(t)
                hub.shot(g, f'rank_{len(said)}')
            last = t
            g.press('A', after=50)
        elif said or i > 20:
            if not g.rd('wScriptRunning'):
                break
    return said


def locked(g, kind, thing):
    stops.asm(g, f"\tld b, {kind}\n\tld de, {thing}\n\tfarcall MirageIsLocked\n\tsbc a\n\tld [wStringBuffer5], a\n",
              farcalls=('MirageIsLocked',), labels=('wStringBuffer5',))
    return g.rd('wStringBuffer5') == 0xff


def table():
    """[(rank, LOCK_*, thing)] of rank_locks.asm."""
    out = []
    for rank, kind, things in re.findall(r'^\trank_opens (\w+), +(\w+), +([^\n;]*)', open(f'{stops.CSE}/game/data/run/rank_locks.asm').read(), re.M):
        out += [(sb.RANK[rank], kind, t.strip()) for t in things.split(',')]
    return out


def locks(g):
    rows = table()
    g.load(STATE)
    g.wr('wBadges', [0, 0, 0])
    c = bt.Game(ROM, SYM, STATE)
    num = {t: c.const16(t) for _, _, t in rows}
    kinds = {k: c.const16(k) for _, k, _ in rows}
    bad = []
    for rank, kind, t in rows:
        points(g, sum(COSTS[:rank - 1]))
        g.wr('wRunTrialRank', rank)  # the rank before
        before = locked(g, kinds[kind], num[t])
        points(g, sum(COSTS[:rank]))
        g.wr('wRunTrialRank', rank + 1)
        if not before or locked(g, kinds[kind], num[t]):
            bad.append((rank, kind, t, before))
    check(f'{len(rows)} things in rank_locks.asm: each locked up to its rank', len(rows) > 40 and not bad, bad)
    of = lambda *ks: {num[t] for _, k, t in rows if k in ks}
    points(g, 0)
    g.wr('wRunTrialRank', 0)
    check('a run with no rank noted has everything', not locked(g, kinds['LOCK_CHARM'], num['CHARM_RAIN']))

    # drawn at rank 0, by the routines
    for rank, name in ((1, 'rank 0'), (31, 'the last rank')):
        g.wr('wRunTrialRank', rank)
        g.wr('wRunFlags', 1)
        got = set()
        for i in range(60):
            g.frames(3)
            stops.asm(g, "\tld a, 1\n\tld e, 100\n\tfarcall MirageRollJoinBonus\n\tld hl, wStringBuffer5\n\tld [hl], b\n\tinc hl\n\tld [hl], c\n",
                      farcalls=('MirageRollJoinBonus',), labels=('wStringBuffer5',))
            b = g.rd('wStringBuffer5', 2)
            got |= {('a', b[0]), ('c', b[1])}
        held = {x for k, x in got if k == 'a'} & of('LOCK_ABILITY'), {x for k, x in got if k == 'c'} & of('LOCK_CHARM')
        check(f'{name}: join bonuses ' + ('without' if rank == 1 else 'with') + ' what is locked', any(held) == (rank == 31) and len(got) > 12, held)
        events, themes = set(), set()
        for i in range(60):
            g.wr('wRunSeed', [i, 77, i * 5 & 0xff, 3])
            g.wr('wRunStage', 3 + i % 6)
            stops.asm(g, '\tfarcall MirageBuildStage\n', farcalls=('MirageBuildStage',))
            for n in g.rd('wStageNodes', 28):
                if n >> 4 == sb.NODE_EVENT: events.add(n & 15)
                if n >> 4 == 3: themes.add(n & 15)
        want = set() if rank == 1 else of('LOCK_EVENT')
        check(f'{name}: the node map\'s events and item themes', events & of('LOCK_EVENT') == want
              and bool(themes & of('LOCK_THEME')) == (rank == 31) and len(events) >= 4 and len(themes) >= 6, (events, themes))
        pacts = set()
        for i in range(8):
            g.wr('wRunSeed', [i, 7, i * 5 & 0xff, 9])
            stops.asm(g, '\tfarcall MirageBuildStage\n', farcalls=('MirageBuildStage',))
            b, a = g.sym['MiragePactChoose']
            g.run_script(f'TestScript:\n\tcallasm .code\n\tend\n.code\n\trst $08\n\tdb {b}\n\tdw {a}\n\tret\n')
            g.frames(150)
            pacts |= set(g.rd('wBoonsList', max(2, g.rd('wBoonsListCount')))) - {0xff}
            g.press('B', after=120)
        check(f'{name}: the pacts offered', bool(pacts & of('LOCK_PACT')) == (rank == 31) and len(pacts) >= 3, pacts)

    # real runs: the starting charm, the picks at item nodes
    for rank, n in ((0, 3), ('CHARM_CHOICE', 5)):
        g.load(STATE)
        g.wr('wBadges', [0, 0, 0])
        sb.milestones(g)
        sb.set_rank(g, rank)
        sb.start(g, False)
        for _ in range(60):
            if g.rd('wPickMode') == 3 and picks.pick_shown(g) or g.rd('wPickMode') == 3 and g.rd('hInMenu') and g.rd('wPickCount') >= 3:
                break
            g.frames(15)
        offers = g.rd('wPickIDs', g.rd('wPickCount'))
        check(f'rank {rank}: a starting charm, 1 of {n}', g.rd('wPickMode') == 3 and len(set(offers)) == n and (rank or not set(offers) & of('LOCK_CHARM')),
              (g.rd('wPickMode'), offers))
        if not rank:
            loop.to_menu(g)
            check('the run notes its rank; the points it earns change nothing in it', g.rd('wRunTrialRank') == 1)
            g.wr('wTrialPoints', TOTAL)
            menu = 'rank_menu.state'
            g.save(menu)
            drawn = {5: set(), 6: set(), 3: set()}  # ITEM_THEME_CHARM, _ABILITY, _UTILITY
            for theme in drawn:
                for i in range(10):
                    g.load(menu)
                    g.wr('wRunSeed', [i, theme, i * 9 & 0xff, 4])
                    picks.item_node(g, theme)
                    g.frames(60)
                    k = g.rd('wPickCount')
                    drawn[theme] |= set(picks.indexes(g, 'item')) if g.rd('wPickMode') == 1 else set(g.rd('wPickIDs', k))
            leaks = drawn[5] & of('LOCK_CHARM'), drawn[6] & of('LOCK_ABILITY'), drawn[3] & of('LOCK_ITEM')
            check('rank 0: 30 charms, 30 abilities and 30 Utility items drawn, none of them locked',
                  not any(leaks) and all(len(v) >= 8 for v in drawn.values()), (leaks, drawn))


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    g.wr('wBadges', [0, 0, 0])
    sb.milestones(g, 0, 1, 2, 3, 4, 5, 6, 7)
    counters = [0] * 12

    points(g, 0)
    g.wr('wMetaCounters', counters)
    call(g, 'MirageRankTrainerWin')
    first = now(g)
    call(g, 'MirageRankTrainerWin')
    check('a trainer battle won: one point, for the run\'s first only', first == now(g) == (1, 1), (first, now(g)))
    g.wr('wRunFlags', 1)
    g.wr('wRunStage', 2)
    call(g, 'MirageMetaStage')
    a = now(g)
    g.wr('wBattleResult', 0)
    call(g, 'MirageMetaWildBoss')
    b = now(g)
    g.wr('wBattleResult', 1)
    call(g, 'MirageMetaWildBoss')
    c = now(g)
    call(g, 'MirageMetaWon')
    d = now(g)
    call(g, 'MirageFinaleWon')
    e = now(g)
    check('a stage\'s boss 1, a wild boss 1 (a lost one none), the Champion 3 more, the finale 2 more',
          [a, b, c, d, e] == [(2, 2), (3, 3), (3, 3), (6, 6), (8, 8)], (a, b, c, d, e))
    points(g, TOTAL - 1, 5)
    call(g, 'MirageMetaWon')
    check('the points stop at the last rank\'s', now(g) == (TOTAL, 8), now(g))
    g.wr('wRunFlags', 0)

    # the hub after a run
    sb.milestones(g, 0, 1, 2, 3, 4, 5, 6, 7)
    points(g, sb.points_of(3), 6, 1)
    said = back_on_hub(g)
    t = ' | '.join(said)
    line = lambda r: 'Its gift will come' if LATER[r] else f'{NAMES[r]}!'
    check('after a run: its points, then ranks 2 and 3 with what they give', '6 points' in t and 'trial rank 2!' in t
          and 'trial rank 3!' in t and line(2) in t and line(3) in t and 'rank 1!' not in t and 'rank 4!' not in t, said)
    said = back_on_hub(g)
    check('told once', not any('rank' in s or 'point' in s for s in said) and now(g) == (sb.points_of(3), 0), (said, now(g)))

    # a save from before the points
    counters[0], counters[1], counters[5], counters[8] = 2, 1, 9, 4
    g.wr('wMetaCounters', counters)
    points(g, 0, 3, 0, board=0)
    said = back_on_hub(g)
    want = min(TOTAL, 3 * 12 + 9 + 4)
    rank = sum(sum(COSTS[:i + 1]) <= want for i in range(len(COSTS)))
    t = ' | '.join(said)
    check('an old save: its past runs\' points, once, and only the last rank told',
          now(g) == (want, 0) and g.rd('wBoardFlags') == COUNTED and f'trial rank {rank}!' in t and f'trial rank {rank - 1}!' not in t,
          (now(g), want, rank, said))
    back_on_hub(g)
    check('not counted again', now(g) == (want, 0), now(g))

    locks(g)

    # the shrine
    g.load(STATE)
    g.wr('wBadges', [0, 0, 0])
    sb.milestones(g, 0, 1, 2, 3, 4, 5, 6, 7)
    half = COSTS[SHOWN] // 2
    points(g, sb.points_of(SHOWN) + half, 0, SHOWN)
    hub.stand(g, 24, 22)
    hub.until(g, 'Trial rank')
    t = hub.text(g)
    check('the shrine: the rank, half of the next one to go, its name and gift, not the one after',
          f'Trial rank {SHOWN} ' in t and f'{COSTS[SHOWN] - half} more to rank {SHOWN + 1}' in t and f'{SHOWN + 1} {NAMES[SHOWN + 1]}' in t
          and f'{SHOWN + 2} ?????' in t and sb.LADDER[SHOWN][4].split('#')[0] in t, t)
    cells = [x - 0x30 for x in g.rd('wTilemap+42', 16)]
    px = 128 * half // COSTS[SHOWN]
    check('the meter is about half full', cells == [max(0, min(8, px - 8 * i)) for i in range(16)], cells)
    g.press('D', after=60)
    check('the one after: still to come', 'Still to come.' in hub.text(g), hub.text(g))
    g.press('R', after=90)
    feats = hub.text(g)
    g.press('L', after=90)
    check('Right: the feats; Left: back', 'Feats' in feats and 'A first run' in feats and f'Trial rank {SHOWN}' in hub.text(g), (feats, hub.text(g)))
    g.press('U', after=60)
    check('a rank whose gift isn\'t built yet says so', 'Coming later.' in hub.text(g) and NAMES[SHOWN] in hub.text(g), hub.text(g))
    check('B leaves', hub.leave(g) and loop.where(g) == loop.HUB)
    points(g, TOTAL, 0, len(COSTS))
    hub.stand(g, 24, 22)
    hub.until(g, 'Trial rank')
    t = hub.text(g)
    check('every rank reached', 'Every rank reached' in t and f'Trial rank {len(COSTS)}' in t
          and list(g.rd('wTilemap+42', 16)) == [0x38] * 16, t)
    hub.leave(g)

    good = sum(bool(ok) for _, ok in loop.RESULTS)
    print(f'{good}/{len(loop.RESULTS)} passed')
    sys.exit(0 if good == len(loop.RESULTS) else 1)


if __name__ == '__main__':
    main()
