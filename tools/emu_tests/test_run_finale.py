"""The finale (roguelike-m8b.md): after the Champion, from the third Champion win on, Celebi
offers one more fight, a raid against itself and Mew at once (engine/battle/raid_duo.asm) in
their garden.

  - before the third win: no offer, the run ends as a win;
  - offered and declined: the same;
  - accepted: the win is counted first, the party healed, the garden; the shrine; talking to
    either of the two starts the fight; then the hub, the run over, the finale's milestone;
  - the finale lost: the run ends, the Champion win stays, no milestone;
  - the fight itself, with Celebi, Mew or both beaten first: the start, a bar a turn each, the
    extra action they share in turns, the last one's three actions, the end.

usage: test_run_finale.py ROM SYM STATE
"""
import os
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
GARDEN = 31  # STOP_FINALE
META_WINS_CASUAL, META_WINS_CLASSIC = 0, 1
E1, E2 = 4, 5  # Celebi's battler slot, Mew's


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


def to_the_two(g):
    """In the garden: from the way in up between the two, facing Celebi."""
    for _ in range(40):
        if (g.rd('wXCoord'), g.rd('wYCoord')) == (8, 4):
            break
        g.press('U', hold=16, after=20)
    g.press('L', hold=6, after=30)


def after_champion(g, answer, fights=None, lose=False, stop=None):
    """The texts after the Champion up to the hub. `answer`: A or B at the finale's offer.
    Returns whether the offer came and the texts seen; fights (a list) gets a record of
    each battle that starts. stop: a state file saved at the fight's first menu (then it ends)."""
    offered, said = False, ''
    for _ in range(400):
        if loop.where(g) == loop.HUB and not g.rd('wScriptRunning') and not g.in_battle():
            break
        if g.in_battle():
            for _ in range(200):
                if stops.battle_menu(g) or not g.in_battle():
                    break
                g.frames(10)
            fights.append(dict(boss=g.rd('wBossID'), duo=g.rd('wRaidDuo') & 1, raid=g.rd('wRaidFlags') & 1,
                               foes=g.rd('wOTPartyCount'), hp=[g.rd(f'wPartyMon{i + 1}HP', 2) for i in range(g.rd('wPartyCount'))]))
            if stop:
                g.save(stop)
                return offered, said
            if lose:
                size = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
                for i in range(g.rd('wPartyCount')):
                    g.wr(f'wPartyMon1HP+{i * size}', [0, 0])
                g.wr('wBattleMonHP', [0, 1])
                g.wr('wBattleMonMaxHP', [0, 2])  # (not at full HP: Sturdy)
                for _ in range(200):
                    if not g.in_battle():
                        break
                    g.press('A', after=30)
                lose = False
                continue
            bosses.win_battle(g)
            continue
        if loop.where(g) == GARDEN and not g.rd('wScriptRunning'):
            g.frames(60)
            if stop:  # (a party of four for the fight)
                for mon in ('TYRANITAR', 'DRAGONITE', 'STARMIE'):
                    g.run_script(f'TestScript:\n\tgivepoke {mon}, 68\n\tend\n')
                    for _ in range(8):
                        g.press('B', after=40)
            to_the_two(g)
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


class Fight:
    """The fight from its first menu, the player's three kept at full HP and the two bosses weak.
    first: the slot whose boss is at 1 HP at each turn's start (the other one's turn comes when
    it's down), or None: both are."""
    def __init__(self, g, first):
        import battle_test as bt
        from test_wild_doubles import WildBattle
        if not isinstance(g, bt.Game):  # (the battle's driver asks for a Game's map file)
            g.__class__ = bt.Game
            g.map = os.path.splitext(SYM)[0] + '.map'
        self.g, self.bt, self.first = g, bt, first
        self.size, self.mon = g.slot_size(), g.const('BSLOT_MON')
        self.turns, self.error, self.ended_with = [], None, None
        self.b = WildBattle(g, [])
        self.pick, self.b.at_menu = self.b.at_menu, self.menu
        note = self.b.note

        def hooked(t):
            note(t)
            if g.in_battle():
                self.ended_with = [self.out(E1), self.out(E2)]
        self.b.note = hooked

    def out(self, slot):
        return not self.g.rd('wEmptyBattlerSlots') >> slot & 1

    def at(self, slot, label):
        """The address of battler variable `label` (a wBattleMon* or wEnemyMon* one) of slot."""
        g = self.g
        if g.rd('wAreaSlots+1' if slot >= E1 else 'wAreaSlots') == slot:
            return label
        side = 'wEnemyMon' if slot >= E1 else 'wBattleMon'
        return f'wBattlerSlots+{self.bt.slot_index(slot) * self.size + self.mon + g.sym[label][1] - g.sym[side][1]}'

    def boss(self, slot):
        """(record, extra bars left, actions) of the boss in slot."""
        second = self.g.rd('wRaidDuo') >> 1 & 1
        names = ('wBossID', 'wBossBarsLeft', 'wBossActions') if second == slot - E1 else \
                ('wRaidOtherBoss', 'wRaidOtherBarsLeft', 'wRaidOtherActions')
        return tuple(self.g.rd(n) for n in names)

    def menu(self):
        g, b = self.g, self.b
        if g.rd('wDoublesChooser') in (0, 1):
            self.turns.append(dict(out=[self.out(E1), self.out(E2)], boss=[self.boss(E1), self.boss(E2)], log=b.log))
        aim = self.first or E1
        if not self.out(aim):
            aim ^= E1 ^ E2
        for s in (E1, E2):
            if self.out(s):
                if s == aim or self.first is None:
                    g.wr(self.at(s, 'wEnemyMonHP'), [0, 1])
                g.wr(self.at(s, 'wEnemyMonStatus'), 0)
                for stat in ('Attack', 'SpclAtk'):
                    g.wr(self.at(s, f'wEnemyMon{stat}'), [0, 2])
        for s in range(3):
            if self.out(s):
                for hp in ('HP', 'MaxHP'):
                    g.wr(self.at(s, f'wBattleMon{hp}'), [3, 0xe7])
        # the chooser's strongest attack
        moves = [to_index(g, 'move', m) if m else 0 for m in g.rd('wBattleMonMoves', 4)]
        for n in range(4):
            g.wr(f'wBattleMonPP+{n}', 20)
        best = max(range(4), key=lambda n: bosses.power(g, moves[n]) if moves[n] and moves[n] not in bosses.self_ko_moves() else -1)
        b.actions = [('move', best, aim)]
        b.turn = 0
        if len(self.turns) > 45:
            raise RuntimeError('45 turns')
        self.pick()

    def run(self):
        try:
            self.b.run(end_presses=0)  # (what follows the battle is the caller's)
        except Exception as e:
            self.error = repr(e)[:300]
        self.turns.append(dict(out=self.ended_with, boss=[self.boss(E1), self.boss(E2)], log=self.b.log))
        return self

    def log(self):
        return ' / '.join(x for t in self.turns for x in t['log'])

    def bars_fair(self):
        """Neither boss loses more than a bar between two menus."""
        return all(0 <= a['boss'][i][1] - b['boss'][i][1] <= 1 for a, b in zip(self.turns, self.turns[1:]) for i in (0, 1)
                   if b['out'][i])


def used(log, name):
    """How many actions the boss called name took: its moves, and the ones it lost."""
    return sum(x.startswith(f'Enemy {name} used') or x.startswith(f'Enemy {name} fully') or x.startswith(f'Enemy {name} flinched')
               or 'fast asleep' in x and name in x or 'hurt itself' in x for x in log)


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
    ids = {n: bosses.const_index('constants/pokemon_constants.asm', n) + 1 for n in ('CELEBI', 'MEW')}  # (the list starts at 1)
    check('Yes: one fight, a raid against two; then the hub, the run over',
          offered and [(f['duo'], f['raid'], f['foes']) for f in fights] == [(1, 1, 2)]
          and loop.where(g) == loop.HUB and not g.rd('wRunFlags') & loop.RUN_ACTIVE and g.rd('wPartyCount') >= 1,
          (offered, fights, loop.where(g), g.rd('wRunFlags')))
    check('the win was counted once, with its Hall of Fame entry; the finale\'s milestone is reached; the party was healed before the fight',
          wins(g) == 3 and g.rd('wHallOfFameCount') == hof + 1 and milestone(g) and all(hp == [3, 0xe7] for hp in fights[0]['hp']),
          (wins(g), hof, g.rd('wHallOfFameCount'), milestone(g), fights))
    check('the texts: the way to the garden, the two before the fight and after it',
          all(x in said for x in ('garden', 'Both of us', 'No holding back', 'the best')), said[-900:])

    g.load(third)
    beat_champion(g)
    fights = []
    offered, _ = after_champion(g, 'A', fights, lose=True)
    check('the finale lost: the run is over, the Champion win stays, no milestone',
          offered and wins(g) == 3 and not g.rd('wRunFlags') & loop.RUN_ACTIVE and not milestone(g)
          and loop.where(g) == loop.HUB, (offered, wins(g), g.rd('wRunFlags'), milestone(g), loop.where(g)))

    # the fight with three Pokemon
    g.load(third)
    beat_champion(g)
    fight = 'finale_fight.state'
    after_champion(g, 'A', [], stop=fight)
    f = Fight(g, E1)
    start = [(to_index(g, 'mon', g.rd(f.at(s, 'wEnemyMonSpecies'))), g.rd(f.at(s, 'wEnemyMonLevel'))) for s in (E1, E2)]
    items = [to_index(g, 'item', i) if i else 0 for i in (g.rd(f.at(s, 'wEnemyMonItem')) for s in (E1, E2))]
    check('the start: Celebi (level 72, with Leftovers) and Mew (74; it may have transformed already), two extra bars each, E3 empty, a terrain, three of the player\'s out',
          start[0] == (ids['CELEBI'], 72) and start[1][1] == 74 and items[0] == leftovers and items[1] != leftovers
          and [f.boss(s)[1:] for s in (E1, E2)] == [(2, 1), (2, 1)] and f.boss(E1)[0] + 1 == f.boss(E2)[0]
          and not f.out(6) and g.rd('wBattleTerrain') and all(f.out(s) for s in range(3)),
          (start, items, f.boss(E1), f.boss(E2), g.rd('wEmptyBattlerSlots')))

    for first, name, other in ((E1, 'Celebi', 'Mew'), (E2, 'Mew', 'Celebi'), (None, 'Celebi', 'Mew')):
        g.load(fight)
        f = Fight(g, first).run()
        log = f.log()
        label = f'{name} beaten first' if first else 'both kept at 1 HP'
        show = (f.error, g.in_battle(), g.rd('wBattleResult') & 0xf, [(t['out'], t['boss']) for t in f.turns][-6:], log[-900:])
        check(f'{label}: the fight goes on with one of the two and is won when both are down',
              not f.error and not g.in_battle() and g.rd('wBattleResult') & 0xf == 0
              and 'Enemy Celebi fainted!' in log and 'Enemy Mew fainted!' in log
              and (first is None or log.index(f'Enemy {name} fainted!') < log.index(f'Enemy {other} fainted!')), show)
        check(f'{label}: at most a bar a turn each; the extra action is announced once', f.bars_fair()
              and log.count('share an extra') == 1, show)
        if not first:
            continue
        i, j = first - E1, (first - E1) ^ 1
        alone = [t for t in f.turns if t['out'] == [bool(j == 0), bool(j == 1)]]
        check(f'{label}: the other one then has three actions a turn', len(alone) > 1 and all(t['boss'][j][2] == 3 for t in alone)
              and f'Wild {other} now acts 3 times!' in log and any(used(t['log'], other) == 3 for t in alone[1:]),
              ([used(t['log'], other) for t in alone], show))
        both = [t for t in f.turns[1:] if t['out'] == [True, True]]
        pairs = [(used(t['log'], 'Celebi'), used(t['log'], 'Mew')) for t in both]
        check(f'{label}: while both are out they never take more than three actions between them, two for either',
              pairs and all(a + b <= 3 and max(a, b) <= 2 for a, b in pairs) and any(a + b == 3 for a, b in pairs), pairs)

    good = sum(bool(ok) for _, ok in loop.RESULTS)
    print(f'{good}/{len(loop.RESULTS)} passed')
    sys.exit(0 if good == len(loop.RESULTS) else 1)


if __name__ == '__main__':
    main()
