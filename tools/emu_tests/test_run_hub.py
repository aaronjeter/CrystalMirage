"""The hub's screens for Crystal Mirage's meta progress (roguelike-m8.md, parts B and D).

  - the shrine: the milestones in a list with a mark by those reached, the count, the
    highlighted one's state and gift; B leaves;
  - Celebi's Run record: the Passport's run record page with the counters; B leaves;
  - the Hall of Fame stone: a text before any win;
  - a run reaching stage 5: its starters are favourites; beating the Champion: the party is
    in the Hall of Fame, and the stone shows it;
  - the next run: Celebi offers a favourite as the first partner; Yes and the list's first
    entry gives it, three more picks follow, and it is noted as the run's starter.

usage: test_run_hub.py ROM SYM STATE [--shots]
"""
import sys

from harness import H
import test_run_loop as loop
import test_run_stops as stops
import test_run_startboons as sb
from test_run_loop import check

ROM, SYM, STATE = sys.argv[1:4]
SHOTS = '--shots' in sys.argv
FIRST_RUN, STAGE_5 = 0, 1


def text(g):
    return ' '.join(g.screen_text().split())


def shot(g, name):
    if SHOTS:
        g.shot(f'/tmp/hub_{name}.png')


def stand(g, x, y):
    g.run_script(f'TestScript:\n\twarp HUB_SHORE, {x}, {y}\n\tend\n')
    g.frames(200)
    g.press('U', hold=3, after=30)
    g.press('A', after=90)


def until(g, word, key='A', tries=12):
    for _ in range(tries):
        if word in text(g):
            g.frames(40)
            return True
        g.press(key, after=90)
    return False


def marks(g):
    """The shrine's three list rows: is the mark's tile there?"""
    return [g.rd(f'wTilemap+{y * 20 + 2}') == 0xd7 for y in (5, 7, 9)]


def leave(g):
    for _ in range(30):
        if not g.rd('wScriptRunning'):
            return True
        g.press('B', after=60)
    return False


def bits(g, sym, n=4):
    v = int.from_bytes(bytes(g.rd(sym, n)), 'little')
    return {i for i in range(n * 8) if v >> i & 1}


def at_stage(g, stage):
    g.wr('wRunStage', stage)
    loop.menu_entry(g, loop.MENU_GIVE_UP)
    g.press('B', after=60)
    g.frames(120)
    loop.to_menu(g)


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    g.wr('wBadges', [0, 0, 0])
    g.wr('wBoardFlags', 0)
    g.wr('wFavourites', [0] * 4)
    g.wr('wHallOfFameCount', 0)
    sb.milestones(g, FIRST_RUN, STAGE_5)
    g.wr('wMetaCounters', [3, 2, 0, 12, 0, 11, 7, 0, 4, 0, 0, 0])

    stand(g, 15, 12)
    until(g, 'The shrine')
    t = text(g)
    shot(g, 'shrine1')
    check('the shrine: its title, 2 of 11 marks, the first one marked and reached with its gift',
          'The shrine' in t and '2/11' in t and 'A first run' in t and 'Reached!' in t and 'run record' in t
          and marks(g) == [True, True, False], (t, marks(g)))
    g.press('D', after=40)
    g.press('D', after=40)
    t = text(g)
    shot(g, 'shrine2')
    check('down twice: an unmarked one, not reached yet, with what it would give',
          'Not reached yet.' in t and 'More wild bosses' in t and t.endswith('a starting item.'), t)
    check('B leaves the shrine', leave(g) and loop.where(g) == loop.HUB)

    stand(g, 10, 7)
    until(g, 'Run record', tries=4)
    g.press('D', after=20)
    g.press('A', after=200)
    g.frames(60)
    t = text(g)
    shot(g, 'record')
    want = ['Run record', 'Runs begun 12', 'Runs ended 11', 'Casual wins 3', 'Classic wins 2', 'Best stage 7', 'Wild bosses 4']
    check('Run record: the Passport opens on the run record page with the counters', all(w in t for w in want), t)
    check('B leaves it', leave(g) and loop.where(g) == loop.HUB)

    stand(g, 5, 6)
    t = text(g)
    check('the Hall of Fame stone before any win: its text', 'smooth stone' in t, t)
    leave(g)

    # a run to stage 5, then the Champion
    sb.milestones(g)
    sb.start(g, True)
    loop.to_menu(g)
    starters = [s for s in g.rd('wRunStarters', 4)]
    loop.lone(g)
    at_stage(g, 4)
    stops.take(g, loop.NODE_BOSS)
    loop.boss_fight(g)
    check("stage 5 reached: the run's starters are the favourites",
          g.rd('wRunStage') == 5 and bits(g, 'wFavourites') == {s - 1 for s in starters}, (starters, bits(g, 'wFavourites')))
    at_stage(g, 9)
    stops.take(g, loop.NODE_BOSS)
    loop.boss_fight(g)
    for _ in range(60):
        if loop.where(g) == loop.HUB and not g.rd('wScriptRunning'):
            break
        g.press('A', after=60)
    lead = g.rd('wPartySpecies')
    check('the Champion beaten: one team in the Hall of Fame', loop.where(g) == loop.HUB and g.rd('wHallOfFameCount') == 1,
          (loop.where(g), g.rd('wHallOfFameCount')))
    stand(g, 5, 6)
    g.frames(240)
    t = text(g)
    shot(g, 'hof')
    check('the stone shows it', 'smooth stone' not in t and ('Lv' in t or 'HOF' in t or '№' in t or len(t) > 10), t)
    check('B leaves it', leave(g) and loop.where(g) == loop.HUB, text(g))

    g.wr('wPickFlags', 0)
    sb.milestones(g)  # (no starting boon: Twin Start would add a partner)
    favs = sorted(bits(g, 'wFavourites'))
    stand(g, 10, 7)
    until(g, 'Run record', tries=4)
    g.press('A', after=150)  # Start a run
    g.press('A', after=150)  # casual
    asked = listed = ''
    for _ in range(40):
        t = text(g)
        if 'yours?' in t and 'Yes' in t:
            asked = t
            g.press('A', after=200)  # Yes
            g.frames(60)
            listed = text(g)
            shot(g, 'favourites')
            g.press('A', after=200)
            break
        g.press('A', after=90)
    for _ in range(120):
        if loop.where(g) == loop.NODE_MAP:
            break
        g.press('B' if 'nickname' in g.screen_text().lower() else 'A', after=90)
    g.frames(200)
    check('the next run: Celebi offers a favourite; the list; its first entry is the first partner and the run\'s starter',
          'yours?' in asked and 'Your favourites' in listed and g.rd('wPartyCount') == 4
          and g.rd('wRunStarters') == favs[0] + 1 and len({g.rd(f'wPartySpecies+{i}') for i in range(4)}) >= 3,
          (asked[-60:], listed[:120], g.rd('wPartyCount'), g.rd('wRunStarters'), favs))

    good = sum(bool(ok) for _, ok in loop.RESULTS)
    print(f'{good}/{len(loop.RESULTS)} passed')
    sys.exit(0 if good == len(loop.RESULTS) else 1)


if __name__ == '__main__':
    main()
