"""Crystal Mirage's events (roguelike-m7.md, part B), each from an event node of its kind:

  - the kinds' weights add to 100; over many stages every kind comes up;
  - the move tutor: a pick of moves, the chosen one taught at once; then the event is done;
  - the Egg: joins the party, hatches on the node map of the next stage and is raised to its
    level; not with a full party;
  - the gamble: the chosen Pokemon goes, another comes at the party's level; B gives nothing;
  - Mew's trial: a single battle against four with Stealth Rock on the player's side from the
    start; winning gives a pick and a checkpoint on the node map;
  - the rest spot: Rest heals the party, Search gives a pick, Leave leaves it for later.

usage: test_run_events.py ROM SYM STATE [--shots]
"""
import os
import sys

from harness import H
import test_run_loop as loop
import test_run_stops as stops
import test_run_picks as picks
import test_run_bosses as bosses
from battle_test import CHARS
from test_run_stops import check, rom_at

ROM, SYM, STATE = sys.argv[1:4]
SHOTS = '--shots' in sys.argv
TUTOR, EGG, GAMBLE, TRIAL, REST = range(5)
EGG_SPECIES = 0xfd


def shot(g, name):
    if SHOTS:
        g.shot(f'/tmp/event_{name}.png')


def talk(g, kind, name, yes=True):
    """An event node of that kind from the node menu, the stand-in talked to, up to its
    question (answered Yes unless yes is False). Returns the text seen."""
    stops.take(g, stops.NODE_EVENT, kind)
    g.frames(60)
    return again(g, name, yes)


def again(g, name, yes=True):
    g.wr('hLastTalked', 3)
    stops.farsjump(g, 'MirageStopNpcScript')
    seen = ''
    for _ in range(12):
        t = ' '.join(g.screen_text().split())
        seen += t + ' | '
        if 'Yes' in t or 'Search' in t or not g.rd('wScriptRunning'):
            break
        g.press('A', after=50)
    shot(g, name)
    if 'Yes' in seen:
        g.press('A' if yes else 'B', after=80)
    return seen


def settle(g, limit=60):
    """Presses A until no script runs (B at a nickname question)."""
    seen = ''
    for _ in range(limit):
        if not g.rd('wScriptRunning') and not g.in_battle():
            break
        t = ' '.join(g.screen_text().split())
        seen += t + ' | '
        g.press('B' if 'ickname' in t else 'A', after=50)
    return seen


def species(g):
    return list(g.rd('wPartySpecies', g.rd('wPartyCount')))


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    g.wr('wBadges', [0, 0, 0])
    loop.start_run(g, classic=False, alone=False)
    loop.to_menu(g)
    menu = 'events_menu.state'
    g.save(menu)
    PL = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]

    weights = list(rom_at(g, 'MirageEventWeights', 5))
    check('the event weights add to 100', sum(weights) == 100, weights)
    kinds = set()
    for seed in range(1, 60):
        g.load(menu)
        g.wr('wRunSeed', [seed, 1, 2, 3])
        g.wr('wRunStage', 2 + seed % 6)
        g.wr('wStageNumber', 0)  # (the stage's map is built again)
        loop.menu_entry(g, loop.MENU_GIVE_UP)
        g.press('B', after=60)
        g.frames(120)
        loop.to_menu(g)
        kinds |= {n & 15 for n in g.rd('wStageNodes', 28) if n >> 4 == stops.NODE_EVENT}
        if len(kinds) == 5:
            break
    check('every event kind comes up on the stage maps', kinds == {0, 1, 2, 3, 4}, kinds)

    # the move tutor
    g.load(menu)
    g.wr('wPartyMon1Moves+3', 0)
    g.wr('wPartyCount', 1)  # (alone: the moves offered are ones it can learn)
    g.wr('wPartySpecies+1', 0xff)
    seen = talk(g, TUTOR, 'tutor')
    for _ in range(20):
        if picks.pick_shown(g):
            break
        g.frames(10)
    shot(g, 'tutor_pick')
    mode, mid = g.rd('wPickMode'), g.rd('wPickIDs')
    picks.choose(g, 0)
    def knows():
        return any(mid in g.rd(f'wPartyMon1Moves+{i * PL}', 4) for i in range(g.rd('wPartyCount')))
    for _ in range(60):
        if knows() and not g.rd('wScriptRunning'):
            break
        g.press('A', after=60)
    check('the tutor: a pick of moves, the chosen one taught',
          'teach' in seen and mode == 2 and knows(), (seen[-80:], mode, mid))
    seen = again(g, 'done')
    check('the event is done after it', 'nothing more' in seen, seen[-60:])
    settle(g)

    # the Egg
    g.load(menu)
    before = species(g)
    seen = talk(g, EGG, 'egg')
    seen += settle(g)
    now = species(g)
    stage = g.rd('wRunStage')
    check('the Egg joins the party and waits for the next stage',
          now == before + [EGG_SPECIES] and g.rd('wRunStageUpPending') == stage and 'hatch' in seen,
          (now, g.rd('wRunStageUpPending'), seen[-80:]))
    loop.leave_stop(g)
    loop.to_menu(g)
    check('no hatching in the same stage', species(g)[-1] == EGG_SPECIES and loop.at_menu(g), species(g))
    g.wr('wRunStage', stage + 1)
    loop.menu_entry(g, loop.MENU_GIVE_UP)  # No: the node map's scene runs again, at the next stage
    g.press('B', after=60)
    seen = ''
    for k in range(120):
        if loop.at_menu(g):
            break
        t = ' '.join(g.screen_text().split())
        seen += t + ' | '
        if k in (8, 20, 40):
            shot(g, f'hatch_{k}')
        g.press('B' if 'ickname' in t or 'Yes' in t else 'A', after=50)
    loop.to_menu(g)
    now = species(g)
    lv = g.rd(f'wPartyMon1Level+{(len(now) - 1) * PL}')
    nick = ''.join(CHARS.get(c, '?') for c in g.rd(f"wPartyMonNicknames+{(len(now) - 1) * 11}", 11)).split('@')[0]
    name = stops.NAMES[picks.to_index(g, 'mon', now[-1])]
    check('with no nickname it goes by its species\' name', nick.upper()[:4] == name[:4], (nick, name))
    check('at the next stage the Egg hatches and is raised to the party\'s level',
          EGG_SPECIES not in now and len(now) == len(before) + 1 and lv == g.rd('wBaseLevel')
          and g.rd('wRunStageUpPending') == 0 and loop.at_menu(g),
          (now, lv, g.rd('wBaseLevel'), g.rd('wRunStageUpPending'), seen[-200:]))
    g.load(menu)
    stops.take(g, stops.NODE_EVENT, EGG)
    g.frames(60)
    g.run_script('TestScript:\n\tgivepoke PIDGEY, 5\n\tgivepoke RATTATA, 5\n\tend\n')
    g.frames(30)
    settle(g)
    seen = again(g, 'egg_full')
    seen += settle(g)
    check('with a full party the Egg stays, and the event with it',
          len(species(g)) == 6 and EGG_SPECIES not in species(g) and 'no room' in seen
          and 'nothing more' not in again(g, 'egg_again', yes=False), seen[-80:])
    settle(g)

    # the gamble
    g.load(menu)
    before = species(g)
    first_lv = g.rd('wBaseLevel')
    seen = talk(g, GAMBLE, 'gamble')
    g.frames(60)
    shot(g, 'gamble_party')
    g.press('A', after=120)  # the first party Pokemon
    seen += settle(g)
    now = species(g)
    check('the gamble: the chosen Pokemon goes, another joins at the party\'s level',
          len(now) == len(before) and now[:-1] == before[1:] and 'joined you' in seen
          and g.rd(f'wPartyMon1Level+{(len(now) - 1) * PL}') == first_lv, (before, now, seen[-100:]))
    g.load(menu)
    seen = talk(g, GAMBLE, 'gamble')
    g.frames(60)
    g.press('B', after=120)
    settle(g)
    check('B at the party menu gives nothing, and the event stays',
          species(g) == before and 'nothing more' not in again(g, 'gamble_again', yes=False), species(g))
    settle(g)

    # Mew's trial
    g.load(menu)
    for stat in ('MaxHP', 'HP', 'Attack', 'SpclAtk', 'Speed'):
        g.wr(f'wPartyMon1{stat}', [3, 0xe7])
    before = loop.sram(g)
    seen = talk(g, TRIAL, 'trial')
    for _ in range(12):
        if g.in_battle():
            break
        g.press('A', after=60)
    for _ in range(80):
        if stops.battle_menu(g):
            break
        g.frames(10)
    shot(g, 'trial_battle')
    rocks = g.rd('wSideHazards') >> 4 & 1
    check('the trial: a single battle against four, Stealth Rock on the player\'s side from the start',
          g.in_battle() and g.rd('wDoubleBattle') == 0 and g.rd('wOTPartyCount') == 4 and rocks == 1,
          (g.in_battle(), g.rd('wDoubleBattle'), g.rd('wOTPartyCount'), rocks, seen[-80:]))
    count = picks.pack_count(g)
    bosses.win_battle(g)  # (it makes each foe hittable; stops.fight gives up after 30 turns)
    settle(g)  # (its presses take the pick's first option)
    got = picks.pack_count(g) + g.rd('wRerollTokens') + g.rd('wSkipTickets') - count
    loop.leave_stop(g)
    loop.to_menu(g)
    check('winning it gives a pick, and a checkpoint on the node map',
          got == 1 and loop.at_menu(g) and loop.sram(g) != before,
          (got, loop.at_menu(g), g.rd('wBattleResult'), g.rd('wRunFlags'), ' '.join(g.screen_text().split())[-80:]))

    # the rest spot
    g.load(menu)
    g.wr('wPartyMon1HP', [0, 1])
    g.wr(f'wPartyMon1HP+{PL}', [0, 0])
    seen = talk(g, REST, 'rest')
    g.press('A', after=60)  # Rest
    seen += settle(g)
    hp = [g.rd(f'wPartyMon1HP+{i * PL}', 2) == g.rd(f'wPartyMon1MaxHP+{i * PL}', 2) for i in range(2)]
    check('the rest spot: Rest heals the party', hp == [True, True] and 'healed' in seen, (hp, seen[-80:]))
    check('and the spot is used', 'nothing more' in again(g, 'rest_done'))
    settle(g)
    g.load(menu)
    seen = talk(g, REST, 'rest')
    count = picks.pack_count(g)
    g.press('D', after=40)
    g.press('A', after=60)  # Search
    for _ in range(30):
        if picks.pick_shown(g):
            break
        g.frames(10)
    shown = picks.pick_shown(g)
    shot(g, 'rest_pick')
    picks.choose(g, 0)
    settle(g)
    check('Search gives a pick of items', picks.pack_count(g) == count + 1, (shown, count, picks.pack_count(g)))
    g.load(menu)
    seen = talk(g, REST, 'rest')
    g.press('B', after=60)
    settle(g)
    check('Leave keeps the spot for later', 'nothing more' not in again(g, 'rest_again'))

    for f in (menu, menu + '.script'):
        if os.path.exists(f):
            os.remove(f)
    passed = sum(ok for _, ok in stops.RESULTS)
    print(f'{passed}/{len(stops.RESULTS)} passed')
    sys.exit(0 if passed == len(stops.RESULTS) else 1)


if __name__ == '__main__':
    main()
