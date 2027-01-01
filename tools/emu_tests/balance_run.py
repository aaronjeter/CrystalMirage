"""Plays Crystal Mirage runs by the rules, to measure how hard they are: real HP, PP and faints,
moves chosen by an estimate of their damage, switches, the Pack's medicine between nodes and in
boss battles, level-up moves kept up to date, picks chosen for the party. Every boss is played
several times from the same state (another roll of the dice each time), so a run gives a win rate
for each; it goes on from the first win, or, with none, from a battle won by hand ("forced").
A lost trainer or wild boss is counted and played again, and won by hand after the third loss.
Not a good player: it doesn't plan ahead, set traps or read the foe.

usage: balance_run.py ROM SYM STATE OUT [seed: 1] [classic: 0] [tries at a boss: 4] [last stage: 9]
RANK=n in the environment: the trial rank the run starts at.
Writes a line of JSON to OUT for every battle, and one for each stage's end.
"""
import functools, glob, json, os, random, re, sys
OUT = sys.argv[4]
SEED = int(sys.argv[5]) if len(sys.argv) > 5 else 1
GARDEN = 31  # STOP_FINALE
CLASSIC = bool(int(sys.argv[6])) if len(sys.argv) > 6 else False
TRIES = int(sys.argv[7]) if len(sys.argv) > 7 else 4
LAST = int(sys.argv[8]) if len(sys.argv) > 8 else 9
sys.argv = sys.argv[:4]
import battle_test as bt
from gb import LIB
import play_run as pr
import test_run_loop as loop
import test_run_picks as picks
import test_run_startboons as startboons
import test_run_stops as stops
from harness import H, at_menu as battle_menu
CSE = pr.CSE
bt.assemble_at = functools.lru_cache(None)(bt.assemble_at)  # (the same few snippets, every turn)
VERBOSE = 'VERBOSE' in os.environ
rng = random.Random(SEED)
flat = pr.flat
E1 = 4

# ---- the game's data
SUPER, TYPES = picks.type_chart()
FACTOR = {}
for a, d, f in re.findall(r'db (\w+),\s*(\w+),\s*(SUPER_EFFECTIVE|NOT_VERY_EFFECTIVE|NO_EFFECT)',
                          open(f'{CSE}/data/types/type_matchups.asm').read().split('db -2')[0]):
    FACTOR[TYPES[a], TYPES[d]] = {'S': 2, 'N': .5}[f[0]] if f != 'NO_EFFECT' else 0
MOVES = [None] + [dict(effect=m[1][7:], power=int(m[2]), type=TYPES.get(m[3], 0), special=m[4] == 'SPECIAL', status=m[4] == 'STATUS',
                       acc=int(m[5]) / 100, pp=int(m[6]), name=m[7]) for m in re.finditer(
    r'^\tmove[ \t]+(\w+)\s*,\s*(\d+),\s*(\w+)\s*,\s*(\w+)\s*,\s*(\d+)\s*,\s*(\d+)\s*,[^;\n]*;?[ \t]*(\w*)',
    open(f'{CSE}/data/moves/moves.asm', encoding='latin-1').read(), re.M)]
BASE = {}
for f in glob.glob(f'{CSE}/data/pokemon/base_stats/*/*.asm'):
    t = open(f, encoding='latin-1').read()
    st = re.search(r'db\s+(\d+),\s*(\d+),\s*(\d+),\s*(\d+),\s*(\d+),\s*(\d+)', t)
    ty = re.search(r'db\s+([A-Z_]+),\s*([A-Z_]+)\s*;\s*type', t)
    if st and ty:
        BASE[os.path.basename(f)[:-4].replace('_', '').upper()] = ([int(x) for x in st.groups()], [TYPES.get(x, 0) for x in ty.groups()])
HEALS = {'FRESH_WATER': 50, 'SUPER_POTION': 60, 'LEMONADE': 80, 'MOOMOO_MILK': 100, 'HYPER_POTION': 120, 'ENERGY_ROOT': 200,
         'MAX_POTION': 999, 'FULL_RESTORE': 999, 'POTION': 20}
REVIVES = {'REVIVE': .5, 'REVIVAL_HERB': 1, 'MAX_REVIVE': 1}
ETHERS = {'ETHER': (1, 10), 'MAX_ETHER': (1, 99), 'ELIXER': (4, 10), 'MAX_ELIXER': (4, 99)}
MEDICINE = 'wNumMedicine'

HITS_ALLY = {'EARTHQUAKE', 'MAGNITUDE', 'SURF', 'DISCHARGE', 'BULLDOZE', 'LAVA_PLUME', 'SLUDGE_WAVE', 'BOOMBURST'}
SELF_KO = ('SELFDESTRUCT', 'MEMENTO', 'DESTINY_BOND', 'PERISH_SONG')
FIXED = {'MULTI_HIT': 3, 'POISON_MULTI_HIT': 2, 'DOUBLE_HIT': 2, 'TRIPLE_KICK': 4, 'HYPER_BEAM': .55, 'FLY': .55, 'SOLARBEAM': .55,
         'FUTURE_SIGHT': .5, 'SUCKER_PUNCH': .6, 'RECOIL_HIT': .87, 'LEECH_HIT': 1.15, 'JUMP_KICK': .9, 'FAKE_OUT': .4, 'ROLLOUT': .9,
         'SKULL_BASH': .55, 'RAMPAGE': .9}
VARIABLE = {'RETURN': 90, 'FRUSTRATION': 40, 'HIDDEN_POWER': 60, 'WEIGHT_POWER': 60, 'HEAVY_SLAM': 70, 'GYRO_BALL': 50, 'REVERSAL': 40,
            'MAGNITUDE': 70, 'PRESENT': 40}
STATUS_MOVES = {'SLEEP', 'PARALYZE', 'TOXIC', 'BURN', 'YAWN', 'LEECH_SEED'}
SETUP = {'SP_ATK_UP_2': 'special', 'ATTACK_UP_2': 'physical', 'GROWTH': 'special', 'ATTACK_UP': 'physical', 'CALM_MIND': 'special',
         'BULK_UP': 'physical', 'DRAGON_DANCE': 'physical'}
HEALING = {'HEAL', 'MORNING_SUN', 'SYNTHESIS', 'MOONLIGHT', 'ROOST', 'SHORE_UP', 'LIFE_DEW', 'JUNGLE_HEALING'}


def matchup(t, types):
    f = 1
    for d in dict.fromkeys(types):
        f *= FACTOR.get((t, d), 1)
    return f


def damage(level, stats, types, mv, foe_def, foe_types, foe_hp=0):
    """The HP move mv is expected to take: stats = (Attack, Sp. Atk), foe_def = (Defense, Sp. Def)."""
    e, p = mv['effect'], mv['power']
    f = matchup(mv['type'], foe_types)
    if not p or not f or e in SELF_KO or e in ('OHKO', 'SNORE'):
        return 0
    if e == 'LEVEL_DAMAGE':
        return level * mv['acc']
    if e == 'SUPER_FANG':
        return foe_hp / 2 * mv['acc']
    if e == 'STATIC_DAMAGE':
        return p * mv['acc']
    p = VARIABLE.get(e, p if p > 1 else 40) * FIXED.get(e, 1)
    a, d = stats[mv['special']], max(1, foe_def[mv['special']])
    return ((2 * level / 5 + 2) * p * a / d / 50 + 2) * (1.5 if mv['type'] in types else 1) * f * mv['acc'] * .925


def row(g, at, n):
    """n bytes as a list, for any n."""
    b = g.rd(at, n)
    return [b] if isinstance(b, int) else list(b)


def big(b):
    return b[0] << 8 | b[1]


class Player:
    def __init__(self):
        g = self.g = H(stops.ROM, None, stops.SYM)
        g.load(stops.STATE)
        g.__class__ = bt.Game
        g.map = os.path.splitext(stops.SYM)[0] + '.map'
        self.clock, run = 0, g.frames

        def counted(k=1):
            self.clock += k
            run(k)
        g.frames = counted
        g.wr('wOptions', g.rd('wOptions') | 0x80)  # no battle animations
        self.size = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
        self.slot, self.mon_at = g.slot_size(), g.const('BSLOT_MON')
        self.out = open(OUT, 'a')
        self.stage, self.used, self.force = 1, 0, False
        self.items_used = {}
        self.final = False
        self.tried, self.takers, self.teaching, self.lost, self.stuck, self.zero = 0, [0], True, False, 0, {}
        self.unknown, self.odd = set(), set()

    def note(self, **row):
        self.out.write(json.dumps(dict(run=SEED, classic=CLASSIC, stage=self.stage, t=round(self.clock / 59.73), **row)) + '\n')
        self.out.flush()
        if VERBOSE:
            print(row, flush=True)

    # ---- the party
    def field(self, i, name, n=1):
        return self.g.rd(f'wPartyMon1{name}+{i * self.size}', n)

    def put(self, i, name, v):
        self.g.wr(f'wPartyMon1{name}+{i * self.size}', v)

    def base(self, index):
        name = stops.NAMES.get(index, '?').replace('_', '')
        if name not in BASE:
            self.unknown.add(name)
        return BASE.get(name, ([70] * 6, [0, 0]))

    def mon(self, i):
        g = self.g
        sp = picks.to_index(g, 'mon', self.field(i, 'Species'))
        st = [big(self.field(i, s, 2)) for s in ('Attack', 'Defense', 'Speed', 'SpclAtk', 'SpclDef')]
        ids = [m for m in self.field(i, 'Moves', 4)]
        return dict(i=i, species=sp, name=stops.NAMES.get(sp, '?'), level=self.field(i, 'Level'), hp=big(self.field(i, 'HP', 2)),
                    max=max(1, big(self.field(i, 'MaxHP', 2))), atk=(st[0], st[3]), dfn=(st[1], st[4]), speed=st[2], types=self.base(sp)[1],
                    ids=ids, moves=[picks.to_index(g, 'move', m) if m else 0 for m in ids], pp=[p & 0x3f for p in self.field(i, 'PP', 4)])

    def party(self):
        return [self.mon(i) for i in range(self.g.rd('wPartyCount'))]

    def health(self):
        ps = self.party()
        return round(sum(m['hp'] / m['max'] for m in ps) / max(1, len(ps)), 3)

    def is_egg(self, i):
        return self.g.rd(f'wPartySpecies+{i}') == self.g.const('EGG')

    def check_names(self, where):
        """Every party Pokemon goes by its species' name (the bot gives no nicknames)."""
        g = self.g
        for m in self.party():
            nick = ''.join(bt.CHARS.get(c, '?') for c in g.rd(f"wPartyMonNicknames+{m['i'] * 11}", 11)).split('@')[0]
            plain = lambda t: re.sub('[^A-Z]', '', t.upper())
            if plain(nick)[:4] not in (plain(m['name'])[:4], plain(m['name'])[1:5]) and nick not in self.odd and not self.is_egg(m['i']):
                self.odd.add(nick)
                self.note(node='name', where=where, nick=nick, species=m['name'])
                g.save(f'name_{SEED}_{len(self.odd)}.state')

    def summary(self):
        return [f"{m['name']} {m['level']} {m['hp']}/{m['max']} " + '/'.join(MOVES[x]['name'] for x in m['moves'] if x) for m in self.party()]

    def value(self, m, moves):
        """How much good a set of attacks does, over every type of foe."""
        ds = [sorted((damage(m['level'], m['atk'], m['types'], MOVES[x], (100, 100), [t]) for x in moves if x), reverse=True)
              for t in sorted(set(TYPES.values()))]
        return sum(d[0] + (.1 * d[1] if len(d) > 1 else 0) for d in ds if d)

    def best_set(self, m, have):
        """The four of the moves `have` to know: attacks for the widest reach, a healing move if there's one."""
        have = [x for x in dict.fromkeys(have) if x]
        heal = [x for x in have if MOVES[x]['effect'] in HEALING][:1]
        chosen = []
        attacks = [x for x in have if damage(50, (100, 100), [], MOVES[x], (100, 100), [])]
        while attacks and len(chosen) < 4 - len(heal):
            best = max(attacks, key=lambda x: self.value(m, chosen + [x]))
            attacks.remove(best)
            chosen.append(best)
        chosen += heal
        for x in have:
            if len(chosen) < 4 and x not in chosen:
                chosen.append(x)
        return chosen

    def relearn(self):
        """The party menu's Moves, as a player would use it: the best four of the known and level-up moves."""
        g = self.g
        for i in range(g.rd('wPartyCount')):
            if self.is_egg(i):
                continue
            stops.asm(g, f'\tld a, {i}\n\tld [wCurPartyMon], a\n\tfarcall MoveReminder_NewestFirst\n',
                      farcalls=('MoveReminder_NewestFirst',), labels=('wCurPartyMon',))
            n = g.rd(0xd002)
            ids = row(g, 0xd003, n) if 0 < n < 60 else []
            m = self.mon(i)
            byindex = {picks.to_index(g, 'move', x): x for x in ids if x and x != 0xff}
            known = {x: (m['ids'][k], self.field(i, 'PP', 4)[k]) for k, x in enumerate(m['moves']) if x}
            new = self.best_set(m, list(known) + list(byindex))
            new = [known.get(x) or (byindex[x], MOVES[x]['pp']) for x in new] + [(0, 0)] * (4 - len(new))
            self.put(i, 'Moves', [r[0] for r in new])
            self.put(i, 'PP', [r[1] for r in new])

    def order_party(self, key):
        """The party menu's Switch: the party in the order of key, highest first."""
        g = self.g
        n = g.rd('wPartyCount')
        ps = self.party()
        order = sorted(range(n), key=lambda i: key(ps[i]), reverse=True)
        name = (g.sym['wPartyMonNicknames'][1] - g.sym['wPartyMonOTs'][1]) // 6
        nick = (g.sym['wPartyMonNicknamesEnd'][1] - g.sym['wPartyMonNicknames'][1]) // 6
        for label, size in (('wPartyMon1', self.size), ('wPartyMonOTs', name), ('wPartyMonNicknames', nick), ('wPartySpecies', 1)):
            rows = [row(g, f'{label}+{i * size}', size) for i in range(n)]
            for to, i in enumerate(order):
                g.wr(f'{label}+{to * size}', rows[i])

    # ---- the Pack
    def medicine(self):
        """{name: how many} of the medicine the bot knows."""
        g, have = self.g, {}
        for name in [*HEALS, *REVIVES, *ETHERS, 'CELEBI_LEAF']:
            try:
                p, low = bt.item_pocket(g, name)
            except Exception:
                continue
            n = sum(q for l, q in bt.pocket_entries(g, p) if l == low)
            if n:
                have[name] = n
        return have

    def take_item(self, name):
        g = self.g
        p, low = bt.item_pocket(g, name)
        num, lst = bt.POCKET_LISTS[p]
        rows = [(l, q) for l, q in bt.pocket_entries(g, p)]
        k = [l for l, _ in rows].index(low)
        rows[k] = (low, rows[k][1] - 1)
        rows = [r for r in rows if r[1]]
        g.wr(num, len(rows))
        g.wr(lst, [x for r in rows for x in r] + [0xff])
        self.items_used[name] = self.items_used.get(name, 0) + 1

    def tend(self):
        """Medicine between nodes, from the Pack: what the menus would do."""
        ps = self.party()
        have = self.medicine()
        standing = [m for m in ps if m['hp']]
        if not CLASSIC:
            for m in sorted((m for m in ps if not m['hp']), key=lambda m: -sum(self.base(m['species'])[0])):
                name = next((n for n in [*REVIVES, 'CELEBI_LEAF'] if have.get(n)), None)
                if not name or len(standing) >= 3:
                    break
                hp = max(1, int(m['max'] * REVIVES.get(name, .5)))
                self.put(m['i'], 'HP', [hp >> 8, hp & 0xff])
                self.take_item(name)
                have[name] -= 1
                standing.append(m)
        for m in sorted(self.party(), key=lambda m: m['hp'] / m['max']):
            while m['hp'] and m['hp'] / m['max'] < .5:
                lost = m['max'] - m['hp']
                opts = [n for n in HEALS if have.get(n)]
                if not opts:
                    break
                name = min(opts, key=lambda n: abs(HEALS[n] - lost) if HEALS[n] < 999 else 150 + lost / 10)
                m['hp'] = min(m['max'], m['hp'] + HEALS[name])
                self.put(m['i'], 'HP', [m['hp'] >> 8, m['hp'] & 0xff])
                self.take_item(name)
                have[name] -= 1
            attacks = [k for k, x in enumerate(m['moves']) if x and MOVES[x]['power']]
            low = [k for k in attacks if m['pp'][k] < 3]
            if low and len(low) >= max(1, len(attacks) - 1):
                name = next((n for n in ETHERS if have.get(n)), None)
                if name:
                    many, gain = ETHERS[name]
                    pp = self.field(m['i'], 'PP', 4)
                    for k in (low if many == 1 else range(4))[:many]:
                        if m['moves'][k]:
                            pp[k] = pp[k] & 0xc0 | min(MOVES[m['moves'][k]]['pp'], (pp[k] & 0x3f) + gain)
                    self.put(m['i'], 'PP', pp)
                    self.take_item(name)
                    have[name] -= 1

    # ---- battles
    def at(self, slot, label):
        g = self.g
        if not g.rd('wDoubleBattle') or g.rd('wAreaSlots+1' if slot >= E1 else 'wAreaSlots') == slot:
            return label
        side = 'wEnemyMon' if slot >= E1 else 'wBattleMon'
        return f'wBattlerSlots+{bt.slot_index(slot) * self.slot + self.mon_at + g.sym[label][1] - g.sym[side][1]}'

    def foe(self, slot):
        rd = lambda f, n=1: self.g.rd(self.at(slot, 'wEnemyMon' + f), n)
        return dict(slot=slot, species=rd('Species'), hp=big(rd('HP', 2)), max=max(1, big(rd('MaxHP', 2))), level=rd('Level'), status=rd('Status'),
                    atk=(big(rd('Attack', 2)), big(rd('SpclAtk', 2))), dfn=(big(rd('Defense', 2)), big(rd('SpclDef', 2))), types=list(rd('Type1', 2)))

    def foes(self):
        g = self.g
        if not g.rd('wDoubleBattle'):
            return [self.foe(E1)]
        out = [s for s in (4, 5, 6) if not g.rd('wEmptyBattlerSlots') >> s & 1]
        return [f for f in map(self.foe, out) if f['hp']] or [self.foe(out[0] if out else E1)]

    def me(self):
        rd = lambda f, n=1: self.g.rd('wBattleMon' + f, n)
        ids = rd('Moves', 4)
        return dict(hp=big(rd('HP', 2)), max=max(1, big(rd('MaxHP', 2))), level=rd('Level'), atk=(big(rd('Attack', 2)), big(rd('SpclAtk', 2))),
                    dfn=(big(rd('Defense', 2)), big(rd('SpclDef', 2))), types=list(rd('Type1', 2)),
                    moves=[picks.to_index(self.g, 'move', m) if m else 0 for m in ids], pp=[p & 0x3f for p in rd('PP', 4)])

    def threat(self, foe, m):
        """The share of m's HP a foe's own-type attack of ordinary power takes."""
        return max(damage(foe['level'], foe['atk'], foe['types'], dict(effect='', power=80, type=t, special=s, acc=1), m['dfn'], m['types'])
                   for t in set(foe['types']) for s in (0, 1) if foe['atk'][s] >= max(foe['atk']) * .8) / max(1, m['hp'])

    def suits(self, m, foes):
        """How good party Pokemon m is against these foes: what it does to them, less what they do to it."""
        hit = max([min(1, damage(m['level'], m['atk'], m['types'], MOVES[x], f['dfn'], f['types'], f['hp']) / f['hp'])
                   for f in foes if f['hp'] for k, x in enumerate(m['moves']) if x and m['pp'][k]] or [0])
        return hit - .6 * min(1.5, max([self.threat(f, m) for f in foes] or [0])) + .15 * m['hp'] / m['max']

    def choose(self):
        """The action for the battler whose menu is open: ('move', slot, target), ('switch', i) or ('item', name, i)."""
        g = self.g
        me, foes, multi = self.me(), self.foes(), bool(g.rd('wDoubleBattle'))
        turn = self.turn
        opts = []
        for k, x in enumerate(me['moves']):
            if not x or not me['pp'][k]:
                continue
            for f in foes:
                if (f['species'], x) in self.useless:
                    continue
                d = min(f['hp'], damage(me['level'], me['atk'], me['types'], MOVES[x], f['dfn'], f['types'], f['hp']))
                score = d / f['max'] + (.35 if d >= f['hp'] else 0)
                if multi and MOVES[x]['name'] in HITS_ALLY:
                    score *= .45
                opts.append((score, k, f))
        any_move = [k for k, x in enumerate(me['moves']) if x and me['pp'][k]] or [0]  # (none: the game uses Struggle)
        best = max(opts, key=lambda o: o[0], default=(0, 0, foes[0]))
        if best[0] <= 0:
            best = (0, rng.choice(any_move), foes[0])
        hp = me['hp'] / me['max']
        foe = best[2]
        danger = max(self.threat(f, me) for f in foes)
        # medicine, in a boss battle
        cur = g.rd('wCurBattleMon')
        if self.boss and hp < .4 and best[0] < .5 and self.items_left and danger < 2.5:
            have = [n for n in self.medicine() if n in HEALS and HEALS[n] >= me['max'] * .3]
            if have:
                self.items_left -= 1
                return ('item', max(have, key=lambda n: (HEALS[n] <= me['max'], -HEALS[n])), cur)
        for k, x in enumerate(me['moves']):
            if not x or not me['pp'][k]:
                continue
            e = MOVES[x]['effect']
            if e in HEALING and hp < .5 and danger < .6 and turn - self.did.get(('heal', cur), -9) > 1:
                self.did['heal', cur] = turn
                return ('move', k, None)
            if e in STATUS_MOVES and not foe['status'] and foe['hp'] > foe['max'] * .6 and best[0] < .4 and self.did.get((x, foe['slot'], foe['species']), 0) < 2 \
                    and matchup(MOVES[x]['type'], foe['types']):
                self.did[x, foe['slot'], foe['species']] = self.did.get((x, foe['slot'], foe['species']), 0) + 1
                return ('move', k, foe['slot'])
            if e in SETUP and hp > .75 and danger < .4 and self.did.get(('up', cur), 0) < 1 and foe['hp'] > foe['max'] * .6:
                self.did['up', cur] = 1
                return ('move', k, None)
        # a switch, in a single battle
        if not multi and not self.trapped and self.switched.get(foe['species'], 0) < 1 and best[0] < 1:
            here = min(1, best[0]) - .6 * min(1.5, danger) + .15 * hp
            rest = [(self.suits(m, foes), m['i']) for m in self.party() if m['hp'] and m['i'] != cur]
            if rest and max(rest)[0] > here + .45:
                self.switched[foe['species']] = self.switched.get(foe['species'], 0) + 1
                return ('switch', max(rest)[1], None)
        return ('move', best[1], best[2]['slot'])

    def party_cursor(self, want):
        g = self.g
        for i in range(16):
            at = g.rd('wMenuCursorY')
            if at == want + 1:
                return
            turn = at % 2 != (want + 1) % 2 and i % 2 == 0
            g.press(('R' if at % 2 else 'L') if turn else 'D' if at < want + 1 else 'U', hold=3, after=12)

    def pick_menu(self, y, x):
        g = self.g
        g.wr('wMenuCursorY', y)
        g.wr('wMenuCursorX', x)
        g.press('A', after=20)

    def wait(self, test, limit=60):
        for _ in range(limit):
            if test():
                return True
            self.g.frames(4)
        return False

    def act(self, action):
        g = self.g
        kind, a, b = action
        if kind == 'switch':
            self.pick_menu(1, 2)
            if self.wait(lambda: '0123456789' in flat(g)):
                g.frames(20)
                self.party_cursor(a)
                g.press('A', after=30)
                g.press('A', after=30)
        elif kind == 'item':
            p, low = bt.item_pocket(g, a)
            k = [l for l, _ in bt.pocket_entries(g, p)].index(low)
            scroll = max(0, k - 3)
            g.wr(f'wPocketCursors+{p}', k - scroll + 1)
            g.wr(f'wPocketScrollPositions+{p}', scroll)
            had = self.medicine().get(a, 0)
            self.pick_menu(2, 1)
            g.frames(60)
            for _ in range(8):
                if g.rd('wCurPocket') == p:
                    break
                g.press('R', after=30)
            g.press('A', after=30)
            g.press('A', after=30)
            if self.wait(lambda: '0123456789' in flat(g)):
                g.frames(20)
                self.party_cursor(b)
                g.press('A', after=60)
            self.item_try = (a, had)
        else:
            g.wr('wCurMoveNum', a)
            self.pick_menu(1, 1)
            g.frames(10)
            g.press('A', after=10)
            if g.rd('wDoubleBattle'):
                for _ in range(12):
                    if g.screen_text().split('\n')[14].rstrip().endswith(' on') or battle_menu(g):
                        break
                    g.frames(3)
                if g.screen_text().split('\n')[14].rstrip().endswith(' on'):
                    if b is not None:
                        g.wr('wMenuCursorY', b + 1 if g.rd('hDoublesScreen') & 0x0c else b - E1 + 1)
                    g.press('A', after=10)

    def fight(self, boss=False, ball=False):
        """The battle on screen, to its end. ball: a wild stop's, the Trial Ball at once."""
        g = self.g
        self.useless, self.did, self.switched = set(), {}, {}
        self.boss, self.items_left, self.turn, steps, same = boss, 6, 0, 0, 0
        self.item_try, last, self.trapped = None, None, False
        while g.in_battle():
            if not battle_menu(g):
                t = flat(g)
                if '/, 0123456789' in t:  # a battler fainted: the best of the others
                    field = g.rd('wFieldMons') if g.rd('wDoubleBattle') else 1 << g.rd('wCurBattleMon')
                    able = [m for m in self.party() if m['hp'] and not field >> m['i'] & 1]
                    g.frames(16)
                    if able:
                        foes = self.foes()
                        able.sort(key=lambda m: -self.suits(m, foes))
                        self.party_cursor(able[self.stuck % len(able)]['i'])
                        self.stuck += 1
                    g.press('A', after=40)
                    g.press('A', after=40)
                else:
                    if 'recalled' in t:  # trapped: back to the battle menu
                        self.trapped = True
                        for _ in range(3):
                            if not battle_menu(g):
                                g.press('B', after=40)
                    else:
                        pr.battle_step(g)
                steps += 1
                if steps > 1500 or self.stuck > 60:
                    g.save(f'stuck_{SEED}.state')
                    raise RuntimeError('battle stuck: ' + t)
                continue
            steps = self.stuck = 0
            g.frames(6)
            if not battle_menu(g):
                continue
            if ball:
                stops.throw_trial_ball(g)
                self.wait(lambda: not g.in_battle() or battle_menu(g), 400)
                for _ in range(80):
                    if not g.in_battle():
                        return True
                    g.press('B', after=20)
                raise RuntimeError('ball stuck: ' + flat(g))
            if self.force:
                me = 'wBattleMon'
                g.wr(me + 'MaxHP', [3, 0xe7]), g.wr(me + 'HP', [3, 0xe7]), g.wr(me + 'Status', 0)
                for s in ('Attack', 'SpclAtk', 'Defense', 'SpclDef', 'Speed'):
                    g.wr(me + s, [3, 0xe7])
            foes = {f['slot']: f for f in self.foes()}
            chooser = g.rd('wDoublesChooser') if g.rd('wDoubleBattle') else 0
            now = (self.me()['hp'], tuple((s, f['hp']) for s, f in foes.items()), chooser, tuple(self.me()['pp']))
            if last and last[0] == now:  # nothing happened: a refused choice
                same += 1
                if same > 2 and last[1][0] == 'move':
                    x = self.me()['moves'][last[1][1]]
                    for f in foes.values():
                        self.useless.add((f['species'], x))
                if same > 60:
                    g.save(f'stuck_{SEED}.state')
                    raise RuntimeError('refused: ' + flat(g))
            else:
                same = 0
                self.turn += 1
            if last and last[1][0] == 'move' and not g.rd('wDoubleBattle'):  # an attack that did nothing to a foe that's still there
                x, before = last[2], last[3]
                f = foes.get(E1)
                if x and MOVES[x]['power'] and MOVES[x]['acc'] >= .9 and f and before == (f['species'], f['hp']) and self.me()['pp'] != last[4]:
                    self.zero[f['species'], x] = self.zero.get((f['species'], x), 0) + 1
                    if self.zero[f['species'], x] >= 2:
                        self.useless.add((f['species'], x))
            if self.turn > 400:
                g.save(f'stuck_{SEED}.state')
                raise RuntimeError('battle too long: ' + flat(g))
            action = self.choose()
            me = self.me()
            x = me['moves'][action[1]] if action[0] == 'move' else 0
            f = foes.get(E1)
            last = (now, action, x, (f['species'], f['hp']) if f else None, me['pp'])
            if VERBOSE:
                print('   ', self.turn, chooser, me['hp'], action, MOVES[x]['name'] if x else '', [(f['species'], f['hp']) for f in foes.values()], flush=True)
            self.act(action)
            self.wait(lambda: not battle_menu(g), 12)
        return g.rd('wBattleResult') & 0xf == 0

    def battle(self, kind, **more):
        """self.fight, with a line about it in OUT."""
        g = self.g
        self.wait(lambda: battle_menu(g) or not g.in_battle(), 400)
        self.zero, self.stuck = {}, 0
        for _ in range(60):
            if battle_menu(g) or not g.in_battle():
                break
            pr.battle_step(g)
        before, hp, t = [m['hp'] for m in self.party()], self.health(), self.clock
        foes = self.foes()
        names = [stops.NAMES.get(picks.to_index(g, 'mon', f['species']), '?') + f" {f['level']}" for f in foes]
        team = [stops.NAMES.get(picks.to_index(g, 'mon', x), '?') for x in row(g, 'wOTPartySpecies', g.rd('wOTPartyCount'))] if g.rd('wBattleMode') == 2 else names
        items = dict(self.items_used)
        have = sum(self.medicine().values())
        won = self.fight(boss=kind in ('boss', 'wild boss', 'finale'))
        after = [m['hp'] for m in self.party()]
        self.note(node=kind, won=won, forced=self.force, foes=team, level=foes[0]['level'], raid=g.rd('wRaidFlags') & 1, n=len(before), hp=hp, left=self.health(),
                  faints=sum(1 for a, b in zip(before, after) if a and not b), turns=self.turn, secs=round((self.clock - t) / 59.73),
                  medicine=have - sum(self.medicine().values()), **more)
        return won

    # ---- everything between battles
    def choose_pick(self):
        """Which of the pick screen's options, and for a move, who learns it."""
        g = self.g
        n, mode = g.rd('wPickCount'), g.rd('wPickMode')
        ids = row(g, 'wPickIDs', n)
        self.takers = list(range(g.rd('wPartyCount')))
        ps = self.party()
        if g.rd('wPickFlags') & 0x20 and mode != 2:  # a Recovery node: a rest if it does more than an item
            lost = sum(1 - m['hp'] / m['max'] for m in ps if m['hp'])
            kinds = row(g, 'wPickParams', n)
            if 6 in kinds and lost > .8:
                return kinds.index(6)
            return n - 1
        if mode == 0:
            return max(range(n), key=lambda k: sum(self.base(picks.to_index(g, 'mon', ids[k]))[0]))
        if mode == 2:
            best = (-1, 0, 0)
            for k in range(n):
                x = picks.to_index(g, 'move', ids[k])
                for m in ps:
                    gain = self.value(m, self.best_set(m, m['moves'] + [x])) - self.value(m, m['moves'])
                    best = max(best, (gain, k, m['i']))
            i = best[2]
            self.takers = [i] + [j for j in self.takers if j != i]
            if ps[i]['moves'][3]:  # full: the move to give up goes first, where the cursor is
                keep = self.best_set(ps[i], ps[i]['moves'] + [picks.to_index(g, 'move', ids[best[1]])])
                k = next((k for k, x in enumerate(ps[i]['moves']) if x not in keep), 0)
                for name in ('Moves', 'PP'):
                    v = list(self.field(i, name, 4))
                    v[0], v[k] = v[k], v[0]
                    self.put(i, name, v)
            return best[1]
        self.takers.sort(key=lambda i: -sum(self.base(ps[i]['species'])[0]))
        return rng.randrange(n)

    def pick_up(self):
        """The pick screen is waiting for a choice: its loop's call is on the stack."""
        g = self.g
        sp = LIB.GB_get_registers(g.gb).contents[4]
        if not 0xc000 <= sp < 0xd000:
            return False
        stack = bytes(g.wram_full()[sp - 0xc000:sp - 0xc000 + 40])
        first, last = g.sym['PickOneScreen.loop'][1], g.sym['PickOneScreen.left'][1]
        return any(first < (lo | hi << 8) < last for lo, hi in zip(stack[:6:2], stack[1:6:2]))

    def advance(self, done, limit=700, kind='trainer'):
        """Answers whatever is on screen until done()."""
        g = self.g
        for _ in range(limit):
            if done():
                return True
            if g.in_battle():
                if not self.battle(kind):
                    self.lost = True
                    return False
                continue
            t = flat(g)
            if self.pick_up():
                k = self.choose_pick()
                for _ in range(8):
                    if g.rd('wPickCursor') == k:
                        break
                    g.press('R', hold=2, after=26)
                self.tried = 0
                g.press('A', hold=2, after=30)
                g.press('A', hold=2, after=90)
            elif 'Is this OK' in t: self.tried = 0; g.press('A', after=60)
            elif 'Replace' in t and 'Yes' not in t: g.frames(20)
            elif 'Replace' in t:
                full = self.tried >= g.rd('wPartyCount')
                g.press('A' if full else 'B', after=60); self.tried += not full
            elif 'Which bonus' in t and 'goes?' not in t: g.frames(20)
            elif 'Which bonus' in t:
                full = self.tried >= g.rd('wPartyCount')
                g.press('A', after=60); g.press('A' if full else 'B', after=60); self.tried += not full
            elif 'It can' in t or ' knows ' in t or ' has ' in t and g.rd('wPickMode') == 4 and 'Leave the ability' not in t:
                g.press('A', after=60); self.tried += 1
            elif '0123456789' in t and 'slot' not in t and self.tried > 9 and g.rd('wPickMode') == 4: g.press('B', after=60)
            elif '0123456789' in t and 'slot' not in t:
                g.frames(16)
                who = [i for i in self.takers if i < g.rd('wPartyCount') and not self.is_egg(i)] or [0]
                self.party_cursor(who[self.tried % len(who)])
                g.press('A', after=30)
            elif 'ickname' in t or 'PC first' in t or 'more time?' in t and not self.final: g.press('B', after=30)
            elif 'Delete an older' in t or 'make room' in t: g.press('A' if self.teaching else 'B', after=30)
            else: g.press('A', after=30)
        g.save(f'stuck_{SEED}.state')
        raise RuntimeError('stuck at: ' + flat(g))

    def stop_battle(self, kind, start):
        """A battle that a stop's or the map's script starts, played again if it's lost."""
        g = self.g
        g.save(f'node_{SEED}.state')
        for n in range(4):
            if n:
                g.load(f'node_{SEED}.state')
                g.frames(rng.randrange(20, 400))
            self.force = n == 3
            self.lost = False
            ok = start()
            self.force = False
            if ok and not self.lost:
                return
        raise RuntimeError(f'{kind}: lost even by hand')

    def boss_node(self):
        g = self.g
        g.frames(300)
        for _ in range(40):
            if g.rd('mMapNumber' if False else 'wMapNumber') in loop.BOSS_ROOMS and not g.rd('wScriptRunning'):
                break
            g.frames(15)
        self.relearn()
        btype = g.rd('wRunBossTypes', 8)[self.stage - 1] if self.stage < 9 else None
        foe = dict(level=60, atk=(150, 150), dfn=(150, 150), types=[btype] * 2, hp=300) if btype is not None else None
        self.order_party(lambda m: (bool(m['hp']), sum(m['atk']) + sum(m['dfn']) + m['speed'] + m['max'] if foe is None else self.suits(m, [foe])))
        self.note(node='boss room', party=self.summary(), health=self.health(), medicine_left=self.medicine())
        g.save(f'pre_{SEED}.state')
        self.boss_tries()

    def boss_tries(self):
        g = self.g
        pre, after = f'pre_{SEED}.state', f'after_{SEED}.state'
        good = False
        used0 = dict(self.items_used)
        for n in range(TRIES + 1):
            if n == TRIES and good:
                break
            g.load(pre)
            self.items_used = dict(used0)
            g.frames(rng.randrange(20, 600))
            self.force = n == TRIES
            loop.talk_to_boss(g)
            for _ in range(200):
                if g.in_battle():
                    break
                g.press('A', after=30)
            won = self.battle('boss', attempt=n + 1)
            if won and not good:
                good = True
                g.save(after)
                keep = dict(self.items_used), self.clock
        self.force = False
        g.load(after)
        self.items_used, self.clock = keep
        if self.stage == 9:
            self.finale()

    def finale(self):
        """From the Champion's defeat: Celebi's offer, and the fight against both, TRIES times."""
        g = self.g
        g.wr('wMetaCounters', [2, 0])  # the third win: the one that brings the offer
        self.final = True
        self.advance(lambda: loop.where(g) == GARDEN and not g.rd('wScriptRunning'))
        g.frames(60)
        self.order_party(lambda m: self.suits(m, [dict(level=72, atk=(200, 220), dfn=(200, 200), types=t, hp=700)
                                                  for t in ([TYPES['PSYCHIC_TYPE'], TYPES['GRASS']], [TYPES['PSYCHIC_TYPE']] * 2)]))
        for _ in range(40):
            if (g.rd('wXCoord'), g.rd('wYCoord')) == (8, 4):
                break
            g.press('U', hold=16, after=20)
        g.press('L', hold=6, after=30)
        pre = f'garden_{SEED}.state'
        g.save(pre)
        for n in range(TRIES + 2):
            g.load(pre)
            g.frames(rng.randrange(20, 600))
            for _ in range(200):
                if g.in_battle():
                    break
                g.press('A', after=30)
            self.battle('finale', attempt=n + 1)

    def node_weight(self, kind, param):
        n, hp = self.g.rd('wPartyCount'), self.health()
        if kind == 3 and param == 0:
            return 6 if hp < .6 else 1.5
        return {1: 3 if n < 6 else .3, 2: .2 if hp < .35 else 1.2 if hp > .6 else .7, 3: 3 if param in (5, 6) else 1.8, 4: 1 if hp > .5 else .3, 5: 2,
                6: 1 if hp > .75 and n >= 4 else .1, 7: 1, 8: .5, 9: 3 if hp > .35 else 2}[kind]

    def enter(self, node):
        """Enters a node: the cursor to it, with the map's menu shut (it opens a moment after the map does)."""
        g = self.g
        quiet = 0
        for _ in range(80):
            if not loop.at_menu(g):
                g.press('B', after=40)
                quiet = 0
            elif g.rd('wStringBuffer5') != node:
                g.press('R', after=20)
            elif quiet < 4:
                g.frames(15)
                quiet += 1
            else:
                g.press('A', after=30)
                if not loop.at_menu(g) and 'Run info' not in flat(g):
                    g.frames(30)
                    return
                quiet = 0
        raise RuntimeError('the cursor never reached the node')

    def play(self):
        g = self.g
        g.frames(rng.randrange(1, 4000))  # (another seed for the run)
        self.tried, self.takers, self.teaching, self.lost, self.stuck, self.zero = 0, [0], True, False, 0, {}
        if 'RANK' in os.environ:  # a run at this trial rank (else: every pool open, no starting bonuses)
            startboons.set_rank(g, int(os.environ['RANK']))
        loop.start_run(g, classic=CLASSIC)
        at_map = lambda: loop.at_menu(g)
        self.advance(at_map)
        start = self.clock
        while True:
            self.advance(lambda: at_map() or (loop.where(g) == loop.HUB and not g.rd('wScriptRunning')))
            over = not g.rd('wRunFlags') & 1
            now = g.rd('wRunStage')
            if over or now != self.stage:
                self.note(node='stage end', secs=round((self.clock - start) / 59.73), party=self.summary(), items=self.items_used)
                if over or self.stage >= LAST:
                    self.note(node='run end', unknown=sorted(self.unknown))
                    return
                self.stage, start = now, self.clock
            self.check_names(getattr(self, 'last_node', ''))
            idx, kinds = loop.choices(g)
            params = [g.rd(f'wStageNodes+{i}') & 15 for i in idx]
            k = rng.choices(range(len(idx)), [self.node_weight(a, b) for a, b in zip(kinds, params)])[0]
            kind = kinds[k]
            self.last_node = f'{pr.KINDS[kind]} {params[k]}'
            if kind != 7:
                self.tend()
            if kind in (2, 6):
                self.order_party(lambda m: (bool(m['hp']), m['hp'] / m['max'] > .5, sum(self.base(m['species'])[0])))
            if VERBOSE:
                print('  --', self.clock, pr.KINDS[kind], params[k], self.health(), flush=True)
            if kind == 6:
                def wild_boss():
                    self.enter(idx[k])
                    return self.advance(at_map, kind='wild boss')
                self.stop_battle('wild boss', wild_boss)
                continue
            self.enter(idx[k])
            if kind == 7:
                self.boss_node()
                if self.stage == 9:
                    self.note(node='stage end', secs=round((self.clock - start) / 59.73), party=self.summary(), items=self.items_used)
                    return self.note(node='run end', unknown=sorted(self.unknown))
                continue
            if kind in (3, 9):
                self.advance(self.pick_up, 30)
                self.advance(at_map)
                continue
            self.advance(lambda: loop.where(g) != loop.NODE_MAP and not g.rd('wScriptRunning'), 60)
            if kind == 1:
                stops.hold_spawns(g)
            g.frames(60)
            idle = lambda: not g.rd('wScriptRunning') and not g.in_battle()
            self.relearn()
            if kind == 1:
                found = stops.draws(g, 5)  # (about as many as a player sees)
                sp, lv = max(found, key=lambda d: sum(BASE.get(str(d[0]).replace('_', ''), ([70] * 6, 0))[0]))
                g.wr('wWildLevel', lv)
                gb, ga = g.sym['MirageJoinBonusGive']
                fb, fa = g.sym['MirageJoinBonusScript']
                g.run_script(f'TestScript:\n\tloadwildmon {sp}, 0\n\tstartbattle\n\treloadmapafterbattle\n\tcallasm .give\n'
                             f'\tdb $01, {fb}\n\tdw {fa}\n\tend\n.give\n\trst $08\n\tdb {gb}\n\tdw {ga}\n\tret\n')
                for _ in range(200):
                    if g.in_battle() and battle_menu(g):
                        break
                    g.press('B', after=10)
                self.fight(ball=True)
                self.advance(idle, 60)
            elif kind == 2:
                def trainer():
                    for i in (1, 2):
                        if stops.shown(g, i):
                            g.wr('hLastTalked', i)
                            loop.farsjump(g, f'MirageStopTrainer{i}Script')
                            for _ in range(40):
                                if g.in_battle():
                                    break
                                g.press('A', after=20)
                            if not self.advance(idle, kind='pair' if params[k] else 'trainer'):
                                return False
                            if params[k]:
                                break
                    return True
                self.stop_battle('trainer', trainer)
            elif kind in (4, 8):
                def event():
                    g.wr('hLastTalked', 3)
                    loop.farsjump(g, 'MirageStopNpcScript')
                    g.frames(60)
                    return self.advance(idle, kind='event')
                self.stop_battle('event', event)
            if kind == 5:
                loop.leave_stop(g)
            else:
                g.frames(30)
                loop.farsjump(g, 'MirageStopExitScript')
                for _ in range(30):
                    if 'Yes' in g.screen_text():
                        break
                    if 'Beat the' in flat(g):
                        raise RuntimeError('the way out is shut')
                    g.frames(10)
                g.press('A', after=200)


if __name__ == '__main__':
    p = Player()
    resume = os.environ.get('RESUME')  # at the Champion: 'boss' (from pre_SEED.state) or 'finale' (after_SEED.state)
    try:
        if resume:
            p.stage = 9
            if resume == 'finale':
                p.g.load(f'after_{SEED}.state')
                p.finale()
            else:
                p.boss_tries()
        else:
            p.play()
        print('done', round(p.clock / 59.73 / 60), 'minutes of game time')
    except Exception as e:
        p.note(node='problem', what=f'{type(e).__name__}: {str(e)[:300]}')
        import traceback
        traceback.print_exc()
        sys.exit(1)
