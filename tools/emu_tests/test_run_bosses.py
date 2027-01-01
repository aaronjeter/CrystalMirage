"""Crystal Mirage's bosses and stage-ups (roguelike-m5.md, roguelike-m6.md).

Checks that:
  - every boss type has bosses (MirageBosses) and every Champion a party;
  - a stage's boss (NodeMap .Boss) is one of the stage boss type's, with the stage's team
    size, at the stage level + 1 and its ace (last) one more; the same seed gives the same
    boss and team; the Champion's at its level, with 6;
  - a boss's gimmicks by band (early: item, extra bar, field; mid: raised stats, mirror,
    Stealth Rock, side set-up, charm, its Mega; late: one of each) do what they say;
  - every boss's team: its size by tier, no species twice, the ace last and a level higher,
    every Pokémon with moves; every Champion's team of 6;
  - after the boss is beaten: the party is healed, the PC is offered (No skips it), then a
    pick of Power items from one band on; the chosen one is packed; on to the next stage;
  - the next stage's start raises the party to its level: a Charmander raised to
    its level keeps its moves (those of the levels crossed are left for the Moves list) and evolves
    into Charmeleon;
  - a stage whose boss is a boss Pokémon (RunShape's boss kind; the checks above run with every
    stage's boss a trainer): a raid against one of its boss type's species (MirageStageBosses),
    two levels above the party, that can't be caught; the same seed gives the same one; at rank
    0 one extra bar with its type's item, its field or a stat at the break; from rank 1 a raid
    style at the stage's rank; Cold Feet takes a bar, Hubris adds a rank, Caltrops lays its
    Spikes; a lone Pokémon can win it, and the boss's rewards follow, its ability in the spoils.

usage: test_run_bosses.py ROM SYM STATE   (STATE: an overworld state, as boot.py makes)
"""
import os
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


def boss_kinds(g, kinds=None):
    """Writes the stages' boss kinds and raid ranks in the ROM's RunShape: kinds = a (kind, rank) per
    stage (1: a boss Pokémon), or None for every stage's boss a trainer. Returns what was there."""
    b, a = g.sym['RunShape']
    base, rom = b * 0x4000 + a - 0x4000, g.rom()
    n, width = len(loop.STAGE_ROWS), len(loop.STAGE_ROWS[0])
    old = [(rom[base + s * width + width - 2], rom[base + s * width + width - 1]) for s in range(n)]
    for s, (kind, rank) in enumerate(kinds or [(0, 0)] * n):
        g.poke_rom(base + s * width + width - 2, [kind, rank])
    return old


def stage_bosses(g):
    """MirageStageBosses: each boss type's boss Pokémon (species indexes)."""
    out, off = {}, 0
    while rom_at(g, 'MirageStageBosses', 1, off)[0] != 0xff:
        t, n = rom_at(g, 'MirageStageBosses', 2, off)
        words = rom_at(g, 'MirageStageBosses', 2 * n, off + 2)
        out[t] = [words[2 * i] | words[2 * i + 1] << 8 for i in range(n)]
        off += 2 + 2 * n
    return out


def self_ko_moves():
    """The moves that knock their user out (a lone Pokémon would lose the battle by them), and
    those that lock it in (no menu, where the tests look at the battle)."""
    if not SELF_KO:
        SELF_KO.update(const_index('constants/move_constants.asm', m)
                       for m in ('SELFDESTRUCT', 'EXPLOSION', 'MEMENTO', 'DESTINY_BOND', 'PERISH_SONG',
                                 'ROLLOUT', 'ICE_BALL', 'OUTRAGE', 'THRASH', 'PETAL_DANCE', 'UPROAR'))
    return SELF_KO


SELF_KO = set()


POWERS = []


def power(g, index):
    """The power of the move with this index (moves.asm's rows are in the constants' order)."""
    if not POWERS:
        for line in open(f'{stops.CSE}/data/moves/moves.asm'):
            m = re.match(r'\s*move EFFECT_\w+\s*,\s*(\d+)', line)
            if m:
                POWERS.append(int(m.group(1)))
    return POWERS[index - 1]


def strong(g):
    """Makes the party one that wins a raid: 999 in every stat, full PP, and a move that knocks its user
    out (or locks it in) replaced by another of its moves, an attack if it has one."""
    size = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
    for i in range(g.rd('wPartyCount')):
        for stat in ('MaxHP', 'HP', 'Attack', 'Defense', 'SpclAtk', 'SpclDef', 'Speed'):
            g.wr(f'wPartyMon1{stat}+{i * size}', [3, 0xe7])
        moves = g.rd(f'wPartyMon1Moves+{i * size}', 4)
        safe = [m for m in moves if m and to_index(g, 'move', m) not in self_ko_moves()]
        safe.sort(key=lambda m: not power(g, to_index(g, 'move', m)))
        for n, m in enumerate(moves):
            if m and safe and to_index(g, 'move', m) in self_ko_moves():
                g.wr(f'wPartyMon1Moves+{i * size + n}', safe[0])
            if m:
                g.wr(f'wPartyMon1PP+{i * size + n}', 30)


def win_raid(g, watch=None):
    """raid_actions until the raid is over, three times at most (once in a while its boss outlasts them)."""
    for _ in range(3):
        err = raid_actions(g, watch)
        if not g.in_battle():
            return err
        strong(g)
        for n in range(4):
            g.wr(f'wBattleMonPP+{n}', 30)
    return err


def raid_actions(g, watch=None):
    """Wins the raid that's starting: each of the four move slots for a few actions in turn, the boss
    kept asleep at 1 HP with no bars left (strong(g) before the battle makes the party hit first)."""
    import battle_test as bt
    from test_wild_doubles import WildBattle
    if not isinstance(g, bt.Game):  # (the battle's driver asks for a Game's map file)
        g.__class__ = bt.Game
        g.map = os.path.splitext(SYM)[0] + '.map'
    b = WildBattle(g, [('move', (i // 6) % 4, 0) for i in range(600)])
    note = b.note

    def hooked(t):
        note(t)
        if g.in_battle() and g.rd('wEnemyMonHP', 2) != [0, 0]:
            g.wr('wEnemyMonHP', [0, 1])
            g.wr('wBossBarsLeft', 0)
            g.wr('wEnemyMonStatus', 7)  # asleep
            bug = rom_at(g, 'MirageBosses', 1, 2 + 3 * rom_at(g, 'MirageBosses', 2)[1])[0]  # the table's second type
            g.wr('wEnemyMonType1', bug)  # (immune to nothing)
            g.wr('wEnemyMonType2', bug)
            g.wr('wEnemyMonAbility', 0)
        if watch:
            watch(g)
    b.note = hooked
    try:
        b.run(end_presses=0)  # (what follows the battle is the caller's)
    except Exception as e:  # the checks after it say what went wrong
        return repr(e)[:200]


def win_battle(g, watch=None):
    """Wins the battle that's starting (a raid: win_raid). watch(g) is called before each turn and
    between button presses."""
    for _ in range(80):
        if battle_menu(g) or not g.in_battle():
            break
        g.frames(10)
    if g.rd('wBattleMode') == 1 and g.rd('wRaidFlags') & 1:  # (a wild battle: the flags aren't cleared after a raid)
        return win_raid(g, watch)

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
        gg.wr('wEnemyMonAbility', 0)  # (nor by Levitate and the like)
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
        safe = [i for i, m in enumerate(mv) if m and m not in self_ko_moves()] or [0]
        slot = safe[turns % len(safe)]  # each move in turn (some are status moves)
        turns += 1
        try:
            if d.turn(slot, pre) == 'ended':
                break
        except (RuntimeError, AssertionError):  # a level-up's move prompt: declined
            decline(g)
    if g.in_battle():
        print('win_battle: the battle is not over after 120 turns', ' '.join(g.screen_text().split())[:80], flush=True)


def raids(g, before_boss, built, items, electric, normal, hard):
    """The stages whose boss is a boss Pokémon (MirageLoadStageRaid), with RunShape as it was built."""
    boss_kinds(g, built)
    lists = stage_bosses(g)
    plain = const_index('constants/boss_constants.asm', 'BOSS_STAGE_RAID')
    FIELD_REC, STAT_REC = plain + 1, plain + 2
    styles = const_index('constants/boss_constants.asm', 'BOSS_BRUTE_1')
    CATCH = 1 << 5  # wRaidFlags: the Pack is open to pick a ball

    def raid(seed, stage, btype=None, before=None):
        """The stage's boss from the state before the first boss, up to the battle. Returns the texts before it."""
        g.load(before_boss)
        if seed is not None:
            g.wr('wRunSeed', [seed, 5, 9, 2])
        g.wr('wRunStage', stage)
        g.wr('wStageNumber', stage)
        if btype is not None:
            g.wr(f'wRunBossTypes+{stage - 1}', btype)
        if before:
            before()
        stops.take(g, 7)
        text = ''
        for _ in range(80):
            if g.in_battle():
                break
            text += ' ' + ' '.join(g.screen_text().split())
            g.press('A', after=30)
        for _ in range(400):
            if g.rd('wEnemyMonSpecies') and g.rd('wBossBarsTotal') and (g.rd('wRaidFlags') & 1 or battle_menu(g)):
                break
            g.frames(4)
        return text

    def boss():
        return (to_index(g, 'mon', g.rd('wEnemyMonSpecies')), g.rd('wEnemyMonLevel'), g.rd('wBossID'),
                g.rd('wBossBarsTotal'), g.rd('wRaidFlags') & 1, g.rd('wBossNoCatch'), g.rd('wBattleMode'))

    def own_ability():
        return g.rd('wEnemyMonAbility') and g.rd('wEnemyMonAbility') == g.rd('wRunBossAceAbility')

    text = raid(None, 1)
    t1 = g.rd('wRunBossTypes')
    first = boss()
    base = g.rd('wBaseLevel')
    check("stage 1's boss: a raid against one of its boss type's boss Pokémon, two levels above the party, "
          'with one extra bar, that can\'t be caught; in the battle it has the ability its spoils give',
          first[0] in lists.get(t1, ()) and first[1:] == (base + 2, first[2], 1 + hard, 1, 1, 1)
          and plain <= first[2] <= STAT_REC and 'bars the way' in text and own_ability(),
          (t1, first, base, lists.get(t1), g.rd('wEnemyMonAbility'), g.rd('wRunBossAceAbility'), text[-80:]))
    raid(None, 1)
    check('the same seed gives the same boss Pokémon and the same record', boss() == first, (boss(), first))

    # rank 0's three: its type's item, its field (an Electric boss can have all three), a stat at the break
    seen, bad = {}, []
    for seed in range(1, 40):
        if len(seen) == 3:
            break
        raid(seed, 1, electric)
        b = boss()
        if b[2] in seen:
            continue
        item = g.rd('wEnemyMonItem')
        seen[b[2]] = (b, item, g.rd('wBattleTerrain'))
        if b[0] not in lists[electric] or b[2] == plain and (not item or to_index(g, 'item', item) != items[electric]):
            bad.append((seed, b, item))
    never = set()
    for seed in range(1, 16):
        raid(seed, 1, normal)
        never.add(boss()[2])
    check("a rank 0 boss Pokémon has its type's item, its field or a stat raised at the break (all three come up); "
          'a type without a field never has one',
          sorted(seen) == [plain, FIELD_REC, STAT_REC] and not bad and never <= {plain, STAT_REC} and len(never) == 2,
          (seen, bad, never))

    # the stages' kinds and ranks, and who stands in the arena
    slot = const_index('constants/sprite_constants.asm', 'SPRITE_FUCHSIA_GYM_3') \
        - const_index('constants/sprite_constants.asm', 'SPRITE_CONSOLE')  # (SPRITE_STOP_NPC)
    got, bad, looks = {}, [], {}
    for stage in range(1, 9):
        raid(3, stage)
        looks[stage] = (g.rd(f'wVariableSprites+{slot}'), g.rd('wMap1ObjectMovement'), g.rd('wMap1ObjectPalette'),
                        g.rd('wMonSpriteSpecies') | g.rd('wMonSpriteSpecies+1') << 8, boss()[0],
                        g.rd('wOtherTrainerClass'))
        if stage in loop.STAGE_RAIDS:
            b, rank = boss(), loop.STAGE_RAIDS[stage]
            got[stage] = (b[2], b[3])
            ok = b[4:] == (1, 1, 1) and b[0] in lists[g.rd(f'wRunBossTypes+{stage - 1}')] and own_ability()
            ok = ok and (plain <= b[2] <= STAT_REC if rank == 0 else
                         0 <= b[2] - styles < 18 and (b[2] - styles) % 3 == rank - 1 and b[3] >= 1 + hard)
        else:
            got[stage] = 'trainer'
            ok = g.rd('wBattleMode') == 2 and g.rd('wOtherTrainerClass') and not g.rd('wBossNoCatch')
        if not ok:
            bad.append((stage, got[stage], boss()))
    check('each stage has its kind of boss; a boss Pokémon from rank 1 has a raid style at the stage\'s rank',
          not bad and len(loop.STAGE_RAIDS) >= 1, (got, bad))

    sprites, off = {}, 0
    while (row := rom_at(g, 'MirageBossSprites', 3, off))[0] != 0xff:
        sprites[row[0]] = tuple(row[1:])
        off += 3
    raids_at = [v for st, v in looks.items() if st in loop.STAGE_RAIDS]
    trainers = [v for st, v in looks.items() if st not in loop.STAGE_RAIDS]
    check('a boss Pokémon stands in its arena as its own species, a trainer with its class\'s sprite and colors',
          len({v[:3] for v in raids_at}) == 1 and raids_at[0][0] > 0x80 and all(v[3] == v[4] for v in raids_at)
          and trainers and all((v[0], v[2]) == sprites.get(v[5]) and v[1] != raids_at[0][1] for v in trainers), looks)
    classes = {c for t in bosses(g).values() for c, _ in t} | set(rom_at(g, 'MirageChampions', 2 * NUM_CHAMPIONS)[::2])
    check('every boss and Champion has a sprite, and no class is listed twice',
          classes == set(sprites) and off == 3 * len(sprites), (sorted(classes ^ set(sprites)), off))

    # the boons and pacts at a raid stage
    def boon(name):
        n = const_index('game/constants/run_boon_constants.asm', name)
        return lambda: g.wr(f'wRunBoons+{n // 8}', g.rd(f'wRunBoons+{n // 8}') | 1 << n % 8)
    two = next((s for s, r in loop.STAGE_RAIDS.items() if r == 2), None)
    raid(3, two)
    plain_two = boss()
    raid(3, two, before=boon('RUNBOON_COLD_FEET'))
    cold = boss()
    raid(3, 1, before=boon('RUNBOON_COLD_FEET'))
    cold_one = boss()
    raid(3, two, before=boon('RUNPACT_HUBRIS'))
    hubris = boss()
    raid(3, 1, before=boon('RUNPACT_HUBRIS'))
    hubris_one = boss()
    check('Cold Feet: a boss Pokémon has one bar fewer, never less than one',
          plain_two[3] >= 2 + hard and cold[3] == plain_two[3] - 1 and cold[2] == plain_two[2]
          and cold_one[3] == 1 + hard, (plain_two, cold, cold_one))
    check("Hubris's curse: a boss Pokémon is one rank higher (rank 0: a style at rank 1)",
          hubris[2] == plain_two[2] + 1 and 0 <= hubris_one[2] - styles < 18 and (hubris_one[2] - styles) % 3 == 0,
          (plain_two, hubris, hubris_one))
    raid(3, 1, before=boon('RUNBOON_CALTROPS'))
    for _ in range(60):
        if battle_menu(g):
            break
        g.press('A', after=20)
    spikes = g.rd('wSideHazards+1') & 3  # the foe's side's Spikes
    raid(3, 1)
    for _ in range(60):
        if battle_menu(g):
            break
        g.press('A', after=20)
    check("Caltrops lays Spikes on a boss Pokémon's side", spikes == 1 and g.rd('wSideHazards+1') & 3 == 0,
          (spikes, g.rd('wSideHazards', 2)))

    # won by a lone Pokémon: nothing is caught, then the boss's rewards
    raid(None, 1)
    ability = g.rd('wRunBossAceAbility')
    seen = {'catch': 0}

    flow = {'healed': False, 'pc': False, 'power': False, 'ability': False, 'cleared': False}

    def after(t):
        """Notes the boss's rewards as they pass (the battle's driver presses on past its end)."""
        flow['healed'] |= 'healed' in t
        flow['cleared'] |= 'Stage cleared' in t
        flow['pc'] |= 'PC first' in t
        asked = 'Is this OK' in t  # a pick's question: the Power pick's first, then the spoils'
        if asked and not flow.get('asked'):
            ids = g.rd('wPickIDs', g.rd('wPickCount'))
            if not flow['power']:
                flow['power'] = len(ids) == 3
            else:
                flow['ability'] |= ability in ids
        flow['asked'] = asked

    def watch(gg):
        seen['catch'] |= gg.rd('wRaidFlags') & CATCH
        if not gg.in_battle():
            after(' '.join(gg.screen_text().split()))
    g.load(before_boss)
    g.wr('wRunStage', 1)
    g.wr('wStageNumber', 1)
    strong(g)
    g.wr('wOTPartyMon2Exp', [1, 2, 3])  # (as an earlier trainer battle leaves it)
    stops.take(g, 7)
    for _ in range(80):
        if g.in_battle():
            break
        g.press('A', after=30)
    err = win_battle(g, watch)
    result, count = g.rd('wBattleResult') & 0xf, g.rd('wPartyCount')
    has = False
    for _ in range(120):
        t = ' '.join(g.screen_text().split())
        if loop.at_menu(g) or not g.rd('wRunFlags') & 1:
            break
        after(t)
        if ' has ' in t and ' has been ' not in t and 'Leave the ability' not in t:
            has = True  # the Pokemon has the boss's ability already
        if has and '0123456789' in t and 'Leave the ability' not in t:
            g.press('B', after=90)  # out of the party menu, to "Leave the ability?" (Yes)
        elif 'PC first' in t:
            g.press('B', after=90)
        elif 'Stop learning' in t or 'stop learning' in t:
            g.press('B', after=60)
        else:
            g.press('A', after=60)
    check('a lone Pokémon can fight the raid (after a trainer battle too); once it is won no ball is asked for and nothing joins',
          err is None and result == 0 and count == 1 and not seen['catch'], (err, result, count, seen))
    flow.pop('asked', None)
    check("after a boss Pokémon: healed, the PC, the Power pick, the spoils with the boss's ability, the next stage",
          all(flow.values()) and ability and g.rd('wRunStage') == 2 and loop.at_menu(g),
          (flow, ability, g.rd('wRunStage')))
    boss_kinds(g)


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    built = boss_kinds(g)  # every stage's boss a trainer, for the checks of Mew's illusions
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
    lv1 = loop.START_LEVEL + 1  # (the boss is the stage's last column: the level steps up to it)
    check('stage 1 boss: one of the boss type\'s, team of 4 a level up, the ace last one more',
          (cls, tid) in s[t1] and [m[1] for m in team] == [lv1, lv1, lv1, lv1 + 1],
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
    check('no EXP from a battle in a run', g.rd('wPartyMon1Exp', 3) == exp and g.rd('wPartyMon1Level') == loop.START_LEVEL, g.rd('wPartyMon1Exp', 3))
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
    want = {const_index('constants/move_constants.asm', m) for m in ('FIRE_FANG', 'FIRE_SPIN')}
    check("stage 2: raised to its level and evolved into Charmeleon", lv == loop.STAGE_LEVELS[1] and sp == species_index('CHARMELEON'),
          (lv, sp))
    flags = g.rd('wPartyMon1Flags')
    check("the moves of the levels crossed are left for the Moves list: the moves kept, the Pokémon marked",
          (not (want - old_moves) & moves or len(old_moves) < 4) and old_moves <= moves and flags & 1 << 6,  # (a free slot is filled)
          (old_moves, moves, want, flags))

    check('neither the stage-up nor the evolution asks about a move', not asked)
    check("the stage-up's move texts can be read (the text palettes aren't blank)", readable, readable)

    raids(g, before_boss, built, items, electric, list(s)[0], hard)

    # the Champion (outside a run: wStageNumber set to the Champion stage)
    g = H(ROM, None, SYM)
    g.load(STATE)
    boss_kinds(g)
    # which bosses leave a Charm pick: trainers, not the Champion, not a boss Pokemon
    gives = {}
    for label, stage, kinds in (('trainer', 3, None), ('Champion', 9, None), ('raid', 1, 'built')):
        if kinds:
            old = boss_kinds(g)  # (all trainers now; what was there is all trainers too: use the sources)
            boss_kinds(g, [(1 if s + 1 in loop.STAGE_RAIDS else 0, loop.STAGE_RAIDS.get(s + 1, 0)) for s in range(len(loop.STAGE_ROWS))])
        g.wr('wStageNumber', stage)
        g.wr('wScriptVar', 0xee)
        asm(g, '\tfarcall MirageBossGivesCharm\n', farcalls=('MirageBossGivesCharm',))
        gives[label] = g.rd('wScriptVar')
        if kinds:
            boss_kinds(g)
    check('a beaten trainer boss leaves a Charm pick; the Champion and a boss Pokemon don\'t',
          gives == {'trainer': 1, 'Champion': 0, 'raid': 0}, gives)
    g.wr('wStageNumber', 9)
    g.wr('wRunChampion', 2)
    g.wr('wBaseLevel', 68)  # the party's level, as the node map sets it
    asm(g, '\tfarcall MirageLoadBoss\n', farcalls=('MirageLoadBoss',))
    check('the Champion: its party, at the party\'s level',
          [g.rd('wOtherTrainerClass'), g.rd('wOtherTrainerID')] == list(ch[4:6]) and g.rd('wBaseLevel') == 68,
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
        if len(team) != 6 or [m[1] for m in team] != [68] * 6 or not all(m[2] for m in team) \
                or not g.rd('wBossID') or g.rd('wRunBossGimmick') not in (HAZARDS, SIDE):
            bad.append((c, team, g.rd('wBossID'), g.rd('wRunBossGimmick')))
    check("every Champion's team: 6 Pokémon at level 68 with moves, one of them its boss; Mew's meddling is set",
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
