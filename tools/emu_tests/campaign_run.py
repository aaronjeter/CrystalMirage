"""Plays Crystal Mirage run after run from a save without any progress, as balance_run.py's player
does, to measure how fast the trial ranks come: a lost battle ends the run, and the points, feats
and unlocks go on to the next one.

usage: campaign_run.py ROM SYM STATE OUT [seed: 1] [classic: 0] [runs: 30]
LIVES=n in the environment: lost battles a run may play again (a better player; 0: none).
Goes on from camp_SEED.state if it is there. Writes balance_run.py's lines to OUT, and one for
each run's end. loss_SEED_RUN_N.state is the state before a run's Nth lost battle. Stops at the last rank.
"""
import os
import shutil
import sys

RUNS = int(sys.argv[7]) if len(sys.argv) > 7 else 30
sys.argv = sys.argv[:7]
import balance_run as br
import test_run_loop as loop
import test_run_startboons as startboons
from balance_run import SEED, flat, rng

LIVES = int(os.environ.get('LIVES', 0))


class RunOver(Exception):
    pass


class Campaign(br.Player):
    def battle(self, kind, **more):
        won = super().battle(kind, **more)
        if kind == 'boss' and won and self.stage == 9:
            self.champion = True
        if kind == 'finale' and won:
            self.finale_won = True
        return won

    def replayed(self, name, start):
        """A battle started by start(); while lives are left a lost one is played again."""
        g = self.g
        g.save(f'{name}_{SEED}.state')
        self.force = False
        while True:
            self.lost = False
            if start() and not self.lost:
                return
            self.losses += 1
            shutil.copy(f'{name}_{SEED}.state', f'loss_{SEED}_{self.number}_{self.losses}.state')
            if not self.lives:
                raise RunOver(name)
            self.lives -= 1
            g.load(f'{name}_{SEED}.state')
            g.frames(rng.randrange(20, 600))

    def stop_battle(self, kind, start):
        self.replayed('node', start)

    def boss_tries(self):
        g = self.g

        def start():
            loop.talk_to_boss(g)
            for _ in range(200):
                if g.in_battle():
                    break
                g.press('A', after=30)
            return self.battle('boss')
        self.replayed('boss', start)
        if self.stage == 9:
            self.after_champion()

    def after_champion(self):
        """To the hub, or through the finale if it's offered."""
        g = self.g
        self.final = True
        self.advance(lambda: loop.where(g) in (loop.HUB, br.GARDEN) and not g.rd('wScriptRunning'))
        if loop.where(g) != br.GARDEN:
            return
        g.frames(60)
        self.order_party(lambda m: self.suits(m, [dict(level=72, atk=(200, 220), dfn=(200, 200), types=t, hp=700)
                                                  for t in ([br.TYPES['PSYCHIC_TYPE'], br.TYPES['GRASS']], [br.TYPES['PSYCHIC_TYPE']] * 2)]))
        for _ in range(40):
            if (g.rd('wXCoord'), g.rd('wYCoord')) == (8, 4):
                break
            g.press('U', hold=16, after=20)
        g.press('L', hold=6, after=30)

        def start():
            for _ in range(200):
                if g.in_battle():
                    break
                g.press('A', after=30)
            return self.battle('finale')
        self.replayed('garden', start)

    def rank(self):
        points = self.g.rd('wTrialPoints')
        return sum(startboons.points_of(r) <= points for r in range(1, len(startboons.LADDER) + 1))

    def to_hub(self):
        """Through the run's end to the hub, and what Celebi tells there."""
        g = self.g
        said, calm = [], 0
        for _ in range(300):
            g.frames(30)
            t = flat(g)
            if t and t not in said:
                said.append(t)
            if loop.where(g) == loop.HUB and not g.rd('wScriptRunning') and not g.in_battle():
                calm += 1
                if calm == 4:
                    return said
                continue
            calm = 0
            g.press('A', after=30)
        g.save(f'stuck_{SEED}.state')
        raise RuntimeError('no way to the hub: ' + flat(g))

    def campaign(self):
        g = self.g
        state, n = f'camp_{SEED}.state', 0
        if os.path.exists(state):
            g.load(state)
            n = int(open(f'camp_{SEED}.runs').read())
        else:
            for name, size in (('wMilestones', 8), ('wMetaCounters', 12), ('wTrialPoints', 1), ('wTrialRankTold', 1), ('wRunTrialPoints', 1),
                               ('wBoardFlags', 1), ('wBossThemesBeaten', 1), ('wFavourites', 4), ('wChampionStarters', 4)):
                g.wr(name, [0] * size)
        while n < RUNS and self.rank() < len(startboons.LADDER):
            n += 1
            self.stage, self.final, self.champion, self.finale_won, self.lives = 1, False, False, False, LIVES
            self.items_used, self.clock, self.number, self.losses = {}, 0, n, 0
            before, rank = g.rd('wTrialPoints'), self.rank()
            wild = g.rd('wMetaCounters+8')
            over = None
            try:
                self.play()
            except RunOver as e:
                over = str(e)
            reached = self.stage
            said = self.to_hub()
            self.note(node='run over', number=n, reached=reached, lost=over, champion=self.champion, finale=self.finale_won, points=g.rd('wTrialPoints') - before,
                      total=g.rd('wTrialPoints'), rank_before=rank, rank=self.rank(), wild_bosses=g.rd('wMetaCounters+8') - wild,
                      feats=g.rd('wMilestones', 2), lives=LIVES - self.lives, minutes=round(self.clock / 59.73 / 60), said=said[-12:])
            g.save(state)
            open(f'camp_{SEED}.runs', 'w').write(str(n))


if __name__ == '__main__':
    p = Campaign()
    try:
        p.campaign()
        print('done')
    except Exception as e:
        p.note(node='problem', what=f'{type(e).__name__}: {str(e)[:300]}')
        import traceback
        traceback.print_exc()
        sys.exit(1)
