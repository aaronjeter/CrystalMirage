"""A Pokemon's extras (M5 session 5; engine/battle/extras.asm): two extra abilities and a
second charm, in wRunExtras entries named by MON_FLAGS, copied to wBattleMonExtras when
the Pokemon is sent out.

  table  - SetMonExtra gives a Pokemon an entry (the first free one) and keeps it; each
           field is written and read back (GetMonExtras); a second Pokemon gets the next
           entry; FreeMonExtras and FreeBufferMonExtras (a release) free one; with every
           entry taken SetMonExtra reports it; ExtraSlotOpen by stage; a new run clears all
  enemy  - an extra ability on the enemy's battler (either slot): Levitate stops
           Earthquake, another move still hits, Mold Breaker ignores it
  sent   - a lead with Intimidate as an extra ability: copied when it's sent out, the
           foe's Attack -1 as the battle starts; without it nothing
  charm2 - (a -D _CHARM_TEST build, with CHARM_TEST=1 in the environment) a second
           charm's ability counts too
  speed  - frames for a turn with and without extras on both battlers

usage: test_run_extras.py ROM SYM STATE [test ...]
"""
import json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, 'test_more_abilities.py')).read()
TESTS = sys.argv[4:]
sys.argv = sys.argv[:4]
exec(src.split("\nsoft = lambda g")[0])
import test_run_stops as stops

CHARMS, n = {}, 0
for l in open(f'{CSE}/constants/charm_constants.asm'):
    m = re.match(r'\s*const (CHARM_TEST_\w+)', l)
    if m:
        n += 1
        CHARMS[m.group(1)[len('CHARM_TEST_'):]] = n
AB1, AB2, CHARM2 = 0, 1, 2
NUM_EXTRAS, USED = 26, 0x80
EXTRAS_MASK = 0x3e
def want(t): return not TESTS or t in TESTS
def w16(g, name, v): g.wr(name, [v >> 8, v & 0xFF])
def tough(g): w16(g, 'wEnemyMonMaxHP', 999); w16(g, 'wEnemyMonHP', 999)
def both(*fs):
    def f(g):
        for x in fs: x(g)
    return f
def extras(p=(0, 0, 0), e=(0, 0, 0)):
    def f(g):
        g.wr('wBattleMonExtras', list(p)); g.wr('wEnemyMonExtras', list(e))
    return f
def txt(r):
    parts = [x.strip() for x in r['log'].split(' / ')]
    keep = [a for a, b in zip(parts, parts[1:] + ['']) if not b.startswith(a)]
    return ' '.join(keep).replace('  ', ' ')
PARTY1 = sym['wPartyMon1'][1]

def setup(name, moves, lead=None, wild='TAUROS', player='MACHAMP'):
    """A wild battle at its first menu; lead: (field, value) set with SetMonExtra first."""
    g = new()
    g.wr('wPartyCount', 0); g.wr('wPartySpecies', 0xFF)
    g.run_script(party_script(player, 55, moves, PARTY1))
    for i in range(30): g.frames(20); g.press('B', after=10)
    g.wr('wRunExtras', [0] * (NUM_EXTRAS * 3))
    g.wr('wPartyMon1Flags', g.rd('wPartyMon1Flags') & ~EXTRAS_MASK & 0xff)
    if lead: set_extra(g, 0, *lead)
    g.run_script(battle_script(wild, 50))
    to_menu(g)
    g.save(name)

def set_extra(g, mon, field, value):
    g.wr('wCurPartyMon', mon); g.wr('wScriptVar', 0xee)
    stops.asm(g, f'\tld de, {value << 8 | field}\n\tfarcall SetMonExtra\n\tld a, 0\n\tadc a\n\tld [wScriptVar], a\n',
              farcalls=('SetMonExtra',), labels=('wScriptVar',))
    return g.rd('wScriptVar')

def get_extras(g, mon):
    g.wr('wCurPartyMon', mon)
    stops.asm(g, '\tfarcall GetMonExtras\n\tld hl, wStringBuffer3\n\tld a, b\n\tld [hli], a\n\tld a, c\n\tld [hli], a\n\tld [hl], d\n',
              farcalls=('GetMonExtras',), labels=('wStringBuffer3',))
    return list(g.rd('wStringBuffer3', 3))

def entry(g, mon): return (g.rd(f'wPartyMon{mon + 1}Flags') & EXTRAS_MASK) >> 1
def table(g, e): return list(g.rd(f'wRunExtras+{(e - 1) * 3}', 3))

S1 = 'ex_s1.state'
VG, KC, EQ, SP = range(4)
MOVES = ['VICEGRIP', 'KARATE_CHOP', 'EARTHQUAKE', 'SPLASH']
if not os.path.exists(S1): setup(S1, MOVES)
LEV, INT = AB['ABILITY_LEVITATE'], AB['ABILITY_INTIMIDATE']

if want('table'):
    g = new()
    g.wr('wRunExtras', [0] * (NUM_EXTRAS * 3))
    for i in range(g.rd('wPartyCount')):
        g.wr(f'wPartyMon{i + 1}Flags', 1)  # the alpha bit, no entry
    c = set_extra(g, 1, AB1, LEV)
    check(c == 0 and entry(g, 1) == 1 and g.rd('wPartyMon2Flags') == 1 | 1 << 1 and table(g, 1) == [LEV, 0, USED],
          f"the first extra takes entry 1, MON_FLAGS keeps its other bits ({c}, {entry(g, 1)}, {g.rd('wPartyMon2Flags')}, {table(g, 1)})")
    set_extra(g, 1, AB2, INT); set_extra(g, 1, CHARM2, 5)
    check(entry(g, 1) == 1 and table(g, 1) == [LEV, INT, USED | 5] and get_extras(g, 1) == [LEV, INT, 5],
          f"its other fields go in the same entry ({table(g, 1)}, read back {get_extras(g, 1)})")
    set_extra(g, 0, CHARM2, 3)
    check(entry(g, 0) == 2 and table(g, 2) == [0, 0, USED | 3] and table(g, 1) == [LEV, INT, USED | 5],
          f"another Pokemon gets entry 2 ({entry(g, 0)}, {table(g, 2)})")
    check(get_extras(g, 2) == [0, 0, 0], f"a Pokemon without an entry reads none ({get_extras(g, 2)})")
    set_extra(g, 1, AB1, 0)
    check(table(g, 1) == [0, INT, USED | 5] and entry(g, 1) == 1, f"an extra set to none: the entry stays its own ({table(g, 1)})")
    g.wr('wCurPartyMon', 1)
    stops.asm(g, '\tfarcall FreeMonExtras\n', farcalls=('FreeMonExtras',))
    check(entry(g, 1) == 0 and g.rd('wPartyMon2Flags') == 1 and table(g, 1) == [0, 0, 0] and table(g, 2) == [0, 0, USED | 3],
          f"FreeMonExtras frees the entry and its MON_FLAGS bits ({entry(g, 1)}, {table(g, 1)})")
    set_extra(g, 2, AB1, INT)
    check(entry(g, 2) == 1, f"a freed entry is taken again ({entry(g, 2)})")
    g.wr('wBufferMonFlags', 2 << 1 | 1)
    stops.asm(g, '\tfarcall FreeBufferMonExtras\n', farcalls=('FreeBufferMonExtras',))
    check(table(g, 2) == [0, 0, 0] and table(g, 1) == [INT, 0, USED],
          f"a released Pokemon's entry is freed ({table(g, 2)}, the other {table(g, 1)})")
    g.wr('wBufferMonFlags', 1)
    stops.asm(g, '\tfarcall FreeBufferMonExtras\n', farcalls=('FreeBufferMonExtras',))
    check(table(g, 1) == [INT, 0, USED], "releasing a Pokemon without an entry frees nothing")
    g.wr('wRunExtras', [0, 0, USED] * NUM_EXTRAS)
    g.wr('wPartyMon1Flags', 1)
    c = set_extra(g, 0, AB1, LEV)
    check(c == 1 and entry(g, 0) == 0, f"with every entry taken SetMonExtra reports it ({c}, {entry(g, 0)})")
    g.wr(f'wRunExtras+{25 * 3}', [0, 0, 0])
    c = set_extra(g, 0, AB1, LEV)
    check(c == 0 and entry(g, 0) == 26 and table(g, 26) == [LEV, 0, USED], f"the last entry, 26, can be taken ({c}, {entry(g, 0)})")
    opened = {}
    for stage in (1, 2, 3, 4, 5, 6, 8):
        g.wr('wRunStage', stage)
        row = []
        for f in (AB1, AB2, CHARM2):
            g.wr('wScriptVar', 0xee)
            stops.asm(g, f'\tld e, {f}\n\tfarcall ExtraSlotOpen\n\tld a, 0\n\tadc a\n\tld [wScriptVar], a\n',
                      farcalls=('ExtraSlotOpen',), labels=('wScriptVar',))
            row.append(g.rd('wScriptVar'))
        opened[stage] = row
    check(opened == {1: [1, 0, 0], 2: [1, 0, 1], 3: [1, 1, 1], 4: [1, 1, 1], 5: [1, 1, 1], 6: [1, 1, 1], 8: [1, 1, 1]},
          f"slots open by stage: ability 1 from the start, charm 2 at 2, ability 2 at 3 ({opened})")
    g.wr('wScriptVar', 0)
    stops.asm(g, '\tfarcall MirageStartRun\n', farcalls=('MirageStartRun',))
    check(not any(g.rd('wRunExtras', NUM_EXTRAS * 3)), "a new run starts with every entry free")

if want('enemy'):
    g, a = turn2(S1, EQ, SP, extra=tough, fixed=True)
    for slot, name in ((AB1, 'first'), (AB2, 'second')):
        e = [0, 0, 0]; e[slot] = LEV
        g, b = turn2(S1, EQ, SP, extra=both(tough, extras(e=e)), fixed=True)
        check(a['dmg'] > 0 and b['dmg'] == 0 and 'affect' in txt(b),
              f"Levitate as the enemy's {name} extra ability: Earthquake {a['dmg']} -> {b['dmg']} | {txt(b)[-60:]}")
    g, c = turn2(S1, VG, SP, extra=both(tough, extras(e=[LEV, 0, 0])), fixed=True)
    check(c['dmg'] > 0, f"another move still hits ({c['dmg']})")
    g, d = turn2(S1, EQ, SP, player_ab='ABILITY_MOLD_BREAKER', extra=both(tough, extras(e=[0, LEV, 0])), fixed=True)
    check(d['dmg'] == a['dmg'], f"Mold Breaker ignores an extra Levitate ({d['dmg']}, as without it {a['dmg']})")
    g, d = turn2(S1, EQ, SP, extra=both(tough, extras(p=[LEV, LEV, 0])), fixed=True)
    check(d['dmg'] == a['dmg'], f"the player's own extras don't shield the enemy ({d['dmg']})")
    g, d = turn2(S1, EQ, SP, extra=both(tough, extras(p=[0, AB['ABILITY_MOLD_BREAKER'], 0], e=[LEV, 0, 0])), fixed=True)
    check(d['dmg'] == a['dmg'], f"Mold Breaker as an extra ability ignores Levitate ({d['dmg']})")

if want('sent'):
    SI = 'ex_si.state'
    if not os.path.exists(SI): setup(SI, MOVES, lead=(AB2, INT))
    g = H(ROM, None, SYM); g.load(SI)
    check(lv(g, 'Enemy', 0) == 6 and list(g.rd('wBattleMonExtras', 3)) == [0, INT, 0] and not any(g.rd('wEnemyMonExtras', 3)),
          f"a lead with Intimidate as an extra: copied when sent out ({list(g.rd('wBattleMonExtras', 3))}), the foe's Attack level {lv(g, 'Enemy', 0)} (7 - 1)")
    g = H(ROM, None, SYM); g.load(S1)
    check(lv(g, 'Enemy', 0) == 7 and not any(g.rd('wBattleMonExtras', 3)), f"without it: level {lv(g, 'Enemy', 0)}, no extras")

if want('charm2') and CHARMS and os.environ.get('CHARM_TEST'):
    g, a = turn2(S1, EQ, SP, extra=tough, fixed=True)
    g, b = turn2(S1, EQ, SP, extra=both(tough, extras(e=[0, 0, CHARMS['LEVITATE']])), fixed=True)
    check(a['dmg'] > 0 and b['dmg'] == 0, f"a second charm of Levitate on the enemy: Earthquake {a['dmg']} -> {b['dmg']}")
    g, b = turn2(S1, EQ, SP, extra=both(tough, extras(e=[0, 0, CHARMS['LEFTOVERS']])), fixed=True)
    check(b['dmg'] == a['dmg'], f"a second charm that isn't an ability charm adds none ({b['dmg']})")
    SC = 'ex_sc.state'
    if not os.path.exists(SC): setup(SC, MOVES, lead=(CHARM2, CHARMS['INTIMIDATE']))
    g = H(ROM, None, SYM); g.load(SC)
    check(lv(g, 'Enemy', 0) == 6, f"a lead with an Intimidate second charm: the foe's Attack level {lv(g, 'Enemy', 0)}")

if want('speed'):
    def frames_for(extra):
        g = H(ROM, None, SYM); g.load(S1); g.frames(60)
        g.poke_rom(rom_addr('BattleCommand_DamageVariation'), [0xC9])
        g.poke_rom(rom_addr('BattleCommand_Critical'), [0xC9])
        n, run = [0], g.frames
        def counted(k=1):
            n[0] += k
            run(k)
        g.frames = counted
        def pre(g):
            mv = g.rd('wBattleMonMoves', 4)[EQ]
            g.wr('wEnemyMonMoves', [mv, 0, 0, 0]); g.wr('wCurEnemyMove', mv); g.wr('wCurEnemyMoveNum', 0)
            tough(g); extra(g)
        Driver(g).turn(EQ, pre)
        return n[0]
    plain = frames_for(extras())
    full = frames_for(extras(p=[1, 2, 0], e=[3, 4, 0]))
    print(f'FRAMES {plain} {full}')
    check(abs(full - plain) <= 10, f"a turn of Earthquake from each side: {plain} frames without extras, {full} with two each")

print(f'{len(fails)} failed' if fails else 'all passed')
sys.exit(1 if fails else 0)
