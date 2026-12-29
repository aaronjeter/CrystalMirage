"""The finale (roguelike-m8b.md, part 4): after the Champion, from the third Champion win
on, Celebi offers two more fights: itself alone, then Mew, a raid.

  - before the third win: no offer, the run ends as a win;
  - offered and declined: the same;
  - accepted: the win is counted first; Celebi (level 72, two extra bars, Leftovers, its
    field, a new move set at each break, Trick Room at the first, raised stats at the
    second); then Mew (level 74, a raid, three extra bars) with no healing between; then
    the hub, the run over, the finale's milestone;
  - the finale lost: the run ends, the Champion win stays, no milestone.

usage: test_run_finale.py ROM SYM STATE
"""
import sys

from harness import H
import test_run_loop as loop
import test_run_stops as stops
import test_run_bosses as bosses
import test_run_startboons as sb
from test_run_loop import check
from test_run_picks import to_index
from test_run_endless import at_stage, flat

ROM, SYM, STATE = sys.argv[1:4]
MILESTONE_FINALE = 7
META_WINS_CASUAL, META_WINS_CLASSIC = 0, 1
SETS = [['GIGA_DRAIN', 'ANCIENTPOWER', 'LEECH_SEED', 'SAFEGUARD'],
        ['PSYCHIC_M', 'GIGA_DRAIN', 'FUTURE_SIGHT', 'RECOVER'],
        ['PSYCHIC_M', 'MOONBLAST', 'ANCIENTPOWER', 'CALM_MIND']]


def wins(g):
    return g.rd(f'wMetaCounters+{META_WINS_CASUAL}') + g.rd(f'wMetaCounters+{META_WINS_CLASSIC}')


def milestone(g):
    return (g.rd('wMilestones') | g.rd('wMilestones+1') << 8) >> MILESTONE_FINALE & 1


def beat_champion(g):
    """From the node map at the Champion's stage: into the boss room and through the
    Champion's battle."""
    stops.take(g, loop.NODE_BOSS)
    bosses.strong(g)
    for _ in range(80):
        if g.in_battle():
            break
        g.press('A', after=30)
    bosses.win_battle(g)


def after_champion(g, answer, fights=None, lose=False):
    """The texts after the Champion up to the hub. `answer`: A or B at the finale's offer.
    Returns whether the offer came and the texts seen; fights (a list) gets a record of
    each battle that starts."""
    offered, said = False, ''
    for _ in range(400):
        if loop.where(g) == loop.HUB and not g.rd('wScriptRunning') and not g.in_battle():
            break
        if g.in_battle():
            for _ in range(80):
                if stops.battle_menu(g) or not g.in_battle():
                    break
                g.frames(10)
            rec = dict(species=to_index(g, 'mon', g.rd('wEnemyMonSpecies')), level=g.rd('wEnemyMonLevel'),
                       boss=g.rd('wBossID'), bars=g.rd('wBossBarsTotal'), raid=g.rd('wRaidFlags') & 1,
                       item=to_index(g, 'item', g.rd('wEnemyMonItem')) if g.rd('wEnemyMonItem') else 0,
                       field=(g.rd('wBattleTerrain'), g.rd('wBattleWeather')), hp=[g.rd(f'wPartyMon{i + 1}HP', 2) for i in range(g.rd('wPartyCount'))],
                       sets=[], room=0, stages=[], said=False)
            if fights is not None:
                fights.append(rec)

            def watch(gg, rec=rec):
                if not gg.in_battle():
                    return
                s = [to_index(gg, 'move', m) if m else 0 for m in gg.rd('wEnemyMonMoves', 4)]
                if s not in rec['sets']:
                    rec['sets'].append(s)
                rec['room'] = max(rec['room'], gg.rd('wTrickRoomCount'))
                rec['field'] = tuple(max(a, b) for a, b in zip(rec['field'], (gg.rd('wBattleTerrain'), gg.rd('wBattleWeather'))))
                now = list(gg.rd('wEnemyStatLevels', 5))
                rec['stages'] = [max(a, b) for a, b in zip(rec['stages'] or now, now)]
                rec['said'] |= 'meddling' in ' '.join(gg.screen_text().split())
            if lose:
                size = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
                for i in range(g.rd('wPartyCount')):
                    g.wr(f'wPartyMon1HP+{i * size}', [0, 0])
                g.wr('wBattleMonHP', [0, 1])
                g.wr('wBattleMonMaxHP', [0, 1])
                for _ in range(200):
                    if not g.in_battle():
                        break
                    g.press('A', after=30)
                lose = False
                continue
            bosses.win_battle(g, watch)
            continue
        t = flat(g)
        said += t + ' | '
        if 'one more time' in t or 'more time?' in t:
            offered = True
            g.press(answer, after=90)
        elif 'nickname' in t.lower() or 'PC first' in t or 'top learning' in t:
            g.press('B', after=90)
        else:
            g.press('A', after=90)
    g.frames(200)
    return offered, said


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    g.wr('wBadges', [0, 0, 0])
    g.wr('wBoardFlags', 1)
    sb.milestones(g)
    stops.asm(g, '\tld hl, LEFTOVERS\n\tld a, l\n\tld [wStringBuffer1], a\n\tld a, h\n\tld [wStringBuffer1 + 1], a\n',
              labels=('wStringBuffer1',))
    leftovers = g.rd('wStringBuffer1') | g.rd('wStringBuffer1+1') << 8
    bosses.boss_kinds(g)
    loop.start_run(g, classic=False)
    loop.to_menu(g)
    at_stage(g, 9)
    champion = 'finale_champion.state'
    g.save(champion)

    beat_champion(g)
    offered, _ = after_champion(g, 'A')
    check('a first Champion win: no offer; the run ends as a win',
          not offered and wins(g) == 1 and not g.rd('wRunFlags') & loop.RUN_ACTIVE and not milestone(g),
          (offered, wins(g), g.rd('wRunFlags')))

    g.load(champion)
    g.wr(f'wMetaCounters+{META_WINS_CLASSIC}', 2)
    third = 'finale_third.state'
    g.save(third)
    beat_champion(g)
    fights = []
    offered, _ = after_champion(g, 'B', fights)
    check('the third win: Celebi offers the finale; No ends the run as a win, with no more fights',
          offered and not fights and wins(g) == 3 and not g.rd('wRunFlags') & loop.RUN_ACTIVE and not milestone(g),
          (offered, fights, wins(g), g.rd('wRunFlags')))

    g.load(third)
    beat_champion(g)
    hof = g.rd('wHallOfFameCount')
    fights = []
    offered, said = after_champion(g, 'A', fights)
    species = {n: bosses.const_index('constants/pokemon_constants.asm', n) + 1 for n in ('CELEBI', 'MEW')}  # (the list starts at 1)
    check('Yes: two fights, Celebi alone then Mew in a raid, neither catchable; then the hub, the run over',
          offered and [(f['species'], f['raid']) for f in fights] == [(species['CELEBI'], 0), (species['MEW'], 1)]
          and loop.where(g) == loop.HUB and not g.rd('wRunFlags') & loop.RUN_ACTIVE and g.rd('wPartyCount') >= 1,
          (offered, [(f['species'], f['raid']) for f in fights], species, loop.where(g), g.rd('wRunFlags')))
    check('the win was counted once, with its Hall of Fame entry; the finale\'s milestone is reached',
          wins(g) == 3 and g.rd('wHallOfFameCount') == hof + 1 and milestone(g),
          (wins(g), hof, g.rd('wHallOfFameCount'), milestone(g)))
    if len(fights) == 2:
        c, m = fights
        moves = {n: bosses.const_index('constants/move_constants.asm', n) for s in SETS for n in s}
        want = [[moves[n] for n in s] for s in SETS]
        check('Celebi: level 72, two extra bars, Leftovers, a terrain or weather as it starts; Mew doesn\'t meddle as for the Champion',
              (c['level'], c['bars'], c['item']) == (72, 2, leftovers) and any(c['field']) and not c['said'] and not m['said'],
              {k: c[k] for k in ('level', 'bars', 'item', 'field', 'boss', 'said')})
        # (the test party's own moves may have lowered one of the two stats before)
        check('Celebi: its three move sets in turn, Trick Room at the first break, a special stat raised at the second',
              c['sets'] == want and c['room'] > 0 and max(c['stages'][3], c['stages'][4]) >= 8,
              (c['sets'], want, c['room'], c['stages']))
        full = all(hp == [3, 0xe7] for hp in c['hp'])
        check('Mew: level 74, a raid with three extra bars; the party is healed before Celebi',
              (m['level'], m['bars']) == (74, 3) and full, (m['level'], m['bars'], c['hp'], m['hp']))

    g.load(third)
    beat_champion(g)
    offered, _ = after_champion(g, 'A', lose=True)
    check('the finale lost: the run is over, the Champion win stays, no milestone',
          offered and wins(g) == 3 and not g.rd('wRunFlags') & loop.RUN_ACTIVE and not milestone(g)
          and loop.where(g) == loop.HUB, (offered, wins(g), g.rd('wRunFlags'), milestone(g), loop.where(g)))

    good = sum(bool(ok) for _, ok in loop.RESULTS)
    print(f'{good}/{len(loop.RESULTS)} passed')
    sys.exit(0 if good == len(loop.RESULTS) else 1)


if __name__ == '__main__':
    main()
