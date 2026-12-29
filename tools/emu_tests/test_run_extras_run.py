"""A Pokemon's extras in a run's own multi battles (engine/battle/extras.asm, wSlotExtras):
  - a trainer stop's pair battle (stage 4): the second lead's extra Intimidate lowers the
    foes' Attack as the battle starts; without it the same battle starts with it unchanged;
  - a wild boss node's raid (stage 3): the third Pokemon's extra Intimidate lowers the
    boss's Attack; without it, unchanged.

usage: test_run_extras_run.py ROM SYM STATE   (STATE: an overworld state, as boot.py makes)
"""
import sys

import battle_test as bt
import test_doubles as td
import test_run_loop as loop
import test_run_stops as stops
from test_run_stops import check

ROM, SYM, STATE = sys.argv[1:4]
NODE_TRAINER, NODE_WILD_BOSS = 2, 6
EXTRAS_MASK, USED = 0x3e, 0x80


def give(g, mon, ability):
    """Party Pokemon mon gets extras entry 1 with the ability (what SetMonExtra writes; a
    script can't be run from the node map's menu)."""
    at = f'wPartyMon{mon + 1}Flags'
    g.wr(at, g.rd(at) & ~EXTRAS_MASK & 0xff | 1 << 1)
    g.wr('wRunExtras', [ability, 0, USED])


def first_menu(g):
    """Presses up to the battle's first menu; True if it came."""
    for _ in range(60):
        if g.in_battle():
            break
        g.press('A', after=30)
    for i in range(400):
        if 'Fight' in g.screen_text():
            g.frames(20)
            return True
        g.frames(10)
        if i % 30 == 29:
            g.press('B', after=5)
    return False


def start_levels(g):
    """The Attack levels of the foes out (E1 loaded, E2 from its slot) and the slots' extras."""
    rd = td.slot_reader(g)
    return (g.rd('wEnemyStatLevels'), rd(td.E2, 'wEnemyStatLevels')[0]), list(g.rd('wSlotExtras', 18))


def pair(g, menu, ability):
    g.load(menu)
    if ability:
        give(g, 1, ability)
    g.wr('wRunStage', 4)
    loop.menu_entry(g, loop.MENU_GIVE_UP)  # No: the node map's scene runs again, building stage 4
    g.press('B', after=60)
    g.frames(120)
    loop.to_menu(g)
    stops.take(g, NODE_TRAINER, 1)  # a pair
    g.wr('hLastTalked', 2)
    stops.farsjump(g, 'MirageStopTrainer2Script')
    ok = first_menu(g)
    return ok and g.rd('wDoubleBattle') != 0, start_levels(g), [g.rd(f'wOTPartyMon{k + 1}Species') for k in range(2)]


def raid(g, menu, ability):
    g.load(menu)
    if ability:
        give(g, 2, ability)
    g.wr('wRunStage', 3)
    g.wr('wStageNumber', 3)
    stops.take(g, NODE_WILD_BOSS)
    ok = first_menu(g)
    return ok and g.rd('wRaidFlags') & 1, g.rd('wEnemyStatLevels'), list(g.rd('wSlotExtras', 18)), g.rd('wEnemyMonSpecies')


def main():
    g = bt.Game(ROM, SYM, STATE)
    g.rom_path = ROM
    g.wr('wBadges', [0, 0, 0])
    loop.start_run(g, classic=True, alone=False)
    loop.to_menu(g)
    menu = 'extras_run_menu.state'
    g.save(menu)
    intimidate = g.const('ABILITY_INTIMIDATE')

    ok0, (lv0, ex0), foes0 = pair(g, menu, 0)
    ok1, (lv1, ex1), foes1 = pair(g, menu, intimidate)
    check('the pair battle starts both times, against the same two foes', ok0 and ok1 and foes0 == foes1, (ok0, ok1, foes0, foes1))
    check('without extras: no stored extras', not any(ex0), ex0)
    check("the second lead's extra Intimidate is in its slot (P2)", ex1[3:6] == [intimidate, 0, 0] and not any(ex1[:3]), ex1)
    check("with it both foes' Attack starts a level lower than without", lv1 == (lv0[0] - 1, lv0[1] - 1), (lv0, lv1))

    ok0, lv0, ex0, boss0 = raid(g, menu, 0)
    ok1, lv1, ex1, boss1 = raid(g, menu, intimidate)
    check('the raid starts both times, against the same boss', ok0 and ok1 and boss0 == boss1, (ok0, ok1, boss0, boss1))
    check("the third Pokemon's extra Intimidate is in its slot (P3)", ex1[6:9] == [intimidate, 0, 0] and not any(ex0), (ex0, ex1))
    check("with it the boss's Attack starts a level lower than without", lv1 == lv0 - 1, (lv0, lv1))

    good = sum(ok for _, ok in stops.RESULTS)
    print(f'{good}/{len(stops.RESULTS)} passed')
    sys.exit(0 if good == len(stops.RESULTS) else 1)


if __name__ == '__main__':
    main()
