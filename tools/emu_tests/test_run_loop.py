"""Crystal Mirage's run loop (M2): a whole run stepped through with the node list menu.

Celebi on the hub starts a classic run (run flags, the starter, the run rolls, the node
map with a checkpoint). Then every node is taken from the list menu's first option,
through all 8 stages and the Champion (each stop is left at once: test_run_stops.py
checks what's in them), checking that:
  - the menu lists the nodes the stage map links to (the first column at a stage's start);
  - the game saves only at hard nodes (a stage's start and after a wild boss), not after
    other stops;
  - a Center's nurse heals; Run info shows the stage and mode; Give up asks first (No stays);
  - Continue (from the save made at stage 2's start) comes back to stage 2's start with
    the same stage map;
  - beating the Champion wins the run: back on the hub, saved, a classic win counted.
A casual run then checks Give up, and the Save option with a run on saves nothing.

usage: test_run_loop.py ROM SYM STATE   (STATE: an overworld state, as boot.py makes)
"""
import os
import sys
import zlib

import re

from harness import H

# stage 1's level, the starters'
START_LEVEL = int(re.search(r'RUN_START_LEVEL EQU (\d+)', open(
    os.path.join(os.environ.get('CSE', '.'), 'game/constants/run_constants.asm'), encoding='latin1').read()).group(1))
# each stage's level, the Champion's last (RunShape)
STAGE_LEVELS = [START_LEVEL if lv == 'RUN_START_LEVEL' else int(lv) for lv in re.findall(r'^\trun_stage (\w+),', open(
    os.path.join(os.environ.get('CSE', '.'), 'game/data/run/run_shape.asm'), encoding='latin1').read(), re.M)][:9]

# each stage's row of RunShape, as written (the trial's nine; an endless run's three come after)
STAGE_ROWS = [[v.strip() for v in row.split(';')[0].split(',')] for row in re.findall(r'^\trun_stage (.*)$', open(
    os.path.join(os.environ.get('CSE', '.'), 'game/data/run/run_shape.asm'), encoding='latin1').read(), re.M)][:9]
# the stages (from 1) whose boss is a boss Pokémon, with its raid's rank
STAGE_RAIDS = {n + 1: int(row[14]) for n, row in enumerate(STAGE_ROWS) if row[13] == 'RUN_BOSS_RAID'}

ROM, SYM, STATE = sys.argv[1:4]
RESULTS = []
RUN_ACTIVE, RUN_CLASSIC = 1, 2  # game/constants/run_constants.asm
NODE_CENTER, NODE_WILD_BOSS, NODE_BOSS = 5, 6, 7
META_WINS_CLASSIC = 1
HUB, NODE_MAP = 2, 3
FIRST_STOP, STOP_CENTER = 5, 21  # the stop maps (M4), then the Center
SAV = 'run_loop.sav'


def check(name, ok, info=''):
    RESULTS.append((name, ok))
    print(('PASS ' if ok else 'FAIL ') + name + (f'  [{info}]' if info else ''), flush=True)


def where(g):
    return g.rd('wMapNumber')


def sram(g):
    """The saved game's checksum (without sScratch, which pictures are unpacked into: an
    evolution's, for one)."""
    return zlib.crc32(bytes(g.cart_ram())[0x600:])


NODEMAP_READY = 6 + 7  # wNodeMapReady (mirage_map.asm): after the trail, a byte per column of the stage


def at_menu(g):
    """The node map is open and takes input (its header: "Stage N" or "Champion"), with no menu
    over it; not while it opens or closes."""
    return g.rd(f'wStringBuffer5+{NODEMAP_READY}') == 1 and bool(g.rd('hInMenu')) \
        and g.screen_text().split('\n')[0].startswith(('Stage ', 'Champion'))


MENU_MAP, MENU_PARTY, MENU_PACK, MENU_CHARMS, MENU_INFO, MENU_GIVE_UP = range(6)


def menu_entry(g, entry, after=150):
    """On the node map: START's menu, its entry (MENU_*)."""
    g.press('START', after=60)
    for _ in range(entry):
        g.press('D', after=20)
    g.press('A', after=after)


def to_menu(g, limit=300):
    """Presses A through texts until the node map takes input (or the hub is reached). The map
    comes up with its menu open on Map: an A closes it."""
    has = False
    for _ in range(limit):
        if at_menu(g) or (where(g) == HUB and not g.rd('wScriptRunning')):
            return True
        t = g.screen_text()
        flat = ' '.join(t.split())
        if ' has ' in flat and ' has been ' not in flat and 'Leave the ability' not in t:
            has = True  # an Ability pick the Pokémon chosen has already
        if has and '0123456789' in flat and 'Leave the ability' not in t:
            g.press('B', after=90)  # the party menu again: out of it, to "Leave the ability?" (Yes)
        else:
            g.press('A', after=90)
    return at_menu(g)


COLUMNS = 7  # STAGE_COLUMNS: the columns of stops, then the boss
NODES = COLUMNS * 4


def choices(g):
    idx = [i for i in g.rd('wRunChoices', 4) if i != 0xff]
    nodes = g.rd('wStageNodes', NODES)
    return idx, [nodes[i] >> 4 for i in idx]


def expected_choices(g):
    pos = g.rd('wRunNode')
    nodes, edges = g.rd('wStageNodes', NODES), g.rd('wStageEdges', NODES)
    if not pos & 0x80:
        first = min(i for i in range(NODES) if nodes[i]) // 4
        return [first * 4 + s for s in range(4) if nodes[first * 4 + s]]
    i = (pos & 7) * 4 + (pos >> 3 & 3)
    return [((pos & 7) + 1) * 4 + t for t in range(4) if edges[i] >> t & 1]


def lone(g):
    """Leaves the first starter alone in the party (most suites count on a party of one)."""
    g.wr('wPartyCount', 1)
    g.wr('wPartySpecies+1', 0xff)


def node_level_past(g, column):
    """The party's level once the column's node is behind it (Mirage_LevelPastColumn): the
    stage's level, plus an equal part of the way to the next stage's for each column of nodes
    up to that one."""
    stage = g.rd('wRunStage')
    levels = STAGE_LEVELS
    first = min(i for i, n in enumerate(g.rd('wStageNodes', NODES)) if n) // 4
    if stage >= 9 or column < first:
        return levels[stage - 1]
    stops = COLUMNS - 1 - first  # the next stage's level once the last column of stops is behind
    return levels[stage - 1] + min(column + 1 - first, stops) * (levels[stage] - levels[stage - 1]) // stops


def node_level(g):
    """The party's level at this point of the stage (Mirage_NodeLevel)."""
    pos = g.rd('wRunNode')
    return node_level_past(g, pos & 7 if pos & 0x80 else -1)


def start_run(g, classic, alone=True):
    """Starts a run from Celebi, taking the first starter offered. alone=False: a party of four
    (three copies of the starter are added)."""
    g.run_script('TestScript:\n\twarp HUB_SHORE, 19, 18\n\tend\n')
    g.frames(200)
    g.press('U', hold=3, after=30)
    g.press('A', after=120)
    g.press('A', after=150)  # Start a run
    if classic:
        g.press('D', after=20)
    g.press('A', after=150)
    for _ in range(80):
        if where(g) == NODE_MAP:
            break
        if 'nickname' in g.screen_text().lower():
            g.press('B', after=60)
        else:
            g.press('A', after=90)
    g.frames(200)
    if not alone:
        copies(g, 3)


def drop_start_charm(g):
    """Takes away the charm a run starts with (owned and worn), for checks that count charms."""
    g.wr('wCharmsOwned', [0] * 20)
    g.wr('wPartyMon1Charm', 0)


def drop_lead(g):
    """Takes the first Pokemon out of the party (the others move up)."""
    count = g.rd('wPartyCount')
    size = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
    name = (g.sym['wPartyMonNicknames'][1] - g.sym['wPartyMonOTs'][1]) // 6
    nlen = (g.sym['wPartyMonNicknamesEnd'][1] - g.sym['wPartyMonNicknames'][1]) // 6
    for i in range(1, count):
        g.wr(f'wPartyMon1+{(i - 1) * size}', g.rd(f'wPartyMon1+{i * size}', size))
        g.wr(f'wPartyMonOTs+{(i - 1) * name}', g.rd(f'wPartyMonOTs+{i * name}', name))
        g.wr(f'wPartyMonNicknames+{(i - 1) * nlen}', g.rd(f'wPartyMonNicknames+{i * nlen}', nlen))
        g.wr(f'wPartySpecies+{i - 1}', g.rd(f'wPartySpecies+{i}'))
    g.wr(f'wPartySpecies+{count - 1}', 0xff)
    g.wr('wPartyCount', count - 1)


def copies(g, n):
    """Adds n copies of the first party Pokemon to the party."""
    count = g.rd('wPartyCount')
    size = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
    name = (g.sym['wPartyMonNicknames'][1] - g.sym['wPartyMonOTs'][1]) // 6
    nlen = (g.sym['wPartyMonNicknamesEnd'][1] - g.sym['wPartyMonNicknames'][1]) // 6
    mon, ot, nick = g.rd('wPartyMon1', size), g.rd('wPartyMonOTs', name), g.rd('wPartyMonNicknames', nlen)
    for i in range(count, count + n):
        g.wr(f'wPartyMon1+{i * size}', mon)
        g.wr(f'wPartyMonOTs+{i * name}', ot)
        g.wr(f'wPartyMonNicknames+{i * nlen}', nick)
        g.wr(f'wPartySpecies+{i}', g.rd('wPartySpecies'))
    g.wr(f'wPartySpecies+{count + n}', 0xff)
    g.wr('wPartyCount', count + n)


BOSS_ROOM = 22  # STOP_BOSS: the Champion's room; the stage themes' arenas follow it
BOSS_THEMES = ('Forest', 'Meadow', 'Coast', 'Cave', 'Volcano', 'Snowfield', 'Ruins', 'Peak')
BOSS_ROOMS = range(BOSS_ROOM, BOSS_ROOM + 1 + len(BOSS_THEMES))


def talk_to_boss(g):
    """In a stage's boss room, nothing running: the boss's script, as if it were talked to."""
    for _ in range(40):
        if g.rd('wMapNumber') in BOSS_ROOMS and not g.rd('wScriptRunning'):
            break
        g.frames(15)
    if g.rd('wMapNumber') in BOSS_ROOMS and not g.rd('wScriptRunning') and not g.in_battle():
        g.wr('hLastTalked', 1)
        farsjump(g, 'StopBossScript')
        g.frames(150)  # (its first text is up)


def farsjump(g, label):
    b, a = g.sym[label]
    g.run_script(f'\tdb $04, {b}\n\tdw {a}\n')
    g.frames(30)


def leave_stop(g):
    """At a stop (M4): the Center's nurse heals and its door leads out; any other stop
    is left through Mew, its trainers marked beaten."""
    for _ in range(60):
        if where(g) != NODE_MAP:
            break
        g.frames(10)
    m = where(g)
    if m != NODE_MAP:
        g.frames(150)  # the stop's map fades in
    if m == STOP_CENTER:
        g.wr('hLastTalked', 1)
        farsjump(g, 'StopCenterNurseScript')
        for _ in range(12):
            g.press('A', after=90)
        for _ in range(4):  # (healing a full party can outlast the presses above)
            g.press('D', hold=20, after=300)
            if where(g) != STOP_CENTER:
                break
            g.press('B', after=60)
    elif FIRST_STOP <= m < STOP_CENTER:
        g.wr('wStopState', 3)  # both trainers beaten
        farsjump(g, 'MirageStopExitScript')
        for _ in range(30):
            if 'Yes' in g.screen_text():
                break
            g.frames(20)
        g.press('A', after=300)


def boss_fight(g):
    """A stage's boss, one of Mew's illusions or a boss Pokémon: won (test_run_bosses.win_battle, with
    a party of 999 in every stat), the PC declined."""
    import test_run_bosses
    talk_to_boss(g)
    test_run_bosses.strong(g)
    for _ in range(80):
        if g.in_battle():
            break
        g.press('A', after=30)
    test_run_bosses.win_battle(g)
    has = False
    for _ in range(300):
        t = g.screen_text()
        if at_menu(g) or where(g) == HUB:
            return
        flat = ' '.join(t.split())
        if ' has ' in flat and ' has been ' not in flat and 'Leave the ability' not in t:
            has = True  # the spoils' ability: the Pokémon chosen has it already
            g.press('A', after=90)
        elif has and '0123456789' in flat and 'Leave the ability' not in t:
            g.press('B', after=90)  # the party menu again: out of it, to "Leave the ability?" (Yes)
        elif 'PC first' in t or 'Stop learning' in t or 'stop learning' in t or 'more time?' in flat:
            g.press('B', after=90)  # (the last: the finale's offer after the Champion, declined)
        else:
            g.press('A', after=90)


def boot_continue(path):
    g = H(ROM, path, SYM)
    g.frames(600)
    for _ in range(3):
        g.press('START', after=120)
    for _ in range(10):
        g.press('A', after=150)
        if g.rd('wMapGroup') and (at_menu(g) or where(g) == HUB):
            break
    g.frames(100)
    return g


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    start_run(g, classic=True)
    check('classic run started on the node map with one starter',
          where(g) == NODE_MAP and g.rd('wRunFlags') == RUN_ACTIVE | RUN_CLASSIC and g.rd('wPartyCount') == 1,
          (where(g), g.rd('wRunFlags'), g.rd('wPartyCount')))
    lone(g)
    types = g.rd('wRunBossTypes', 8)
    check('the run rolls are made (8 different boss types)', len(set(types)) == 8 and 0xff not in types, types)
    for _ in range(30):  # (the starting Charm pick comes first)
        if 'remember' in g.screen_text() or at_menu(g):
            break
        g.press('A', after=70)
    check('the start checkpoint text shows, after the starting Charm pick',
          'remember' in g.screen_text() and g.rd('wPartyMon1Charm') != 0, g.rd('wPartyMon1Charm'))
    to_menu(g)
    check('the node menu shows stage 1\'s first column', at_menu(g) and choices(g)[0] == expected_choices(g),
          (choices(g), expected_choices(g)))

    # Run info
    menu_entry(g, MENU_INFO)
    t = ' '.join(g.screen_text().split())
    g.press('A', after=120)
    t += ' ' + ' '.join(g.screen_text().split())
    check('Run info shows the stage and mode', 'Stage 1 of 8' in t and 'Classic' in t, t[-80:])
    to_menu(g)

    # Give up? No stays
    menu_entry(g, MENU_GIVE_UP)
    asked = 'Give up' in g.screen_text()
    g.press('B', after=90)
    to_menu(g)
    check('Give up on the map\'s menu asks first; No stays', asked and at_menu(g) and g.rd('wRunFlags') & RUN_ACTIVE)

    # step through the run
    bad_menu, bad_save, bad_heal, stages_seen = [], [], [], set()
    bad_level, levels = [], []
    bad_room = []
    stage2_map = None
    stuck = None
    steps = 0
    while g.rd('wRunFlags') & RUN_ACTIVE and steps < 120:
        steps += 1
        if not to_menu(g):
            stuck = ' '.join(g.screen_text().split())[:120]
            g.save('loop_stuck.state')
            break
        stage = g.rd('wRunStage')
        stages_seen.add(stage)
        idx, kinds = choices(g)
        if idx != expected_choices(g):
            bad_menu.append((stage, idx, expected_choices(g)))
        levels.append(g.rd('wPartyMon1Level'))
        if not levels[-1] == g.rd('wBaseLevel') == node_level(g):
            bad_level.append((stage, g.rd('wRunNode') & 7, levels[-1], g.rd('wBaseLevel'), node_level(g)))
        if stage == 2 and g.rd('wRunNode') == 0 and stage2_map is None:
            stage2_map = (list(g.rd('wStageNodes', NODES)), list(g.rd('wStageEdges', NODES)))
            with open(SAV, 'wb') as f:
                f.write(bytes(g.cart_ram()))
        kind = kinds[0]
        if kind == NODE_CENTER:
            g.wr('wPartyMon1HP', [0, 1])
        before = sram(g)
        header = g.screen_text().split('\n')[0].split()
        g.press('A', after=150)
        if kind == NODE_BOSS:
            for _ in range(40):
                if g.rd('wMapNumber') in BOSS_ROOMS: break
                g.frames(15)
            want = BOSS_ROOM + 1 + BOSS_THEMES.index(header[-1]) if header[-1] in BOSS_THEMES else BOSS_ROOM
            if g.rd('wMapNumber') != want or (stage == 9) != (want == BOSS_ROOM):
                bad_room.append((stage, header, g.rd('wMapNumber')))
            boss_fight(g)
        leave_stop(g)
        to_menu(g)
        if not g.rd('wRunFlags') & RUN_ACTIVE:
            break
        saved = sram(g) != before
        if saved != (kind in (NODE_BOSS, NODE_WILD_BOSS)):
            bad_save.append((stage, kind, saved))
        if kind == NODE_CENTER and g.rd('wPartyMon1HP', 2) != g.rd('wPartyMon1MaxHP', 2):
            bad_heal.append((stage, g.rd('wPartyMon1HP', 2)))
    check('every menu listed the linked nodes', not bad_menu, bad_menu[:3])
    check('saves only at hard nodes (bosses, wild bosses)', not bad_save, bad_save[:5])
    check('Centers heal', not bad_heal, bad_heal[:3])
    check("each boss node leads to its stage theme's arena, the Champion's to the Champion's room", not bad_room, bad_room[:4])
    check('the party\'s level rises with each column of stops, a level at a time',
          not bad_level and levels == sorted(levels) and max(b - a for a, b in zip(levels, levels[1:])) <= 1
          and levels[-1] == 68, (bad_level[:4], levels))
    check('all 8 stages and the Champion were played', stages_seen == set(range(1, 10)), (sorted(stages_seen), stuck))
    g.frames(300)
    to_menu(g)
    check('the Champion won the run: back on the hub, run over, a classic win counted',
          where(g) == HUB and not g.rd('wRunFlags') & RUN_ACTIVE
          and g.rd(f'wMetaCounters+{META_WINS_CLASSIC}') == 1,
          (where(g), g.rd('wRunFlags'), g.rd('wMetaCounters', 2), steps, g.rd('wBattleResult'),
           g.rd('wPartyMon1Moves', 4), g.rd('wPartyMon1PP', 4)))
    with open('won.sav', 'wb') as f:
        f.write(bytes(g.cart_ram()))
    h = boot_continue('won.sav')
    check('the win was saved: Continue is on the hub', where(h) == HUB and h.rd('wMetaCounters+1') == 1,
          (where(h), h.rd('wMetaCounters', 2)))

    if stage2_map:
        h = boot_continue(SAV)
        h.frames(200)
        to_menu(h)
        got = (list(h.rd('wStageNodes', NODES)), list(h.rd('wStageEdges', NODES)))
        check('Continue: back at stage 2\'s start (the last checkpoint) with the same map',
              h.rd('wRunStage') == 2 and h.rd('wRunNode') == 0 and got == stage2_map and at_menu(h),
              (h.rd('wRunStage'), h.rd('wRunNode'), got == stage2_map))
    else:
        check('Continue: stage 2 was reached', False)

    # a casual run, given up
    g = H(ROM, None, SYM)
    g.load(STATE)
    start_run(g, classic=False)
    to_menu(g)
    check('casual run started', g.rd('wRunFlags') == RUN_ACTIVE, g.rd('wRunFlags'))
    menu_entry(g, MENU_GIVE_UP)
    g.press('A', after=150)  # Yes
    to_menu(g)
    g.frames(300)
    check('Give up ends the run on the hub', where(g) == HUB and not g.rd('wRunFlags') & RUN_ACTIVE,
          (where(g), g.rd('wRunFlags')))
    with open('gaveup.sav', 'wb') as f:
        f.write(bytes(g.cart_ram()))
    h = boot_continue('gaveup.sav')
    check('after giving up, the hub was saved (Continue is there)', where(h) == HUB, where(h))

    # the Save option with a run on (stops are walkable from M4): saves nothing
    g.wr('wRunFlags', RUN_ACTIVE)
    before = sram(g)
    g.press('START', after=60)
    for _ in range(9):
        if 'Save your' in g.screen_text():
            break
        g.press('D', after=12)
    g.press('A', after=90)
    t = ' '.join(g.screen_text().split())
    g.press('A', after=90)
    t += ' ' + ' '.join(g.screen_text().split())
    for _ in range(4):
        g.press('A', after=60)
    g.press('B', after=60)
    check('the Save option in a run says only checkpoints save, and saves nothing',
          'checkpoints' in t and sram(g) == before, t[-60:])

    for f in (SAV, 'won.sav', 'gaveup.sav'):
        if os.path.exists(f):
            os.remove(f)
    bad = [n for n, ok in RESULTS if not ok]
    print(f'{len(RESULTS) - len(bad)}/{len(RESULTS)} passed')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
