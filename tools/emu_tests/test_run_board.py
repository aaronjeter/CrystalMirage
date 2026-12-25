"""Mew's challenge board and the boosts a run takes at its start (roguelike-m8.md, part E).

  - the board's sign flips the boosts' switch (wBoardFlags) and says which way;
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
ALL = range(11)  # every milestone
FIELD_MEDIC = sb.FIRST_START_BOON + 1
BAND_UP = 'wStringBuffer1+15'  # wMiragePickBandUp


def board(g):
    """Reads the board's sign and answers Yes; returns the texts."""
    g.run_script('TestScript:\n\twarp HUB_SHORE, 5, 12\n\tend\n')
    g.frames(200)
    g.press('U', hold=3, after=30)
    g.press('A', after=60)
    said = ''
    for i in range(30):
        t = ' '.join(g.screen_text().split())
        said += t + ' | '
        if SHOTS and 'Turn them' in t:
            g.shot(f'/tmp/board_{"off" if "OFF" in t else "on"}.png')
        if not g.rd('wScriptRunning'):
            break
        g.press('A', after=60)
    return said


def items(g):
    return sum(g.rd(f'wNum{p}') for p in ('Items', 'Berries', 'Medicine', 'HeldItems', 'TrainingItems', 'Treasures'))


def wild_bosses(g):
    return sum(1 for i in range(20) if g.rd(f'wStageNodes+{i}') >> 4 == loop.NODE_WILD_BOSS)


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

    said = board(g)
    check('the board: the boosts are on; Yes turns them off', 'Boosts are ON' in said and 'nothing extra' in said
          and g.rd('wBoardFlags') == 1, (said[-200:], g.rd('wBoardFlags')))
    off = 'board_off.state'
    g.save(off)
    said = board(g)
    check('again: they are off; Yes turns them on', 'Boosts are OFF' in said and 'with their boosts' in said
          and g.rd('wBoardFlags') == 0, (said[-200:], g.rd('wBoardFlags')))
    on = 'board_on.state'
    g.save(on)

    g.load(off)
    offers, _ = sb.start(g, False)
    loop.to_menu(g)
    flags, base_items = g.rd('wRunFlags'), items(g)
    check('boosts off: no starting boon, item or token, no bigger pool; more wild boss nodes all the same',
          offers == [] and not sb.boons(g) and flags & BOOSTS_OFF and not flags & BIG_POOL and flags & MORE_WILD_BOSSES
          and g.rd('wRerollTokens') == 0, (offers, sb.boons(g), hex(flags), g.rd('wRerollTokens')))

    g.load(on)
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
