"""Crystal Mirage's stops (M4, roguelike-m4.md).

A classic run is started on the hub, then nodes of each type are taken from the node
menu (the menu's first node is rewritten to the type under test), checking that:
  - the run starts with the Trial Ball, and the node map sets the stage level (the
    party is raised to it, wBaseLevel is it);
  - a node leads to one of its stage theme's two stop maps, the same one every time,
    with the theme's weather; a Center to the shared Center;
  - a wild stop has spawns; their Pokemon come from the theme's pool by rarity, evolved
    to fit the stage level (the pseudo-legendaries only from the mid band);
  - the Trial Ball always catches (even at full HP) and isn't used up; a stop allows one
    catch (a second ball is refused, and the stop has no more spawns);
  - an item node's stop shows its stand-in and no trainers or spawns; the stand-in
    gives an item pick (M5) and goes; Mew lets the player leave, back to the node menu;
  - a trainer stop shows one trainer, a pair node two, who fight together; the way out is
    shut until they're beaten; the trainer is the theme's class, at the stage level, with 1
    Pokemon in the run's first battle, 2 up to stage 4, 3 after that (one fewer each for a
    pair); a pair's pick is a charm or an ability;
  - the Center heals and its door leads back;
  - losing a battle ends the run: back on the hub, the Trial Ball gone, saved;
  - each of the 16 stop maps has its theme's weather.

usage: test_run_stops.py ROM SYM STATE   (STATE: an overworld state, as boot.py makes)
"""
import os
import re
import sys
import zlib

from harness import H, Driver, at_menu as battle_menu
import test_run_loop as loop

ROM, SYM, STATE = sys.argv[1:4]
RESULTS = []
CSE = __file__.rsplit('/tools/', 1)[0]

NODE_WILD, NODE_TRAINER, NODE_ITEM, NODE_EVENT, NODE_CENTER = 1, 2, 3, 4, 5
NODE_MAP, HUB = 3, 2
MAP_FIRST_STOP, MAP_STOP_CENTER = 5, 21
TRIAL_BALL_LOW = 0x0C  # TRIAL_BALL - FIRST_BALL_ITEM
STOP_TRAINER_1_BEATEN, STOP_CAUGHT = 1, 4
MAPOBJECT_LENGTH, MAPOBJECT_SPRITE, MAPOBJECT_TYPE, OBJECTTYPE_WILDSPAWN = 16, 1, 8, 3
BAND_MID = 1
NO_WILD_ENCOUNTERS_F = 5  # wStatusFlags: STATUSFLAGS_NO_WILD_ENCOUNTERS_F


def check(name, ok, info=''):
    RESULTS.append((name, bool(ok)))
    print(('PASS ' if ok else 'FAIL ') + name + (f'  [{info}]' if info else ''), flush=True)


# ---- the ROM's tables

RAW = open(ROM, 'rb').read()


def rom_at(g, label, n, off=0):
    b, a = g.sym[label]
    a += off
    o = b * 0x4000 + a - 0x4000 if a >= 0x4000 else a
    return RAW[o:o + n]


def rom_word(g, label, off=0):
    d = rom_at(g, label, 2, off)
    return d[0] | d[1] << 8


def word_at(g, bank, addr):
    o = bank * 0x4000 + addr - 0x4000
    return RAW[o] | RAW[o + 1] << 8


def species_names():
    names, n = {}, 0
    for line in open(f'{CSE}/constants/pokemon_constants.asm'):
        if re.match(r'\s*const_def 1', line):
            n = 1
            continue
        m = re.match(r'\s*const (\w+)', line)
        if n and m:
            names[n] = m.group(1)
            n += 1
        if 'NUM_POKEMON' in line:
            break
    return names


NAMES = species_names()


def theme_of_stage(g, stage):
    btype = g.rd('wRunBossTypes', 8)[stage - 1]
    pairs = rom_at(g, 'BossTypeThemes', 64)
    for i in range(0, 64, 2):
        if pairs[i] == 0xff:
            return 1
        if pairs[i] == btype:
            return pairs[i + 1]


def stop_maps(g, theme):
    d = rom_at(g, 'MirageStopMaps', 8, theme * 8)
    return [d[1], d[5]]


def stage_row(g, stage):
    return rom_at(g, 'RunShape', 15, (stage - 1) * 15)  # level, lanes x2, weights x5, band, tier, team, sides x2, boss kind, rank


def pool(g, theme, band, level):
    """The species indexes a wild stop can show: the pool's families and their level
    evolutions up to level."""
    b = g.sym['MirageWildPools'][0]
    fams = set()
    for r in range(4):
        if r == 3 and band < BAND_MID:
            continue
        p = rom_word(g, 'MirageWildPools', theme * 8 + r * 2)
        n = RAW[b * 0x4000 + p - 0x4000]
        fams |= {word_at(g, b, p + 1 + 2 * i) for i in range(n)}
    evos = []
    off = 0
    while True:
        sp = rom_word(g, 'WonderTradeLevelEvos', off)
        if not sp:
            break
        lv = rom_at(g, 'WonderTradeLevelEvos', 1, off + 2)[0]
        evos.append((sp, lv, rom_word(g, 'WonderTradeLevelEvos', off + 3)))
        off += 5
    ok = set(fams)
    grew = True
    while grew:
        grew = False
        for sp, lv, ev in evos:
            if sp in ok and lv <= level and ev not in ok:
                ok.add(ev)
                grew = True
    return fams, ok


# ---- driving the game

def asm(g, code, farcalls=(), calls=(), labels=()):
    for lab in farcalls:
        b, a = g.sym[lab]
        code = code.replace(f'\tfarcall {lab}\n', f'\trst $08\n\tdb {b}\n\tdw {a}\n')
    for lab in calls:
        code = code.replace(f'\tcall {lab}\n', f'\tcall {g.sym[lab][1]}\n')
    for lab in labels:
        code = re.sub(rf'\b{lab}\b', str(g.sym[lab][1]), code)
    g.run_script(f'TestScript:\n\tcallasm .code\n\tend\n.code\n{code}\tret\n')
    g.frames(8)
    for _ in range(200):
        if not g.rd('wScriptRunning'):
            break
        g.frames(4)


def farsjump(g, label):
    b, a = g.sym[label]
    g.run_script(f'\tdb $04, {b}\n\tdw {a}\n')
    g.frames(30)


def take(g, kind, param=0):
    """Takes the menu's first node, rewritten to node type kind."""
    i = g.rd('wRunChoices')
    g.wr(f'wStageNodes+{i}', kind << 4 | param)
    g.press('A', after=300)
    g.frames(120)
    if kind == 7:  # the boss room: on to the boss
        import test_run_loop
        test_run_loop.talk_to_boss(g)
    return i


def give(g, n, species='RATTATA'):
    """n more party Pokemon at the run's first level (at a stop: a script must be able to run)."""
    want = g.rd('wPartyCount') + n
    g.run_script('TestScript:\n' + f'\tgivepoke {species}, {loop_start_level()}\n' * n + '\tend\n')
    for _ in range(40 * n):
        if g.rd('wPartyCount') == want and not g.rd('wScriptRunning'):
            break
        g.press('B', after=40)
    g.frames(30)


def loop_start_level():
    import test_run_loop
    return test_run_loop.START_LEVEL


def hold_spawns(g):
    """No spawns, now or later: they'd wander into the player while a test's scripts run."""
    g.wr('wStatusFlags', g.rd('wStatusFlags') | 1 << NO_WILD_ENCOUNTERS_F)
    asm(g, '\tfarcall ClearWildSpawns\n', farcalls=('ClearWildSpawns',))


def spawns(g):
    objs = g.rd('wMapObjects', 20 * MAPOBJECT_LENGTH)
    return sum(1 for k in range(1, 20)
               if objs[k * MAPOBJECT_LENGTH + MAPOBJECT_TYPE] == OBJECTTYPE_WILDSPAWN
               and objs[k * MAPOBJECT_LENGTH + MAPOBJECT_SPRITE])


def shown(g, obj):
    return not g.rd(f'wObjectMasks+{obj}')


def stop_state(g):
    return g.rd('wStopState')


def texts(g, presses=4):
    t = ''
    for _ in range(presses):
        t += ' ' + ' '.join(g.screen_text().split())
        g.press('A', after=60)
    return t


def can_leave(g):
    asm(g, '\tfarcall MirageStopCanLeave\n', farcalls=('MirageStopCanLeave',))
    return g.rd('wScriptVar')


def fight(g, win):
    """Fights the battle that's starting to its end: the foe at 1 HP each turn (win),
    or the player's Pokemon (lose). Uses each move in turn: the first may be a status move."""
    for _ in range(80):
        if battle_menu(g) or not g.in_battle():
            break
        g.frames(10)

    def pre(gg):
        if win:  # (999 HP: a stage 1 starter can fall to one hit)
            gg.wr('wEnemyMonHP', [0, 1])
            gg.wr('wBattleMonMaxHP', [3, 0xe7])
            gg.wr('wBattleMonHP', [3, 0xe7])
        else:
            gg.wr('wBattleMonHP', [0, 1])
            gg.wr('wEnemyMonHP', gg.rd('wEnemyMonMaxHP', 2))
    d = Driver(g)
    for turn in range(30):
        if not g.in_battle():
            break
        for _ in range(60):
            if battle_menu(g) or not g.in_battle():
                break
            g.press('B', hold=3, after=10)
        if not g.in_battle():
            break
        import test_run_bosses  # (its list of the moves that knock their user out: not used)
        from test_run_picks import to_index
        safe = [i for i, m in enumerate(g.rd('wBattleMonMoves', 4))
                if m and to_index(g, 'move', m) not in test_run_bosses.self_ko_moves()] or [0]
        if d.turn(safe[turn % len(safe)], pre) == 'ended':
            break
    for _ in range(40):
        if not g.in_battle() and not g.rd('wScriptRunning'):
            break
        g.press('A', after=40)
    g.frames(120)


def theme_trainers(g, theme, size=0):
    """The (class, party ID) of each of a theme's stop trainers, for the party of 2 + size."""
    rows = rom_at(g, 'MirageStopTrainers', 12, theme * 12)
    return [(rows[k * 3], rows[k * 3 + 1] + size) for k in range(4)]


def item_index(g, i):
    d = g.rd(f'wItemIndexTableEntries+{(i - 1) * 2}', 2)
    return d[0] | d[1] << 8


def ot_items(g):
    return [g.rd(f'wOTPartyMon{k + 1}Item') for k in range(g.rd('wOTPartyCount'))]


def win_double(g):
    """Wins the double battle that's starting (the foes' party at 1 HP each already): the
    player's Pokemon at 999 HP has no PP, so it Struggles (its own moves may not hit a foe)."""
    turn = 0
    log = []
    own = [m for m in g.rd('wPartyMon1Moves', 4) if m]
    for _ in range(2500):  # (a foe can stall: immunities, Protect, healing)
        if not g.in_battle():
            break
        t = ' '.join(g.screen_text().split()[-8:])
        if not log or log[-1] != t:
            log.append(t)
        g.wr('wBattleMonMaxHP', [3, 0xe7])
        g.wr('wBattleMonHP', [3, 0xe7])
        if battle_menu(g):
            g.wr('wBattleMonPP', [0, 0, 0, 0])  # Struggle: it hits any foe
            turn += 1
            for _ in range(6):  # Fight, "no moves left", the target (B would cancel it)
                g.press('A', after=25)
        else:
            g.press('B', hold=3, after=12)
    if '-v' in sys.argv:
        print(log)
    for _ in range(40):
        if not g.in_battle() and not g.rd('wScriptRunning'):
            break
        g.press('A', after=40)
    g.frames(120)


POCKET_PRESSES = [0]  # the pocket changes throw_trial_ball needed to reach the Trial Ball


def throw_trial_ball(g):
    for _ in range(80):
        if battle_menu(g):
            break
        g.frames(10)
    g.frames(20)
    g.press('D', hold=3, after=20)
    g.press('A', after=60)
    POCKET_PRESSES[0] = 0  # (against a wild Pokemon the Pack opens on the Balls)
    for _ in range(8):
        if 'Trial' in g.screen_text():
            break
        g.press('R', after=40)
        POCKET_PRESSES[0] += 1
    g.press('A', after=40)
    g.press('A', after=60)
    t = ''
    for _ in range(40):
        g.frames(30)
        t += ' ' + ' '.join(g.screen_text().split())
        if 'nickname' in g.screen_text().lower():
            g.press('B', after=60)
            continue
        if not g.in_battle() or battle_menu(g):
            break
        g.press('A', after=20)
    return t


def wild_battle(g):
    g.run_script('\tloadwildmon CATERPIE, 0\n\tstartbattle\n\treloadmapafterbattle\n\tend\n')


def balls(g):
    n = g.rd('wNumBalls')
    d = g.rd('wNumBalls', 1 + 2 * n)
    return {d[1 + 2 * i]: d[2 + 2 * i] for i in range(n)}


def draws(g, n):
    """n wild stop picks (MirageWildSpawnMon): (species index, level)."""
    out = []
    while len(out) < n:
        asm(g, '\tld hl, wStringBuffer1\n\tld b, 30\n.loop\n\tpush hl\n\tpush bc\n'
               '\tfarcall MirageWildSpawnMon\n\tld a, [wTempWildMonSpecies]\n'
               '\tcall GetPokemonIndexFromID\n\tld d, h\n\tld e, l\n\tpop bc\n\tpop hl\n'
               '\tld a, e\n\tld [hli], a\n\tld a, d\n\tld [hli], a\n\tld a, [wCurPartyLevel]\n\tld [hli], a\n'
               '\tdec b\n\tjr nz, .loop\n',
            farcalls=('MirageWildSpawnMon',), calls=('GetPokemonIndexFromID',),
            labels=('wStringBuffer1', 'wTempWildMonSpecies', 'wCurPartyLevel'))
        d = g.rd('wStringBuffer1', 90)
        out += [(d[i] | d[i + 1] << 8, d[i + 2]) for i in range(0, 90, 3)]
    return out


def base_totals(g, species):
    """The base stat totals of species (indexes), as the game adds them up. At a stop."""
    out = {}
    for i in species:
        asm(g, f'\tld hl, {i}\n\tcall GetPokemonIDFromIndex\n\tld [wCurSpecies], a\n\tcall GetBaseData\n'
               '\tfarcall Mirage_BaseTotal\n\tld a, e\n\tld [wStringBuffer5], a\n\tld a, d\n\tld [wStringBuffer5 + 1], a\n',
            farcalls=('Mirage_BaseTotal',), calls=('GetPokemonIDFromIndex', 'GetBaseData'),
            labels=('wCurSpecies', 'wStringBuffer5'))
        d = g.rd('wStringBuffer5', 2)
        out[i] = d[0] | d[1] << 8
    return out


def all_pools(g, band, level):
    """Every theme's pool: the families and what they arrive as."""
    fams, ok = set(), set()
    for t in range(8):
        f, o = pool(g, t, band, level)
        fams |= set(f)
        ok |= set(o)
    return fams, ok


def join_bonuses(g, menu):
    """How much a Pokemon brings, by its strength for the stage; what one sent to the box gets."""
    g.load(menu)
    take(g, NODE_WILD)
    hold_spawns(g)

    def rolls(stage, species, n=60):
        g.wr('wStageNumber', stage)
        out = []
        for _ in range(n // 6):
            asm(g, '\tld hl, wBoonsList\n\tld b, 6\n.loop\n\tpush bc\n\tpush hl\n'
                   f'\tld hl, {species}\n\tcall GetPokemonIDFromIndex\n\tld e, 35\n\tfarcall MirageRollJoinBonus\n\tpop hl\n'
                   '\tld a, b\n\tld [hli], a\n\tld a, c\n\tld [hli], a\n\tld a, d\n\tld [hli], a\n\tpop bc\n\tdec b\n\tjr nz, .loop\n',
                farcalls=('MirageRollJoinBonus',), calls=('GetPokemonIDFromIndex',), labels=('wBoonsList',))
            d = g.rd('wBoonsList', 18)
            out += [tuple(d[i:i + 3]) for i in range(0, 18, 3)]
        return out
    count = lambda x: sum(map(bool, x))
    two, one, usual, early = rolls(8, 'BUTTERFREE'), rolls(4, 'BUTTERFREE'), rolls(8, 'DRAGONITE', 120), rolls(1, 'BUTTERFREE', 120)
    check('by strength: a stage 8 Butterfree brings an ability and one thing more, a stage 4 one one thing; '
          'a stage 8 Dragonite and a stage 1 Butterfree something about one time in three',
          all(count(x) == 2 and x[0] for x in two) and all(count(x) == 1 for x in one)
          and all(20 < sum(map(count, x)) < 65 and max(map(count, x)) == 1 for x in (usual, early))
          and all(any(x[k] for x in one) for k in range(3)),
          (two[:4], one[:4], sum(map(count, usual)), sum(map(count, early))))

    # with a full party: the catch goes to the box with its ability (and item); its charm is the player's
    seen = set()
    for wait in range(0, 60, 7):
        g.load(menu)
        g.frames(wait)
        take(g, NODE_WILD)
        hold_spawns(g)
        if g.rd('wScriptRunning'):
            continue
        give(g, 5)
        g.wr('wStageNumber', 8)
        before = [c for c in g.rd('wCharmsOwned', 16) if c]
        fb, fa = g.sym['MirageJoinBonusScript']
        gb, ga = g.sym['MirageJoinBonusGive']
        g.run_script('TestScript:\n\tloadwildmon CATERPIE, 0\n\tstartbattle\n\treloadmapafterbattle\n\tcallasm .give\n'
                     f'\tdb $01, {fb}\n\tdw {fa}\n\tend\n.give\n\trst $08\n\tdb {gb}\n\tdw {ga}\n\tret\n')
        throw_trial_ball(g)
        said = ''
        for _ in range(60):
            t = ' '.join(g.screen_text().split())
            said += t + ' | '
            if not g.rd('wScriptRunning') and not g.in_battle():
                break
            g.press('B' if 'nickname' in t.lower() else 'A', after=40)
        asm(g, '\tlb bc, 1, 1\n\tfarcall GetStorageBoxMon\n', farcalls=('GetStorageBoxMon',))
        entry = (g.rd('wBufferMonFlags') & 0x3e) >> 1
        ability = g.rd(f'wRunExtras+{(entry - 1) * 3}') if entry else 0
        item = g.rd('wBufferMonItem')
        new = [c for c in g.rd('wCharmsOwned', 16) if c and c not in before]
        ok = ability and 'came with' in said and g.rd('wPartyCount') == 6 \
            and (len(new) == 1 and 'charms' in said and not item if new else bool(item) and 'charms' not in said)
        if not ok:
            break
        seen.add('charm' if new else 'item')
        if len(seen) == 2:
            break
    check('caught with a full party: in the box it has its ability, and its item; its charm went to the player',
          ok and len(seen) == 2, (entry, ability, item, new, seen, said[-200:]))


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    loop.start_run(g, classic=True)
    loop.to_menu(g)
    menu = 'stops_menu.state'
    g.save(menu)

    # the run's start: the Trial Ball, the stage level
    check('the run starts with the Trial Ball', balls(g).get(TRIAL_BALL_LOW) == 1, balls(g))
    lv = stage_row(g, 1)[0]
    hp, mx = g.rd('wPartyMon1HP', 2), g.rd('wPartyMon1MaxHP', 2)
    check('the node map sets the stage level: the party raised to it, wBaseLevel',
          g.rd('wPartyMon1Level') == lv and g.rd('wBaseLevel') == lv and hp == mx and mx[1] > 20,
          (g.rd('wPartyMon1Level'), g.rd('wBaseLevel'), hp, mx))

    # a wild stop
    theme = theme_of_stage(g, 1)
    i = take(g, NODE_WILD)
    first = g.rd('wMapNumber')
    check('a wild node leads to one of its theme\'s two stop maps',
          first in stop_maps(g, theme), (first, stop_maps(g, theme), theme))
    w = rom_at(g, 'MirageStopWeathers', 8)[theme]
    check('the stop has its theme\'s weather', g.rd('wCurWeather') == w, (g.rd('wCurWeather'), w))
    wild = 'stops_wild.state'
    n = 0
    for _ in range(10):
        n = max(n, spawns(g))
        if n:
            break
        g.frames(20)
    check('a wild stop has spawns', n > 0, n)
    hold_spawns(g)
    g.save(wild)
    g.load(menu)
    take(g, NODE_WILD)
    check('the same node leads to the same map', g.rd('wMapNumber') == first, (g.rd('wMapNumber'), first))
    g.load(wild)

    picks = draws(g, 240)
    band = stage_row(g, 1)[8]
    fams, ok = pool(g, theme, band, lv)
    own = sum(s in ok for s, _ in picks) / len(picks)
    ok = all_pools(g, band, lv)[1]
    bad = [(NAMES.get(s, s), l) for s, l in picks if s not in ok or l != lv]
    check('stage 1 wild picks: the pools\' families, evolved to fit, at the stage level; about two in three the theme\'s',
          not bad and 0.55 < own < 0.85, (bad[:5], own))
    totals = base_totals(g, {s for s, _ in picks})
    ceiling = rom_word(g, 'MirageWildStrength', 0)
    check('none is above stage 1\'s ceiling', max(totals.values()) <= ceiling and min(totals.values()) >= 180,
          (ceiling, sorted((v, NAMES.get(k, k)) for k, v in totals.items())[-4:]))
    check('the picks vary', len({s for s, _ in picks}) >= 8, len({s for s, _ in picks}))
    g.wr('wStageNumber', 7)
    theme7, lv7 = theme_of_stage(g, 7), stage_row(g, 7)[0]
    g.wr('wBaseLevel', lv7)  # the party's level, as the node map sets it
    picks = draws(g, 240)
    own = sum(s in pool(g, theme7, stage_row(g, 7)[8], lv7)[1] for s, _ in picks) / len(picks)
    fams, ok = all_pools(g, stage_row(g, 7)[8], lv7)
    bad = [(NAMES.get(s, s), l) for s, l in picks if s not in ok or l != lv7]
    check('stage 7 wild picks: the pools at level 56, evolved, most of the stage 7 theme\'s',
          not bad and 0.55 < own < 0.9, (bad[:5], own))
    evolved = sum(1 for s, _ in picks if s not in fams)
    check('stage 7 picks are mostly evolved', evolved > len(picks) // 2, evolved)
    g.wr('wStageNumber', 1)
    g.wr('wBaseLevel', lv)

    # the Trial Ball
    wild_battle(g)
    for _ in range(80):
        if battle_menu(g):
            break
        g.frames(10)
    throw_trial_ball(g)
    check('against a wild Pokemon the Pack opens on the Balls pocket', POCKET_PRESSES[0] == 0, POCKET_PRESSES[0])
    g.frames(200)
    check('the Trial Ball catches at full HP and isn\'t used up',
          g.rd('wPartyCount') == 2 and balls(g).get(TRIAL_BALL_LOW) == 1 and stop_state(g) & STOP_CAUGHT,
          (g.rd('wPartyCount'), balls(g), stop_state(g)))
    for _ in range(30):  # (the catch's own script)
        if not g.rd('wScriptRunning'):
            break
        g.press('B', after=40)
    state = (g.rd('wScriptRunning'), ' '.join(g.screen_text().split())[:60])
    asm(g, '\tfarcall MirageSpawnsAllowed\n\tld a, 0\n\tjr nc, .no\n\tinc a\n.no\n\tld [wStringBuffer5], a\n',
        farcalls=('MirageSpawnsAllowed',), labels=('wStringBuffer5',))
    check('after the catch the stop has no spawns', g.rd('wStringBuffer5') == 1, state)
    wild_battle(g)
    t = throw_trial_ball(g)
    check('a second catch at the stop is refused', 'one' in t and g.rd('wPartyCount') == 2, t[-80:])

    # a catch that comes with something (the roll forced: MirageCatchRoll's percent in the ROM)
    g.load(menu)
    take(g, NODE_WILD)
    hold_spawns(g)
    b, a = g.sym['MirageCatchRoll']
    at = b * 0x4000 + a - 0x4000 + 5  # (after its far call and ret nc: ld a, CATCH_BONUS_PERCENT)
    old = g.rom()[at:at + 2]
    g.poke_rom(at + 1, [100])
    fb, fa = g.sym['MirageJoinBonusScript']
    gb, ga = g.sym['MirageJoinBonusGive']
    g.run_script('TestScript:\n\tloadwildmon CATERPIE, 0\n\tstartbattle\n\treloadmapafterbattle\n\tcallasm .give\n'
                 f'\tdb $01, {fb}\n\tdw {fa}\n\tend\n.give\n\trst $08\n\tdb {gb}\n\tdw {ga}\n\tret\n')
    for _ in range(80):
        if battle_menu(g):
            break
        g.frames(10)
    throw_trial_ball(g)
    said = ''
    for _ in range(40):
        t = ' '.join(g.screen_text().split())
        said += t + ' | '
        if not g.rd('wScriptRunning') and not g.in_battle():
            break
        g.press('B' if 'nickname' in t.lower() else 'A', after=50)
    g.poke_rom(at + 1, [old[1]])
    size = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
    charm = g.rd('wPartyMon2Charm')
    entry = (g.rd('wPartyMon2Flags') & 0x3e) >> 1
    ability = g.rd(f'wRunExtras+{(entry - 1) * 3}') if entry else 0
    item = g.rd('wPartyMon2Item')
    check('a caught Pokemon that comes with something: said after the battle, and it has the charm (owned now), '
          'the extra ability or the item',
          old[0] == 0x1e and g.rd('wPartyCount') == 2 and 'came with' in said
          and [bool(charm and charm in g.rd('wCharmsOwned', 16)), bool(ability), bool(item)].count(True) == 1,
          (old, g.rd('wPartyCount'), charm, entry, ability, item, said[-120:]))
    join_bonuses(g, menu)

    # an item node has no stop: its pick on the node map, then the next column
    g.load(menu)
    loop.copies(g, 1)  # a second Pokemon, fainted
    g.wr('wPartyMon2HP', [0, 0])
    take(g, NODE_ITEM)
    t = texts(g, 6)  # the pick: its first item, Yes, then the "took" text
    loop.to_menu(g, limit=60)
    check('the level-up after a node leaves a fainted Pokemon down',
          g.rd('wPartyMon2Level') == g.rd('wPartyMon1Level') == loop.START_LEVEL + 1 and g.rd('wPartyMon2HP', 2) == [0, 0]
          and g.rd('wPartyMon1HP', 2) == g.rd('wPartyMon1MaxHP', 2),
          (g.rd('wPartyMon1Level'), g.rd('wPartyMon2Level'), g.rd('wPartyMon2HP', 2)))
    check('an item node gives its pick on the node map, then the next column',
          'took' in t and g.rd('wMapNumber') == NODE_MAP and loop.at_menu(g)
          and loop.choices(g)[0] == loop.expected_choices(g), (t[-60:], g.rd('wMapNumber')))

    # an event stop: its stand-in, no trainers, no spawns; Mew lets the player leave
    g.load(menu)
    take(g, NODE_EVENT)
    n = 0
    for _ in range(6):
        g.frames(60)
        n = max(n, spawns(g))
    check('an event stop: its stand-in only, no spawns',
          shown(g, 3) and not shown(g, 1) and not shown(g, 2) and n == 0,
          (shown(g, 1), shown(g, 2), shown(g, 3), n))
    farsjump(g, 'MirageStopExitScript')
    for _ in range(30):
        if 'Yes' in g.screen_text():
            break
        g.frames(20)
    t = ' '.join(g.screen_text().split())
    g.press('A', after=300)  # Yes
    loop.to_menu(g)
    check('Mew asks to leave; Yes goes back to the node menu at the next column',
          'Leave' in t and g.rd('wMapNumber') == NODE_MAP and loop.at_menu(g)
          and loop.choices(g)[0] == loop.expected_choices(g), (t, g.rd('wMapNumber')))

    # a trainer stop, stage 1: one trainer, shut until beaten
    g.load(menu)
    take(g, NODE_TRAINER)
    check('a stage 1 trainer stop shows one trainer',
          shown(g, 1) and not shown(g, 2) and not shown(g, 3), (shown(g, 1), shown(g, 2), shown(g, 3)))
    check('the way out is shut until the trainer is beaten', can_leave(g) == 0)
    g.wr('hLastTalked', 1)
    farsjump(g, 'MirageStopTrainer1Script')
    for _ in range(6):
        if g.in_battle():
            break
        g.press('A', after=60)
    for _ in range(40):
        if g.rd('wOTPartyCount') and g.in_battle():
            break
        g.frames(10)
    cls = theme_trainers(g, theme)
    ot = g.rd('wOTPartyCount')
    lvs = [g.rd(f'wOTPartyMon{k + 1}Level') for k in range(ot)]
    check('the run\'s first trainer: one of the theme\'s classes, 1 Pokemon at the stage level, no item, a single battle',
          (g.rd('wOtherTrainerClass'), g.rd('wOtherTrainerID')) in cls and ot == 1
          and lvs == [lv] and ot_items(g) == [0] and g.rd('wDoubleBattle') == 0,
          (g.rd('wOtherTrainerClass'), g.rd('wOtherTrainerID'), cls, ot, lvs, ot_items(g)))
    fight(g, win=True)
    check('beating the trainer opens the way out',
          stop_state(g) & STOP_TRAINER_1_BEATEN and can_leave(g) == 1, stop_state(g))

    # a pair node, stage 4: two trainers, 1 Pokemon each
    g.load(menu)
    g.wr('wRunStage', 4)
    loop.menu_entry(g, loop.MENU_GIVE_UP)  # No: the node map's scene runs again, building stage 4
    g.press('B', after=60)
    g.frames(120)
    check('stage 4: the stage-up\'s moves and evolution lead back to the node menu',
          loop.to_menu(g) and loop.at_menu(g), g.screen_text().split())
    theme4 = theme_of_stage(g, 4)
    stage4 = 'stops_stage4.state'
    g.save(stage4)
    take(g, NODE_TRAINER)
    check('a stage 4 trainer stop shows one trainer', shown(g, 1) and not shown(g, 2), (shown(g, 1), shown(g, 2)))
    sizes = {}
    node = (g.rd('wRunNode') & 7) * 4 + (g.rd('wRunNode') >> 3 & 3)
    for stage in (1, 2, 4, 5, 9, 12):
        for param in (0, 1, 2):
            g.wr('wStageNumber', stage)
            g.wr(f'wStageNodes+{node}', NODE_TRAINER << 4 | param)
            asm(g, '\tfarcall Mirage_StopTeamSize\n\tld [wStringBuffer5], a\n', farcalls=('Mirage_StopTeamSize',),
                labels=('wStringBuffer5',))
            sizes[stage, param] = g.rd('wStringBuffer5')
    check('team sizes: 1 in the first battle, 2 to stage 4, 3 from stage 5, one fewer each for a pair',
          sizes == {(s, p): 1 if s == 1 else (2 if s < 5 else 3) - bool(p) for s, p in sizes}, sizes)
    g.wr('wStageNumber', 1)
    g.wr('wStageNodes', [NODE_WILD << 4, 0, 0, 0, NODE_TRAINER << 4, 0, 0, 0, NODE_TRAINER << 4])
    got = []
    for at in (1, 2):  # the node taken in columns 0 to at, all in slot 0
        g.wr('wRunNode', 0x80 | at)
        g.wr('wRunStageDone', [0, 0])
        asm(g, '\tfarcall Mirage_StopTeamSize\n\tld [wStringBuffer5], a\n', farcalls=('Mirage_StopTeamSize',),
            labels=('wStringBuffer5',))
        got.append(g.rd('wStringBuffer5'))
    check('stage 1: 1 Pokemon in the first trainer battle, 2 in the next', got == [1, 2], got)
    g.load(stage4)
    take(g, NODE_TRAINER, 1)
    check('a pair node shows two trainers', shown(g, 1) and shown(g, 2), (shown(g, 1), shown(g, 2)))
    lv4 = stage_row(g, 4)[0]
    check('stage 4: the party and wBaseLevel at its level', g.rd('wPartyMon1Level') == lv4
          and g.rd('wBaseLevel') == lv4, (g.rd('wPartyMon1Level'), lv4))
    duo = 'stops_duo.state'
    g.save(duo)
    pairs = []
    for t in (0, 1):
        g.wr('wStopTrainer', t)
        asm(g, '\tfarcall MirageStopLoadTrainer\n', farcalls=('MirageStopLoadTrainer',))
        pairs.append((g.rd('wOtherTrainerClass'), g.rd('wOtherTrainerID')))
    cls = theme_trainers(g, theme4)
    check('the two trainers: two different classes of the theme',
          pairs[0] in cls and pairs[1] in cls and pairs[0] != pairs[1], (pairs, cls))
    g.load(duo)
    for stat in ('MaxHP', 'HP', 'Attack', 'SpclAtk', 'Speed'):  # a Pokemon that wins alone
        g.wr(f'wPartyMon1{stat}', [3, 0xe7])
    g.wr('hLastTalked', 2)
    farsjump(g, 'MirageStopTrainer2Script')
    said = ''
    for _ in range(8):
        if g.in_battle():
            break
        said += ' '.join(g.screen_text().split()) + ' '
        g.press('A', after=60)
    for _ in range(40):
        if g.rd('wOTPartyCount') and g.in_battle():
            break
        g.frames(10)
    ot = g.rd('wOTPartyCount')
    sp = [g.rd(f'wOTPartyMon{k + 1}Species') for k in range(ot)]
    lvs = [g.rd(f'wOTPartyMon{k + 1}Level') for k in range(ot)]
    check('the two fight as a pair: one double battle, 1 Pokemon each at the stage level, two different ones',
          'pair' in said and g.rd('wDoubleBattle') != 0 and ot == 2 and len(set(sp)) == 2 and lvs == [lv4] * 2
          and (g.rd('wOtherTrainerClass'), g.rd('wOtherTrainerID')) == pairs[1],
          (said[-60:], g.rd('wDoubleBattle'), ot, sp, lvs))
    for k in range(ot):  # before the leads come out: win_double beats each with one hit
        g.wr(f'wOTPartyMon{k + 1}HP', [0, 1])
    sitrus = item_index(g, ot_items(g)[-1]) if ot else None
    check('mid band: the pair\'s last Pokemon holds the first of the stop trainers\' items',
          ot_items(g)[:-1] == [0] and sitrus == rom_word(g, 'MirageStopTrainerItems'), (ot_items(g), sitrus))
    if '--shots' in sys.argv:
        g.frames(400)
        g.shot('/tmp/duo_intro.png')
    win_double(g)
    if '--shots' in sys.argv:
        g.shot('/tmp/duo_after.png')
    check('beating the pair (with one Pokemon) beats both and opens the way out',
          not g.in_battle() and stop_state(g) & 3 == 3 and can_leave(g) == 1,
          (g.in_battle(), stop_state(g), ' '.join(g.screen_text().split())[:60]))
    for _ in range(40):
        if g.rd('wPickMode') == 3 and 'Choose' in g.screen_text():
            break
        g.frames(15)
    check('the pair\'s pick: three charms (param 1)', g.rd('wPickMode') == 3 and g.rd('wPickCount') == 3,
          (g.rd('wPickMode'), g.rd('wPickCount')))

    # the Center
    g.load(menu)
    g.wr('wPartyMon1HP', [0, 1])
    take(g, NODE_CENTER)
    at_center = g.rd('wMapNumber') == MAP_STOP_CENTER
    g.wr('hLastTalked', 1)
    farsjump(g, 'StopCenterNurseScript')
    for _ in range(12):
        g.press('A', after=90)
    healed = g.rd('wPartyMon1HP', 2) == g.rd('wPartyMon1MaxHP', 2)
    g.press('D', hold=20, after=300)
    loop.to_menu(g)
    check('a Center node: the Center, the nurse heals, the door leads back',
          at_center and healed and g.rd('wMapNumber') == NODE_MAP, (at_center, healed, g.rd('wMapNumber')))

    # losing ends the run
    g.load(menu)
    take(g, NODE_TRAINER)
    before = zlib.crc32(bytes(g.cart_ram()))
    g.wr('hLastTalked', 1)
    farsjump(g, 'MirageStopTrainer1Script')
    for _ in range(6):
        if g.in_battle():
            break
        g.press('A', after=60)
    fight(g, win=False)
    for _ in range(20):
        if g.rd('wMapNumber') == HUB and not g.rd('wScriptRunning'):
            break
        g.press('A', after=90)
    g.frames(300)
    check('losing ends the run: on the hub, the Trial Ball gone, saved',
          g.rd('wMapNumber') == HUB and not g.rd('wRunFlags') & 1 and TRIAL_BALL_LOW not in balls(g)
          and zlib.crc32(bytes(g.cart_ram())) != before,
          (g.rd('wMapNumber'), g.rd('wRunFlags'), balls(g)))

    # the Center's Move Reminder: free, a level-up move into the empty slot
    g.load(menu)
    take(g, NODE_CENTER)
    moves = g.rd('wPartyMon1Moves', 4)
    g.wr('wPartyMon1Moves+1', 0)
    money = g.rd('wMoney', 3)
    g.wr('hLastTalked', 2)
    farsjump(g, 'StopCenterReminderScript')
    t = ''
    for _ in range(40):
        t += ' ' + ' '.join(g.screen_text().split())
        if g.rd('wPartyMon1Moves+1'):
            break
        g.press('A', after=100)
    for _ in range(20):  # B: out of the party menu, then the goodbye
        if not g.rd('wScriptRunning'):
            break
        g.press('B', after=100)
    check('the Center\'s Move Reminder teaches a level-up move into an empty slot, at no cost',
          'free' in t and g.rd('wPartyMon1Moves+1') not in [0] + moves[:1] + moves[2:] and g.rd('wMoney', 3) == money
          and not g.rd('wScriptRunning'), (moves, g.rd('wPartyMon1Moves', 4), t[-60:]))

    # every stop map's weather
    g.load(menu)
    take(g, NODE_EVENT)

    # the stop trainers' list by stage band (MirageStopList)
    table = rom_at(g, 'RandomPartyLists', 2 * 80)
    ptrs = [table[i] | table[i + 1] << 8 for i in range(0, len(table), 2)]
    first, mid, late = (ptrs.index(g.sym[f'RandomList_STOP_FOREST{x}'][1]) for x in ('', '_MID', '_LATE'))

    def stop_list(stage, lst):
        g.wr('wStageNumber', stage)
        asm(g, f'\tld a, {lst}\n\tfarcall MirageStopList\n\tld [wScriptVar], a\n', farcalls=('MirageStopList',),
            labels=('wScriptVar',))
        return g.rd('wScriptVar')
    stage = g.rd('wStageNumber')
    got = [stop_list(st, first + 3) for st in (1, 3, 4, 6, 7, 8, 9)] + [stop_list(8, first - 1), stop_list(8, first + 8)]
    g.wr('wStageNumber', stage)
    check("stop trainers draw from their theme's list of the stage's band; other lists stay",
          got == [first + 3] * 2 + [mid + 3] * 2 + [late + 3] * 3 + [first - 1, first + 8], (got, first, mid, late))
    weathers = rom_at(g, 'MirageStopWeathers', 8)
    pairs = rom_at(g, 'BossTypeThemes', 64)
    themes = ('FOREST', 'MEADOW', 'COAST', 'CAVE', 'VOLCANO', 'SNOWFIELD', 'RUINS', 'PEAK')
    bad = []
    for m in range(16):
        btype = next(pairs[k] for k in range(0, 64, 2) if pairs[k + 1] == m // 2)
        g.wr('wRunBossTypes', [btype] * 8)
        x, y = rom_at(g, 'MirageStopMaps', 4, m * 4)[2:4]
        g.run_script(f'\twarp STOP_{themes[m // 2]}_{"AB"[m % 2]}, {x}, {y}\n\tend\n')
        g.frames(200)
        if g.rd('wMapNumber') != MAP_FIRST_STOP + m or g.rd('wCurWeather') != weathers[m // 2]:
            bad.append((m, g.rd('wMapNumber'), g.rd('wCurWeather')))
    check('each of the 16 stop maps has its theme\'s weather', not bad, bad[:4])

    for f in (menu, wild):
        if os.path.exists(f):
            os.remove(f)
    bad = [n for n, ok in RESULTS if not ok]
    print(f'{len(RESULTS) - len(bad)}/{len(RESULTS)} passed')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
