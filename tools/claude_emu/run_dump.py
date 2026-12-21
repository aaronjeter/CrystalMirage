"""Prints a Crystal Mirage run's rolls for a seed, as the game makes them.

usage: run_dump.py ROM SYM STATE SEED   (SEED: 8 hex digits, as wRunSeed's bytes read high to low)
Each stage's node map is shown as a grid: columns left to right, the boss last; rows are
the lanes, then the side node. After each node: ^ - v its links up, across, down; s to the
side node below.
"""
import os
import sys

from harness import H
from battle_test import assemble_block, SCRIPT_ORG
from test_run_rng import callasm
from test_run_gen import show

TYPES = ['NORMAL', 'FIGHTING', 'FLYING', 'POISON', 'GROUND', 'ROCK', 'BUG', 'GHOST', 'STEEL', 'FIRE', 'WATER',
         'GRASS', 'ELECTRIC', 'PSYCHIC_TYPE', 'ICE', 'DRAGON', 'DARK', 'FAIRY']
THEMES = ['Forest', 'Meadow', 'Coast', 'Cave', 'Volcano', 'Snowfield', 'Ruins', 'Peak']
CHAMPIONS = ['Lance', 'Agatha', 'Steven', 'Red', 'Green', 'Wally']
LEVELS = [10, 18, 26, 34, 42, 50, 56, 62]


def main():
    rom, sym, state, seed_hex = sys.argv[1:5]
    seed = list(int(seed_hex, 16).to_bytes(4, 'little'))
    g = H(rom, None, sym)
    g.load(state)
    g.wr('wRunSeed', seed)
    callasm(g, '\tfarcall MirageRollRun\n')
    values = assemble_block('\tdb ' + ', '.join(TYPES), 0, SCRIPT_ORG)
    name = {v: t.replace('_TYPE', '').title() for v, t in zip(values, TYPES)}
    theme_of = {}
    for line in open(os.environ.get('CSE', '/root/mirage') + '/game/data/run/boss_types.asm'):
        p = line.split(';')[0].split()
        if len(p) == 3 and p[0] == 'db' and p[2].startswith('STAGE_THEME_'):
            theme_of[p[1].rstrip(',')] = p[2][len('STAGE_THEME_'):].title()
    pact, champ = g.rd('wRunPactStage'), g.rd('wRunChampion')
    print(f'Seed {seed_hex.upper()}')
    for i, t in enumerate(g.rd('wRunBossTypes', 8)):
        tname = name.get(t, f'?{t}')
        const = TYPES[list(values).index(t)] if t in values else '?'
        print(f'  Stage {i + 1}  lv {LEVELS[i]:2}  boss {tname:<9} {theme_of.get(const, "?"):<9}'
              + ('  (pact)' if pact == i + 1 else ''))
    print(f'  Champion  lv 68  {CHAMPIONS[champ] if champ < 6 else champ}')
    for stage in range(1, 10):
        callasm(g, f'\tld a, {stage}\n\tfarcall MirageGenerateStage\n')
        print(f'Stage {stage}' if stage < 9 else 'Champion')
        print(show(list(g.rd('wStageNodes', 20)), list(g.rd('wStageEdges', 20))))


if __name__ == '__main__':
    main()
