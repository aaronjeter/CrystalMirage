"""Mew's challenge board and the boosts a run takes at its start (roguelike-m8.md, part E).

  - the board's sign lists its switches (wBoardFlags): the boosts, and with their milestones
    the Dragon's Path and a legendary start, one of those two at a time;
  - a run's first Pokemon: the base pool, the variants with their milestones, the Dragon's
    Path's four, a legendary start's list; a legendary start's stronger bosses;
  - boosts off, every milestone reached: no starting boon, no starting item, no Reroll
    Token, no bigger item pool; more wild boss nodes all the same (not a boost);
  - boosts on: the starting boon pick, a Utility item pick as the run reaches the node map,
    a Reroll Token, the bigger item pool's flag;
  - more wild boss nodes: stages 3 and 4 have their most (2);
  - the bigger pool: no item pick is one band on without the flag; with it some are.

usage: test_run_board.py ROM SYM STATE [--shots]
"""
import sys

from harness import H
import test_run_loop as loop
import test_run_stops as stops
import test_run_startboons as sb
from test_run_loop import check

ROM, SYM, STATE = sys.argv[1:4]
SHOTS = '--shots' in sys.argv
BOOSTS_OFF, MORE_WILD_BOSSES, BIG_POOL = 1 << 2, 1 << 6, 1 << 7  # wRunFlags
RUN_DRAGONS, RUN_LEGEND = 1 << 3, 1 << 4
BOOSTS_OFF_SWITCH = 1  # wBoardFlags
DRAGONS, LEGEND = 1 << 1, 1 << 2  # wBoardFlags
BASE = 24  # NUM_BASE_STARTERS; 3 + 4 variants, 4 dragons and 11 legendary Pokemon follow
ALL = range(11)  # every milestone
FIELD_MEDIC = sb.FIRST_START_BOON + 1
BAND_UP = 'wStringBuffer1+15'  # wMiragePickBandUp


def board(g, keys=''):
    """Reads the board's sign up to its list, presses `keys` there (U, D, A), then B. Returns
    the list's screen as it was before the keys and after them."""
    g.run_script('TestScript:\n\twarp HUB_SHORE, 24, 17\n\tend\n')
    g.frames(200)
    g.press('U', hold=3, after=30)
    g.press('A', after=60)
    for i in range(30):
        if 'Cancel' in g.screen_text():
            break
        g.press('A', after=60)
    before = ' '.join(g.screen_text().split())
    if SHOTS:
        g.shot('/tmp/board_list.png', 1)
    for k in keys:
        g.press(k, after=40)
    after = ' '.join(g.screen_text().split())
    if SHOTS and keys:
        g.shot(f'/tmp/board_list_{keys}.png', 1)
    g.press('B', after=120)
    return before, after


def starter(g):
    """The run's first starter pick: its MirageStarters entry."""
    return g.rd('wRunStarters') - 1


def call(g, label, a=0, b=0):
    """Calls the far routine `label` with a and b; returns (a, b) after it."""
    code = f'\tld a, {a}\n\tld b, {b}\n\tfarcall {label}\n\tld [wStringBuffer1], a\n\tld a, b\n\tld [wStringBuffer1 + 1], a\n'
    stops.asm(g, code, farcalls=(label,), labels=('wStringBuffer1',))
    return g.rd('wStringBuffer1'), g.rd('wStringBuffer1+1')


def items(g):
    return sum(g.rd(f'wNum{p}') for p in ('Items', 'Berries', 'Medicine', 'HeldItems', 'TrainingItems', 'Treasures'))


def wild_bosses(g):
    return sum(1 for i in range(28) if g.rd(f'wStageNodes+{i}') >> 4 == loop.NODE_WILD_BOSS)


def at_stage(g, stage):
    g.wr('wRunStage', stage)
    loop.menu_entry(g, loop.MENU_GIVE_UP)
    g.press('B', after=60)
    g.frames(120)
    loop.to_menu(g)


def band_ups(g, menu, n):
    """n item picks on fresh seeds: how many were one band on."""
    ups = 0
    for i in range(n):
        g.load(menu)
        g.wr('wRunSeed', [i * 37 + 5 & 0xff, i, 0x5a, 0xc3])
        at_stage(g, 1)
        g.wr('wPickCount', 0)
        stops.take(g, stops.NODE_ITEM)
        for _ in range(20):
            if g.rd('wPickCount'):
                break
            g.frames(20)
        ups += g.rd(BAND_UP) == 1
    return ups


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    g.wr('wBadges', [0, 0, 0])
    g.wr('wBoardFlags', 0)
    sb.milestones(g, *ALL)

    first, flipped = board(g, 'A')
    check('the board lists the boosts, the Dragon\'s Path, a legendary start and Cancel; A on the boosts turns them off',
          'Boosts ON' in first and 'Dragon' in first and 'Path OFF' in first and 'Legend start OFF' in first
          and 'Cancel' in first and 'Boons and gifts' in first and 'Boosts OFF' in flipped and g.rd('wBoardFlags') == 1,
          (first, flipped, g.rd('wBoardFlags')))
    off = 'board_off.state'
    g.save(off)
    _, flipped = board(g, 'A')
    check('again: A turns them on', 'Boosts ON' in flipped and g.rd('wBoardFlags') == 0, (flipped, g.rd('wBoardFlags')))
    on = 'board_on.state'
    g.save(on)
    _, one = board(g, 'DA')
    flags1 = g.rd('wBoardFlags')
    _, two = board(g, 'DDA')
    flags2 = g.rd('wBoardFlags')
    _, three = board(g, 'DDA')
    check('the paths: one at a time (the legendary start puts the Dragon\'s Path off), and off again',
          (flags1, flags2, g.rd('wBoardFlags')) == (DRAGONS, LEGEND, 0) and 'small dragons' in one and 'hit harder' in two
          and two.count('OFF') == 1 and three.count('OFF') == 2, (flags1, flags2, g.rd('wBoardFlags'), one, two, three))
    g.load(STATE)
    g.wr('wBadges', [0, 0, 0])
    g.wr('wBoardFlags', 0)
    sb.milestones(g)
    first, _ = board(g, 'DA')
    check('no milestone: the boosts and Cancel only; A on Cancel leaves the switches alone',
          'Boosts ON' in first and 'Dragon' not in first and 'Legend' not in first and g.rd('wBoardFlags') == 0,
          (first, g.rd('wBoardFlags')))

    # the starter lists
    def starters(flags, marks, seeds=12, favourite=False):
        got = []
        for i in range(seeds):
            g.load(STATE)
            g.wr('wBadges', [0, 0, 0])
            g.wr('wBoardFlags', flags | 1)  # (boosts off: no boon pick)
            sb.milestones(g, *marks)
            if favourite:
                g.wr('wFavourites', [1, 0, 0, 0])
            g.wr('hRandomAdd', i * 29 + 3 & 0xff)
            g.frames(i * 7 + 1)
            sb.start(g, False)
            got.append((starter(g), g.rd('wRunFlags')))
        return got
    base = starters(0, ())
    check('no milestone: every first Pokemon is from the base pool', all(e < BASE for e, _ in base), base)
    g.load(on)
    drag = starters(DRAGONS, ALL, 6, favourite=True)
    check('the Dragon\'s Path: the run has its flag, the first Pokemon is one of the four (no favourite is asked for)',
          all(BASE + 7 <= e < BASE + 11 and f & RUN_DRAGONS for e, f in drag), drag)
    leg = starters(LEGEND, ALL, 6)
    check('a legendary start: its flag, and one of the legendary Pokemon',
          all(BASE + 11 <= e < BASE + 22 and f & RUN_LEGEND for e, f in leg), leg)
    g.load(on)  # (on the hub: a script can run there)
    g.wr('wRunFlags', RUN_LEGEND)
    rank, level, boss = call(g, 'MirageRaidRankUp', 1)[1], None, None
    g.wr('wBaseLevel', 30)
    call(g, 'MirageRaidLevel')
    level = g.rd('wCurPartyLevel')
    call(g, 'MirageBossLevelUp')
    boss = g.rd('wBaseLevel')
    shown = call(g, 'MirageLegendLevels', 0, 2)[1]
    top = call(g, 'MirageRaidRankUp', 3)[1]
    g.wr('wRunFlags', g.rd('wRunFlags') & ~RUN_LEGEND & 0xff)
    plain = call(g, 'MirageRaidRankUp', 1)[1]
    g.wr('wBaseLevel', 30)
    call(g, 'MirageRaidLevel')
    plain_level = g.rd('wCurPartyLevel')
    call(g, 'MirageBossLevelUp')
    check('a legendary start: boss Pokemon a rank up (3 at most) and two levels higher, trainer bosses two levels higher, shown so',
          (rank, top, level, boss, shown) == (2, 3, 34, 33, 4) and (plain, plain_level, g.rd('wBaseLevel')) == (1, 32, 31),
          (rank, top, level, boss, shown, plain, plain_level, g.rd('wBaseLevel')))
    var = starters(0, ALL, 30)
    check('every milestone: variants are among the offers taken (30 runs), none past the pool',
          any(BASE <= e < BASE + 7 for e, _ in var) and all(e < BASE + 7 for e, _ in var), var)

    g.load(off)
    sb.set_rank(g, 'CLAIRVOYANCE', board=BOOSTS_OFF_SWITCH)
    offers, _ = sb.start(g, False)
    loop.to_menu(g)
    flags, base_items = g.rd('wRunFlags'), items(g)
    check('boosts off: no starting boon, item or token, no bigger pool; more wild boss nodes all the same',
          offers == [] and not sb.boons(g) and flags & BOOSTS_OFF and not flags & BIG_POOL and flags & MORE_WILD_BOSSES
          and g.rd('wRerollTokens') == 0, (offers, sb.boons(g), hex(flags), g.rd('wRerollTokens')))

    g.load(on)
    sb.set_rank(g, 'CLAIRVOYANCE')
    offers, _ = sb.start(g, False, FIELD_MEDIC)
    picked = g.rd('wPickCount')
    if SHOTS:
        for _ in range(10):
            if g.rd('wPickMode') is not None and 'Stage' not in g.screen_text():
                break
            g.frames(30)
        g.shot('/tmp/board_start_item.png')
    loop.to_menu(g)
    flags = g.rd('wRunFlags')
    check('boosts on: the starting boon pick, a starting item, a Reroll Token, the bigger pool',
          len(offers) == 2 and len(sb.boons(g)) == 1 and not flags & BOOSTS_OFF and flags & BIG_POOL
          and flags & MORE_WILD_BOSSES and items(g) == base_items + 1
          and g.rd('wRerollTokens') == (2 if sb.FIRST_START_BOON + 4 in sb.boons(g) else 1),
          (offers, sb.boons(g), hex(flags), items(g), base_items, g.rd('wRerollTokens')))
    with_flags = 'board_menu.state'
    g.save(with_flags)
    at_stage(g, 3)
    n3 = wild_bosses(g)
    at_stage(g, 4)
    n4 = wild_bosses(g)
    check('more wild boss nodes: stages 3 and 4 have two each', (n3, n4) == (2, 2), (n3, n4))

    g.load(with_flags)
    g.wr('wRunFlags', g.rd('wRunFlags') & ~BIG_POOL & 0xff)
    plain = 'board_plain.state'
    g.save(plain)
    none = band_ups(g, plain, 8)
    some = band_ups(g, with_flags, 24)
    check('the bigger pool: no pick is a band on without it; with it some of 24 are, not all',
          none == 0 and 0 < some < 24, (none, some))

    good = sum(bool(ok) for _, ok in loop.RESULTS)
    print(f'{good}/{len(loop.RESULTS)} passed')
    sys.exit(0 if good == len(loop.RESULTS) else 1)


if __name__ == '__main__':
    main()
