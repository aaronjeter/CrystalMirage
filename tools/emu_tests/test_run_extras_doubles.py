"""A Pokemon's extras (engine/battle/extras.asm) in double battles, through test_doubles.py's
runner: each battler slot keeps its own (wSlotExtras), copied with the slot (SlotExtrasCopy).
    python3 test_run_extras_doubles.py ROM.gbc ROM.sym STATE [case ...]
ex_none:      no extras: no foe's Attack falls as the battle starts.
ex_lead:      the first lead's extra Intimidate: both foes' Attack -1.
ex_second:    the second lead's: the same, and its extras are in its slot, not the live ones.
ex_levitate:  the second lead's extra Levitate: a foe's and its ally's Earthquake miss it all
              battle, the other lead is hit.
ex_switch:    a bench Pokemon's extra Intimidate works when it is switched in.
ex_triples:   a triple battle: the third lead's extra Intimidate.
ex_charm2:    the second lead's second charm (the Float Charm: Levitate), as ex_levitate.
ex_faint:     a lead faints to poison: its replacement's extra Intimidate works.
ex_stale:     extras left in RAM by an earlier battle don't reach a battle without any.
ex_plain, ex_ally: the ally check (AllyHasAbility): a lead with Plus hits harder when its
              ally has Minus as an extra ability.
ex_trap_stored, ex_trap_loaded: the slot checks (ForEachSlotAbility) read the extras: a foe
              with Shadow Tag as an extra ability, stored in its slot or loaded, keeps a
              lead from switching out."""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import test_doubles as td

NO = 'NO_ABILITY'
USED = 0x80
SEEN = {}


def extras(*entries):
    """entries: (party index, ability 1, ability 2[, second charm]) by constant name."""
    def f(g):
        g.wr('wRunExtras', [0] * 78)
        for n in range(6):
            at = f'wPartyMon{n + 1}Flags'
            g.wr(at, g.rd(at) & ~0x3e & 0xff)
        for e, (i, a1, a2, *charm) in enumerate(entries, 1):
            at = f'wPartyMon{i + 1}Flags'
            g.wr(at, g.rd(at) | e << 1)
            g.wr(f'wRunExtras+{(e - 1) * 3}', [g.const(a1), g.const(a2), USED | (g.const(charm[0]) if charm else 0)])
    return f


def at_start(name):
    def f(g):
        rd = td.slot_reader(g)
        SEEN[name] = dict(e1=g.rd('wEnemyStatLevels'), e2=rd(td.E2, 'wEnemyStatLevels')[0],
                          live=list(g.rd('wBattleMonExtras', 3)), slots=list(g.rd('wSlotExtras', 18)))
    return f


def falls(recs):
    text = ' '.join(' '.join(r.get('log') or []) for r in recs)
    return len(re.findall(r'Attack\s+fell', text)), text


def start_is(name, e1, e2, live=None, slot=None):
    def f(recs, v):
        s, p = SEEN.get(name), []
        if not s:
            return ['the first menu was never reached']
        if (s['e1'], s['e2']) != (e1, e2):
            p.append(f"the foes' Attack levels at the first menu: {s['e1']}, {s['e2']} (expected {e1}, {e2})")
        if live is not None and s['live'] != [v.g.const(a) for a in live]:
            p.append(f"the live extras: {s['live']}")
        if slot is not None:
            i, want = slot
            got = s['slots'][i * 3:i * 3 + 3]
            if got != [v.g.const(a) for a in want]:
                p.append(f"slot {i}'s stored extras: {got}")
        return p
    return f


def check_levitate(recs, v):
    g, p = v.g, []
    hp = lambda i: (g.rd16(f'wPartyMon{i}HP'), g.rd16(f'wPartyMon{i}MaxHP'))
    if hp(2)[0] != hp(2)[1]:
        p.append(f'the Levitate holder was hurt: {hp(2)}')
    if hp(1)[0] == hp(1)[1]:
        p.append(f'the other lead was never hurt: {hp(1)}')
    return p


def check_switch(recs, v):
    n, text = falls(recs)
    return [] if n == 2 else [f'Attack fell {n} times (expected 2): {text[:400]}']


def poison_lead(g):
    g.wr('wBattleMonStatus', 1 << g.const('PSN'))
    g.wr('wPartyMon1Status', 1 << g.const('PSN'))


def stale(g):
    extras()(g)
    junk = [g.const('ABILITY_INTIMIDATE'), g.const('ABILITY_LEVITATE'), 0]
    g.wr('wBattleMonExtras', junk)
    g.wr('wEnemyMonExtras', junk)
    g.wr('wSlotExtras', junk * 6)


def check_stale(recs, v):
    s = SEEN.get('ex_stale')
    print('ex_stale:', s, flush=True)
    p = start_is('ex_stale', 7, 7, live=(NO, NO, NO))(recs, v)
    if s and any(s['slots'][i * 3:i * 3 + 3] != [0, 0, 0] for i in (0, 1, 3, 4)):  # P1, P2, E1, E2
        p.append(f"the battlers' stored extras: {s['slots']}")
    return p


def first_hit(name, more=None):
    """Keeps the damage of the first turn's hit on E1; more: at least that many times ex_plain's."""
    def f(recs, v):
        t = td.turns(recs, v)
        SEEN[name] = v.hp(recs[t[0][0]], td.E1) - v.hp(recs[t[1][0]], td.E1)
        print(f'{name}: the hit took {SEEN[name]} HP', flush=True)
        if SEEN[name] <= 0:
            return [f'E1 was not hit on turn 1 ({SEEN[name]})']
        if more and not SEEN[name] >= SEEN.get('ex_plain', 1e9) * more:
            return [f"the hit with the ally's Minus: {SEEN[name]}, without: {SEEN.get('ex_plain')}"]
        return []
    return f


def shadow_tag(stored):
    def f(g):
        tag = [0, g.const('ABILITY_SHADOW_TAG'), 0]
        if stored:
            g.wr('wSlotExtras+12', tag)  # E2's
        else:
            g.wr('wEnemyMonExtras', tag)  # E1's, loaded
    return f


def check_trap(recs, v):
    text = ' '.join(' '.join(r.get('log') or []) for r in recs)
    return [] if 'recalled' in text else [f'the switch was not refused: {text[:300]}']


LEADS = [('SNORLAX', 60, None, ['SPLASH', 'EARTHQUAKE']), ('BLISSEY', 60, None, ['SPLASH'])]
FOES = [(10, 'MACHAMP', None, ['SPLASH']), (10, 'GOLEM', None, ['SPLASH'])]
AB = {'SNORLAX': NO, 'BLISSEY': NO, 'MACHAMP': NO, 'GOLEM': NO, 'PERSIAN': NO}
WIN_IT = [('move', 0), ('move', 0)] + [('move', 1), ('move', 0)] * 20

td.CASES.update({
    'ex_none': dict(cls='COOLTRAINERM', party=LEADS, trainer=FOES, abilities=AB, actions=WIN_IT, result=td.WIN,
                    before=extras(), setup=at_start('ex_none'), check=start_is('ex_none', 7, 7)),
    'ex_lead': dict(cls='COOLTRAINERM', party=LEADS, trainer=FOES, abilities=AB, actions=WIN_IT, result=td.WIN,
                    before=extras((0, 'ABILITY_INTIMIDATE', NO)), setup=at_start('ex_lead'),
                    check=start_is('ex_lead', 6, 6, live=('ABILITY_INTIMIDATE', NO, NO))),
    'ex_second': dict(cls='COOLTRAINERM', party=LEADS, trainer=FOES, abilities=AB, actions=WIN_IT, result=td.WIN,
                      before=extras((1, NO, 'ABILITY_INTIMIDATE')), setup=at_start('ex_second'),
                      check=start_is('ex_second', 6, 6, live=(NO, NO, NO), slot=(1, (NO, 'ABILITY_INTIMIDATE', NO)))),
    'ex_levitate': dict(cls='COOLTRAINERM', party=LEADS,
                        trainer=[(10, 'MACHAMP', None, ['SPLASH']), (10, 'GOLEM', None, ['EARTHQUAKE'])],
                        abilities=AB, actions=WIN_IT, result=td.WIN,
                        before=extras((1, 'ABILITY_LEVITATE', NO)), check=check_levitate),
    'ex_switch': dict(cls='COOLTRAINERM', party=LEADS + [('PERSIAN', 60, None, ['SPLASH', 'EARTHQUAKE'])],
                      trainer=FOES, abilities=AB, result=td.WIN,
                      actions=[('switch', 2), ('move', 0)] + [('move', 1), ('move', 0)] * 20,
                      before=extras((2, 'ABILITY_INTIMIDATE', NO)), check=check_switch),
    'ex_triples': dict(cls='COOLTRAINERM', triples=True, party=LEADS + [('PERSIAN', 60, None, ['SPLASH', 'EARTHQUAKE'])],
                       trainer=FOES + [(10, 'MACHAMP', None, ['SPLASH'])], abilities=AB, result=td.WIN,
                       actions=[('move', 0), ('move', 0), ('move', 0)] + [('move', 1), ('move', 0), ('move', 1)] * 20,
                       before=extras((2, 'ABILITY_INTIMIDATE', NO)), setup=at_start('ex_triples'),
                       check=start_is('ex_triples', 6, 6, slot=(2, ('ABILITY_INTIMIDATE', NO, NO)))),
    'ex_charm2': dict(cls='COOLTRAINERM', party=LEADS,
                      trainer=[(10, 'MACHAMP', None, ['SPLASH']), (10, 'GOLEM', None, ['EARTHQUAKE'])],
                      abilities=AB, actions=WIN_IT, result=td.WIN,
                      before=extras((1, NO, NO, 'CHARM_FLOAT')), check=check_levitate),
    'ex_faint': dict(cls='COOLTRAINERM', hp={0: 1},
                     party=[('RATTATA', 60, None, ['SPLASH'])] + LEADS[1:] + [('PERSIAN', 60, None, ['SPLASH', 'EARTHQUAKE'])],
                     trainer=FOES, abilities=dict(AB, RATTATA=NO), result=td.WIN, replace=[2],
                     actions=[('move', 0), ('move', 0)] + [('move', 1), ('move', 0)] * 20,
                     before=extras((2, 'ABILITY_INTIMIDATE', NO)), setup=poison_lead, check=check_switch),
    'ex_stale': dict(cls='COOLTRAINERM', party=LEADS, trainer=FOES, abilities=AB, actions=WIN_IT, result=td.WIN,
                     before=stale, setup=at_start('ex_stale'), check=check_stale),
    'ex_plain': dict(cls='COOLTRAINERM', fixed_damage=True, party=[('SNORLAX', 60, None, ['SURF']), LEADS[1]],
                     trainer=[(60, 'MACHAMP', None, ['SPLASH']), (60, 'MACHAMP', None, ['SPLASH'])],
                     abilities=dict(AB, SNORLAX='ABILITY_PLUS'), result=td.WIN,
                     actions=[('move', 0, 0), ('move', 0)] * 60, before=extras(), check=first_hit('ex_plain')),
    'ex_ally': dict(cls='COOLTRAINERM', fixed_damage=True, party=[('SNORLAX', 60, None, ['SURF']), LEADS[1]],
                    trainer=[(60, 'MACHAMP', None, ['SPLASH']), (60, 'MACHAMP', None, ['SPLASH'])],
                    abilities=dict(AB, SNORLAX='ABILITY_PLUS'), result=td.WIN,
                    actions=[('move', 0, 0), ('move', 0)] * 60,
                    before=extras((1, NO, 'ABILITY_MINUS')), check=first_hit('ex_ally', 1.3)),
    'ex_trap_stored': dict(cls='COOLTRAINERM', party=LEADS + [('PERSIAN', 60, None, ['SPLASH', 'EARTHQUAKE'])],
                           trainer=FOES, abilities=AB, result=td.WIN,
                           actions=[('switch', 2), ('move', 0)] + [('move', 1), ('move', 0)] * 20,
                           before=extras(), setup=shadow_tag(True), check=check_trap),
    'ex_trap_loaded': dict(cls='COOLTRAINERM', party=LEADS + [('PERSIAN', 60, None, ['SPLASH', 'EARTHQUAKE'])],
                           trainer=FOES, abilities=AB, result=td.WIN,
                           actions=[('switch', 2), ('move', 0)] + [('move', 1), ('move', 0)] * 20,
                           before=extras(), setup=shadow_tag(False), check=check_trap),
})

if __name__ == '__main__':
    args = sys.argv[1:]
    names = args[3:] or [n for n in td.CASES if n.startswith('ex_')]
    sys.argv = sys.argv[:4] + names
    td.main()
