"""Crystal Mirage's classic mode (roguelike-m7.md, part A): fallen Pokemon and the battle mark.

  - classic: sRunBattleMark is set during a battle and cleared after it; after a win each
    fainted party Pokemon is in the fallen box and out of the party; a Revive lists the
    fallen and brings one back with half its HP, a Max Revive with all of it; with nobody
    fallen the item says so and is kept; the PC shows the fallen box and nothing leaves it;
  - classic: Continue after a reset in the middle of a battle: the run is lost, on the hub;
  - casual: no mark; a fainted Pokemon stays in the party after a win; Continue after a
    reset in a battle is back on the node map with the run going on.

usage: test_run_fallen.py ROM SYM STATE [--shots]
"""
import os
import sys

from harness import H
import test_run_loop as loop
import test_run_stops as stops
from test_run_stops import check

ROM, SYM, STATE = sys.argv[1:4]
SHOTS = '--shots' in sys.argv
RUN_ACTIVE = 1


def mark(g):
    bank, addr = g.sym['sRunBattleMark']
    return g.cart_ram()[bank * 0x2000 + addr - 0xA000]


def party(g):
    PL = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
    n = g.rd('wPartyCount')
    return [(g.rd(f'wPartySpecies+{i}'), g.rd(f'wPartyMon1HP+{i * PL}', 2), g.rd(f'wPartyMon1MaxHP+{i * PL}', 2))
            for i in range(n)]


def to_battle(g, faint=()):
    """A stage 1 trainer stop, up to its battle's first menu; the party Pokemon `faint` at 0 HP."""
    stops.take(g, stops.NODE_TRAINER)
    PL = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
    for i in faint:
        g.wr(f'wPartyMon1HP+{i * PL}', [0, 0])
    g.wr('hLastTalked', 1)
    stops.farsjump(g, 'MirageStopTrainer1Script')
    for _ in range(8):
        if g.in_battle():
            break
        g.press('A', after=60)
    for _ in range(80):
        if stops.battle_menu(g):
            break
        g.frames(10)


def use(g, item, presses):
    """Gives the item and uses it from a script; `presses` after its screen is up. Returns the
    texts seen and how many of the item are left."""
    g.run_script(f'TestScript:\n\tgiveitem {item}\n\tcallasm .code\n\tend\n.code\n\tld hl, {item}\n'
                 f'\tcall {g.sym["GetItemIDFromIndex"][1]}\n\tld [{g.sym["wCurItem"][1]}], a\n'
                 f'\tcall {g.sym["DoItemEffect"][1]}\n\tret\n')
    g.frames(120)
    seen = [' '.join(g.screen_text().split())]
    if SHOTS:
        g.shot(f'/tmp/fallen_{item.lower()}.png')
    for n, p in enumerate(presses):
        g.press(p, after=60)
        seen.append(' '.join(g.screen_text().split()))
        if SHOTS:
            g.shot(f'/tmp/fallen_{item.lower()}_{n}.png')
    for _ in range(40):
        if not g.rd('wScriptRunning'):
            break
        g.press('A', after=30)
    g.run_script(f'TestScript:\n\tcheckitem {item}\n\tend\n')
    g.frames(30)
    return seen, g.rd('wScriptVar')


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    g.wr('wBadges', [0, 0, 0])
    loop.start_run(g, classic=True, alone=False)
    loop.to_menu(g)
    with open('fallen_classic.sav', 'wb') as f:
        f.write(bytes(g.cart_ram()))
    start = party(g)
    check('a classic run starts with four Pokemon and no mark', len(start) == 4 and mark(g) == 0, (start, mark(g)))

    to_battle(g, faint=(1, 2))
    check('classic: the mark is set during a battle', mark(g) == 1, mark(g))
    with open('fallen_battle.sav', 'wb') as f:
        f.write(bytes(g.cart_ram()))
    stops.fight(g, win=True)
    now = party(g)
    check('after the win the two fainted Pokemon are out of the party, the others in order',
          [p[0] for p in now] == [start[0][0], start[3][0]] and g.rd('wRunFlags') & RUN_ACTIVE,
          ([p[0] for p in now], [p[0] for p in start]))
    check('the mark is cleared after the battle', mark(g) == 0, mark(g))
    g.frames(60)

    seen, left = use(g, 'REVIVE', ['A'])
    now = party(g)
    half = (start[1][2][0] << 8 | start[1][2][1]) // 2
    check('a Revive lists the fallen; the first comes back to the party with half its HP; the item is used up',
          'Revive whom?' in seen[0] and len(now) == 3 and now[2][0] == start[1][0]
          and (now[2][1][0] << 8 | now[2][1][1]) == half and left == 0 and 'came back' in ' '.join(seen),
          (seen, now, half, left))
    seen, left = use(g, 'MAX_REVIVE', ['B'])
    check('B leaves the list: nobody comes back, the item is kept', len(party(g)) == 3 and left == 1, (seen, left))
    g.run_script('TestScript:\n\ttakeitem MAX_REVIVE\n\tend\n')
    g.frames(30)
    seen, left = use(g, 'MAX_REVIVE', ['A'])
    now = party(g)
    check('a Max Revive brings the other back with all its HP',
          len(now) == 4 and now[3][0] == start[2][0] and now[3][1] == now[3][2] and left == 0, (seen, now, left))
    seen, left = use(g, 'REVIVE', [])
    check('with nobody fallen the item says so and is kept',
          'No one has fallen' in ' '.join(seen) and left == 1 and len(party(g)) == 4, (seen, left))

    # a Pokemon sent to the PC goes to the run box, also after the PC last showed the fallen box
    g.wr('wCurBox', 1)
    g.run_script('TestScript:\n\tgivepoke PIDGEY, 5\n\tgivepoke RATTATA, 5\n\tgivepoke SENTRET, 5\n\tend\n')
    for _ in range(40):
        g.press('B', after=30)
        if not g.rd('wScriptRunning'):
            break
    seen, left = use(g, 'REVIVE', [])
    check('with the fallen box shown last, a seventh Pokemon still goes to the run box',
          len(party(g)) == 6 and 'No one has fallen' in ' '.join(seen), (len(party(g)), seen))

    # Continue after a reset in the middle of that battle
    h = loop.boot_continue('fallen_battle.sav')
    for _ in range(12):
        if loop.where(h) == loop.HUB and not h.rd('wScriptRunning'):
            break
        h.press('A', after=120)
    check('classic: Continue after leaving a battle: the run is lost, on the hub, the mark gone',
          loop.where(h) == loop.HUB and not h.rd('wRunFlags') & RUN_ACTIVE and mark(h) == 0,
          (loop.where(h), h.rd('wRunFlags'), mark(h)))
    h = loop.boot_continue('fallen_classic.sav')
    check('classic: Continue from the checkpoint itself goes on', loop.at_menu(h) and h.rd('wRunFlags') & RUN_ACTIVE,
          (loop.where(h), h.rd('wRunFlags')))

    # casual
    g.load(STATE)
    g.wr('wBadges', [0, 0, 0])
    loop.start_run(g, classic=False, alone=False)
    loop.to_menu(g)
    start = party(g)
    to_battle(g, faint=(1,))
    check('casual: no mark during a battle', mark(g) == 0, mark(g))
    with open('fallen_casual.sav', 'wb') as f:
        f.write(bytes(g.cart_ram()))
    stops.fight(g, win=True)
    now = party(g)
    check('casual: the fainted Pokemon stays in the party, fainted',
          [p[0] for p in now] == [p[0] for p in start] and now[1][1] == [0, 0], now)
    h = loop.boot_continue('fallen_casual.sav')
    check('casual: Continue after leaving a battle is back on the node map, the run going on',
          loop.at_menu(h) and h.rd('wRunFlags') & RUN_ACTIVE, (loop.where(h), h.rd('wRunFlags')))

    for f in ('fallen_classic.sav', 'fallen_battle.sav', 'fallen_casual.sav'):
        if os.path.exists(f):
            os.remove(f)
    passed = sum(ok for _, ok in stops.RESULTS)
    print(f'{passed}/{len(stops.RESULTS)} passed')
    sys.exit(0 if passed == len(stops.RESULTS) else 1)


if __name__ == '__main__':
    main()
