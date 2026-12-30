"""Crystal Mirage's boons (roguelike-m7.md, part C):

  - Tailwind, Lucky Star and Caltrops act as a trainer battle starts; nothing without them;
  - Cold Feet: the stage's boss brings one Pokemon fewer;
  - Veteran: the party is two levels above the stage's level (the trainers' level stays);
  - a boss's spoils: after the Power pick, a mixed pick of the ace's ability, a charm and a
    boon; with the Spoils boon one more; the boon picked is held from then on;
  - the Run page lists the run's boons with their descriptions.

usage: test_run_boons.py ROM SYM STATE [--shots]
"""
import os
import sys

from harness import H
import test_run_loop as loop
import test_run_stops as stops
import test_run_picks as picks
import test_run_bosses as bosses
import test_run_fallen as fallen
from test_run_stops import check

ROM, SYM, STATE = sys.argv[1:4]
SHOTS = '--shots' in sys.argv
SPOILS, COLD_FEET, TAILWIND, HOME_TURF, CALTROPS, LUCKY_STAR, VETERAN, SCAVENGER, WEATHERPROOF, INSIGHT, LAST_STAND = range(11)
PICK_CHARMS, PICK_ABILITIES, PICK_BOONS = 3, 4, 5
PICK_MIXED = 1 << 5
NAMES = ['Spoils', 'Cold Feet', 'Tailwind', 'Home Turf', 'Caltrops', 'Lucky Star', 'Veteran', 'Scavenger',
         'Weatherproof', 'Insight', 'Last Stand']


def shot(g, name):
    if SHOTS:
        g.shot(f'/tmp/boon_{name}.png')


def give(g, *boons):
    b = list(g.rd('wRunBoons', 8))
    for n in boons:
        b[n >> 3] |= 1 << (n & 7)
    g.wr('wRunBoons', b)


def field(g):
    """(the player's tailwind turns, the player's Lucky Chant turns, Spikes layers on the foe's side),
    once the battle's first texts are over."""
    g.frames(240)
    return g.rd('wTailwindCounts') & 15, g.rd('wLuckyChantCounts'), g.rd('wSideHazards+1') & 3


def to_boss(g):
    stops.take(g, 7)
    for _ in range(400):
        if g.in_battle() and stops.battle_menu(g):
            break
        g.press('A', after=30)


def to_spoils(g):
    """From a boss's battle menu: wins, takes the Power pick, stops at the spoils pick."""
    bosses.win_battle(g)
    seen = 0
    g.wr('wPickFlags', 0)
    for _ in range(200):
        if g.rd('wPickFlags') & PICK_MIXED and g.screen_text().split():
            g.frames(30)
            return True
        if picks.pick_shown(g) and g.rd('wPickCount') and not seen:
            picks.choose(g, 0)
            seen = 1
            continue
        t = g.screen_text()
        g.press('B' if 'PC first' in t or 'earning' in t else 'A', after=60)
    return False


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    # (every stage's boss a trainer: these checks are of trainer bosses; a boss Pokémon's are test_run_bosses')
    bosses.boss_kinds(g)
    g.wr('wBadges', [0, 0, 0])
    loop.start_run(g, classic=False, alone=True)
    loop.to_menu(g)
    for stat in ('MaxHP', 'HP', 'Attack', 'SpclAtk', 'Speed'):
        g.wr(f'wPartyMon1{stat}', [3, 0xe7])
    loop.drop_start_charm(g)  # (a random one: it can set a terrain)
    menu = 'boons_menu.state'
    g.save(menu)

    fallen.to_battle(g)
    check('without boons a trainer battle starts plain', field(g) == (0, 0, 0), field(g))
    g.load(menu)
    give(g, TAILWIND, LUCKY_STAR, CALTROPS)
    fallen.to_battle(g)
    shot(g, 'battle')
    check('Tailwind, Lucky Star and Caltrops act as a trainer battle starts', field(g) == (2, 255, 1), field(g))

    g.load(menu)
    give(g, HOME_TURF)
    g.wr('wHomeTurfTerrain', 2)
    fallen.to_battle(g)
    shot(g, 'turf')
    check('Home Turf: the chosen terrain for three turns as a battle starts',
          (g.rd('wBattleTerrain'), g.rd('wTerrainCount')) == (2, 3), (g.rd('wBattleTerrain'), g.rd('wTerrainCount')))

    g.load(menu)
    to_boss(g)
    plain = g.rd('wOTPartyCount')
    g.load(menu)
    give(g, COLD_FEET)
    to_boss(g)
    check('Cold Feet: the boss brings one fewer', (plain, g.rd('wOTPartyCount')) == (4, 3)
          and g.rd('wBossSlot') in (0, 2), (plain, g.rd('wOTPartyCount'), g.rd('wBossSlot')))

    g.load(menu)
    base = g.rd('wBaseLevel')
    give(g, VETERAN)
    loop.menu_entry(g, loop.MENU_GIVE_UP)  # No: the node map's scene runs again
    g.press('B', after=60)
    for _ in range(60):
        if loop.at_menu(g):
            break
        g.press('A', after=60)
    loop.to_menu(g)
    check('Veteran: the party is two levels above the stage\'s, the trainers\' level stays',
          g.rd('wPartyMon1Level') == base + 2 and g.rd('wBaseLevel') == base, (g.rd('wPartyMon1Level'), base, g.rd('wBaseLevel')))

    # Weatherproof and Last Stand, by their checks
    g.load(menu)
    stops.take(g, stops.NODE_EVENT, 4)
    code = ('\txor a\n\tldh [hBattleTurn], a\n\tfarcall MirageWeatherproof\n\tld a, 0\n\tadc a\n'
            '\tld [wStringBuffer1], a\n\tld a, 1\n\tldh [hBattleTurn], a\n\tfarcall MirageWeatherproof\n'
            '\tld a, 0\n\tadc a\n\tld [wStringBuffer1 + 1], a\n')
    args = dict(farcalls=('MirageWeatherproof',), labels=('wStringBuffer1', 'hBattleTurn'))
    stops.asm(g, code, **args)
    plain = list(g.rd('wStringBuffer1', 2))
    give(g, WEATHERPROOF)
    stops.asm(g, code, **args)
    check('Weatherproof: no weather or hazard damage for the player\'s Pokemon, as ever for the foe\'s',
          (plain, list(g.rd('wStringBuffer1', 2))) == ([0, 0], [1, 0]), (plain, list(g.rd('wStringBuffer1', 2))))
    code = ('\tld a, 1\n\tldh [hBattleTurn], a\n\tld hl, wCurDamage\n\txor a\n\tld [hli], a\n\tld [hl], 50\n'
            '\tld hl, wBattleMonHP\n\tld [hli], a\n\tld [hl], 60\n'
            '\tfarcall MirageLastStand\n\tld a, 0\n\tadc a\n\tld [wStringBuffer1], a\n'
            '\tld a, 40\n\tld [wBattleMonHP + 1], a\n'
            '\tfarcall MirageLastStand\n\tld a, 0\n\tadc a\n\tld [wStringBuffer1 + 1], a\n'
            '\tfarcall MirageLastStand\n\tld a, 0\n\tadc a\n\tld [wStringBuffer1 + 2], a\n')
    args = dict(farcalls=('MirageLastStand',), labels=('wStringBuffer1', 'hBattleTurn', 'wCurDamage', 'wBattleMonHP'))
    give(g, LAST_STAND)
    g.wr('wRunLastStandUsed', 0)
    stops.asm(g, code, **args)
    off = list(g.rd('wStringBuffer1', 3))
    g.wr('wRunBossDraws', 1)
    g.wr('wRunLastStandUsed', 0)
    stops.asm(g, code, **args)
    check('Last Stand: in a boss battle the first hit that would knock out is held, once; no other',
          (off, list(g.rd('wStringBuffer1', 3))) == ([0, 0, 0], [0, 1, 0]), (off, list(g.rd('wStringBuffer1', 3))))

    # Scavenger: the theme of a won trainer stop's pick
    g.load(menu)
    give(g, SCAVENGER)
    fallen.to_battle(g)
    bosses.win_battle(g)
    seen = ''
    for _ in range(30):
        t = ' '.join(g.screen_text().split())
        seen += t[-60:] + ' | '
        if 'Recovery' in t and 'Utility' in t:
            break
        g.press('A', after=60)
    shot(g, 'scavenger')
    g.press('D', after=30)
    g.press('A', after=90)  # Power
    for _ in range(30):
        if picks.pick_shown(g):
            break
        g.frames(10)
    shot(g, 'scavenger_pick')
    count = picks.pack_count(g)
    shown = picks.pick_shown(g)
    picks.choose(g, 0)
    for _ in range(20):
        if not g.rd('wScriptRunning'):
            break
        g.press('A', after=60)
    check('Scavenger: the won stop asks for the pick\'s theme, then gives that pick',
          'look for' in seen and picks.pack_count(g) == count + 1, (seen[-200:], shown, count, picks.pack_count(g)))

    # a boss's spoils
    g.load(menu)
    to_boss(g)
    ok = to_spoils(g)
    kinds = list(g.rd('wPickParams', g.rd('wPickCount')))
    ids = list(g.rd('wPickIDs', g.rd('wPickCount')))
    names = []
    for i in range(len(kinds)):
        g.frames(20)
        names.append(' '.join(g.screen_text().split()))
        shot(g, f'spoils_{i}')
        if i + 1 < len(kinds):
            g.press('R', hold=2, after=40)
    check('a boss\'s spoils: the ace\'s ability, a charm and a boon in one pick',
          ok and kinds == [PICK_ABILITIES, PICK_CHARMS, PICK_BOONS] and NAMES[ids[2]] in names[2],
          (ok, kinds, ids, [n[-60:] for n in names]))
    g.press('A', hold=2, after=40)
    g.press('A', hold=2, after=120)
    seen = ''
    for _ in range(40):
        if loop.at_menu(g):
            break
        seen += ' '.join(g.screen_text().split()) + ' | '
        g.press('A', after=60)
    held = g.rd('wRunBoons', 8)
    check('the boon picked is held from then on',
          ids and held[ids[2] >> 3] >> (ids[2] & 7) & 1 and 'boon from now on' in seen and loop.at_menu(g),
          (list(held), seen[-150:]))
    loop.menu_entry(g, loop.MENU_INFO)
    g.frames(120)
    page = ' '.join(g.screen_text().split())
    shot(g, 'run_page')
    check('the Run page: the stage, mode, tokens and the boon with its description',
          'Stage 2 of 8' in page and 'Casual' in page and 'Reroll' in page and NAMES[ids[2]] in page, page)
    g.press('B', after=120)
    loop.to_menu(g)
    check('B leaves the Run page for the node map', loop.at_menu(g))

    g.load(menu)
    give(g, SPOILS)
    to_boss(g)
    ok = to_spoils(g)
    kinds = list(g.rd('wPickParams', g.rd('wPickCount')))
    shot(g, 'spoils_four')
    check('with the Spoils boon the spoils offer four', ok and len(kinds) == 4
          and kinds[:3] == [PICK_ABILITIES, PICK_CHARMS, PICK_BOONS] and kinds[3] in (PICK_BOONS, PICK_CHARMS)
          and SPOILS not in [i for i, k in zip(g.rd('wPickIDs', 4), kinds) if k == PICK_BOONS], kinds)
    # the ability: given on the party menu
    g.press('A', hold=2, after=40)
    g.press('A', hold=2, after=120)
    seen = ''
    for _ in range(40):
        if loop.at_menu(g):
            break
        seen += ' '.join(g.screen_text().split())[-40:] + ' | '
        g.press('A', after=60)
    check('the ability picked goes to a party Pokemon', loop.at_menu(g) and 'Who gets' in seen, seen[-200:])
    loop.menu_entry(g, loop.MENU_INFO)
    g.frames(120)
    shot(g, 'run_page_two')
    g.press('B', after=120)

    # Home Turf as the spoils: its terrain is asked
    g.load(menu)
    to_boss(g)
    ok = to_spoils(g)
    g.wr('wPickIDs+2', HOME_TURF)
    g.press('R', hold=2, after=40)
    g.press('R', hold=2, after=40)
    g.press('A', hold=2, after=40)
    g.press('A', hold=2, after=120)
    seen = ''
    for _ in range(30):
        t = ' '.join(g.screen_text().split())
        seen += t[-50:] + ' | '
        if 'Psychic' in t:
            break
        g.press('A', after=60)
    shot(g, 'turf_menu')
    g.press('D', after=30)
    g.press('D', after=30)
    g.press('A', after=60)  # Misty
    for _ in range(40):
        if loop.at_menu(g):
            break
        g.press('A', after=60)
    check('Home Turf picked: its terrain is asked and kept',
          ok and 'Which terrain' in seen and g.rd('wHomeTurfTerrain') == 3 and g.rd('wRunBoons') & 1 << HOME_TURF,
          (seen[-160:], g.rd('wHomeTurfTerrain'), g.rd('wRunBoons')))

    for f in (menu, menu + '.script'):
        if os.path.exists(f):
            os.remove(f)
    passed = sum(ok for _, ok in stops.RESULTS)
    print(f'{passed}/{len(stops.RESULTS)} passed')
    sys.exit(0 if passed == len(stops.RESULTS) else 1)


if __name__ == '__main__':
    main()
