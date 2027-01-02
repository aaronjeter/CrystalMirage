"""Endless runs (roguelike-m8b.md, part 3): chosen at a run's start once the Champion was
beaten; past stage 8 there is no Champion.

  - Celebi asks "the trial or endless" only after the Champion milestone; the trial is
    as before;
  - stage 9 and later: "Stage N" (two digits from 10), a legal map, a boss that isn't
    the Champion (a trainer when the stage's number is a multiple of 3, else a boss
    Pokemon), the party one level higher each stage (69 at stage 9), up to 100;
  - the boss types past stage 8: none of the seven stages before has the same, and no
    theme comes twice in a row; a stage built twice is the same;
  - the run's info says "Stage N" without "of 8"; trainer bosses have a third gimmick
    from stage 13;
  - a stage 9 boss beaten: stage 10, the run goes on, nothing is won; the best endless
    stage is kept; stage 15 reached gives its milestone.

usage: test_run_endless.py ROM SYM STATE
"""
import sys

from harness import H
import test_run_loop as loop
import test_run_stops as stops
import test_run_startboons as sb
from test_run_loop import check

ROM, SYM, STATE = sys.argv[1:4]
RUN_ENDLESS = 1 << 5  # wRunFlags
MILESTONE_CHAMPION, MILESTONE_ENDLESS_1 = 3, 9
META_WINS, META_ENDLESS_BEST = 0, 7
THEMES = {}  # a boss type -> its stage theme (game/data/run/boss_types.asm)


def load_themes():
    import test_run_rng as rng
    rng.load_tiers()
    THEMES.update(rng.THEMES)


def flat(g):
    return ' '.join(g.screen_text().split())


def start(g, endless, classic=False):
    """Starts a run from Celebi; at "the trial or endless" (if asked) takes `endless`.
    Returns whether it was asked."""
    g.run_script('TestScript:\n\twarp HUB_SHORE, 19, 18\n\tend\n')
    g.frames(200)
    g.press('U', hold=3, after=30)
    g.press('A', after=120)
    g.press('A', after=150)  # Start a run
    if classic:
        g.press('D', after=20)
    g.press('A', after=150)
    asked = False
    for _ in range(80):
        if loop.where(g) == loop.NODE_MAP:
            break
        t = g.screen_text()
        if 'Endless' in t and not asked:
            asked = True
            if endless:
                g.press('D', after=20)
            g.press('A', after=150)
        elif 'nickname' in t.lower():
            g.press('B', after=60)
        else:
            g.press('A', after=90)
    g.frames(200)
    return asked


def at_stage(g, stage):
    """The run put at the start of a stage (the node map is opened again, which builds it)."""
    g.wr('wRunStage', stage)
    g.wr('wRunNode', 0)
    loop.menu_entry(g, loop.MENU_GIVE_UP)
    g.press('B', after=60)
    g.frames(120)
    loop.to_menu(g)


def stage_map(g):
    return list(g.rd('wStageNodes', 28)), list(g.rd('wStageEdges', 28))


def main():
    load_themes()
    g = H(ROM, None, SYM)
    g.load(STATE)
    g.wr('wBadges', [0, 0, 0])
    g.wr('wBoardFlags', 1)  # (boosts off: no boon pick)
    sb.milestones(g)
    asked = start(g, True)
    check('before the Champion was ever beaten Celebi doesn\'t offer an endless run',
          not asked and not g.rd('wRunFlags') & RUN_ENDLESS, (asked, g.rd('wRunFlags')))

    g.load(STATE)
    g.wr('wBadges', [0, 0, 0])
    g.wr('wBoardFlags', 1)
    sb.milestones(g, MILESTONE_CHAMPION)
    hub = 'endless_hub.state'
    g.save(hub)
    asked = start(g, False)
    loop.to_menu(g)
    at_stage(g, 9)
    check('after it: asked; "The trial" is a run as before, with the Champion at stage 9',
          asked and not g.rd('wRunFlags') & RUN_ENDLESS and flat(g).startswith('Champion'),
          (asked, g.rd('wRunFlags'), flat(g)[:30]))

    g.load(hub)
    asked = start(g, True, classic=True)
    loop.to_menu(g)
    flags = g.rd('wRunFlags')
    check('"Endless": the run has its flag (and its mode)', asked and flags & RUN_ENDLESS and flags & loop.RUN_CLASSIC
          and flat(g).startswith('Stage 1 '), (asked, flags, flat(g)[:30]))
    menu = 'endless_menu.state'
    g.save(menu)
    first8 = list(g.rd('wRunBossTypes', 8))

    # the stages past 8
    types, levels, heads, legal = list(first8), {}, {}, []
    for stage in range(9, 31):
        at_stage(g, stage)
        types.append(g.rd('wStageBossType'))
        levels[stage] = (g.rd('wPartyMon1Level'), g.rd('wBaseLevel'))
        heads[stage] = flat(g)[:22]
        nodes, _ = stage_map(g)
        if loop.choices(g)[0] != loop.expected_choices(g) or [n >> 4 for n in nodes[-4:] if n] != [loop.NODE_BOSS]:
            legal.append(stage)
    check('stages 9 to 30: "Stage N" with its theme, never the Champion',
          all(heads[s].startswith(f'Stage {s} ') and 'Champion' not in heads[s] for s in heads), heads)
    check('each has a legal map that ends in one boss node', not legal, legal)
    check('the party is one level higher each stage: 69 at stage 9',
          all(levels[s] == (60 + s, 60 + s) for s in levels), levels)
    last = stops.stage_row(g, 9)[0]  # (the Champion's row: the level the party has at stage 8's end)
    check('the foes of stage 9 are above the level stage 8 ends at', levels[9][1] == last + 1, (levels[9], last))
    repeats = [s + 1 for s in range(8, len(types)) if types[s] in types[s - 7:s]]
    themes = [THEMES[t] for t in types]
    twice = [s + 1 for s in range(8, len(themes)) if themes[s] == themes[s - 1]]
    check('boss types: none that one of the seven stages before had, no theme twice in a row, more than 8 kinds',
          not repeats and not twice and len(set(types[8:])) > 8, (repeats, twice, types))
    at_stage(g, 15)
    one = (stage_map(g), g.rd('wStageBossType'))
    at_stage(g, 22)
    at_stage(g, 15)
    check('a stage built again is the same stage', one == (stage_map(g), g.rd('wStageBossType')) and types[14] == one[1],
          (one, stage_map(g), types[14]))
    at_stage(g, 50)
    check('stage 50: the levels stop at 100, the party\'s and the foes\'',
          (g.rd('wPartyMon1Level'), g.rd('wBaseLevel'), flat(g)[:9]) == (100, 100, 'Stage 50 '),
          (g.rd('wPartyMon1Level'), g.rd('wBaseLevel'), flat(g)[:12]))

    # the run's info
    g.load(menu)
    at_stage(g, 12)
    loop.menu_entry(g, loop.MENU_INFO)
    info = flat(g)
    check('the run\'s info: "Stage 12", no "of 8"', 'Stage 12' in info and 'of 8' not in info and 'Champion' not in info, info[-120:])

    # a boss beaten: the next stage
    g.load(menu)
    at_stage(g, 9)
    wins = list(g.rd('wMetaCounters', 2))
    hof = g.rd('wHallOfFameCount')
    stops.take(g, loop.NODE_BOSS)
    sprite_map = g.rd('wMapNumber')
    loop.boss_fight(g)
    loop.to_menu(g)
    check('stage 9\'s boss (a trainer, in its theme\'s arena) beaten: stage 10, the run goes on, nothing is won',
          g.rd('wRunStage') == 10 and g.rd('wRunFlags') & loop.RUN_ACTIVE and loop.where(g) == loop.NODE_MAP
          and list(g.rd('wMetaCounters', 2)) == wins and g.rd('wHallOfFameCount') == hof
          and sprite_map in loop.BOSS_ROOMS and sprite_map != loop.BOSS_ROOM and flat(g).startswith('Stage 10 '),
          (g.rd('wRunStage'), g.rd('wRunFlags'), loop.where(g), list(g.rd('wMetaCounters', 2)), wins, sprite_map, flat(g)[:20]))
    check('the best endless stage is kept', g.rd(f'wMetaCounters+{META_ENDLESS_BEST}') == 10,
          list(g.rd('wMetaCounters', 12)))

    # a third gimmick from stage 13 (stages 12 and 15 have trainer bosses)
    counts = {}
    for stage in (12, 15):
        g.load(menu)
        at_stage(g, stage)
        stops.take(g, loop.NODE_BOSS)
        for _ in range(80):
            if g.in_battle():
                break
            g.press('A', after=30)
        counts[stage] = bin(g.rd('wRunBossGimmick')).count('1') + g.rd('wRunBossMega')
    check('trainer bosses: two gimmicks at stage 12, three at stage 15', counts == {12: 2, 15: 3}, counts)

    g.load(menu)
    # stage 15: the milestone (the stage's end as the boss room's script calls it, from a stop)
    at_stage(g, 14)
    stops.take(g, 1)
    stops.hold_spawns(g)
    before = g.rd('wMilestones') | g.rd('wMilestones+1') << 8
    stops.asm(g, '\tfarcall MirageStageCleared\n', farcalls=('MirageStageCleared',))
    after = g.rd('wMilestones') | g.rd('wMilestones+1') << 8
    check('stage 15 reached: its milestone, and the stage\'s end doesn\'t say the run is won',
          not before >> MILESTONE_ENDLESS_1 & 1 and after >> MILESTONE_ENDLESS_1 & 1 and g.rd('wRunStage') == 15
          and g.rd('wScriptVar') == 0 and g.rd(f'wMetaCounters+{META_ENDLESS_BEST}') == 15,
          (bin(before), bin(after), g.rd('wRunStage'), g.rd('wScriptVar')))

    good = sum(bool(ok) for _, ok in loop.RESULTS)
    print(f'{good}/{len(loop.RESULTS)} passed')
    sys.exit(0 if good == len(loop.RESULTS) else 1)


if __name__ == '__main__':
    main()
