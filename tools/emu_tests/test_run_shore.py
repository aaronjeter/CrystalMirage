"""The hub shore's changes between runs (mirage_hub.asm, game/data/run/hub_changes.asm).

  - the blocks: bare at rank 0, each place there from its rank on, all of HubShoreFull at the top;
  - the clearing is reached on foot by the stairs; the player is put back at the arrival point
    from a place nobody can stand on (a save from the old map);
  - Mew from its rank on; the last winning team's Pokémon, up to four, and their lines;
  - a statue per theme whose boss was beaten, the others' pedestals empty; the boss's win notes it;
  - the tent: look and color change, the name stays, B and Done leave.

usage: test_run_shore.py ROM SYM STATE [--shots]
"""
import os
import re
import sys

from battle_test import Game
from harness import LIB
import test_run_stops as stops
import test_run_startboons as sb
import test_run_loop as loop

ROM, SYM, STATE = sys.argv[1:4]
SHOTS = '--shots' in sys.argv
CSE = os.environ.get('CSE', '/root/cse')
W, H = 21, 15
BARE = open(f'{CSE}/game/maps/mirage/HubShore.ablk', 'rb').read()
FULL = open(f'{CSE}/game/maps/mirage/HubShoreFull.ablk', 'rb').read()
RANKS = sb.RANK
TEAM = ['SWAMPERT', 'LEDIAN', 'MANTINE', 'AGGRON', 'PIKACHU']


def check(ok, name):
    loop.check(name, ok)


def text(g):
    return ' '.join(g.screen_text().replace('@', ' ').split())


def shot(g, name):
    if SHOTS:
        g.shot(f'/tmp/shore_{name}.png')


def go(g, x, y, wait=200):
    g.run_script(f'TestScript:\n\twarp HUB_SHORE, {x}, {y}\n\tend\n')
    g.frames(wait)


def leave(g):
    for _ in range(30):
        if not g.rd('wScriptRunning'):
            return True
        g.press('B', after=60)
    return False


def start(g, rank, themes=0):
    g.load(STATE)
    g.wr('wBadges', [0] * 3)
    sb.milestones(g, 0, 1, 2, 3)
    sb.set_rank(g, rank)
    g.wr('wBossThemesBeaten', themes)


def blocks(g):
    a = g.rd('wOverworldMapBlocks', (W + 6) * (H + 6))
    return bytes(a[(y + 3) * (W + 6) + x + 3] for y in range(H) for x in range(W))


def special(g, name, val):
    n = (g.sym[name + 'Special'][1] - g.sym['SpecialsPointers'][1]) // 3
    g.run_script(f'TestScript:\n\topentext\n\tsetval {val}\n\tdb special_command\n\tdw {n}\n'
                 '\twaitbutton\n\tclosetext\n\tend\n')
    g.frames(150)


def objects(g):
    """The map objects that are on the map now (of Celebi, Mew and the four Pokémon)."""
    flags = g.rd('wEventFlags', 400)
    out = []
    for i, e in enumerate(range(6)):
        if e:
            n = int(re.search(r'\d+', str(g.const(f'EVENT_TEMPORARY_UNTIL_MAP_RELOAD_{e}'))).group())
            if flags[n // 8] >> (n % 8) & 1:
                continue
        out.append(i)
    return out


def main():
    g = Game(ROM, SYM, STATE)
    LIB.GB_set_rendering_disabled(g.gb, not SHOTS)

    # the blocks by rank
    start(g, 0); go(g, 19, 19); shot(g, 'rank0')
    check(blocks(g) == BARE, 'rank 0: the bare shore')
    check(objects(g) == [0], f'only Celebi there {objects(g)}')
    src = open(f'{CSE}/game/data/run/hub_changes.asm').read()
    lines = [(m[0], m[1], [int(v.strip().strip('$'), 16 if '$' in v else 10) for v in m[2].split(',')])
             for m in re.findall(r'^\thub_(copy|fill) HUB_(\w+),([^;\n]*)', src, re.M)]
    for rank in sorted({RANKS[t] for _, t, _ in lines}):
        want = bytearray(BARE)
        for kind, t, v in lines:
            if RANKS[t] > rank:
                continue
            for y in range(v[1], v[1] + v[3]):
                for x in range(v[0], v[0] + v[2]):
                    want[y * W + x] = FULL[y * W + x] if kind == 'copy' else v[4]
        start(g, rank); go(g, 19, 19)
        got = blocks(g)
        check(got == bytes(want), f'rank {rank}: its blocks {[(i % W, i // W) for i in range(W * H) if got[i] != want[i]][:5]}')
    check(got == FULL, 'the top rank: the whole finished shore')
    check(objects(g) == [0, 1], f'Mew is there too {objects(g)}')

    # on foot: from Celebi up both stairs to the plaza
    go(g, 20, 19)
    for _ in range(18):
        g.press('U', hold=16, after=4)
    shot(g, 'plaza')
    check(g.rd('wYCoord') <= 6, f'the plaza is reached on foot (y {g.rd("wYCoord")})')
    start(g, 0); go(g, 20, 19)
    for _ in range(18):
        g.press('U', hold=16, after=4)
    low = g.rd('wYCoord')
    check(low > 8, f'rank 0: the clearing is closed (y {low})')

    # an old save's place, in the trees
    start(g, 0); go(g, 10, 9, 400)
    check((g.rd('wXCoord'), g.rd('wYCoord')) == (19, 19), 'from a place nobody can stand on: the arrival point')

    # statues
    start(g, 30, 0b10110101); go(g, 19, 6); shot(g, 'statues')
    row = blocks(g)[2 * W:3 * W]
    check([row[x] for x in (7, 8, 11, 12)] == [0x1f, 0x4b, 0x6e, 0x75], f'statues by theme {[hex(row[x]) for x in (7, 8, 11, 12)]}')
    for x, word in ((14, 'For the boss of the Forest'), (15, 'bare pedestal')):
        go(g, x, 5)
        g.press('U', hold=3, after=30); g.press('A', after=150)
        check(word in text(g), f'statue {x - 14}: {text(g)[-60:]}')
        leave(g)
    start(g, 5); g.wr('wStageNumber', 2); g.wr('wBossThemesBeaten', 1)
    stops.asm(g, '\tfarcall MirageNoteBossTheme\n', farcalls=('MirageNoteBossTheme',))
    v = g.rd('wBossThemesBeaten')
    check(v & 1 and bin(v).count('1') in (1, 2), f'the boss of a stage is noted {v:08b}')

    # the last winning team
    start(g, 30, 0xff)
    g.set_party([(t, 60, None, ['TACKLE']) for t in TEAM[:2]])
    stops.asm(g, '\tfarcall RecordHallOfFameTeam\n', farcalls=('RecordHallOfFameTeam',))
    go(g, 19, 19)
    check(objects(g) == [0, 1, 2, 3], f'a team of two: two Pokémon on the shore {objects(g)}')
    start(g, 30, 0xff)
    g.set_party([(t, 60, None, ['TACKLE']) for t in TEAM])
    stops.asm(g, '\tfarcall RecordHallOfFameTeam\n', farcalls=('RecordHallOfFameTeam',))
    go(g, 12, 20); shot(g, 'res1')
    check(objects(g) == [0, 1, 2, 3, 4, 5], f'a team of five: four of them {objects(g)}')
    go(g, 31, 21); shot(g, 'res2')
    go(g, 19, 13); shot(g, 'res34')
    for i in range(4):
        special(g, 'MirageResidentText', i)
        check(TEAM[i].capitalize() in text(g), f'its line: {text(g)[-60:]}')
        shot(g, f'line{i}')
        leave(g)

    # the tent
    start(g, 18); go(g, 9, 20)
    g.press('U', hold=3, after=30); g.press('A', after=60)
    check(g.rd('wScriptRunning') == 0, 'no tent before its rank')
    start(g, 30); name = g.rd('wPlayerName', 8); go(g, 9, 20)
    look = (g.rd('wPlayerCharacter'), g.rd('wPlayerColor'))

    def enter():
        g.press('U', hold=3, after=30)
        for _ in range(6):
            g.press('A', after=90)
            if 'The Tent' in text(g):
                break
        g.frames(100)
    enter(); shot(g, 'tent1')
    t = text(g)
    check('The Tent' in t and 'Name' not in t and 'Done' in t, f'the tent: {t}')
    g.press('R', after=60); g.press('D', after=30); g.press('R', after=60); shot(g, 'tent2')
    now = (g.rd('wPlayerCharacter'), g.rd('wPlayerColor'))
    check(now[0] != look[0] and now[1] != look[1], f'look and color change {look} -> {now}')
    g.press('D', after=30)
    check('Back to the' in text(g), 'the last row leaves')
    g.press('D', after=30)
    check('Your look' in text(g), 'below it: the first row, Style')
    g.press('U', after=30); g.press('A', after=300); leave(g); shot(g, 'after')
    check(g.rd('wPlayerName', 8) == name, 'the name stays')
    check((g.rd('wPlayerCharacter'), g.rd('wPlayerColor')) == now, 'the new look stays')
    pal = g.const('OBJECT_PAL_INDEX')
    check(g.rd(f'wObjectStructs+{pal}') == now[1], 'the outfit has its color on the map')
    x = g.rd('wXCoord')
    g.press('L', hold=16, after=30); shot(g, 'walk')
    check(g.rd('wXCoord') == x - 1, 'the player walks on')
    g.press('R', hold=16, after=30); enter(); g.press('B', after=300); leave(g)
    check('The Tent' not in text(g) and not g.rd('wScriptRunning'), 'B leaves the tent')


    good = sum(bool(ok) for _, ok in loop.RESULTS)
    print(f'{good}/{len(loop.RESULTS)} passed')
    sys.exit(0 if good == len(loop.RESULTS) else 1)


if __name__ == '__main__':
    main()
