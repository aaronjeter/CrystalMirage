"""Crystal Mirage's picks (M5, roguelike-m5.md), session 1.

Checks that:
  - Celebi offers 3 starters from MirageStarters four times, each time of 3 different first
    types, none offered twice, none of a type chosen before; the four chosen join; the same
    three for the same seed; the one chosen joins at the stage 1 level;
  - an item node's stand-in opens a pick of 3 different items from its theme's pool for
    the stage band (Recovery, Power, Utility), the same three every time; the chosen
    item goes in the Pack and the stand-in goes away;
  - a won trainer stop offers a Recovery item, the stage boss type's booster item and a
    Utility item; the chosen one goes in the Pack;
  - (session 2) an Evolution node offers only items a party Pokemon can use (or the
    Everstone), the rest from Utility; a Moves node offers learnable moves on the moves
    view and teaches the chosen one at once; a Trickster's cache node offers run-only
    items, a Reroll Token being counted, not packed; Select with a Reroll Token redraws
    once; a Skip Ticket skips a node; the Mystery and Gorgeous Boxes open into items.

usage: test_run_picks.py ROM SYM STATE   (STATE: an overworld state, as boot.py makes)
"""
import re
import sys

from harness import H
import test_run_loop as loop
import test_run_stops as stops
from test_run_stops import asm, check, rom_at, rom_word, word_at, RAW, take, shown, fight, farsjump

ROM, SYM, STATE = sys.argv[1:4]
NODE_TRAINER, NODE_ITEM, NODE_EVENT = 2, 3, 4
THEME_RECOVERY, THEME_EVOLUTION, THEME_POWER, THEME_UTILITY, THEME_MOVES, THEME_TRICKSTER = 0, 1, 2, 3, 4, 7
POOL_OF_THEME = {THEME_RECOVERY: 0, THEME_POWER: 1, THEME_UTILITY: 2}
POOL_EVOLUTION, POOL_TRICKSTER = 3, 4


def starters(g):
    """Each starter as a run gives it (evolved to fit the stage 1 level): its species index
    and the first type of its table entry. Runs a script: call it on the overworld."""
    d = rom_at(g, 'MirageStarters', 3 * 24)
    stops.asm(g, '\tld c, 0\n.entry\n\tpush bc\n\tld a, c\n\tfarcall MirageStarterEvolvedID\n\tpop bc\n'
                 '\tld hl, wBoonsList\n\tld b, 0\n\tadd hl, bc\n\tld [hl], a\n\tinc c\n\tld a, c\n\tcp 24\n\tjr nz, .entry\n',
              farcalls=('MirageStarterEvolvedID',), labels=('wBoonsList',))
    given = [to_index(g, 'mon', g.rd(f'wBoonsList+{i}')) for i in range(24)]
    return {given[i]: d[i * 3 + 2] for i in range(24)}


def pool_items(g, pool, band):
    b = g.sym['MirageItemPools'][0]
    p = rom_word(g, 'MirageItemPools', (pool * 3 + band) * 2)
    n = RAW[b * 0x4000 + p - 0x4000]
    return {word_at(g, b, p + 1 + 2 * i) for i in range(n)}


def boosters(g):
    out, off = {}, 0
    while True:
        t = rom_at(g, 'MirageBoosterItems', 1, off)[0]
        if t == 0xff:
            return out
        out[t] = rom_word(g, 'MirageBoosterItems', off + 1)
        off += 3


def to_index(g, kind, i):
    t = {'mon': 'wPokemonIndexTableEntries', 'item': 'wItemIndexTableEntries',
         'move': 'wMoveIndexTableEntries'}[kind]
    d = g.rd(f'{t}+{(i - 1) * 2}', 2)
    return d[0] | d[1] << 8


def indexes(g, kind):
    """The pick screen's options as 16-bit indexes (kind 'mon' or 'item')."""
    return [to_index(g, kind, i) for i in g.rd('wPickIDs', g.rd('wPickCount'))]


def pick_shown(g):
    t = g.screen_text()
    return 'Choose' in t or '▲' in t


def choose(g, right=0):
    for _ in range(right):
        g.press('R', hold=2, after=30)
    g.press('A', hold=2, after=40)
    g.press('A', hold=2, after=120)  # Is this OK? Yes


POCKETS = ('wNumBalls', 'wNumBerries', 'wNumHeldItems', 'wNumItems', 'wNumMedicine', 'wNumTrainingItems',
           'wNumTreasures')


def pack_count(g):
    """The items in the Pack's pockets but the key items', quantities added (read from RAM: a
    script may be running)."""
    total = 0
    for p in POCKETS:
        n = g.rd(p)
        total += sum(g.rd(f'{p}+1', 2 * n)[1::2]) if n else 0
    return total


def has_item(g, idx):
    """Whether the Pack holds the item. Only with no script running (asm)."""
    asm(g, f'\tld hl, {idx}\n\tcall GetItemIDFromIndex\n\tld [wCurItem], a\n\tld hl, wNumItems\n'
           '\tcall CheckItem\n\tld a, 0\n\tjr nc, .no\n\tinc a\n.no\n\tld [wStringBuffer5], a\n',
        calls=('GetItemIDFromIndex', 'CheckItem'), labels=('wCurItem', 'wNumItems', 'wStringBuffer5'))
    return g.rd('wStringBuffer5') == 1


def start_to_pick(g):
    g.run_script('TestScript:\n\twarp HUB_SHORE, 10, 7\n\tend\n')
    g.frames(200)
    g.press('U', hold=3, after=30)
    g.press('A', after=120)
    g.press('A', after=150)  # Start a run
    g.press('D', after=20)   # classic
    g.press('A', after=150)
    for _ in range(25):
        if pick_shown(g) and g.rd('wPickCount'):  # (Celebi's text says "Choose" too)
            break
        g.press('A', after=90)
    g.frames(60)


def item_node(g, theme):
    """From the node menu: an item node of the theme, whose pick opens on the node map."""
    take(g, NODE_ITEM, theme)
    for _ in range(40):
        if pick_shown(g):
            break
        g.frames(15)
    g.frames(30)


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)

    # the starter
    table = starters(g)
    start_to_pick(g)
    offers, chosen = [], []
    for r in range(4):
        for _ in range(30):  # the last one received, no nickname, the next pick
            if pick_shown(g) and g.rd('wPartyCount') == r and indexes(g, 'mon') not in offers:
                break
            g.press('B', after=60)
        g.frames(60)
        offers.append(indexes(g, 'mon'))
        choose(g, 1)
        chosen.append(offers[-1][1] if len(offers[-1]) > 1 else None)
    types = [[table.get(s) for s in o] for o in offers]
    check('Celebi offers 3 starters from the table (as a run gives them: evolved to fit), of 3 different types, four times',
          all(len(o) == 3 and None not in t and len(set(t)) == 3 for o, t in zip(offers, types)), (offers, types))
    check('no starter is offered twice, and none of a type chosen before',
          len({s for o in offers for s in o}) == 12
          and all(table.get(chosen[k]) not in types[r] for r in range(4) for k in range(r)), (offers, types, chosen))
    for _ in range(80):
        if loop.where(g) == stops.NODE_MAP:
            break
        g.press('B', after=60)
    loop.to_menu(g)
    party = [to_index(g, 'mon', s) for s in g.rd('wPartySpecies', 4)]
    check('the four chosen join at the stage 1 level',
          g.rd('wPartyCount') == 4 and party == chosen
          and all(g.rd(f'wPartyMon{i}Level') == loop.START_LEVEL for i in range(1, 5)), (g.rd('wPartyCount'), party, chosen))
    loop.lone(g)
    menu = 'picks_menu.state'
    g.save(menu)
    # item nodes
    band = stops.stage_row(g, 1)[8]
    for theme, name in ((THEME_RECOVERY, 'Recovery'), (THEME_POWER, 'Power'), (THEME_UTILITY, 'Utility')):
        g.load(menu)
        item_node(g, theme)
        offer = indexes(g, 'item')
        ok_pool = pool_items(g, POOL_OF_THEME[theme], band)
        check(f'a {name} node offers 3 different items from its pool',
              len(offer) == 3 and len(set(offer)) == 3 and set(offer) <= ok_pool, offer)
        before = pack_count(g)
        choose(g, 2)
        loop.to_menu(g, limit=40)
        g.frames(60)
        check(f'the {name} item chosen is in the Pack; back at the node menu, the next column',
              pack_count(g) == before + 1 and loop.where(g) == stops.NODE_MAP and loop.at_menu(g)
              and loop.choices(g)[0] == loop.expected_choices(g), (offer[2], loop.where(g)))
        if theme == THEME_RECOVERY:
            # at a stop (no script running), the first starter alone: the second pick again
            g.load(menu)
            at_stop(g, NODE_EVENT, 0)
            g.wr('wScriptVar', 1)
            b, a = g.sym['MirageOfferStarters']
            g.run_script(f'TestScript:\n\tcallasm .code\n\tend\n.code\n\trst $08\n\tdb {b}\n\tdw {a}\n\tret\n')
            for _ in range(40):
                if pick_shown(g):
                    break
                g.frames(15)
            again = indexes(g, 'mon')
            check('the same seed and first choice offer the same three at the second pick', again == offers[1],
                  (again, offers[1]))
            g.load(menu)
            item_node(g, theme)
            check('the same node offers the same three again', indexes(g, 'item') == offer)

    # a won trainer stop
    g.load(menu)
    take(g, NODE_TRAINER)
    g.wr('hLastTalked', 1)
    farsjump(g, 'MirageStopTrainer1Script')
    for _ in range(6):
        if g.in_battle():
            break
        g.press('A', after=60)
    fight(g, win=True)  # its A presses take the pick's first item
    offer = indexes(g, 'item')
    btype = g.rd('wRunBossTypes', 8)[0]
    boost = boosters(g).get(btype)
    rec, util = pool_items(g, 0, band), pool_items(g, 2, band)
    check('a won trainer stop offers Recovery, the boss type\'s booster, Utility',
          len(offer) == 3 and offer[0] in rec and offer[2] in util
          and (offer[1] == boost if boost else offer[1] in util), (offer, btype, boost))
    check('the trainer stop\'s item chosen is in the Pack', offer and has_item(g, offer[0]), offer[:1])

    session2(g, menu, band)

    passed = sum(ok for _, ok in stops.RESULTS)
    print(f'{passed}/{len(stops.RESULTS)} passed')
    sys.exit(0 if passed == len(stops.RESULTS) else 1)


def indexes_of_party(g):
    return to_index(g, 'mon', g.rd('wPartySpecies'))


def species_index(name):
    for line in open(f'{stops.CSE}/constants/pokemon_constants.asm'):
        m = re.match(r'\s*const (\w+)\s*; ([0-9A-F]+)', line)
        if m and m.group(1) == name:
            return int(m.group(2), 16)
    raise KeyError(name)


def pool_list(g, pool, band):
    b = g.sym['MirageItemPools'][0]
    p = rom_word(g, 'MirageItemPools', (pool * 3 + band) * 2)
    n = RAW[b * 0x4000 + p - 0x4000]
    return [word_at(g, b, p + 1 + 2 * i) for i in range(n)]


def set_starter(g, species_index):
    asm(g, f'\tld hl, {species_index}\n\tcall GetPokemonIDFromIndex\n\tld [wPartySpecies], a\n'
           '\tld [wPartyMon1Species], a\n', calls=('GetPokemonIDFromIndex',),
        labels=('wPartySpecies', 'wPartyMon1Species'))


def at_stop(g, kind, theme):
    take(g, kind, theme)
    g.frames(60)


def menu_after(g, menu, setup=None):
    """From the menu state, the node menu's next column by way of an event stop, where
    setup(g) runs (asm needs a moment with no script running; the node menu never has one)."""
    g.load(menu)
    at_stop(g, NODE_EVENT, 0)
    out = setup(g) if setup else None
    loop.leave_stop(g)
    loop.to_menu(g)
    return out


def evo_usable(g, item_idx):
    asm(g, f'\tld de, {item_idx}\n\tfarcall Mirage_PartyCanEvolveWith\n\tld a, 0\n\tjr nc, .no\n\tinc a\n'
           '.no\n\tld [wStringBuffer5], a\n', farcalls=('Mirage_PartyCanEvolveWith',),
        labels=('wStringBuffer5',))
    return g.rd('wStringBuffer5') == 1


def session2(g, menu, band):
    evo_pool = pool_items(g, POOL_EVOLUTION, band)
    util = pool_items(g, 2, band)
    everstone = pool_list(g, POOL_EVOLUTION, 0)[-1]  # the Early list ends with the Everstone
    eevee, charmander = species_index('EEVEE'), species_index('CHARMANDER')

    # Evolution: Charmander has no item evolution: only the Everstone, then Utility
    for sp, name in ((charmander, 'Charmander'), (eevee, 'Eevee')):
        def setup(g):
            set_starter(g, sp)
            return {i for i in evo_pool if i != everstone and evo_usable(g, i)}
        usable = menu_after(g, menu, setup)
        item_node(g, THEME_EVOLUTION)
        offer = indexes(g, 'item')
        bad = [i for i in offer if i not in usable | {everstone} | util]
        stones = [i for i in offer if i in usable]
        check(f'an Evolution node with {name}: only usable items or the Everstone, the rest Utility',
              len(offer) == 3 and not bad and bool(stones if name == 'Eevee' else not usable),
              (offer, sorted(usable)))

    # Moves: learnable moves, taught at once
    g.load(menu)
    g.wr('wPartyMon1Moves+3', 0)
    item_node(g, THEME_MOVES)
    mode = g.rd('wPickMode')
    moves = [to_index(g, 'move', i) for i in g.rd('wPickIDs', g.rd('wPickCount'))]
    mid = g.rd('wPickIDs')
    choose(g, 0)
    for _ in range(30):
        if mid in g.rd('wPartyMon1Moves', 4) and loop.at_menu(g):
            break
        g.press('A', after=60)
    check('a Moves node shows moves and teaches the chosen one at once',
          mode == 2 and len(moves) >= 1 and mid in g.rd('wPartyMon1Moves', 4),
          (mode, moves, mid, g.rd('wPartyMon1Moves', 4)))

    # in a run any Pokemon learns a pick's move: a Magikarp, which no TM is for
    menu_after(g, menu, lambda g: set_starter(g, species_index('MAGIKARP')))
    g.wr('wPartyMon1Moves+3', 0)
    item_node(g, THEME_MOVES)
    mode, count, mid = g.rd('wPickMode'), g.rd('wPickCount'), g.rd('wPickIDs')
    choose(g, 0)
    for _ in range(30):
        if mid in g.rd('wPartyMon1Moves', 4) and loop.at_menu(g):
            break
        g.press('A', after=60)
    check('a Pokemon that the move has no TM for is offered three moves and learns the chosen one',
          mode == 2 and count == 3 and mid in g.rd('wPartyMon1Moves', 4) and not g.rd('wRunTeachAny'),
          (mode, count, mid, g.rd('wPartyMon1Moves', 4), g.rd('wRunTeachAny')))

    # a move the party already knows isn't offered (the party menu can't be left without teaching)
    menu_after(g, menu)
    item_node(g, THEME_MOVES)
    before = [to_index(g, 'move', i) for i in g.rd('wPickIDs', g.rd('wPickCount'))]
    menu_after(g, menu, lambda g: asm(g, ''.join(
        f'\tld hl, {m}\n\tcall GetMoveIDFromIndex\n\tld [wPartyMon1Moves + {k}], a\n' for k, m in enumerate(before)),
        calls=('GetMoveIDFromIndex',), labels=('wPartyMon1Moves',)))
    item_node(g, THEME_MOVES)
    after = [to_index(g, 'move', i) for i in g.rd('wPickIDs', g.rd('wPickCount'))] if g.rd('wPickMode') == 2 else []
    check('moves the lone party Pokemon already knows aren\'t offered', before and not set(before) & set(after), (before, after))

    # the Trickster's cache: run-only items; a Reroll Token is counted
    g.load(menu)
    item_node(g, THEME_TRICKSTER)
    offer = indexes(g, 'item')
    trick = pool_items(g, POOL_TRICKSTER, band)
    token = pool_list(g, POOL_TRICKSTER, 0)[0]  # the list starts with the Reroll Token
    check('a Trickster\'s cache node offers its run-only items', len(offer) == 3 and set(offer) <= trick, offer)
    if token in offer:
        before = pack_count(g)
        choose(g, offer.index(token))
        loop.to_menu(g, limit=40)
        check('a Reroll Token picked is counted, not packed',
              g.rd('wRerollTokens') == 1 and pack_count(g) == before, g.rd('wRerollTokens'))

    # Select with a Reroll Token redraws once
    g.load(menu)
    g.wr('wRerollTokens', 1)
    item_node(g, THEME_RECOVERY)
    first = indexes(g, 'item')
    hint = 'Reroll' in g.screen_text()
    g.press('SEL', hold=2, after=60)
    for _ in range(40):
        g.frames(15)
        if pick_shown(g) and indexes(g, 'item') != first:
            break
    second = indexes(g, 'item')
    hint2 = 'Reroll' in g.screen_text()
    check('Select with a Reroll Token redraws the offers once (the token used, no hint after)',
          hint and not hint2 and second != first and g.rd('wRerollTokens') == 0 and any(g.rd('wRunRerolls', 2)),
          (first, second, hint, hint2, g.rd('wRerollTokens')))

    # a Skip Ticket skips the node chosen
    g.load(menu)
    g.wr('wSkipTickets', 1)
    i = g.rd('wRunChoices')
    g.wr(f'wStageNodes+{i}', NODE_ITEM << 4)
    g.press('SEL', after=60)
    t = ' '.join(g.screen_text().split())
    g.press('A', after=120)  # Yes
    loop.to_menu(g)
    check('a Skip Ticket skips the node: used, still on the node map, the next column offered',
          'Skip' in t and g.rd('wSkipTickets') == 0 and g.rd('wMapNumber') == stops.NODE_MAP
          and loop.at_menu(g) and loop.choices(g)[0] == loop.expected_choices(g),
          (t[-40:], g.rd('wSkipTickets'), g.rd('wMapNumber')))

    # the boxes
    g.load(menu)
    at_stop(g, NODE_EVENT, 0)
    nxt = set().union(*(pool_items(g, p, min(band + 1, 2)) for p in range(3)))
    asm(g, '\tld c, 0\n\tfarcall MirageOpenBox\n', farcalls=('MirageOpenBox',))
    got = g.rd('wPickCount')
    idx = rd_drawn(g)
    check('a Mystery Box opens into an item from the next band, packed',
          got == 1 and idx in nxt and has_item(g, idx), (got, idx))
    rare = set()
    for p in range(3):
        lst = pool_list(g, p, band)
        rare |= {x for x in lst if lst.count(x) == 1}
    asm(g, '\tld c, 1\n\tfarcall MirageOpenBox\n', farcalls=('MirageOpenBox',))
    idx = rd_drawn(g)
    check('a Gorgeous Box opens into a rare item of the band, packed',
          g.rd('wPickCount') == 1 and idx in rare and has_item(g, idx), idx)


def rd_drawn(g):
    d = g.rd('wStringBuffer2', 2)
    return d[0] | d[1] << 8


if __name__ == '__main__':
    main()
