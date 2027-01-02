"""Crystal Mirage's starting boons (roguelike-m8.md, part C).

  - a run's start offers none at trial rank 0; later two of those the rank opens, and three with
    the ladder's BOON_CHOICE; Twin Start needs the Champion milestone too;
    the one picked is held and Celebi says so;
  - Twin Start: a second starter, of the three offered; Haggler: a Reroll Token when picked and at each stage;
  - after a won trainer battle a hurt party Pokemon gets 30% of its HP back, with Field Medic 45%, a fainted
    one nothing; without the boon nothing changes;
  - Second Net: a wild stop's second catch uses it up, not its first; without: the first;
  - Pedigree: the map's wild build tier is one higher;
  - Clairvoyance: the node map's info box names an event or the pact at a "?" node; without
    it, "?".

usage: test_run_startboons.py ROM SYM STATE [--shots]
"""
import re
import sys

from harness import H
import test_run_loop as loop
import test_run_stops as stops
from test_run_loop import check

ROM, SYM, STATE = sys.argv[1:4]
SHOTS = '--shots' in sys.argv
NAMES = ['Clairvoyance', 'Field Medic', 'Twin Start', 'Second Net', 'Haggler', 'Pedigree']
(STAGE_5, CHAMPION, CLASSIC_WIN, ENDLESS_1) = (1, 3, 5, 9)  # MILESTONE_*
NODE_EVENT, NODE_PACT = 4, 8
FIRST_START_BOON = 23  # after the 11 spoils boons and 12 pacts
PICK_MIXED = 1 << 5  # wPickFlags
STOP_CAUGHT_ONCE = 1 << 6  # wStopState


def boons(g):
    b = g.rd('wRunBoons', 8)
    v = sum(x << 8 * i for i, x in enumerate(b))
    return {i for i in range(64) if v >> i & 1}


def set_boon(g, boon, on=True):
    at = f'wRunBoons+{boon // 8}'
    v = g.rd(at)
    g.wr(at, v | 1 << boon % 8 if on else v & ~(1 << boon % 8) & 0xff)


def milestones(g, *which):
    v = sum(1 << m for m in which)
    g.wr('wMilestones', [v & 0xff, v >> 8, 0, 0, v & 0xff, v >> 8, 0, 0])  # reached and told


LADDER = re.findall(r'^\ttrial_rank (\w+), +(\d+), "([^"]*)", "([^"]*)", "([^"]*)"(, LATER)?',
                    open(f'{stops.CSE}/game/constants/trial_ranks.asm').read(), re.M)
RANK = {row[0]: i + 1 for i, row in enumerate(LADDER)}


def points_of(rank):
    return sum(int(row[1]) for row in LADDER[:rank])


def set_rank(g, rank, board=0):
    """The trial rank (a number, or its name in the ladder), told already; the board's switches off."""
    rank = RANK.get(rank, rank)
    g.wr('wTrialPoints', points_of(rank))
    g.wr('wTrialRankTold', rank)
    g.wr('wBoardFlags', 1 << 3 | board)  # BOARD_PAST_RUNS_F


def start(g, classic, want=None):
    """Starts a run from Celebi. At the starting boon pick takes boon `want` if it is offered
    (else the first). Returns the boons offered ([] if there was no pick) and the texts seen."""
    mixed = PICK_MIXED
    g.wr('wPickFlags', 0)
    g.run_script('TestScript:\n\twarp HUB_SHORE, 19, 18\n\tend\n')
    g.frames(200)
    g.press('U', hold=3, after=30)
    g.press('A', after=120)
    g.press('A', after=150)  # Start a run
    if classic:
        g.press('D', after=20)
    g.press('A', after=150)
    offers, said = [], ''
    for _ in range(120):
        if loop.where(g) == loop.NODE_MAP:
            break
        t = g.screen_text()
        said += ' '.join(t.split()) + ' | '
        if not offers and g.rd('wPickFlags') & mixed and g.rd('wPickCount'):
            g.frames(60)
            offers = [g.rd(f'wPickIDs+{i}') for i in range(g.rd('wPickCount'))]
            if SHOTS:
                g.shot('/tmp/startboon_pick.png')
            for _ in range(offers.index(want) if want in offers else 0):
                g.press('R', after=30)
            g.press('A', after=120)
        elif 'nickname' in t.lower():
            g.press('B', after=60)
        else:
            g.press('A', after=90)
    g.frames(200)
    return offers, said


def tier(g):
    at = g.sym['wScriptVar'][1]
    stops.asm(g, f'\tfarcall GetWildQualityTier\n\tld [{at}], a\n', farcalls=('GetWildQualityTier',))
    return g.rd('wScriptVar')


def note_catch(g):
    stops.asm(g, '\tfarcall MirageNoteCatch\n', farcalls=('MirageNoteCatch',))
    return stops.stop_state(g)


def info_of(g, node):
    """The node map's info box with the first choice rewritten to node byte `node`."""
    i = g.rd('wRunChoices')
    g.wr(f'wStageNodes+{i}', node)
    g.press('START', after=60)
    g.press('B', after=90)
    g.frames(60)
    return [''.join(r).strip() for r in g.screen_text().split('\n')[15:17]]


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    g.wr('wBadges', [0, 0, 0])
    FIRST = FIRST_START_BOON
    ids = {n: FIRST + i for i, n in enumerate(NAMES)}
    PL = g.sym['wPartyMon2'][1] - g.sym['wPartyMon1'][1]
    hub = 'startboons_hub.state'
    g.save(hub)

    milestones(g, STAGE_5, CHAMPION, CLASSIC_WIN, ENDLESS_1)
    set_rank(g, 0)
    offers, _ = start(g, False)
    check('rank 0: no starting boon is offered, one starter', offers == [] and not boons(g) and g.rd('wPartyCount') == 1,
          (offers, boons(g), g.rd('wPartyCount')))

    g.load(hub)
    milestones(g, STAGE_5)
    set_rank(g, 'START_BOON')
    offers, said = start(g, False)
    check('the first rank: Field Medic and Second Net are offered, the first one held, and Celebi says so',
          set(offers) == {ids['Field Medic'], ids['Second Net']} and boons(g) == {offers[0]}
          and NAMES[offers[0] - FIRST] in said, (offers, boons(g), said[-200:]))

    allowed = {ids[n] for n in ('Field Medic', 'Twin Start', 'Second Net')}
    for i in range(12):  # until Twin Start is among the two drawn
        g.load(hub)
        g.frames(13 * i + 1)
        milestones(g, CHAMPION)
        set_rank(g, 'START_BOON')
        offers, said = start(g, False, ids['Twin Start'])
        if ids['Twin Start'] in offers:
            break
    check('the Champion milestone too: two of three; Twin Start taken: a second starter, the first one noted',
          len(set(offers)) == 2 and set(offers) <= allowed and boons(g) == {ids['Twin Start']}
          and g.rd('wPartyCount') == 2 and g.rd('wRunStarters')
          and len({g.rd(f'wPartySpecies+{i}') for i in range(2)}) == 2,
          (offers, boons(g), g.rd('wPartyCount'), g.rd('wRunStarters')))

    for i in range(20):
        g.load(hub)
        g.frames(13 * i + 1)
        milestones(g, CHAMPION)
        set_rank(g, 'BOON_CHOICE')
        offers, said = start(g, False, ids['Haggler'])
        if ids['Haggler'] in offers:
            break
    tokens = 1 + 1  # START_TOKEN's and Haggler's first
    check('a later rank: three boons to choose from, no Pedigree yet; Haggler taken, with its first Reroll Token',
          len(set(offers)) == 3 and ids['Pedigree'] not in offers and boons(g) == {ids['Haggler']} and g.rd('wRerollTokens') == tokens,
          (offers, boons(g), g.rd('wRerollTokens')))
    loop.to_menu(g)
    loop.lone(g)
    stops.take(g, loop.NODE_BOSS)
    loop.boss_fight(g)
    check('Haggler: one more as stage 2 starts', g.rd('wRunStage') == 2 and g.rd('wRerollTokens') == tokens + 1,
          (g.rd('wRunStage'), g.rd('wRerollTokens')))

    # the effects, each with the boon's bit set by hand
    g.load(hub)
    milestones(g)
    start(g, False)
    loop.to_menu(g)
    menu = 'startboons_menu.state'
    g.save(menu)

    got = {}
    for on in (False, True):
        g.load(menu)
        set_boon(g, ids['Field Medic'], on)
        stops.take(g, stops.NODE_TRAINER)
        stops.give(g, 2)
        g.wr(f'wPartyMon1HP+{PL}', [0, 1])  # the second: hurt
        g.wr(f'wPartyMon1HP+{2 * PL}', [0, 0])  # the third: fainted
        m = g.rd(f'wPartyMon1MaxHP+{PL}', 2)
        mx = m[0] << 8 | m[1]
        g.wr('hLastTalked', 1)
        stops.farsjump(g, 'MirageStopTrainer1Script')
        for _ in range(8):
            if g.in_battle():
                break
            g.press('A', after=60)
        stops.fight(g, win=True)
        for _ in range(40):
            if not g.in_battle():
                break
            g.press('A', after=40)
        g.frames(60)
        hp = [g.rd(f'wPartyMon1HP+{i * PL}', 2) for i in (1, 2)]
        got[on] = ([h[0] << 8 | h[1] for h in hp], mx, g.rd('wBattleResult') & 0xf)
    (off_hp, off_mx, r0), (on_hp, on_mx, r1) = got[False], got[True]
    want = [1 + max(1, m * p // 100) for m, p in ((off_mx, 30), (on_mx, 45))]
    check('a won trainer battle: the hurt Pokemon has 30% more, 45% with Field Medic, the fainted one nothing',
          r0 == 0 and r1 == 0 and off_hp == [want[0], 0] and on_hp == [want[1], 0], (got, want))

    states = {}
    for on in (False, True):
        for wait in (0, 7, 20, 41):  # until no spawn has met the player on arrival
            g.load(menu)
            g.frames(wait)
            set_boon(g, ids['Second Net'], on)
            stops.take(g, stops.NODE_WILD)
            if not g.rd('wScriptRunning'):
                break
        stops.hold_spawns(g)
        states[on] = (note_catch(g), note_catch(g))
    CAUGHT, ONCE = stops.STOP_CAUGHT, STOP_CAUGHT_ONCE
    check('Second Net: the first catch leaves the stop open, the second closes it; without it the first does',
          states[False][0] & CAUGHT and not states[True][0] & CAUGHT and states[True][0] & ONCE
          and states[True][1] & CAUGHT, states)
    t0 = tier(g)
    set_boon(g, ids['Pedigree'])
    t1 = tier(g)
    check("Pedigree: the stop's wild build tier is one higher", t1 == t0 + 1, (t0, t1))

    seen = {}
    for on in (False, True):
        g.load(menu)
        set_boon(g, ids['Clairvoyance'], on)
        seen[on] = [info_of(g, NODE_EVENT << 4 | k) for k in range(5)] + [info_of(g, NODE_PACT << 4)]
        if SHOTS and on:
            info_of(g, NODE_EVENT << 4 | 2)
            g.shot('/tmp/clairvoyance_gamble.png')
            info_of(g, NODE_PACT << 4)
            g.shot('/tmp/clairvoyance_pact.png')
    names = ['Move tutor', 'Egg', 'Gamble', 'Mew  test', 'Rest spot', 'Pact']  # ('s is one tile)
    check('Clairvoyance: the info box names each event and the pact (the levels after the name); without it "?"',
          [t[0].split('Lv')[0].strip() for t in seen[True]] == names
          and all(t[0].split('Lv')[0].strip() == '?' for t in seen[False])
          and all('Lv' in t[0] for t in seen[True]), (seen[True], [t[0] for t in seen[False]]))

    good = sum(bool(ok) for _, ok in loop.RESULTS)
    print(f'{good}/{len(loop.RESULTS)} passed')
    sys.exit(0 if good == len(loop.RESULTS) else 1)


if __name__ == '__main__':
    main()
