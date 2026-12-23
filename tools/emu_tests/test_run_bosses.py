"""Crystal Mirage's stand-in bosses and stage-ups (M5, roguelike-m5.md), session 4.

Checks that:
  - every boss type has a stand-in leader (MirageBossStandins) and every Champion one;
  - a stage's boss (NodeMap .Boss) is the stage boss type's stand-in, with the stage's
    team size, at the stage level + 1; the Champion's at its level + 2, with 6;
  - after the boss is beaten: the party is healed, the PC is offered (No skips it), then a
    pick of Power items from one band on; the chosen one is packed; on to the next stage;
  - the next stage's start raises the party to its level: a Charmander raised from 10 to
    18 keeps its moves (the level 11-18 moves are left for the Moves list) and evolves into Charmeleon.

usage: test_run_bosses.py ROM SYM STATE   (STATE: an overworld state, as boot.py makes)
"""
import re
import sys

from harness import H, Driver, at_menu as battle_menu
import test_run_loop as loop
import test_run_stops as stops
from test_run_stops import asm, check, rom_at, rom_word, word_at, RAW
from test_run_picks import to_index, indexes, pick_shown, choose, has_item, species_index, set_starter, pool_list

ROM, SYM, STATE = sys.argv[1:4]
NUM_TYPES, NUM_CHAMPIONS = 18, 6
POOL_POWER = 1


def const_index(path, name):
    n = 0
    for line in open(f'{stops.CSE}/{path}'):
        m = re.match(r'\s*const (\w+)', line)
        if m:
            if m.group(1) == name:
                return n
            n += 1
        elif re.match(r'\s*const_def', line):
            n = 0
    raise KeyError(name)


def move_indexes(g):
    return {to_index(g, 'move', m) for m in g.rd('wPartyMon1Moves', 4) if m}


POCKETS = ('wNumBalls', 'wNumBerries', 'wNumHeldItems', 'wNumItems', 'wNumKeyItems', 'wNumMedicine',
           'wNumTrainingItems', 'wNumTreasures')


def pack_count(g):
    """The items in the Pack's pockets, quantities added (read from RAM: a script may be running)."""
    total = 0
    for p in POCKETS:
        n = g.rd(p)
        d = g.rd(f'{p}+1', 2 * n) if n else []
        total += sum(d[i + 1] for i in range(0, 2 * n, 2))
    return total


def standins(g):
    out, off = {}, 0
    while True:
        t = rom_at(g, 'MirageBossStandins', 3, off)
        if t[0] == 0xff:
            return out
        out[t[0]] = (t[1], t[2])
        off += 3


def decline(g):
    """Declines a level-up's new move (Delete a move? No; Stop learning? Yes). True if one showed."""
    did = False
    for _ in range(20):
        t = g.screen_text()
        if 'Stop learning' in t or 'stop learning' in t:
            g.press('A', hold=3, after=60)
        elif 'Delete' in t or 'delete' in t or 'learn more' in t or 'trying' in t:
            g.press('B', hold=3, after=60)
        elif 'PP/' in t or 'Pow/' in t:
            g.press('B', hold=3, after=60)
        else:
            return did
        did = True
    return did


def win_battle(g):
    for _ in range(80):
        if battle_menu(g) or not g.in_battle():
            break
        g.frames(10)

    def pre(gg):
        gg.wr('wEnemyMonHP', [0, 1])
        gg.wr('wBattleMonMaxHP', [3, 0xe7])
        gg.wr('wBattleMonHP', [3, 0xe7])
    d = Driver(g)
    turns = 0
    for _ in range(80):
        if not g.in_battle():
            break
        for _ in range(60):
            if battle_menu(g) or not g.in_battle():
                break
            g.wr('wBattleMonHP', g.rd('wBattleMonMaxHP', 2))
            if not decline(g):
                g.press('B', hold=3, after=10)
        if not g.in_battle():
            break
        if not battle_menu(g):
            continue
        mv = [to_index(g, 'move', m) if m else 0 for m in g.rd('wBattleMonMoves', 4)]
        n = sum(1 for m in mv if m)
        slot = turns % max(n, 1)  # each move in turn (some are status moves)
        turns += 1
        try:
            if d.turn(slot, pre) == 'ended':
                break
        except (RuntimeError, AssertionError):  # a level-up's move prompt: declined
            decline(g)


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    loop.start_run(g, classic=True)
    loop.to_menu(g)

    s = standins(g)
    check('every boss type has a stand-in leader', len(s) == NUM_TYPES and all(t in s for t in g.rd('wRunBossTypes', 8)),
          sorted(s))
    ch = rom_at(g, 'MirageChampionStandins', 2 * NUM_CHAMPIONS)
    check('every Champion has a stand-in', all(ch[i] for i in range(0, 12, 2)), ch)

    # the stage 1 boss
    charmander = species_index('CHARMANDER')
    set_starter(g, charmander)
    old_moves = move_indexes(g)
    g.wr('wRerollTokens', 1)
    g.wr('wPartyMon1HP', [0, 1])
    t1 = g.rd('wRunBossTypes')
    stops.take(g, 7)  # NODE_BOSS
    for _ in range(80):
        if g.in_battle():
            break
        g.press('A', after=30)
    cls, tid = g.rd('wOtherTrainerClass'), g.rd('wOtherTrainerID')
    lv = g.rd('wOTPartyMon1Level')
    check('stage 1 boss: the boss type\'s stand-in, team of 4, level 11',
          (cls, tid) == s[t1] and g.rd('wOTPartyCount') == 4 and lv == 11,
          (t1, cls, tid, s.get(t1), g.rd('wOTPartyCount'), lv))
    exp = g.rd('wPartyMon1Exp', 3)
    win_battle(g)
    check('no EXP from a battle in a run', g.rd('wPartyMon1Exp', 3) == exp and g.rd('wPartyMon1Level') == 10, g.rd('wPartyMon1Exp', 3))
    healed = pc = False
    reloaded = None
    for _ in range(60):
        t = g.screen_text()
        if 'healed' in t:
            if reloaded is None:
                reloaded = g.rd('wMapStatus') == 2  # MAPSTATUS_HANDLE: no reload is waiting
            healed = g.rd('wPartyMon1HP', 2) == g.rd('wPartyMon1MaxHP', 2)
        if 'PC first' in t:
            pc = True
            g.wr('wPickCount', 0)
            g.press('A', after=90)  # Yes: into the PC and out again
            for _ in range(60):
                if g.rd('wPickCount') == 3:
                    break
                g.press('B', after=40)
            g.frames(90)
            break
        g.press('A', after=60)
    check('the map is reloaded before the script goes on', reloaded, reloaded)
    check('after the boss: healed, then the PC offered', healed and pc, (healed, pc))
    shown = indexes(g, 'item')
    band = stops.stage_row(g, 1)[8]
    up = pool_list(g, POOL_POWER, min(band + 1, 2))
    check('the boss pick: 3 Power items from one band on', len(shown) == 3
          and all(i in up for i in shown), (shown, band, up))
    hint = 'Reroll' in g.screen_text()
    g.press('SEL', hold=2, after=60)
    for _ in range(40):
        g.frames(15)
        if pick_shown(g) and indexes(g, 'item') != shown:
            break
    again = indexes(g, 'item')
    check('Select at the boss pick rerolls it once: other Power items, the token used',
          hint and again != shown and len(again) == 3 and all(i in up for i in again)
          and g.rd('wRerollTokens') == 0 and 'Reroll' not in g.screen_text(), (shown, again, g.rd('wRerollTokens')))
    shown = again
    before = pack_count(g)
    choose(g)
    got = shown[0] if shown else 0
    stage = 0
    took = False
    readable = None
    for _ in range(60):
        t = g.screen_text()
        took |= 'took' in t
        if loop.at_menu(g):
            break
        if ('trying to' in t or 'Moves learned' in t) and readable is None:
            pal = g.rd('wBGPals2', 64)
            readable = all(pal[p * 8:p * 8 + 2] != pal[p * 8 + 6:p * 8 + 8] for p in (0, 7))
        if 'Stop learning' in t or 'stop learning' in t:
            g.press('B', after=60)  # No: keep learning
            continue
        g.press('A', after=90)
    stage = g.rd('wRunStage')
    check('the chosen item is packed (one more item in the Pack); on to stage 2', took and pack_count(g) == before + 1 and stage == 2, (took, got, stage))

    # the stage-up (the node map's scene ran MirageSetStageLevel)
    sp = to_index(g, 'mon', g.rd('wPartySpecies'))
    lv = g.rd('wPartyMon1Level')
    moves = move_indexes(g)
    want = {const_index('constants/move_constants.asm', m) for m in ('SCARY_FACE', 'FLAME_CHARGE')}
    check('stage 2: raised to 18 and evolved into Charmeleon', lv == 18 and sp == species_index('CHARMELEON'),
          (lv, sp))
    flags = g.rd('wPartyMon1Flags')
    check('the level 11-18 moves are left for the Moves list: the moves kept, the Pokémon marked',
          not want & moves and flags & 1 << 6, (old_moves, moves, want, flags))

    check("the stage-up's move texts can be read (the text palettes aren't blank)", readable, readable)

    # the Champion (outside a run: wStageNumber set to the Champion stage)
    g = H(ROM, None, SYM)
    g.load(STATE)
    g.wr('wStageNumber', 9)
    g.wr('wRunChampion', 2)
    g.wr('wBaseLevel', 68)  # the party's level, as the node map sets it
    asm(g, '\tfarcall MirageLoadBoss\n', farcalls=('MirageLoadBoss',))
    check('the Champion: its stand-in, at level 70',
          [g.rd('wOtherTrainerClass'), g.rd('wOtherTrainerID')] == list(ch[4:6]) and g.rd('wBaseLevel') == 70,
          (g.rd('wOtherTrainerClass'), g.rd('wOtherTrainerID'), g.rd('wBaseLevel')))

    passed = sum(ok for _, ok in stops.RESULTS)
    print(f'{passed}/{len(stops.RESULTS)} passed')
    sys.exit(0 if passed == len(stops.RESULTS) else 1)


if __name__ == '__main__':
    main()
