"""Crystal Mirage's pact stop and pacts (roguelike-m7.md, part D):

  - the pact stop: three offered pacts with their blessings and curses; B walks away and the
    stop stays; A and Yes seals one: it is held, and the stop is done;
  - Glass Cannon: damage x1.5; Storm Front: a tailwind for three turns, Trick Room in a boss
    battle only; Fortress: every extras slot open, Stealth Rock and Spikes on the player's side;
  - Hubris: a boss has one more gimmick and gives two spoils picks;
  - Undying: no Recovery picks; the fallen come back after a boss.

usage: test_run_pacts.py ROM SYM STATE [--shots]
"""
import os
import sys

from harness import H
import test_run_loop as loop
import test_run_stops as stops
import test_run_picks as picks
import test_run_bosses as bosses
import test_run_fallen as fallen
import test_run_boons as boons
from test_run_stops import check, asm

ROM, SYM, STATE = sys.argv[1:4]
SHOTS = '--shots' in sys.argv
NODE_PACT = 8
FIRST = 11
AVARICE, ELITE, GLASS, HUBRIS, MIRROR, UNDYING, STORM, FORTRESS, BLITZ, DOPPEL, SWARM, HOURGLASS = range(FIRST, FIRST + 12)
NAMES = ['Avarice', 'Elite Few', 'Glass Cannon', 'Hubris', 'Mirror World', 'Undying', 'Storm Front', 'Fortress',
         'Blitz', 'Doppelganger', 'Swarm', 'Hourglass']


def shot(g, name):
    if SHOTS:
        g.shot(f'/tmp/pact_{name}.png')


def held(g, n):
    return g.rd('wRunBoons', 8)[n >> 3] >> (n & 7) & 1


def offered(g):
    return list(rom_bytes(g, 'RunPactsOffered', 12))


def rom_bytes(g, label, n):
    return stops.rom_at(g, label, n)


def to_pact(g):
    """The pact stop from the node menu, Celebi talked to, up to the pact screen."""
    stops.take(g, NODE_PACT)
    g.frames(60)
    return talk(g)


def talk(g):
    g.wr('hLastTalked', 3)
    stops.farsjump(g, 'MirageStopNpcScript')
    seen = ''
    for _ in range(10):
        t = ' '.join(g.screen_text().split())
        seen += t + ' | '
        if 'Price:' in t or not g.rd('wScriptRunning'):
            break
        g.press('A', after=60)
    return seen


def bits(n):
    return bin(n).count('1')


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    # (every stage's boss a trainer: these checks are of trainer bosses; a boss Pokémon's are test_run_bosses')
    bosses.boss_kinds(g)
    g.wr('wBadges', [0, 0, 0])
    loop.start_run(g, classic=True, alone=False)
    loop.to_menu(g)
    for stat in ('MaxHP', 'HP', 'Attack', 'SpclAtk', 'Speed'):
        g.wr(f'wPartyMon1{stat}', [3, 0xe7])
    menu = 'pacts_menu.state'
    g.save(menu)
    built = offered(g)

    # the pact stop
    seen = to_pact(g)
    shot(g, 'screen')
    ids = list(g.rd('wBoonsList', 3))
    page = ' '.join(g.screen_text().split())
    check('the pact stop offers three different built pacts, the first with its blessing and its curse',
          len(set(ids)) == 3 and all(FIRST <= i < FIRST + 12 and built[i - FIRST] for i in ids)
          and all(NAMES[i - FIRST] in page for i in ids) and 'Price:' in page, (ids, page[-200:], seen[:80]))
    g.press('D', after=30)
    shot(g, 'second')
    g.press('B', after=120)
    t = ''
    for _ in range(6):
        t += ' '.join(g.screen_text().split()) + ' | '
        if not g.rd('wScriptRunning'):
            break
        g.press('A', after=60)
    check('B walks away: no pact, and the stop stays', 'Not now' in t and not any(held(g, i) for i in ids)
          and 'Price:' in talk(g), t[-120:])
    g.press('A', after=60)
    shot(g, 'ask')
    asked = ' '.join(g.screen_text().split())
    g.press('A', after=120)
    t = ''
    for _ in range(8):
        t += ' '.join(g.screen_text().split()) + ' | '
        if not g.rd('wScriptRunning') or 'sealed' in t:
            break
        g.press('A', after=60)
    check('A and Yes seals the pact: it is held', 'Take this pact?' in asked and held(g, ids[0])
          and NAMES[ids[0] - FIRST] in t and 'sealed' in t, (asked[-40:], t[-160:], list(g.rd('wRunBoons', 8))))
    for _ in range(80):  # (Mirror World's picks or Doppelganger's choice, if that was the pact)
        if not g.rd('wScriptRunning'):
            break
        g.press('B' if 'now?' in g.screen_text() else 'A', after=60)
    t = talk(g)
    check('the stop is done after it', 'A pact is a' in t, t[-80:])
    for _ in range(6):
        if not g.rd('wScriptRunning'):
            break
        g.press('A', after=60)
    loop.leave_stop(g)
    loop.to_menu(g)
    loop.menu_entry(g, loop.MENU_INFO)
    g.frames(120)
    shot(g, 'run_page')
    page = ' '.join(g.screen_text().split())
    check('the Run page shows the pact with its curse', NAMES[ids[0] - FIRST] in page and 'Price:' in page, page[-160:])
    g.press('B', after=120)

    # Glass Cannon
    g.load(menu)
    stops.take(g, stops.NODE_EVENT, 4)  # (a rest spot: scripts can run)
    code = '\tld hl, wCurDamage\n\txor a\n\tld [hli], a\n\tld [hl], 100\n\tfarcall MirageDamageBoost\n'
    asm(g, code, farcalls=('MirageDamageBoost',), labels=('wCurDamage',))
    plain = g.rd('wCurDamage', 2)
    boons.give(g, GLASS)
    asm(g, code, farcalls=('MirageDamageBoost',), labels=('wCurDamage',))
    check('Glass Cannon: damage x1.5 (none without it)', (plain, g.rd('wCurDamage', 2)) == ([0, 100], [0, 150]),
          (plain, g.rd('wCurDamage', 2)))

    # Fortress: the slots
    code = '\tld e, 1\n\tfarcall ExtraSlotOpen\n\tld a, 0\n\tadc a\n\tld [wStringBuffer1], a\n'
    g.load(menu)
    stops.take(g, stops.NODE_EVENT, 4)
    asm(g, code, farcalls=('ExtraSlotOpen',), labels=('wStringBuffer1',))
    plain = g.rd('wStringBuffer1')
    boons.give(g, FORTRESS)
    asm(g, code, farcalls=('ExtraSlotOpen',), labels=('wStringBuffer1',))
    check('Fortress: the second ability slot is open at stage 1 (closed without it)',
          (plain, g.rd('wStringBuffer1')) == (0, 1), (plain, g.rd('wStringBuffer1')))

    # Undying: no Recovery
    code = '\tld a, 0\n\tfarcall MiragePickTheme\n\tld [wStringBuffer1], a\n'
    asm(g, code, farcalls=('MiragePickTheme',), labels=('wStringBuffer1',))
    plain = g.rd('wStringBuffer1')
    boons.give(g, UNDYING)
    asm(g, code, farcalls=('MiragePickTheme',), labels=('wStringBuffer1',))
    check('Undying: a Recovery pick becomes a Utility pick', (plain, g.rd('wStringBuffer1')) == (0, 3),
          (plain, g.rd('wStringBuffer1')))

    # Storm Front and Fortress as battles start
    g.load(menu)
    boons.give(g, STORM, FORTRESS)
    fallen.to_battle(g)
    g.frames(240)  # (the pacts' texts come one after another before the first menu)
    shot(g, 'battle')
    side = g.rd('wSideHazards')
    check('a trainer battle: Storm Front\'s tailwind, no Trick Room; Fortress\'s rocks and Spikes on the player\'s side',
          g.rd('wTailwindCounts') & 15 == 3 and g.rd('wTrickRoomCount') == 0 and side >> 4 & 1 and side & 3 == 1,
          (g.rd('wTailwindCounts'), g.rd('wTrickRoomCount'), side))
    g.load(menu)
    boons.give(g, STORM)
    boons.to_boss(g)
    check('a boss battle: Storm Front\'s Trick Room', g.rd('wTrickRoomCount') == 5 and g.rd('wTailwindCounts') & 15 == 3,
          (g.rd('wTrickRoomCount'), g.rd('wTailwindCounts')))

    # Hubris
    g.load(menu)
    boons.to_boss(g)
    plain = g.rd('wRunBossGimmick')
    g.load(menu)
    boons.give(g, HUBRIS)
    boons.to_boss(g)
    more = g.rd('wRunBossGimmick')
    check('Hubris: the boss has one more gimmick', bits(more) == bits(plain) + 1, (plain, more))
    first = boons.to_spoils(g)
    g.press('A', hold=2, after=40)
    g.press('A', hold=2, after=120)
    g.wr('wPickFlags', 0)
    second = False
    for _ in range(60):
        if g.rd('wPickFlags') & boons.PICK_MIXED and g.screen_text().split():
            second = True
            break
        if loop.at_menu(g):
            break
        g.press('A', after=60)
    shot(g, 'second_spoils')
    check('and gives a second spoils pick', first and second, (first, second))

    # Undying: the fallen come back after a boss
    g.load(menu)
    boons.give(g, UNDYING)
    PL = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
    before = g.rd('wPartyCount')
    boons.to_boss(g)
    g.wr(f'wPartyMon1HP+{PL}', [0, 0])
    bosses.win_battle(g)
    seen = ''
    low = before
    for _ in range(240):
        if loop.at_menu(g):
            break
        low = min(low, g.rd('wPartyCount'))
        t = g.screen_text()
        seen += ' '.join(t.split())[-40:] + ' | '
        if picks.pick_shown(g) and g.rd('wPickCount'):
            g.press('A', hold=2, after=40)
            g.press('A', hold=2, after=120)
            continue
        g.press('B' if 'PC first' in t or 'earning' in t else 'A', after=60)
    check('Undying: a Pokemon fallen at the boss is back after it',
          low == before - 1 and g.rd('wPartyCount') == before and 'fallen are' in seen and loop.at_menu(g),
          (before, low, g.rd('wPartyCount'), seen[-300:]))

    # Mirror World: the type chart
    g.load(menu)
    stops.take(g, stops.NODE_EVENT, 4)
    code = ''.join(f'\tld a, {v}\n\tfarcall MirageTypeMatchup\n\tld [wStringBuffer1 + {i}], a\n'
                   for i, v in enumerate((20, 10, 5, 0)))
    args = dict(farcalls=('MirageTypeMatchup',), labels=('wStringBuffer1',))
    asm(g, code, **args)
    plain = list(g.rd('wStringBuffer1', 4))
    boons.give(g, MIRROR)
    asm(g, code, **args)
    check('Mirror World: type matchups are turned around (not without it)',
          (plain, list(g.rd('wStringBuffer1', 4))) == ([20, 10, 5, 0], [5, 10, 20, 20]),
          (plain, list(g.rd('wStringBuffer1', 4))))

    # Blitz: priority and HP
    code = ('\tld hl, wBattleMonAbility\n\tld b, 1\n\tfarcall MirageBlitzPriority\n\tld a, b\n\tld [wStringBuffer1], a\n'
            '\tld hl, wEnemyMonAbility\n\tld b, 1\n\tfarcall MirageBlitzPriority\n\tld a, b\n\tld [wStringBuffer1 + 1], a\n')
    args = dict(farcalls=('MirageBlitzPriority',), labels=('wStringBuffer1', 'wBattleMonAbility', 'wEnemyMonAbility'))
    g.load(menu)
    stops.take(g, stops.NODE_EVENT, 4)
    asm(g, code, **args)
    plain = list(g.rd('wStringBuffer1', 2))
    boons.give(g, BLITZ)
    asm(g, code, **args)
    check('Blitz: the player\'s moves go one priority higher, the foe\'s don\'t',
          (plain, list(g.rd('wStringBuffer1', 2))) == ([1, 1], [2, 1]), (plain, list(g.rd('wStringBuffer1', 2))))
    g.load(menu)
    boons.give(g, BLITZ)
    g.wr('wPartyMon1MaxHP', [0, 40])
    g.wr('wPartyMon1HP', [0, 40])
    fallen.to_battle(g)
    shot(g, 'blitz')
    check('Blitz: in battle the player\'s Pokemon has half its HP',
          (g.rd('wBattleMonMaxHP', 2), g.rd('wBattleMonHP', 2), g.rd('wPartyMon1MaxHP', 2)) == ([0, 20], [0, 20], [0, 40]),
          (g.rd('wBattleMonMaxHP', 2), g.rd('wBattleMonHP', 2), g.rd('wPartyMon1MaxHP', 2)))

    # Avarice: five items a pick; Centers don't heal
    g.load(menu)
    boons.give(g, AVARICE)
    stops.take(g, stops.NODE_ITEM, 3)  # a Utility pick
    for _ in range(40):
        if picks.pick_shown(g):
            break
        g.frames(10)
    shot(g, 'avarice')
    check('Avarice: an item pick offers five', g.rd('wPickCount') == 5, g.rd('wPickCount'))
    g.load(menu)
    boons.give(g, AVARICE)
    g.wr('wPartyMon1HP', [0, 7])
    stops.take(g, stops.NODE_CENTER)
    g.frames(60)
    g.wr('hLastTalked', 1)
    stops.farsjump(g, 'StopCenterNurseScript')
    t = ''
    for _ in range(12):
        t += ' '.join(g.screen_text().split()) + ' | '
        if not g.rd('wScriptRunning'):
            break
        g.press('A', after=60)
    check('and the Center won\'t heal', 'pact' in t and g.rd('wPartyMon1HP', 2) == [0, 7], (t[-120:], g.rd('wPartyMon1HP', 2)))

    # Mirror World's and Doppelganger's blessings, from the pact stop
    g.load(menu)
    to_pact(g)
    g.wr('wBoonsList', MIRROR)
    g.press('A', after=60)
    g.press('A', after=120)
    modes = []
    g.wr('wPickMode', 0)
    for _ in range(80):
        if not g.rd('wScriptRunning'):
            break
        if g.rd('wPickMode') and g.rd('wPickMode') not in modes:  # the next pick is up
            modes.append(g.rd('wPickMode'))
            shot(g, f'mirror_{len(modes)}')
        g.press('B' if 'now?' in g.screen_text() else 'A', after=60)
    check('Mirror World\'s blessing: an Ability pick, then a Charm pick', held(g, MIRROR) and modes[:2] == [4, 3], modes)
    g.load(menu)
    before = list(g.rd('wPartySpecies', g.rd('wPartyCount')))
    to_pact(g)
    g.wr('wBoonsList', DOPPEL)
    g.press('A', after=60)
    g.press('A', after=120)
    t = ''
    for k in range(40):
        if not g.rd('wScriptRunning'):
            break
        s = ' '.join(g.screen_text().split())
        t += s[-40:] + ' | '
        g.press('A', after=60)
    now = list(g.rd('wPartySpecies', g.rd('wPartyCount')))
    PL = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
    a, b = (g.rd(f'wPartyMon1Species+{i * PL}', 30) for i in (0, len(now) - 1))
    check('Doppelganger\'s blessing: a copy of the chosen Pokemon joins the party',
          held(g, DOPPEL) and now == before + [before[0]] and a == b and 'stands by you' in t, (before, now, t[-160:]))

    for f in (menu, menu + '.script'):
        if os.path.exists(f):
            os.remove(f)
    passed = sum(ok for _, ok in stops.RESULTS)
    print(f'{passed}/{len(stops.RESULTS)} passed')
    sys.exit(0 if passed == len(stops.RESULTS) else 1)


if __name__ == '__main__':
    main()
