"""Plays Crystal Mirage runs start to finish, the way a player would: real battles (the
player's battler at 999 HP each turn, so a run doesn't end early), a catch at every wild stop,
every pick taken and given, the bosses (trainers and raids), the wild boss nodes (caught) and
the Champion. Prints each stage's length
in game time (walking not included) and checks the run as it goes: nothing gets stuck, each
Pokemon is at the stage level, extras entries and owned charms stay consistent.

usage: play_run.py ROM SYM STATE [number of runs] [first stage only: 1]
"""
import os, random, re, sys
RUNS = int(sys.argv[4]) if len(sys.argv) > 4 else 1
LAST = int(sys.argv[5]) if len(sys.argv) > 5 else 9
sys.argv = sys.argv[:4]
from harness import H, Driver, at_menu as battle_menu
import test_run_loop as loop
import test_run_picks as picks
import test_run_stops as stops
CSE = __file__.rsplit('/tools/', 1)[0]
MOVES = [None] + [(m.group(3), int(m.group(1)), m.group(2)) for m in re.finditer(
    r'^\tmove[ \t]+\w+\s*,[ \t]*(\d+),[ \t]*(\w+),[^\n;]*;?[ \t]*(\w*)', open(f'{CSE}/data/moves/moves.asm', encoding='latin-1').read(), re.M)]
KINDS = {1: 'wild', 2: 'trainer', 3: 'item', 4: 'event', 5: 'Center', 6: 'wild boss', 7: 'boss', 8: 'pact', 9: 'pick'}
problems, incompatible, taught, switch_tries = [], [0], [False], [0]
ability_picks, replaced = [0], [0]
SELF_KO = ('SELFDESTRUCT', 'EXPLOSION', 'MEMENTO', 'DESTINY_BOND', 'PERISH_SONG')
VERBOSE = 'VERBOSE' in os.environ
ENDLESS = 'ENDLESS' in os.environ  # endless runs (give a last stage past 9)
RESUME = os.environ.get('RESUME')  # a state saved when a run got stuck at a stop
RESUME_BATTLE = os.environ.get('RESUME_BATTLE')  # a state saved in a battle (stuck_battle.state)

def flat(g): return ' '.join(g.screen_text().split())

def battle_step(g):
    """One press for whatever a battle shows outside its menu."""
    t = flat(g)
    if 'ickname' in t:
        g.press('B', after=30)
        return t
    if g.rd('wRaidFlags') & 0x21 == 0x21:  # a beaten wild boss: the Pack is open on the balls; the first one
        g.frames(60); g.press('A', after=30); g.press('A', after=30)
        return t
    if '0123456789' in t and 'STUV' in t:  # the party menu: a battler fainted
        # each one that can battle in turn (in a double battle or a raid some are out already)
        able = [i + 1 for i in range(g.rd('wPartyCount')) if i != g.rd('wCurBattleMon') and any(g.rd(f'wPartyMon{i + 1}HP', 2))]
        want = able[switch_tries[0] % len(able)] if able else 1
        switch_tries[0] += 1
        for i in range(16):
            at = g.rd('wMenuCursorY')
            if at == want: break
            g.press('R' if at % 2 != want % 2 and i % 2 == 0 else 'D', hold=3, after=14)
        g.press('A', after=40); g.press('A', after=40)
    elif 'top learning' in t or 'stop trying' in t: g.press('A', after=30)
    elif 'Yes' in t or 'ickname' in t: g.press('B', after=30)
    else: g.press('B', hold=3, after=9)
    return t

def fight(g, ball=False):
    """The battle on screen, to its end. ball: one attack, then the Trial Ball."""
    tried, turns, steps = set(), 0, 0
    while g.in_battle():
        if not battle_menu(g):
            t = battle_step(g)
            steps += 1
            if steps > 1500: g.save('stuck_battle.state'); raise RuntimeError('battle stuck: ' + t)
            continue
        steps = 0
        g.frames(20)
        if ball and turns >= 1:
            stops.throw_trial_ball(g)
            for _ in range(60):
                if not g.in_battle(): return
                g.press('B', after=20)
            raise RuntimeError('ball stuck: ' + flat(g))
        ids = [m for m in g.rd('wBattleMonMoves', 4) if m]
        index = [picks.to_index(g, 'move', m) for m in ids]
        pp = list(g.rd('wBattleMonPP', 4))
        if not any(p & 0x3f for p in pp):  # out of PP (it never faints, so its battles run long): 5 each
            pp = [p | 5 for p in pp]; g.wr('wBattleMonPP', pp); refilled[0] += 1
        foe, hp = g.rd('wEnemyMonSpecies'), g.rd('wEnemyMonHP', 2)
        order = [i for i in sorted(range(len(ids)), key=lambda i: -MOVES[index[i]][1]) if pp[i] & 0x3f]
        # (a move that knocks its user out would lose a lone Pokemon's battle)
        order = [i for i in order if MOVES[index[i]][0] not in SELF_KO] or order or [0]
        slot = next((i for i in order if (foe, i) not in tried), order[0])
        if VERBOSE: print('     turn', turns, MOVES[index[slot]][0], 'foe', foe, hp, flush=True)
        g.wr('wBattleMonMaxHP', [3, 0xe7]); g.wr('wBattleMonHP', [3, 0xe7]); g.wr('wBattleMonStatus', 0)
        turns += 1
        if turns % 40 == 0:  # a foe that heals off the 999 HP faster than it's hurt: cut down by hand
            g.wr('wEnemyMonHP', [0, 1]); forced[0] += 1
        if turns > (600 if g.rd('wRaidFlags') & 1 else 150): g.save('stuck_battle.state'); raise RuntimeError('battle too long: ' + flat(g))  # (a raid: three battlers a round)
        g.wr('wCurMoveNum', slot)
        # the menu remembers Pack after a ball
        if g.rd('wMenuCursorY') != 1: g.press('U', hold=3, after=10)
        if g.rd('wMenuCursorX') != 1: g.press('L', hold=3, after=10)
        g.press('A', after=26)
        g.press('A', after=14)
        if g.rd('wDoubleBattle'): g.press('A', after=14)  # the target: the first foe that's left
        for _ in range(1500):
            if not g.in_battle() or battle_menu(g): break
            battle_step(g)
        if g.in_battle() and g.rd('wEnemyMonSpecies') == foe and g.rd('wEnemyMonHP', 2) == hp:
            tried.add((foe, slot))

def advance(g, done, limit=500):
    """Answers whatever is on screen until done(g)."""
    for _ in range(limit):
        if done(g): return True
        if g.in_battle(): fight(g); continue
        t = flat(g)
        if picks.pick_shown(g) and g.rd('wPickCount') and ('Choose' in t or '▲' in g.screen_text()):
            if VERBOSE: print('     pick', g.rd('wPickMode'), list(g.rd('wPickIDs', g.rd('wPickCount'))), flush=True)
            g.press('A', hold=2, after=30); g.press('A', hold=2, after=90)
        elif 'Is this OK' in t:  # a new pick: the first Pokemon first
            incompatible[0] = 0; ability_picks[0] += g.rd('wPickMode') == 4
            g.press('A', after=60)
        elif 'Replace' in t and 'Yes' not in t: g.frames(20)  # (a press now would answer it)
        elif 'Replace' in t:  # its ability slots are full: the next one, or replace once all are
            full = incompatible[0] >= g.rd('wPartyCount')
            g.press('A' if full else 'B', after=60); incompatible[0] += not full; replaced[0] += full
        elif 'Which bonus' in t and 'goes?' not in t: g.frames(20)
        elif 'Which bonus' in t:  # both of its slots are: the same, from the menu of the two
            full = incompatible[0] >= g.rd('wPartyCount')
            g.press('A', after=60); g.press('A' if full else 'B', after=60)
            incompatible[0] += not full; replaced[0] += full
        elif 'It can' in t or ' knows ' in t or ' has ' in t and g.rd('wPickMode') == 4:
            g.press('A', after=60); incompatible[0] += 1
        elif '0123456789' in t and 'slot' not in t and incompatible[0] > 9 and g.rd('wPickMode') == 4: g.press('B', after=60)  # nobody: leave it
        elif '0123456789' in t and 'slot' not in t and incompatible[0]:  # the party menu: the next one
            want = incompatible[0] % g.rd('wPartyCount') + 1
            for i in range(16):
                at = g.rd('wMenuCursorY')
                if at == want: break
                g.press('R' if at % 2 != want % 2 and i % 2 == 0 else 'D', hold=3, after=14)
            g.press('A', after=30)
        elif 'ickname' in t or 'PC first' in t: g.press('B', after=30)
        elif 'Delete an older' in t or 'make room' in t: g.press('A' if taught[0] else 'B', after=30)
        elif 'Leave the ability' in t: g.press('A', after=30)
        elif 'has' in t and 'Replace' in t: g.press('A', after=30)
        else: g.press('A', after=30)
    return False

def check_state(g, stage):
    n, lv = g.rd('wPartyCount'), stops.stage_row(g, stage)[0]
    bad = [g.rd(f'wPartyMon{i + 1}Level') for i in range(n) if g.rd(f'wPartyMon{i + 1}Level') < lv]
    if bad: problems.append(f'stage {stage}: levels {bad} under {lv}')
    own = [c for c in g.rd('wCharmsOwned', 16) if c]
    ent = [(g.rd(f'wPartyMon{i + 1}Flags') & 0x3e) >> 1 for i in range(n)]
    used = [e for e in ent if e]
    if len(set(used)) != len(used): problems.append(f'stage {stage}: a shared extras entry {ent}')
    if any(not g.rd(f'wRunExtras+{(e - 1) * 3 + 2}') & 0x80 for e in used): problems.append(f'stage {stage}: a free entry in use {ent}')
    worn = [c for i in range(n) for c in (g.rd(f'wPartyMon{i + 1}Charm') & 0x7f,)] + [g.rd(f'wRunExtras+{(e - 1) * 3 + 2}') & 0x7f for e in used]
    worn = [c for c in worn if c]
    if len(set(worn)) != len(worn) or not set(worn) <= set(own): problems.append(f'stage {stage}: worn {worn}, owned {own}')
    if len(set(own)) != len(own): problems.append(f'stage {stage}: owned twice {own}')
    return own, ent, worn

def slots(g):
    """The party's extras: (charms worn, abilities held, Pokemon), of two slots each a Pokemon."""
    n = g.rd('wPartyCount')
    charms = abilities = 0
    for i in range(n):
        e = (g.rd(f'wPartyMon{i + 1}Flags') & 0x3e) >> 1
        row = g.rd(f'wRunExtras+{(e - 1) * 3}', 3) if e else [0, 0, 0]
        charms += bool(g.rd(f'wPartyMon{i + 1}Charm') & 0x7f) + bool(row[2] & 0x7f)
        abilities += bool(row[0]) + bool(row[1])
    return charms, abilities, n

def start_endless(g, classic):
    g.run_script('TestScript:\n\twarp HUB_SHORE, 19, 18\n\tend\n')
    g.frames(200)
    g.press('U', hold=3, after=30)
    g.press('A', after=120)
    g.press('A', after=150)  # Start a run
    if classic: g.press('D', after=20)
    g.press('A', after=150)
    asked = False
    for _ in range(80):
        if loop.where(g) == loop.NODE_MAP: break
        t = g.screen_text()
        if 'Endless' in t and not asked:
            asked = True
            g.press('D', after=20); g.press('A', after=150)
        else: g.press('B' if 'nickname' in t.lower() else 'A', after=60)
    g.frames(200)
    if not g.rd('wRunFlags') & 1 << 5: problems.append('the run is not endless')

def play(seed):
    rng = random.Random(seed)
    g = H(stops.ROM, None, stops.SYM)
    g.load(RESUME_BATTLE or RESUME or stops.STATE)
    clock, run = [0], g.frames
    def counted(k=1): clock[0] += k; run(k)
    g.frames = counted
    if RESUME_BATTLE:
        pass
    elif RESUME:
        incompatible[0], taught[0] = 1, True
        advance(g, lambda x: not x.rd('wScriptRunning') and not x.in_battle()); taught[0] = False
        loop.farsjump(g, 'MirageStopExitScript'); g.frames(200); g.press('A', after=200)
    elif ENDLESS:  # the Champion beaten once, so that Celebi asks; the first offers taken
        g.wr('wBadges', [0] * 3)
        g.wr('wMilestones', [1 << 3, 0, 0, 0, 1 << 3, 0, 0, 0])  # MILESTONE_CHAMPION, and told of
        start_endless(g, classic=seed % 2 == 1)
    else:
        loop.start_run(g, classic=seed % 2 == 1)
    advance(g, loop.at_menu)
    stage, start, trail, rows = g.rd('wRunStage'), clock[0], [], []
    while True:
        if not advance(g, lambda x: loop.at_menu(x) or (loop.where(x) == loop.HUB and not x.rd('wScriptRunning'))):
            problems.append(f'stage {stage}: stuck at: {flat(g)}'); g.save(f'stuck_{seed}.state'); return rows
        won = not g.rd('wRunFlags') & 1
        now = g.rd('wRunStage')
        if won or now != stage:
            rows.append((stage, (clock[0] - start) / 59.73, ' '.join(trail)))
            m, s = divmod(int(rows[-1][1]), 60)
            print(f'  stage {stage}: {m}:{s:02d}  {rows[-1][2]}', flush=True)
            if won or stage >= LAST: 
                if won and not any(g.rd('wMetaCounters', 2)): problems.append(f'stage {stage}: the run was lost')
                c, a, n = slots(g)
                print(f'  at the end: party {n}, charms owned {len([x for x in g.rd("wCharmsOwned", 16) if x])}, '
                      f'slots filled: charms {c}/{2 * n}, abilities {a}/{2 * n}')
                print('  run', 'over' if won else 'stopped', 'wins', g.rd('wMetaCounters', 2), 'party', g.rd('wPartyCount'))
                return rows
            stage, start, trail = now, clock[0], []
            own, ent, worn = check_state(g, stage)
            c, a, n = slots(g)
            filled[stage] = (c, a, n, len(own))
            print(f'    at stage {stage}: party {n}, lead Lv{g.rd("wPartyMon1Level")}, charms owned {len(own)}, '
                  f'slots filled: charms {c}/{2 * n}, abilities {a}/{2 * n}', flush=True)
        idx, kinds = loop.choices(g)
        k = rng.randrange(len(idx))
        for j, i in enumerate(idx):  # charms and abilities when they come up: they're rare
            if kinds[j] == 3 and g.rd(f'wStageNodes+{i}') & 15 in (5, 6): k = j
        for _ in range(24):
            if g.rd('wStringBuffer5') == idx[k]: break
            # (the map's menu opens a moment after the map is ready: shut it if it's up)
            if not loop.at_menu(g): g.press('B', after=40); continue
            g.press('R', after=20)
        else:
            g.save('cursor.state'); problems.append(f'stage {stage}: the cursor never reached node {idx[k]}'); return rows
        kind = kinds[k]
        param = g.rd(f'wStageNodes+{idx[k]}') & 15
        trail.append(KINDS[kind] + (f'({("rec","evo","pow","util","mov","charm","abil","cache")[param]})' if kind == 3 else ''))
        if VERBOSE: print('   ', clock[0], trail[-1], flat(g)[:60], flush=True)
        g.press('A', after=60)
        if kind == 7: g.frames(300); loop.talk_to_boss(g)  # its room: on to the boss
        if kind in (6, 7): continue  # a battle: advance plays it
        if kind in (3, 9):  # its pick, on the node map
            incompatible[0], taught[0] = 0, True
            advance(g, lambda x: picks.pick_shown(x) and x.rd('wPickCount') or loop.at_menu(x), 20)
            if not loop.at_menu(g): seen['pick', g.rd('wPickMode')] = seen.get(('pick', g.rd('wPickMode')), 0) + 1
            advance(g, loop.at_menu); taught[0] = False
            continue
        here = lambda x: loop.where(x) != loop.NODE_MAP and not x.rd('wScriptRunning')
        if not advance(g, here, 60): problems.append(f'stage {stage}: never reached the {KINDS[kind]} stop: {flat(g)}'); return rows
        if kind == 1: stops.hold_spawns(g)
        g.frames(60)
        idle = lambda x: not x.rd('wScriptRunning') and not x.in_battle()
        if kind == 1:
            sp, lv = stops.draws(g, 30)[rng.randrange(30)]
            g.wr('wWildLevel', lv)
            gb, ga = g.sym['MirageJoinBonusGive']
            fb, fa = g.sym['MirageJoinBonusScript']
            # (as the spawn's own script: what a caught Pokemon came with is given after the battle)
            g.run_script(f'TestScript:\n\tloadwildmon {sp}, 0\n\tstartbattle\n\treloadmapafterbattle\n\tcallasm .give\n'
                         f'\tdb $01, {fb}\n\tdw {fa}\n\tend\n.give\n\trst $08\n\tdb {gb}\n\tdw {ga}\n\tret\n')
            for _ in range(80):
                if g.in_battle() and battle_menu(g): break
                g.press('B', after=10)
            fight(g, ball=True); advance(g, idle, 40)
        elif kind == 2:
            for i in (1, 2):
                if stops.shown(g, i):
                    g.wr('hLastTalked', i); loop.farsjump(g, f'MirageStopTrainer{i}Script')
                    for _ in range(40):
                        if g.in_battle(): break
                        g.press('A', after=20)
                    advance(g, idle)
        elif kind in (4, 8):
            g.wr('hLastTalked', 3); loop.farsjump(g, 'MirageStopNpcScript'); g.frames(60)
            incompatible[0], taught[0] = 0, True  # (the tutor's move)
            advance(g, idle); taught[0] = False
        if kind == 5:
            loop.leave_stop(g)
        else:
            g.frames(30)
            loop.farsjump(g, 'MirageStopExitScript')
            for _ in range(30):
                if 'Yes' in g.screen_text(): break
                if 'Beat the' in flat(g): g.save('shut.state'); problems.append(f'stage {stage}: the way out is shut at a {KINDS[kind]} stop'); return rows
                g.frames(10)
            g.press('A', after=200)

seen = {}
filled = {}
forced = [0]
refilled = [0]

if __name__ == '__main__':
    allrows = []
    for r in range(RUNS):
        print(f'run {r + 1}', flush=True)
        try: allrows += play(r + 1)
        except Exception as e: problems.append(f'run {r + 1}: {type(e).__name__}: {str(e)[:300]}')
    by = {}
    for s, t, _ in allrows: by.setdefault(s, []).append(t)
    print('average length:', ', '.join(f'{s}: {sum(v) / len(v) / 60:.1f} min' for s, v in sorted(by.items())), '| a run:', f'{sum(sum(v) / len(v) for v in by.values()) / 60:.0f} min')
    print('item nodes by pick mode (1 items, 2 moves, 3 charms, 4 abilities):', {k[1]: v for k, v in sorted(seen.items())})
    print('abilities picked:', ability_picks[0], '| of them over another one:', replaced[0])
    print('foes cut down by hand after 40 turns:', forced[0], '| PP refilled by hand:', refilled[0])
    print('\n'.join('PROBLEM ' + p for p in problems) or 'no problems')
    sys.exit(1 if problems else 0)
