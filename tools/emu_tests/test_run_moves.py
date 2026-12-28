"""Crystal Mirage: level-up moves in a run (engine/events/mirage_stops.asm MirageSetStageLevel,
engine/pokemon/evolve.asm LearnLevelMovesQuietly, engine/events/move_reminder.asm).

Checks that:
  - a level-up asks nothing: a Pokémon with empty move slots gets the moves of the levels it
    crossed, lowest level first, with their PP; one with four moves keeps them and is marked
    (MON_NEW_MOVES_F), and the others aren't;
  - one text gives both numbers, and one press after it the node map is back, its menu open;
  - a level-up with no moves for anyone shows no text;
  - the party menu's list starts with Moves; its list has the highest levels' moves first, and
    opening it takes the mark away;
  - a move picked there is learned in place of the chosen move, with its PP, the list comes
    back, and B leads back to the party menu and the node map.

usage: test_run_moves.py ROM SYM STATE   (STATE: an overworld state, as boot.py makes)
"""
import os
import re
import sys

from harness import H
import test_run_loop as loop
import test_run_stops as stops
from test_run_stops import check

ROM, SYM, STATE = sys.argv[1:4]
NODE_ITEM = 3
MON_NEW_MOVES = 1 << 6
MONMENUITEM_MOVES = 25


def main():
    g = H(ROM, None, SYM)
    PL = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
    FLAGS = g.sym['wPartyMon1Flags'][1] - g.sym['wPartyMon1'][1]

    def moves(i):
        return list(g.rd(f'wPartyMon1Moves+{i * PL}', 4))

    def pp(i):
        return [p & 0x3f for p in g.rd(f'wPartyMon1PP+{i * PL}', 4)]

    def flag(i):
        return g.rd(f'wPartyMon1+{i * PL + FLAGS}') & MON_NEW_MOVES

    def level_up(setup):
        """From the node map: the party set back six levels, an item node taken. Returns the
        moves text if it showed (left on the screen), else None (the node map is back)."""
        g.load('moves_menu.state')
        setup()
        for i in range(n):
            g.wr(f'wPartyMon1Level+{i * PL}', loop.START_LEVEL - 6)
        stops.take(g, NODE_ITEM)
        for _ in range(30):
            t = ' '.join(g.screen_text().split())
            if 'More in Moves' in t:
                return t
            if loop.at_menu(g):
                return None
            if 'Moves learned' in t:
                g.frames(30)
                continue
            g.press('A', after=60)
        return ''

    g.load(STATE)
    g.wr('wBadges', [0, 0, 0])  # the test save's badges bring a professor's call
    # a party of four fixed species (their level-up moves come at 12, 16, 20 and 24, so each
    # knows four moves at the run's first level and has nothing new before level 24), given at
    # the first node's stop in place of the starter, which changes from day to day
    loop.start_run(g, classic=True)
    loop.to_menu(g)
    stops.take(g, stops.NODE_EVENT)
    g.frames(60)
    for species in ('RAIKOU', 'ENTEI', 'SUICUNE', 'ZAPDOS'):
        stops.give(g, 1, species)
    loop.drop_lead(g)
    loop.leave_stop(g)
    loop.to_menu(g)
    n = g.rd('wPartyCount')
    g.save('moves_menu.state')
    start = [moves(i) for i in range(n)]

    # nothing new: no text
    t = level_up(lambda: None)
    check('a level-up with no moves for anyone shows no text and changes no moves',
          t is None and [moves(i) for i in range(n)] == start and not any(flag(i) for i in range(n)),
          (t, start, [moves(i) for i in range(n)]))

    # the second Pokémon with one move: the moves of the levels it crossed, lowest first
    def one_move():
        g.wr(f'wPartyMon1Moves+{PL}', [start[2][0], 0, 0, 0])
    level_up(one_move)
    first = [m for m in moves(1)[1:] if m]
    check('a Pokémon with empty slots gets its level-up moves', len(first) >= 1 and moves(1)[0] == start[2][0], moves(1))

    # the first with two empty slots, the second with four of the others' moves (none of them
    # one it has just learned)
    other = []
    for m in start[2] + start[3] + start[0]:
        if m and m not in first and m not in other and len(other) < 4:
            other.append(m)
    def setup():
        g.wr('wPartyMon1Moves+2', [0, 0])
        g.wr('wPartyMon1PP+2', [0, 0])
        g.wr(f'wPartyMon1Moves+{PL}', other)
    t = level_up(setup)
    filled = [m for m in moves(0)[2:] if m]
    empty = sum(m.count(0) for m in start) + 2 - sum(moves(i).count(0) for i in range(n))
    m = re.search(r'Moves learned: (\d+) More in Moves: (\d+)', t or '')
    nums = tuple(int(x) for x in m.groups()) if m else None
    check('empty slots are filled without a question, with PP',
          moves(0)[:2] == start[0][:2] and all(pp(0)[2 + k] > 0 for k in range(len(filled))), (moves(0), pp(0)))
    check('a Pokémon with four moves keeps them and is marked; the others are not',
          moves(1) == other and flag(1) and not flag(0) and not any(flag(i) for i in range(2, n)),
          (moves(1), [flag(i) for i in range(n)]))
    check('the text gives the moves learned and the moves left for the Moves list',
          nums is not None and nums[0] == empty and nums[1] >= len(first), (t, empty, first))
    g.press('A', after=30)
    back = False
    for _ in range(300):  # (an evolution can come first)
        g.frames(10)
        if 'Give up' in g.screen_text():
            back = True
            break
        if 'Congratulations' in g.screen_text():
            g.press('A', after=30)
    g.frames(20)
    g.press('A', after=60)  # Map
    check('one press after the text, the node map is back (its menu open; Map closes it)',
          back and loop.at_menu(g), g.screen_text()[:60])

    # the party menu's Moves
    loop.menu_entry(g, loop.MENU_PARTY)
    g.press('R', after=30)
    g.press('A', after=40)
    t = ' '.join(g.screen_text().split())
    check("the party menu's list starts with Moves", t.startswith('Moves '), t)
    items = list(g.rd('wMonSubmenuItems', 9))
    for _ in range(items.index(MONMENUITEM_MOVES)):
        g.press('D', after=15)
    g.press('A', after=150)
    count = g.rd('wd002')
    shown = list(g.rd('wd002+1', count))
    check('opening Moves takes the mark away', not flag(1), g.rd(f'wPartyMon1+{PL + FLAGS}'))
    new = nums[1] if nums else 0
    check("the list has the highest levels' moves first",
          count >= new > 0 and shown[:new][::-1][:len(first)] == first, (shown, first, new))
    g.press('A', after=90)
    for _ in range(30):
        t = g.screen_text()
        if moves(1) != other and 'learned' in t:
            break
        g.press('A', after=90)
    got = moves(1)
    check('a move picked there is learned in place of the chosen one, with its PP',
          shown and got.count(shown[0]) == 1 and len(set(got) & set(other)) == 3 and pp(1)[got.index(shown[0])] > 0,
          (got, shown[:1], pp(1)))
    for _ in range(4):
        if 'learned' not in g.screen_text():
            break
        g.press('A', after=150)
    again = g.rd('wd002')
    check('the list comes back without the learned move', again and shown[0] not in g.rd('wd002+1', again),
          (again, list(g.rd('wd002+1', again))))
    g.press('B', after=150)
    g.press('B', after=60)
    g.press('B', after=150)
    back = False
    for _ in range(40):
        g.frames(10)
        if loop.at_menu(g):
            back = True
            break
    check('B leads back to the party menu and the node map', back, g.screen_text()[:60])

    for f in ('moves_menu.state', 'moves_menu.state.script'):
        if os.path.exists(f):
            os.remove(f)
    bad = sum(1 for _, ok in stops.RESULTS if not ok)
    print(f'{len(stops.RESULTS) - bad}/{len(stops.RESULTS)} passed')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
