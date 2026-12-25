"""Crystal Mirage's milestones and counters (roguelike-m8.md, part A; mirage_meta.asm).

  - a run's start: counted, stage 1 is the best stage, the four starters are noted;
  - giving up: the run is finished, its boons are cleared, the first milestone is reached,
    Celebi tells of it on the hub once and never again; the hub's save holds it;
  - a boss beaten at stage 4: the best stage is 5, the stage 5 milestone;
  - a wild boss beaten: counted, its milestone; left be: counted too (it was beaten);
  - the Champion beaten in classic with two wins on record: the Champion, classic and
    three-wins milestones; the run's first starter joins wChampionStarters, and as the
    third one there it reaches the three-starters milestone; Celebi tells of each.

usage: test_run_meta.py ROM SYM STATE   (STATE: an overworld state, as boot.py makes)
"""
import sys

import battle_test as bt
import test_run_loop as loop
import test_run_stops as stops
import test_run_wildboss as wb
from test_run_loop import check

ROM, SYM, STATE = sys.argv[1:4]
RUNS_STARTED, RUNS_FINISHED, BEST_STAGE, WILD_BOSSES = 2, 4, 6, 8
(FIRST_RUN, STAGE_5, WILD_BOSS, CHAMPION, THREE_STARTERS, CLASSIC_WIN, THREE_WINS) = range(7)
TOLD = 4  # wMilestones: the byte the told bits start at


def counter(g, at, n=1):
    b = g.rd(f'wMetaCounters+{at}', n) if n > 1 else [g.rd(f'wMetaCounters+{at}')]
    return int.from_bytes(bytes(b), 'big')


def reached(g, told=False):
    b = g.rd('wMilestones', 8)
    v = sum(x << 8 * i for i, x in enumerate(b[TOLD:] if told else b[:TOLD]))
    return {i for i in range(32) if v >> i & 1}


def to_hub(g):
    """Presses through to the hub with no script running; returns the texts seen."""
    said, calm = '', 0
    for _ in range(120):
        g.frames(30)
        t = ' '.join(g.screen_text().split())
        if t and t not in said:
            said += t + ' | '
        if loop.where(g) == loop.HUB and not g.rd('wScriptRunning'):
            calm += 1
            if calm == 3:
                break
            continue
        calm = 0
        g.press('A', after=30)
    return said


def give_up(g):
    loop.menu_entry(g, loop.MENU_GIVE_UP)
    g.press('A', after=150)  # Yes
    return to_hub(g)


def at_stage(g, stage):
    """The run under way jumps to the start of a stage."""
    g.wr('wRunStage', stage)
    loop.menu_entry(g, loop.MENU_GIVE_UP)  # No: the node map's scene runs again, building the stage
    g.press('B', after=60)
    g.frames(120)
    loop.to_menu(g)


def strong(g):
    PL = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
    for i in range(g.rd('wPartyCount')):
        for stat in ('MaxHP', 'HP', 'Attack', 'SpclAtk', 'Speed'):
            g.wr(f'wPartyMon1{stat}+{i * PL}', [3, 0xe7])


def main():
    g = bt.Game(ROM, SYM, STATE)
    g.wr('wBadges', [0, 0, 0])
    g.wr('wMilestones', [0] * 8)
    g.wr('wMetaCounters', [0] * 12)
    g.wr('wChampionStarters', [0] * 4)

    loop.start_run(g, classic=False, alone=False)
    loop.to_menu(g)
    starters = list(g.rd('wRunStarters', 4))
    check("a run's start: counted, stage 1 reached, four different starters noted",
          counter(g, RUNS_STARTED, 2) == 1 and counter(g, BEST_STAGE) == 1 and counter(g, RUNS_FINISHED, 2) == 0
          and all(starters) and len(set(starters)) == 4 and not reached(g),
          (list(g.rd('wMetaCounters', 12)), starters, reached(g)))
    g.wr('wRunBoons', [0xff] * 8)
    said = give_up(g)
    check('given up: the run is finished and the first milestone reached',
          counter(g, RUNS_FINISHED, 2) == 1 and reached(g) == {FIRST_RUN}, (list(g.rd('wMetaCounters', 12)), reached(g)))
    check("the run's boons and pact are gone with it", not any(g.rd('wRunBoons', 8)), list(g.rd('wRunBoons', 8)))
    check('Celebi tells of it on the hub', 'A first run' in said and reached(g, told=True) == {FIRST_RUN}, said[-200:])
    with open('meta1.sav', 'wb') as f:
        f.write(bytes(g.cart_ram()))
    h = loop.boot_continue('meta1.sav')
    check("the hub's save holds them", loop.where(h) == loop.HUB and reached(h) == {FIRST_RUN}
          and reached(h, told=True) == {FIRST_RUN} and counter(h, RUNS_FINISHED, 2) == 1,
          (loop.where(h), list(h.rd('wMilestones', 8)), list(h.rd('wMetaCounters', 12))))

    # a second run: a boss at stage 4, wild bosses, then the Champion
    loop.start_run(g, classic=True, alone=False)
    loop.to_menu(g)
    starters = list(g.rd('wRunStarters', 4))
    loop.lone(g)
    menu = 'meta_menu.state'
    g.save(menu)
    at_stage(g, 4)
    stops.take(g, loop.NODE_BOSS)
    loop.boss_fight(g)
    check('a boss beaten at stage 4: stage 5 is the best stage, the stage 5 milestone',
          g.rd('wRunStage') == 5 and counter(g, BEST_STAGE) == 5 and reached(g) == {FIRST_RUN, STAGE_5}
          and counter(g, RUNS_STARTED, 2) == 2, (g.rd('wRunStage'), list(g.rd('wMetaCounters', 12)), reached(g)))

    keep = (list(g.rd('wMilestones', 8)), list(g.rd('wMetaCounters', 12)))
    g.load(menu)
    g.wr('wMilestones', keep[0])
    g.wr('wMetaCounters', keep[1])
    g.wr('wPartyCount', 3)  # (a raid: the first three)
    g.wr('wPartySpecies+3', 0xff)
    strong(g)
    raid = 'meta_raid.state'
    g.save(raid)
    wb.to_raid(g, 3, raid)
    err = wb.fight(g, ['back yes'])
    check('a wild boss beaten and left be: counted, its milestone',
          err is None and counter(g, WILD_BOSSES) == 1 and WILD_BOSS in reached(g),
          (err, list(g.rd('wMetaCounters', 12)), reached(g)))
    keep = (list(g.rd('wMilestones', 8)), list(g.rd('wMetaCounters', 12)))

    g.load(menu)
    g.wr('wMilestones', keep[0])
    keep[1][0] = 2  # two casual wins on record
    g.wr('wMetaCounters', keep[1])
    others = [s for s in range(1, 9) if s != starters[0]][:2]  # two other starters have won before
    before = sum(1 << s - 1 for s in others)
    g.wr('wChampionStarters', [before >> 8 * i & 0xff for i in range(4)])
    at_stage(g, 9)
    stops.take(g, loop.NODE_BOSS)
    loop.boss_fight(g)
    said = to_hub(g)
    want = {FIRST_RUN, STAGE_5, WILD_BOSS, CHAMPION, THREE_STARTERS, CLASSIC_WIN, THREE_WINS}
    check('the Champion beaten in classic, the third win: the three milestones, the run finished',
          loop.where(g) == loop.HUB and reached(g) == want and counter(g, RUNS_FINISHED, 2) == 2
          and counter(g, 1) == 1 and counter(g, BEST_STAGE) == 9,
          (loop.where(g), reached(g), list(g.rd('wMetaCounters', 12))))
    bits = sum(x << 8 * i for i, x in enumerate(g.rd('wChampionStarters', 4)))
    check("only the run's first starter joins wChampionStarters", bits == before | 1 << starters[0] - 1, (bits, before, starters))
    check('Celebi tells of each new one, in order, and all are told',
          all(n in said for n in ('Reached stage 5', 'Beat a wild boss', 'Champion beaten', 'Three partners',
                                  'A classic win', 'Three wins'))
          and 'A first run' not in said and reached(g, told=True) == want, (said[-400:], reached(g, told=True)))

    good = sum(ok for _, ok in loop.RESULTS)
    print(f'{good}/{len(loop.RESULTS)} passed')
    sys.exit(0 if good == len(loop.RESULTS) else 1)


if __name__ == '__main__':
    main()
