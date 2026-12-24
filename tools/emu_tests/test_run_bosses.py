"""Crystal Mirage's bosses and stage-ups (roguelike-m5.md, roguelike-m6.md).

Checks that:
  - every boss type has bosses (MirageBosses) and every Champion a party;
  - a stage's boss (NodeMap .Boss) is one of the stage boss type's, with the stage's team
    size, at the stage level + 1 and its ace (last) one more; the same seed gives the same
    boss and team; the Champion's at its level + 2, with 6;
  - a boss's gimmicks by band (early: item, extra bar, field; mid: raised stats, mirror,
    Stealth Rock, side set-up, charm, its Mega; late: one of each) do what they say;
  - every boss's team: its size by tier, no species twice, the ace last and a level higher,
    every Pokémon with moves; every Champion's team of 6;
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


def bosses(g, megas=False):
    """{boss type: [(class, party)]} (MirageBosses); megas: those with a Mega party after theirs."""
    out, off = {}, 0
    while True:
        t, n = rom_at(g, 'MirageBosses', 2, off)
        if t == 0xff:
            return out
        d = rom_at(g, 'MirageBosses', 3 * n, off + 2)
        out[t] = [(d[i], d[i + 1]) for i in range(0, 3 * n, 3) if d[i + 2] or not megas]
        off += 2 + 3 * n


def ot_party(g):
    n = g.rd('wOTPartyCount')
    PL = g.sym['wOTPartyMon2'][1] - g.sym['wOTPartyMon1'][1]
    return [(to_index(g, 'mon', g.rd(f'wOTPartySpecies+{i}')), g.rd(f'wOTPartyMon1Level+{i * PL}'),
             [m for m in g.rd(f'wOTPartyMon1Moves+{i * PL}', 4) if m]) for i in range(n)]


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


def win_battle(g, watch=None):
    """Wins the battle that's starting. watch(g) is called before each turn and between button presses."""
    for _ in range(80):
        if battle_menu(g) or not g.in_battle():
            break
        g.frames(10)

    n = rom_at(g, 'MirageBosses', 2)[1]
    bug = rom_at(g, 'MirageBosses', 1, 2 + 3 * n)[0]  # the table's second type

    def pre(gg):
        if watch:
            watch(gg)
        gg.wr('wEnemyMonHP', [0, 1])
        gg.wr('wBattleMonMaxHP', [3, 0xe7])
        gg.wr('wBattleMonHP', [3, 0xe7])
        gg.wr('wBattleMonDefense', [3, 0xe7])  # (a boosted hit on a double weakness can pass 999)
        gg.wr('wBattleMonSpclDef', [3, 0xe7])
        gg.wr('wPlayerPerishCount', 0)
        gg.wr('wEnemyMonType1', bug)  # no type is immune to anything as a Bug
        gg.wr('wEnemyMonType2', bug)
    d = Driver(g)
    turns = 0
    for _ in range(120):
        if not g.in_battle():
            break
        for _ in range(60):
            if battle_menu(g) or not g.in_battle():
                break
            g.wr('wBattleMonHP', g.rd('wBattleMonMaxHP', 2))
            if watch:
                watch(g)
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
    if g.in_battle():
        print('win_battle: the battle is not over after 120 turns', ' '.join(g.screen_text().split())[:80], flush=True)


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    loop.start_run(g, classic=True)
    loop.to_menu(g)

    s = bosses(g)
    check('every boss type has bosses', len(s) == NUM_TYPES and all(s[t] for t in s)
          and all(t in s for t in g.rd('wRunBossTypes', 8)), {t: len(v) for t, v in s.items()})
    ch = rom_at(g, 'MirageChampions', 2 * NUM_CHAMPIONS)
    check('every Champion has a party', all(ch[i] for i in range(0, 12, 2)), ch)
    before_boss = 'bosses_before.state'
    g.save(before_boss)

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
    team = ot_party(g)
    check('stage 1 boss: one of the boss type\'s, team of 4 at level 11, the ace last at 12',
          (cls, tid) in s[t1] and [m[1] for m in team] == [11, 11, 11, 12],
          (t1, cls, tid, s.get(t1), team))
    now = 'bosses_now.state'
    g.save(now)
    g.load(before_boss)
    stops.take(g, 7)
    for _ in range(80):
        if g.in_battle():
            break
        g.press('A', after=30)
    check('the same seed gives the same boss and team',
          (g.rd('wOtherTrainerClass'), g.rd('wOtherTrainerID')) == (cls, tid) and ot_party(g) == team,
          (team, ot_party(g)))

    # the gimmicks: the early list (an Electric boss can have all three)
    electric = list(s)[5]  # MirageBosses' sixth type
    items = {}
    off = 0
    while rom_at(g, 'MirageBossTypeItems', 1, off)[0] != 0xff:
        t, lo, hi = rom_at(g, 'MirageBossTypeItems', 3, off)
        items[t] = lo | hi << 8
        off += 3
    rec = {c: const_index('constants/boss_constants.asm', 'BOSS_RUN_' + c) for c in ('FIELD', 'STATS', 'BAR')}
    PL = g.sym['wOTPartyMon2'][1] - g.sym['wOTPartyMon1'][1]
    hard = 1 if g.rd('wHardMode') == 0 else 0
    ITEM, BAR, FIELD, STATS, MIRROR, HAZARDS, SIDE, CHARM = (1 << i for i in range(8))

    def boss_battle(seed, stage, btype):
        """The stage's boss with that type, from the state before the first boss, up to the battle's menu."""
        g.load(before_boss)
        g.wr('wRunSeed', [seed, 5, 9, 2])
        g.wr('wRunStage', stage)
        g.wr('wStageNumber', stage)
        g.wr(f'wRunBossTypes+{stage - 1}', btype)
        stops.take(g, 7)
        for _ in range(400):
            if g.in_battle() and battle_menu(g):
                break
            g.press('A', after=30)
        return g.rd('wRunBossGimmick')

    seen, bad = set(), []
    for seed in range(1, 30):
        if seen == {ITEM, BAR, FIELD}:
            break
        gim = boss_battle(seed, 1, electric)
        if gim in seen:
            continue
        seen.add(gim)
        item = g.rd(f'wOTPartyMon1Item+{3 * PL}')
        boss = (g.rd('wBossID'), g.rd('wBossSlot'), g.rd('wBossBarsTotal'))
        ok = {ITEM: bool(item) and to_index(g, 'item', item) == items[electric] and boss[0] == 0,
              BAR: boss == (rec['BAR'], 3, 1 + hard),
              FIELD: boss == (rec['FIELD'], 3, hard)}.get(gim, False)
        if not ok:
            bad.append((gim, item, boss))
    check("an early boss's gimmick: its type's item on the ace, an extra bar, or its field (all three come up)",
          seen == {ITEM, BAR, FIELD} and not bad, (sorted(seen), bad))

    # the mid list (stage 5; a Rock boss's side set-up is Trick Room, a Water boss's a tailwind)
    types = list(s)
    water, rock = types[6], types[8]
    charms = set(rom_at(g, 'MirageAceCharms', g.sym['MirageAceCharms.End'][1] - g.sym['MirageAceCharms'][1]))
    mine = (g.rd('wPartySpecies'), g.rd('wPartyMon1Level'))
    megas = bosses(g, megas=True)
    MEGA = 'Mega'
    seen, bad, sides = set(), [], set()
    for seed in range(1, 80):
        if seen == {STATS, MIRROR, HAZARDS, SIDE, CHARM, MEGA} and sides == {water, rock}:
            break
        btype = (water, rock)[seed % 2]
        gim = boss_battle(seed, 5, btype)
        if g.rd('wRunBossMega'):
            who = (g.rd('wOtherTrainerClass'), g.rd('wOtherTrainerID') - 1)
            if gim or who not in megas[btype] or g.rd('wOTPartyCount') != 5:
                bad.append((MEGA, btype, gim, who))
            seen.add(MEGA)
            continue
        if gim in seen and (gim != SIDE or btype in sides):
            continue
        seen.add(gim)
        boss = (g.rd('wBossID'), g.rd('wBossSlot'), g.rd('wBossBarsTotal'))
        rocks = g.rd('wSideHazards') >> 4 & 1  # HAZARD_STEALTH_ROCK_F
        room, wind = g.rd('wTrickRoomCount'), g.rd('wTailwindCounts') >> 4
        if gim == STATS:
            ok = boss == (rec['STATS'], 4, hard)
        elif gim == MIRROR:
            ok = (g.rd('wOTPartySpecies'), g.rd('wOTPartyMon1Level')) == mine \
                and g.rd('wOTPartyMon1HP', 2) == g.rd('wOTPartyMon1MaxHP', 2) and g.rd('wOTPartyCount') == 5
        elif gim == HAZARDS:
            ok = rocks == 1
        elif gim == SIDE:
            sides.add(btype)
            ok = (room, wind) == ((5, 0) if btype == rock else (0, 4))
        elif gim == CHARM:
            ok = g.rd(f'wOTPartyMon1Charm+{4 * PL}') in charms
        else:
            ok = False
        if gim != HAZARDS and rocks or gim != SIDE and (room or wind):
            ok = False
        if not ok:
            bad.append((gim, btype, boss, rocks, room, wind))
    check("a mid boss's gimmick: raised stats, a mirror of the player's Pokémon, Stealth Rock, its side's "
          'set-up (Trick Room, a tailwind), a charm on the ace, or its Mega party (all come up)',
          seen == {STATS, MIRROR, HAZARDS, SIDE, CHARM, MEGA} and sides == {water, rock} and not bad,
          (sorted(seen, key=str), sides, bad))

    # the late band: one of each list
    counts, bad = set(), []
    for seed in range(1, 7):
        gim = boss_battle(seed, 7, electric)
        counts.add((bin(gim & 7).count('1'), bin(gim >> 3).count('1') + g.rd('wRunBossMega')))
        want = rec['FIELD'] - 1 + (1 if gim & FIELD else 0) + (2 if gim & STATS else 0) + (8 if gim & BAR else 0)
        if gim & (FIELD | STATS | BAR) and g.rd('wBossID') != want:
            bad.append((gim, g.rd('wBossID'), want))
    check("a late boss has one gimmick of each list; its ace's record is theirs together (a late one with a bar)",
          counts == {(1, 1)} and not bad, (counts, bad))

    # the late bar's phase: Stealth Rock on the player's side, or Trick Room for a type of
    # MirageTrickRoomTypes
    got = {}
    for btype, name in ((electric, 'rocks'), (rock, 'room')):
        for seed in range(1, 40):
            gim = boss_battle(seed, 7, btype)
            if gim & BAR and not gim & (HAZARDS | SIDE) and not g.rd('wRunBossMega'):
                break
        want = rec['FIELD'] - 1 + (1 if gim & FIELD else 0) + (2 if gim & STATS else 0) + (12 if name == 'room' else 8)
        seen = {'rocks': 0, 'room': 0, 'id': g.rd('wBossID'), 'want': want, 'gim': gim}

        def watch(gg, seen=seen):
            seen['rocks'] |= gg.rd('wSideHazards') >> 4 & 1
            seen['room'] = max(seen['room'], gg.rd('wTrickRoomCount'))
            seen['bars'] = min(seen.get('bars', 9), gg.rd('wBossBarsLeft'))
            t = ' '.join(gg.screen_text().split()[-6:])
            if '-v' in sys.argv and seen.get('last') != t:
                seen['last'] = t
                print(t)
        win_battle(g, watch)
        seen['result'] = g.rd('wBattleResult')  # (0: won)
        seen.pop('last', None)
        got[name] = seen
    check("a late boss's bar break lays Stealth Rock; a Trick Room type's starts Trick Room instead (its own records)",
          got['rocks']['id'] == got['rocks']['want'] and got['room']['id'] == got['room']['want']
          and (got['rocks']['rocks'], got['rocks']['room']) == (1, 0)
          and got['room']['rocks'] == 0 and got['room']['room'] > 0, got)
    g.load(now)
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
    asked = False
    readable = None
    for _ in range(60):
        t = g.screen_text()
        took |= 'took' in t
        asked |= 'trying to' in t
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
          (not want & moves or len(old_moves) < 4) and old_moves <= moves and flags & 1 << 6,  # (a free slot is filled)
          (old_moves, moves, want, flags))

    check('neither the stage-up nor the evolution asks about a move', not asked)
    check("the stage-up's move texts can be read (the text palettes aren't blank)", readable, readable)

    # the Champion (outside a run: wStageNumber set to the Champion stage)
    g = H(ROM, None, SYM)
    g.load(STATE)
    g.wr('wStageNumber', 9)
    g.wr('wRunChampion', 2)
    g.wr('wBaseLevel', 68)  # the party's level, as the node map sets it
    asm(g, '\tfarcall MirageLoadBoss\n', farcalls=('MirageLoadBoss',))
    check('the Champion: its party, at level 70',
          [g.rd('wOtherTrainerClass'), g.rd('wOtherTrainerID')] == list(ch[4:6]) and g.rd('wBaseLevel') == 70,
          (g.rd('wOtherTrainerClass'), g.rd('wOtherTrainerID'), g.rd('wBaseLevel')))

    # every boss's team and every Champion's (ReadTrainerParty after MirageLoadBoss)
    tiers = {}
    for tier, label in enumerate(('.Early', '.Mid', '.Late')):
        n = rom_at(g, 'BossTierTypes' + label, 1)[0]
        for t in rom_at(g, 'BossTierTypes' + label, n, 1):
            tiers[t] = tier
    load = '\tfarcall MirageLoadBoss\n\tfarcall ReadTrainerParty\n'
    bad, seen = [], set()
    g.wr('wStageNumber', 1)
    for t, rows in s.items():
        size = 4 + tiers[t]
        g.wr('wRunBossTypes', t)
        for seed in range(40):
            if all((t, r) in seen for r in rows):
                break
            g.wr('wRunSeed', [seed, t, 7, 1])
            g.wr('wBaseLevel', 30)
            asm(g, load, farcalls=('MirageLoadBoss', 'ReadTrainerParty'))
            who = (g.rd('wOtherTrainerClass'), g.rd('wOtherTrainerID'))
            team = ot_party(g)
            seen.add((t, who))
            species = [m[0] for m in team]
            if who not in rows or len(team) != size or len(set(species)) != size \
                    or [m[1] for m in team] != [31] * (size - 1) + [32] or not all(m[2] for m in team):
                bad.append((t, who, team))
        if not all((t, r) in seen for r in rows):
            bad.append((t, 'not every boss came up', sorted(seen)))
    check("every boss's team: its tier's size, no species twice, the ace last and a level higher, moves",
          not bad, bad[:3])
    bad = []
    for t, rows in bosses(g, megas=True).items():
        size = 4 + tiers[t]
        for cls, party in rows:
            g.wr('wBaseLevel', 31)
            asm(g, f'\tld a, {cls}\n\tld [wOtherTrainerClass], a\n\tld a, {party + 1}\n\tld [wOtherTrainerID], a\n'
                '\tfarcall ReadTrainerParty\n', farcalls=('ReadTrainerParty',), labels=('wOtherTrainerClass', 'wOtherTrainerID'))
            team = ot_party(g)
            if len(team) != size or len({m[0] for m in team}) != size \
                    or [m[1] for m in team] != [31] * (size - 1) + [32] or not all(m[2] for m in team):
                bad.append((t, cls, party, team))
    check("every boss's Mega party: the same shape, with moves", not bad, bad[:3])
    bad = []
    g.wr('wStageNumber', 9)
    for c in range(NUM_CHAMPIONS):
        g.wr('wRunChampion', c)
        g.wr('wBaseLevel', 68)
        asm(g, load, farcalls=('MirageLoadBoss', 'ReadTrainerParty'))
        team = ot_party(g)
        if len(team) != 6 or [m[1] for m in team] != [70] * 6 or not all(m[2] for m in team) \
                or not g.rd('wBossID') or g.rd('wRunBossGimmick') not in (HAZARDS, SIDE):
            bad.append((c, team, g.rd('wBossID'), g.rd('wRunBossGimmick')))
    check("every Champion's team: 6 Pokémon at level 70 with moves, one of them its boss; Mew's meddling is set",
          not bad, bad[:2])

    import os
    for f in (before_boss, now):
        for x in (f, f + '.script'):
            if os.path.exists(x):
                os.remove(x)
    passed = sum(ok for _, ok in stops.RESULTS)
    print(f'{passed}/{len(stops.RESULTS)} passed')
    sys.exit(0 if passed == len(stops.RESULTS) else 1)


if __name__ == '__main__':
    main()
