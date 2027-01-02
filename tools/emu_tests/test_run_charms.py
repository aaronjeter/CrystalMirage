"""Crystal Mirage's charms and the Charm and Ability rounds (M5 sessions 6-7; roguelike-m5.md;
engine/events/mirage_charms.asm, engine/battle/extras.asm).

  battle - each charm effect in a fixed turn, in either charm slot: a type charm gives the same-type
           bonus to its type (nothing for a type the wearer has, or another type); Fist, Fang, Blade
           and Echo to their moves; Edge, Focus, Guard, Wild change the damage by their factor;
           Haste turns the turn order; an ability charm's ability counts; the enemy's too
  round  - a Charm node offers 3 different charms of the band's weights, none owned; the one chosen
           is owned and (Yes) worn; No leaves it with the charms; owned charms aren't offered; with
           16 owned the node offers items; an Ability node offers 3 of its list; the ability goes in
           the first open slot, asks before it replaces one, refuses one the Pokemon has; B leaves it
  menus  - the Start menu's Charms: Give, Take, moving a worn charm; the second slot by stage; the
           party menu's Charm: swap and take; the stats screen's build page
  box    - a boxed Pokemon's second charm goes back to the list, its abilities stay; the slot texts

usage: test_run_charms.py ROM SYM STATE [test ...]
"""
import os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
TESTS = sys.argv[4:]
sys.argv = sys.argv[:4]
exec(open(os.path.join(HERE, 'test_run_extras.py')).read().split("\nS1 = 'ex_s1.state'")[0].replace(
    'os.path.abspath(__file__)', 'os.path.abspath(sys.argv[0])').replace('TESTS = sys.argv[4:]', 'pass'))
import test_run_picks as picks
import harness
import test_run_loop as loop

def consts(path, prefix, start):
    out, n = {}, None
    for l in open(f'{CSE}/{path}'):
        if start in l: n = 0
        m = re.match(rf'\s*const ({prefix}\w+)', l)
        if n is not None and m:
            n += 1
            out[m.group(1)[len(prefix):]] = n
    return out
CHARM = consts('constants/charm_constants.asm', 'CHARM_', 'DEF FIRST_MIRAGE_CHARM')
NAMES = re.findall(r'\tdb "([^"]+)@"', open(f'{CSE}/data/charms/names.asm').read())[1:]  # (No Charm first)
ODDS = [[int(x) for x in re.findall(r'\tdb (\d+) ', part)]
        for part in open(f'{CSE}/game/data/run/charm_rounds.asm').read().split('MirageAbilityPicks:')[0].split('\ttable_width 1\n')[1:]]
PICKS = [AB[a] for a in re.findall(r'\tdb (ABILITY_\w+)', open(f'{CSE}/game/data/run/charm_rounds.asm').read())]
assert len(CHARM) == len(NAMES) == len(ODDS[0]) == 49 and len(PICKS) == 32
THEME_CHARM, THEME_ABILITY = 5, 6

def wear(g, who, c1=0, c2=0):
    g.wr(f'w{who}MonCharm', c1)
    g.wr(f'w{who}MonExtras', [0, 0, c2])

if want('battle'):
    C1, C2 = 'ch6_a.state', 'ch6_b.state'
    if not os.path.exists(C1): setup(C1, ['VICEGRIP', 'BRICK_BREAK', 'EARTHQUAKE', 'SPLASH'])
    if not os.path.exists(C2): setup(C2, ['FIRE_FANG', 'SNARL', 'SLASH', 'THUNDERPUNCH'])
    VG, KC, EQ, SP = range(4)
    FANG, SNARL, SLASH, PUNCH = range(4)
    weak = lambda g: (tough(g), g.wr('wEnemyMonDefense', [0, 30]), g.wr('wEnemyMonSpclDef', [0, 30]),
                      g.wr('wEnemyDefense', [0, 30]) if 'wEnemyDefense' in sym else None)
    def dmg(state, slot, p=(0, 0), e=(0, 0)):
        def x(g):
            weak(g); wear(g, 'Battle', *p); wear(g, 'Enemy', *e)
        return turn2(state, slot, SP if state == C1 else SNARL, extra=x, fixed=True)[1]['dmg']
    c = lambda n: CHARM[n]
    near = lambda a, b, f: abs(b - a * f) <= max(2, a * f * 0.04)
    n = dmg(C1, VG); a, b = dmg(C1, VG, (c('STEEL'), 0)), dmg(C1, VG, (0, c('STEEL')))
    check(near(n, a, 1.5) and a == b, f"Steel Pin: Vicegrip {n} -> {a}, in the second slot {b}")
    a = dmg(C1, VG, (c('FIRE'), c('WATER')))
    check(a == n, f"other types' charms: no change ({a})")
    n = dmg(C1, KC); a = dmg(C1, KC, (c('FIGHTING'), 0))
    check(n == a, f"Fighting Pin on a Fighting type: no change ({n}, {a})")
    n = dmg(C1, EQ); a = dmg(C1, EQ, (c('GROUND'), 0))
    check(near(n, a, 1.5), f"Ground Pin: Earthquake {n} -> {a}")
    for slot, name, charm in ((FANG, 'Fire Fang', 'FANG'), (SNARL, 'Snarl', 'ECHO'), (SLASH, 'Slash', 'BLADE'), (PUNCH, 'ThunderPunch', 'FIST')):
        n = dmg(C2, slot); a = dmg(C2, slot, (0, c(charm)))
        o = dmg(C2, slot, (c('BLADE' if charm != 'BLADE' else 'FIST'), 0))
        check(near(n, a, 1.5) and o == n, f"{charm.title()} Charm: {name} {n} -> {a}; another group's charm {o}")
    n = dmg(C1, VG); a, b = dmg(C1, VG, (c('EDGE'), 0)), dmg(C1, VG, (c('FOCUS'), 0))
    check(near(n, a, 1.15) and a > n and b == n, f"Edge Charm: Vicegrip {n} -> {a}; Focus Charm: {b}")
    n = dmg(C2, SNARL); a, b = dmg(C2, SNARL, (c('FOCUS'), 0)), dmg(C2, SNARL, (0, c('EDGE')))
    check(near(n, a, 1.15) and a > n and b == n, f"Focus Charm: Snarl {n} -> {a}; Edge Charm: {b}")
    n = dmg(C1, VG); a, b = dmg(C1, VG, e=(c('GUARD'), 0)), dmg(C1, VG, (c('GUARD'), 0))
    check(near(n, a, 10 / 11) and a < n and b == n, f"Guard Charm on the enemy: Vicegrip {n} -> {a}; on the attacker: {b}")
    n = dmg(C1, KC); a = dmg(C1, KC, (c('WILD'), 0)); m = dmg(C1, VG); b = dmg(C1, VG, (c('WILD'), 0))
    check(near(n, a, 1.1) and a > n and b == m, f"Wild Charm: Brick Break (super effective) {n} -> {a}; Vicegrip {m} -> {b}")
    n = dmg(C1, VG); a = dmg(C1, VG, (c('STEEL'), c('EDGE')))
    check(near(n, a, 1.5 * 1.15), f"two charms at once: {n} -> {a}")
    a = dmg(C1, EQ, e=(0, c('FLOAT')))
    check(a == 0, f"Float Charm in the enemy's second slot: Earthquake {a}")
    def first(p=0, e=0, ps=100, es=108):
        def x(g):
            tough(g); w16(g, 'wBattleMonSpeed', ps); w16(g, 'wEnemyMonSpeed', es); wear(g, 'Battle', p); wear(g, 'Enemy', e)
        t = txt(turn2(C1, VG, VG, extra=x, fixed=True)[1])
        return 'player' if 0 <= t.find('Machamp used') < t.find('Enemy Tauros used') else 'enemy'
    r = [first(), first(p=c('HASTE')), first(p=c('HASTE'), e=c('HASTE')), first(p=c('HASTE'), es=120)]
    check(r == ['enemy', 'player', 'enemy', 'enemy'], f"Haste Charm: Speed 100 against 108, with it, with both, against 120: {r}")

def owned(g): return [x for x in g.rd('wCharmsOwned', 16) if x]
def said(g, word, limit=30, key='A'):
    for _ in range(limit):
        if word in ' '.join(g.screen_text().split()): return True
        g.press(key, after=40) if key else g.frames(20)
    return False
def idle(g, limit=30):
    for _ in range(limit):
        if not g.rd('wScriptRunning'): return True
        g.press('A', after=60)
    return False
def to_menu(g, limit=30):
    for _ in range(limit):
        if loop.at_menu(g): return True
        g.press('A', after=60)
    return False
def flat(g): return ' '.join(g.screen_text().split())
MENU = 'charms_menu.state'
def run_menu():
    g = H(ROM, None, SYM)
    if not os.path.exists(MENU):
        g.load(STATE)
        loop.start_run(g, classic=True); loop.to_menu(g); loop.drop_start_charm(g)
        g.save(MENU)
    g.load(MENU)
    return g
def stage(g, s):
    g.wr('wRunStage', s); g.wr('wStageNumber', s)
def at_node(theme, s=1, own=(), extras_=None):
    g = run_menu(); stage(g, s)
    g.wr('wCharmsOwned', list(own) + [0] * (16 - len(own)))
    if extras_: g.wr('wRunExtras', extras_ + [USED]); g.wr('wPartyMon1Flags', 2)
    picks.item_node(g, theme)
    return g
def call_giving(pick, s, extras_=(0, 0)):
    g = run_menu(); stops.take(g, 4, 0); g.frames(60); stage(g, s)
    g.wr('wRunExtras', list(extras_) + [USED]); g.wr('wPartyMon1Flags', 2); g.wr('wGivePick', pick)
    b, a = sym['MirageGiveAbility']
    g.run_script(f'TestScript:\n\tcallasm .code\n\tend\n.code\n\trst $08\n\tdb {b}\n\tdw {a}\n\tret\n')
    g.frames(250)
    g.press('A', after=100)
    return g

if want('round'):
    g = at_node(THEME_CHARM)
    offer = list(g.rd('wPickIDs', g.rd('wPickCount')))
    check(g.rd('wPickMode') == 3 and len(set(offer)) == 3 and all(1 <= x <= 49 and ODDS[0][x - 1] for x in offer)
          and sum(x <= 18 for x in offer) <= 1,
          f"a Charm node offers 3 different charms, one type charm at most ({[NAMES[x - 1] for x in offer]})")
    check(NAMES[offer[0] - 1] in flat(g), "the highlighted one's name shows")
    g.save('charms_offer.state')
    picks.choose(g, 1)
    ok = said(g, 'Give it to someone')
    check(ok and owned(g) == [offer[1]], f"the charm chosen is owned ({owned(g)})")
    g.press('A', after=250); g.press('A', after=150)
    check(g.rd('wPartyMon1Charm') == offer[1] and 'put on' in flat(g), f"Yes: the party menu gives it (stage 1: no slot menu) ({g.rd('wPartyMon1Charm')}, {flat(g)[-40:]})")
    to_menu(g)
    check(loop.at_menu(g) and loop.where(g) == stops.NODE_MAP, "back at the node menu")
    g.load('charms_offer.state'); picks.choose(g, 2); said(g, 'Give it to someone'); g.press('B', after=80); to_menu(g)
    check(owned(g) == [offer[2]] and g.rd('wPartyMon1Charm') == 0, "No: owned, worn by nobody")
    g = at_node(THEME_CHARM, own=offer)
    again = list(g.rd('wPickIDs', g.rd('wPickCount')))
    check(len(set(again)) == 3 and not set(again) & set(offer), f"the same node with those owned offers others ({again})")
    g = at_node(THEME_CHARM, s=7)
    late = list(g.rd('wPickIDs', g.rd('wPickCount')))
    check(len(set(late)) == 3 and all(ODDS[2][x - 1] for x in late), f"stage 7: from the late band's weights ({late})")
    g = at_node(THEME_CHARM, own=range(1, 17))
    check(g.rd('wPickMode') == 1 and g.rd('wPickCount') == 3, f"with 16 owned the node offers items (mode {g.rd('wPickMode')})")
    g = at_node(THEME_ABILITY, s=2)
    offer = list(g.rd('wPickIDs', g.rd('wPickCount')))
    check(g.rd('wPickMode') == 4 and len(set(offer)) == 3 and set(offer) <= set(PICKS), f"an Ability node offers 3 of its list ({offer})")
    picks.choose(g, 0); ok = said(g, 'Who gets')
    g.press('A', after=300); g.press('A', after=150)
    check(ok and table(g, 1)[0] == offer[0] and entry(g, 0) == 1 and 'gained' in flat(g), f"the ability chosen goes in the first slot ({table(g, 1)}, {flat(g)[-40:]})")
    to_menu(g)
    X, Y, Z = PICKS[0], PICKS[1], PICKS[2]
    g = call_giving(X, 2, (Y, 0)); ask = 'Replace' in flat(g); g.press('A', after=120)
    check(ask and table(g, 1)[:2] == [X, 0], f"stage 2, one there already: asks to replace it ({table(g, 1)})")
    g = call_giving(X, 2, (Y, 0)); g.press('B', after=150); back = 'gained' not in flat(g)
    check(back and table(g, 1)[:2] == [Y, 0], f"No keeps it ({table(g, 1)})")
    g = call_giving(X, 6, (Y, 0))
    check(table(g, 1)[:2] == [Y, X], f"stage 6: the second slot ({table(g, 1)})")
    g = call_giving(X, 6, (Y, Z)); g.press('A', after=120); t = flat(g)
    g.press('D', after=20); g.press('A', after=120)
    check('No Ability' not in t and t.count('/') <= 1 and table(g, 1)[:2] == [Y, X], f"both taken: a menu of the two ({t[:40]}, {table(g, 1)})")
    g = call_giving(Y, 6, (Y, 0))
    check('has' in flat(g) and table(g, 1)[:2] == [Y, 0], f"one it has is refused ({flat(g)[-30:]})")
    g = call_giving(X, 6, (Y, Z)); g.press('B', after=100); g.press('B', after=100); g.press('B', after=250)
    ok = said(g, 'Leave the', 6, None); g.press('A', after=250)
    check(ok and table(g, 1)[:2] == [Y, Z] and not g.rd('wScriptRunning'), f"B leaves the ability behind (asked) ({table(g, 1)})")

def open_entry(g, desc):
    g.press('START', after=70)
    for _ in range(12):
        if desc in g.screen_text(): break
        g.press('D', hold=3, after=20)
    g.press('A', after=180)

if want('menus'):
    A, B_, C_ = CHARM['BUG'], CHARM['FIRE'], CHARM['FLOAT']
    def stop_with(s, own):
        g = run_menu(); stops.take(g, 4, 0); g.frames(60)
        g.run_script('TestScript:\n\tgivepoke MACHOP, 10\n\tend\n')
        for _ in range(14): g.press('B', after=30)
        g.wr('wRunExtras', [0] * 78)
        for i in (1, 2): g.wr(f'wPartyMon{i}Flags', 0); g.wr(f'wPartyMon{i}Charm', 0)
        stage(g, s); g.wr('wCharmsOwned', list(own) + [0] * (16 - len(own)))
        return g
    def pick_list(g, n):
        """In the list with the cursor at the top: the nth charm."""
        for _ in range(n): g.press('D', after=40)
        g.press('A', after=80)
    g = stop_with(1, [A, B_, C_]); open_entry(g, 'Give and'); t = flat(g)
    check('Bug Pin' in t and 'Float Charm' in t and 'for Bug moves' in t, "the Start menu's Charms lists the owned charms and describes one")
    pick_list(g, 0); g.press('A', after=200); g.press('A', after=120)
    check(g.rd('wPartyMon1Charm') == A and 'put on' in flat(g), "Give at stage 1: worn, no slot asked")
    name = ''.join(harness.CHARS.get(c, '?') for c in g.rd('wPartyMonNicknames', 11)).split('@')[0]
    g.press('A', after=220); nick = bool(name) and name in flat(g)
    check(nick, "the list shows who wears it")
    pick_list(g, 0); g.press('A', after=80); ask = 'Move it' in flat(g)
    g.press('A', after=200); g.press('R', after=20); g.press('A', after=120)
    check(ask and g.rd('wPartyMon1Charm') == 0 and g.rd('wPartyMon2Charm') == A, f"giving a worn charm asks, then moves it ({g.rd('wPartyMon1Charm')}, {g.rd('wPartyMon2Charm')})")
    g.press('A', after=220); pick_list(g, 0); g.press('D', after=20); g.press('A', after=100)
    check(g.rd('wPartyMon2Charm') == 0 and 'Bug Pin' in flat(g), "Take: worn by nobody, still in the list")
    g.press('B', after=200); g.press('B', after=80)
    check(not g.rd('wScriptRunning') and owned(g) == [A, B_, C_], "B leaves; the owned list is unchanged")
    g = stop_with(4, [A, B_, C_]); open_entry(g, 'Give and'); pick_list(g, 0)
    g.press('A', after=200); g.press('A', after=100); slots = flat(g).count('Empty slot')
    g.press('D', after=20); g.press('A', after=120)
    check(slots == 2 and g.rd('wPartyMon1Charm') == 0 and table(g, 1)[2] == USED | A,
          f"stage 4: two slots to choose from; the second is its extras entry ({slots}, {table(g, 1)})")
    g.press('A', after=220); g.press('B', after=200); g.press('B', after=80)
    open_entry(g, 'Party')
    def mon_entry(item, after):
        """The party menu's list for the Pokémon under the cursor, its entry MONMENUITEM_*."""
        g.press('A', after=60)
        for _ in range(list(g.rd('wMonSubmenuItems', 9)).index(item)): g.press('D', after=20)
        g.press('A', after=after)
    def charm_entry(): mon_entry(24, 80)  # MONMENUITEM_CHARM
    charm_entry(); t = flat(g)
    g.press('A', after=200); pick_list(g, 1); g.frames(150)
    check('Empty slot' in t and 'Bug Pin' in t and g.rd('wPartyMon1Charm') == B_, f"the party menu's Charm: an empty slot opens the list ({g.rd('wPartyMon1Charm')})")
    charm_entry(); g.press('D', after=20); g.press('A', after=80); t = flat(g); g.press('D', after=20); g.press('A', after=200)
    check('Swap' in t and table(g, 1)[2] == USED and g.rd('wPartyMon1Charm') == B_, f"Take on the second slot ({table(g, 1)})")
    charm_entry(); g.press('A', after=80); g.press('A', after=200); pick_list(g, 2); g.frames(150)
    check(g.rd('wPartyMon1Charm') == C_, f"Swap puts another charm on ({g.rd('wPartyMon1Charm')})")
    g.wr('wRunExtras', [PICKS[0], 0, USED | A])
    mon_entry(15, 250)  # MONMENUITEM_STATS
    t = flat(g)
    check('Float Charm' in t and 'Bug Pin' in t and 'Technician' in t and 2 <= t.count('Ability') <= 3 and t.count(' Ability') == t.count('Ability') and t.count('Charm ') >= 2
          and ('At stage 3' in t or '---' in t) and 'nature' not in t,
          f"the stats screen opens on the build page: abilities, item, charms ({t[-150:]})")
    first = t
    g.press('A', after=40); g.press('D', after=40); t = flat(g)
    check('Boosts moves' in t and 'Boosts moves' not in first, f"A, Down: the cursor's row is described ({t[-60:]})")
    g.press('U', after=40); g.press('U', after=40); t = flat(g)
    check('Grants the ability' in t or 'Same-type' in t or 'moves' in t.split('Charm')[-1], f"Up from the first row: the last one, a charm ({t[-60:]})")
    g.press('B', after=60)
    check(flat(g) == first, "B: the cursor is gone, the first row's description is back")
    g.press('L', after=130); more = 'more' in flat(g)
    g.press('A', after=130); dvs = 'Hid.Power' in flat(g)
    g.press('A', after=130)  # (no EVs page: stats don't read them)
    check(more and dvs and 'nature' in flat(g), "the blue page: DVs, then the stats again")

if want('box'):
    g = run_menu(); stops.take(g, 4, 0); g.frames(60)
    g.wr('wPartyMon1Flags', 1 << 1); g.wr('wRunExtras', [16, 5, USED | 7, 16, 6, USED | 9, 0, 0, 0])
    stops.asm(g, '\tfarcall DropBoxedCharms\n', farcalls=('DropBoxedCharms',))
    check(table(g, 1) == [16, 5, USED | 7] and table(g, 2) == [16, 6, USED] and table(g, 3) == [0, 0, 0],
          f"after the PC: a party Pokemon keeps its second charm, a boxed one drops it and keeps its abilities ({table(g, 1)}, {table(g, 2)})")
    got = {}
    for s in range(1, 9):
        g.wr('wRunStage', s); g.wr('wScriptVar', 0xee)
        stops.asm(g, '\tfarcall MirageSlotOpened\n', farcalls=('MirageSlotOpened',))
        got[s] = g.rd('wScriptVar')
    check(got == {s: int(s in (2, 3)) for s in range(1, 9)}, f"a slot's text comes at stages 2 and 3 ({got})")

print(f'{len(fails)} failed' if fails else 'all passed')
sys.exit(1 if fails else 0)
