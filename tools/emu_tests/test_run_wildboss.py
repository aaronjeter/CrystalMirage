"""Crystal Mirage's wild boss nodes (roguelike-m6.md; MirageLoadWildBoss, NodeMap .WildBoss).

Checks that:
  - a wild boss node starts a raid against one of the stage theme's wild bosses for the
    stage's band (MirageWildBosses), a level above the party, at the band's rank;
  - the same node gives the same species again; a late band's wild boss is now and then one of
    the theme's legendary Pokémon, an earlier one never;
  - beating it and picking the Trial Ball catches it: it joins the party, the Trial Ball
    stays in the Pack, the node map is back with a checkpoint saved and the run goes on;
  - leaving it be catches nothing, and the run goes on the same way.

usage: test_run_wildboss.py ROM SYM STATE   (STATE: an overworld state, as boot.py makes)
"""
import os
import re
import sys

import battle_test as bt
import test_raid as tr
from test_wild_doubles import WildBattle
import test_run_loop as loop
import test_run_stops as stops
from test_run_stops import check, rom_at, RAW
from test_run_picks import to_index

ROM, SYM, STATE = sys.argv[1:4]
NODE_WILD_BOSS = 6
RAID_F = 1 << 0  # wRaidFlags: a raid


def pack_leader_1():
    """The value of BOSS_PACK_LEADER_1 (the first const list of boss_constants.asm)."""
    n = 0
    for line in open(f'{stops.CSE}/constants/boss_constants.asm', encoding='utf-8', errors='replace'):
        m = re.match(r'\s*const(_skip)?\s+(\w+)?', line)
        if m and m.group(2) == 'BOSS_PACK_LEADER_1':
            return n
        if m:
            n += 1
    raise KeyError('BOSS_PACK_LEADER_1')


def pack_species():
    """The species indexes that are pack leaders in RaidSpecies (they have partners of their own)."""
    index = {name: n for n, name in stops.NAMES.items()}
    out = set()
    for line in open(f'{stops.CSE}/data/battle/raid_styles.asm', encoding='utf-8', errors='replace'):
        m = re.match(r'\s*raid_species (\w+),([^,]*),', line)
        if m and 'RAID_PACK_LEADER' in m.group(2):
            out.add(index[m.group(1)])
    return out


PACK_LEADER_1 = pack_leader_1()
PACK_SPECIES = pack_species()


def boss_list(g, theme, which):
    """The species indexes of a theme's wild bosses (MirageWildBosses): which = 0 before the late
    band, 1 from it, 2 its legendary Pokémon."""
    bank = g.sym['MirageWildBosses'][0]
    p = rom_at(g, 'MirageWildBosses', 2, theme * 6 + 2 * which)
    off = bank * 0x4000 + (p[0] | p[1] << 8) - 0x4000
    n = RAW[off]
    return [RAW[off + 1 + 2 * i] | RAW[off + 2 + 2 * i] << 8 for i in range(n)]


def to_raid(g, stage, state, seed=None):
    """From the node map: the first node as a wild boss of stage `stage`, up to the battle."""
    g.load(state)
    if seed is not None:
        g.wr('wRunSeed', [seed, 3, 1, 4])
    g.wr('wRunStage', stage)
    g.wr('wStageNumber', stage)
    stops.take(g, NODE_WILD_BOSS)
    text = ''
    for _ in range(80):
        if g.in_battle():
            break
        text += ' ' + ' '.join(g.screen_text().split())
        g.press('A', after=30)
    for _ in range(300):
        if g.rd('wEnemyMonSpecies'):
            break
        g.frames(4)
    return text


def fight(g, plan):
    # each of the four move slots for a few actions in turn: a starter's first move may be a status move
    b = WildBattle(g, [('move', (i // 6) % 4, 0) for i in range(240)])
    tr.Picker(b, g, plan)
    err = None
    try:
        b.run()
    except Exception as e:  # the checks after it say what went wrong
        err = repr(e)[:200]
    for _ in range(120):
        if loop.at_menu(g) or not g.rd('wRunFlags') & 1:
            break
        t = g.screen_text()
        g.press('B' if 'ickname' in t or 'Yes' in t else 'A', after=60)
    return err


def main():
    g = bt.Game(ROM, SYM, STATE)
    PL = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
    g.wr('wBadges', [0, 0, 0])
    # (casual: a starter's spread move or Curse can knock out its own side, and in classic the
    # fainted would leave the party and change the counts below)
    loop.start_run(g, classic=False, alone=False)
    loop.to_menu(g)
    n = g.rd('wPartyCount')
    for i in range(n):  # a party that wins
        for stat in ('MaxHP', 'HP', 'Attack', 'SpclAtk', 'Speed'):
            g.wr(f'wPartyMon1{stat}+{i * PL}', [3, 0xe7])
    state = 'wildboss_menu.state'
    g.save(state)
    base = g.rd('wBaseLevel')
    ball = dict(stops.balls(g))

    bad, seen = [], []
    for stage, late, rank in ((3, 0, 1), (5, 0, 2), (8, 1, 3)):
        text = to_raid(g, stage, state)
        theme = stops.theme_of_stage(g, stage)
        species = to_index(g, 'mon', g.rd('wEnemyMonSpecies'))
        want = boss_list(g, theme, late) + (boss_list(g, theme, 2) if late else [])
        got = (species in want, g.rd('wEnemyMonLevel'), bool(g.rd('wRaidFlags') & RAID_F), g.rd('wBossBarsTotal'),
               'blocks the way' in text)
        seen.append(species)
        hard = 1 if g.rd('wHardMode') == 0 else 0
        if got[:3] != (True, base + 1, True) or not got[4] or got[3] < 1 + hard:
            bad.append((stage, species, want, got))
    check("a wild boss node: a raid against one of the theme's wild bosses of the band, a level above the party",
          not bad, bad)
    to_raid(g, 8, state)
    again = to_index(g, 'mon', g.rd('wEnemyMonSpecies'))
    check('the same node gives the same species', again == seen[2], (again, seen))

    # caught with the Trial Ball
    to_raid(g, 3, state)
    before = loop.sram(g)
    err = fight(g, ['ball 0'])
    count = g.rd('wPartyCount')
    last = to_index(g, 'mon', g.rd(f'wPartySpecies+{count - 1}'))
    check('beaten and caught with the Trial Ball: it joins the party at its level (or the party\'s, if that is higher now)',
          err is None and count == n + 1 and last == seen[0]
          and g.rd(f'wPartyMon1Level+{(count - 1) * PL}') == max(base + 1, g.rd('wBaseLevel')),
          (err, count, last, seen[0], g.rd(f'wPartyMon1Level+{(count - 1) * PL}'), g.rd('wBaseLevel')))
    check('the Trial Ball stays in the Pack', dict(stops.balls(g)) == ball, (stops.balls(g), ball))
    check('back on the node map with a checkpoint saved, the run going on',
          loop.at_menu(g) and g.rd('wRunFlags') & 1 and loop.sram(g) != before,
          (loop.at_menu(g), g.rd('wRunFlags')))

    # left be
    to_raid(g, 3, state)
    err = fight(g, ['back yes'])
    check('left be: nothing joins, the node map is back, the run goes on',
          err is None and g.rd('wPartyCount') == n and loop.at_menu(g) and g.rd('wRunFlags') & 1,
          (err, g.rd('wPartyCount'), loop.at_menu(g)))

    # the late band's legendary wild bosses: now and then, never earlier (MirageLoadWildBoss at an event stop)
    g.load(state)
    stops.take(g, 4)  # NODE_EVENT
    g.frames(120)
    load = '\tfarcall MirageLoadWildBoss\n'
    counts, packs = {}, {}
    for stage in (2, 5, 8):
        g.wr('wStageNumber', stage)
        theme = stops.theme_of_stage(g, stage)
        lists = [boss_list(g, theme, w) for w in range(3)]
        n = [0, 0, 0, 0]
        for seed in range(240):
            g.wr('wRunSeed', [seed & 255, stage, seed >> 8, 77])
            stops.asm(g, load, farcalls=('MirageLoadWildBoss',))
            sp = to_index(g, 'mon', g.rd('wTempWildMonSpecies'))
            # (a species can be in a theme's mid list and its late one)
            n[next((w for w in ((0, 2, 1) if stage < 8 else (2, 1, 0)) if sp in lists[w]), 3)] += 1
            if sp not in PACK_SPECIES and PACK_LEADER_1 <= g.rd('wBossID') < PACK_LEADER_1 + 3:
                packs[stage] = packs.get(stage, 0) + 1
        counts[stage] = n
    check('from the mid band a wild boss of any species is a pack leader now and then, never earlier',
          packs.get(2, 0) == 0 and 25 <= packs.get(5, 0) <= 110 and 25 <= packs.get(8, 0) <= 110, packs)

    # a pack leader without a partner of its own calls one of the theme's wild Pokemon
    said, most, lv, tried = '', 0, 0, 0
    for seed in range(1, 60):
        to_raid(g, 5, state, seed)
        tried += 1
        sp = to_index(g, 'mon', g.rd('wEnemyMonSpecies'))
        if sp in PACK_SPECIES or not PACK_LEADER_1 <= g.rd('wBossID') < PACK_LEADER_1 + 3:
            continue
        for _ in range(60):
            if not g.in_battle():
                break
            said += ' ' + ' '.join(g.screen_text().split())
            if g.rd('wOTPartyCount') > most:
                most = g.rd('wOTPartyCount')
                lv = g.rd('wOTPartyMon2Level')
            g.press('A', after=30)
        break
    check('its call brings an ally at the party\'s level or below',
          'called for help' in said and most >= 2 and 1 <= lv <= g.rd('wBaseLevel') + 1, (tried, most, lv, said[-300:]))
    check('stage 5: only its theme\'s mid wild bosses; stage 8: its late ones, a legendary one now and then',
          counts[5][1:] == [0, 0, 0] and counts[8][0] == counts[8][3] == 0 and 2 <= counts[8][2] <= 30, counts)

    for f in (state, state + '.script'):
        if os.path.exists(f):
            os.remove(f)
    passed = sum(ok for _, ok in stops.RESULTS)
    print(f'{passed}/{len(stops.RESULTS)} passed')
    sys.exit(0 if passed == len(stops.RESULTS) else 1)


if __name__ == '__main__':
    main()
