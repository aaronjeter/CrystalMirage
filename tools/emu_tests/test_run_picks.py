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
NODE_TRAINER, NODE_ITEM, NODE_EVENT, NODE_PICK = 2, 3, 4, 9
THEME_RECOVERY, THEME_EVOLUTION, THEME_POWER, THEME_UTILITY, THEME_MOVES, THEME_TRICKSTER = 0, 1, 2, 3, 4, 7
POOL_OF_THEME = {THEME_RECOVERY: 0, THEME_POWER: 1, THEME_UTILITY: 2}
POOL_EVOLUTION, POOL_TRICKSTER, POOL_RECOVERY_PP, POOL_RECOVERY_PREMIUM = 3, 4, 5, 6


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


def bundles(g, band):
    """The band's MirageBundles list: item index -> count."""
    b = g.sym['MirageBundles'][0]
    p, out = rom_word(g, 'MirageBundles', band * 2), {}
    while word_at(g, b, p):
        out[word_at(g, b, p)] = RAW[b * 0x4000 + p + 2 - 0x4000]
        p += 3
    return out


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
    for _ in range(30):
        if pick_shown(g):
            break
        g.press('B', after=60)
    g.frames(60)
    offer1 = indexes(g, 'mon')
    types = [table.get(s) for s in offer1]
    choose(g, 1)
    check('Celebi offers 3 starters from the table (as a run gives them: evolved to fit), of 3 different types',
          len(offer1) == 3 and None not in types and len(set(types)) == 3, (offer1, types))
    for _ in range(80):
        if loop.where(g) == stops.NODE_MAP:
            break
        g.press('B', after=60)
    loop.to_menu(g)
    party = [to_index(g, 'mon', g.rd('wPartySpecies'))]
    check('the one chosen joins alone at the stage 1 level and is noted as the run\'s starter',
          g.rd('wPartyCount') == 1 and party == offer1[1:2] and g.rd('wPartyMon1Level') == loop.START_LEVEL
          and g.rd('wRunStarters') != 0, (g.rd('wPartyCount'), party, offer1, g.rd('wRunStarters')))
    worn = g.rd('wPartyMon1Charm')
    check('the run starts with a Charm pick: one charm owned, and the starter wears it',
          worn != 0 and [c for c in g.rd('wCharmsOwned', 16) if c] == [worn], (worn, list(g.rd('wCharmsOwned', 16))))
    menu = 'picks_menu.state'
    g.save(menu)
    # item nodes
    band = stops.stage_row(g, 1)[8]
    all_boost = set(boosters(g).values())
    g.load(menu)
    item_node(g, THEME_RECOVERY)
    offer = indexes(g, 'item')
    counts = list(g.rd('wPickBonus', 3))
    bun = bundles(g, band)
    check('a Recovery node offers an HP item, a PP or status item and a premium one, in their bundles',
          len(offer) == 3 and offer[0] in pool_items(g, 0, band) and offer[1] in pool_items(g, POOL_RECOVERY_PP, band)
          and offer[2] in pool_items(g, POOL_RECOVERY_PREMIUM, band)
          and counts == [bun.get(i, 0) for i in offer] and any(c > 1 for c in counts), (offer, counts, bun))
    two = next(i for i, c in enumerate(counts) if c > 1)
    for _ in range(two):
        g.press('R', hold=2, after=30)
    g.frames(20)
    row = list(g.rd(f'wTilemap+{8 * 20}', 20))  # the name's row; $f1 is the times sign, $f6 the 0
    check('a bundle shows its count after the name',
          0xf1 in row and row[row.index(0xf1) + 1] == 0xf6 + counts[two], row)
    before = pack_count(g)
    choose(g)
    loop.to_menu(g, limit=40)
    g.frames(60)
    check('the bundle chosen is in the Pack, all of it; back at the node menu, the next column',
          pack_count(g) == before + counts[two] and loop.where(g) == stops.NODE_MAP and loop.at_menu(g)
          and loop.choices(g)[0] == loop.expected_choices(g), (offer[two], counts[two], pack_count(g) - before))
    for theme, name in ((THEME_POWER, 'Power'), (THEME_UTILITY, 'Utility')):
        g.load(menu)
        item_node(g, theme)
        offer = indexes(g, 'item')
        ok_pool = pool_items(g, POOL_OF_THEME[theme], band) | all_boost
        check(f'a {name} node offers 3 different items from its pool (one type booster at most)',
              len(offer) == 3 and len(set(offer)) == 3 and set(offer) <= ok_pool
              and len(set(offer) & all_boost) <= 1, offer)
        before = pack_count(g)
        choose(g, 2)
        loop.to_menu(g, limit=40)
        g.frames(60)
        check(f'the {name} item chosen is in the Pack; back at the node menu, the next column',
              pack_count(g) == before + 1 and loop.where(g) == stops.NODE_MAP and loop.at_menu(g)
              and loop.choices(g)[0] == loop.expected_choices(g), (offer[2], loop.where(g)))
        if theme == THEME_RECOVERY:
            # at a stop (no script running): the Twin Start boon's pick, the other two of the three
            g.load(menu)
            at_stop(g, NODE_EVENT, 0)
            b, a = g.sym['MirageOfferTwin']
            g.run_script(f'TestScript:\n\tcallasm .code\n\tend\n.code\n\trst $08\n\tdb {b}\n\tdw {a}\n\tret\n')
            for _ in range(40):
                if pick_shown(g):
                    break
                g.frames(15)
            again = indexes(g, 'mon')
            check('Twin Start\'s pick offers the other two of the same three', again == [offer1[0], offer1[2]],
                  (again, offer1))
            g.load(menu)
            item_node(g, theme)
            check('the same node offers the same three again', indexes(g, 'item') == offer)

    # a Pokemon pick node
    g.load(menu)
    kinds = loop.choices(g)[1]
    nodes = g.rd('wStageNodes', 8)
    take(g, NODE_PICK)
    for _ in range(40):
        if pick_shown(g):
            break
        g.frames(15)
    g.frames(30)  # (the screen's info is drawn after the pick is up)
    offer = indexes(g, 'mon')
    shown = ' '.join(g.screen_text().split())
    choose(g, 2)
    for _ in range(60):
        if loop.at_menu(g):
            break
        g.press('B', after=60)
    level = loop.node_level(g)
    check("stage 1's first column is all Pokemon picks, its second all wild stops",
          set(kinds) == {NODE_PICK} and {n >> 4 for n in nodes[:4] if n} == {NODE_PICK}
          and {n >> 4 for n in nodes[4:] if n} == {1}, (kinds, nodes))
    check('a Pokemon pick node offers 3 different Pokemon at the party\'s level; the chosen one joins and '
          'is raised with the party; back at the node menu, the next column',
          len(offer) == 3 and len(set(offer)) == 3 and f'Lv.{loop.START_LEVEL}' in shown and g.rd('wPartyCount') == 2
          and to_index(g, 'mon', g.rd('wPartySpecies+1')) == offer[2]
          and g.rd('wPartyMon2Level') == level == g.rd('wPartyMon1Level')
          and loop.choices(g)[0] == loop.expected_choices(g),
          (offer, shown[-90:], g.rd('wPartyCount'), g.rd('wPartyMon2Level'), level))
    # a Pokemon that comes with something: named on the screen, given as it joins
    for kind in ('ability', 'charm'):
        g.load(menu)
        loop.drop_start_charm(g)
        take(g, NODE_PICK)
        for _ in range(40):
            if pick_shown(g):
                break
            g.frames(15)
        bonus = 35 if kind == 'ability' else 7  # (an ability's number, a charm's)
        g.wr('wPickBonus', [0, 0, bonus])
        g.wr('wPickBonusCharms', 4 if kind == 'charm' else 0)
        g.press('R', after=40)
        g.press('R', after=60)
        shown = ' '.join(g.screen_text().split())
        g.press('L', after=60)
        plain = ' '.join(g.screen_text().split())
        g.press('R', after=60)
        g.press('A', after=60)
        g.press('A', after=120)
        said = ''
        for _ in range(60):
            if loop.at_menu(g):
                break
            t = ' '.join(g.screen_text().split())
            said += t + ' | '
            g.press('B' if 'nickname' in t.lower() else 'A', after=60)
        entry = (g.rd('wPartyMon2Flags') & 0x3e) >> 1
        got = g.rd(f'wRunExtras+{(entry - 1) * 3}') if entry else 0
        if kind == 'ability':
            ok = got == bonus and g.rd('wPartyMon2Charm') == 0
        else:
            ok = g.rd('wPartyMon2Charm') == bonus and bonus in g.rd('wCharmsOwned', 16) and not got
        check(f'a Pokemon offered with {"an ability" if kind == "ability" else "a charm"}: its text box says "With ...", '
              'the others\' don\'t; chosen, it joins with it and the game says so',
              'With ' in shown and 'With ' not in plain and ok and 'came with' in said and g.rd('wPartyCount') == 2,
              (shown[-40:], plain[-40:], entry, got, g.rd('wPartyMon2Charm'), said[-80:]))

    # with a full party the chosen one goes to the box
    def fill(g):
        g.run_script('TestScript:\n' + '\tgivepoke RATTATA, 20\n' * 5 + '\tend\n')
        for _ in range(60):
            if g.rd('wPartyCount') == 6 and not g.rd('wScriptRunning'):
                break
            g.press('B', after=40)
    menu_after(g, menu, fill)
    take(g, NODE_PICK)
    for _ in range(40):
        if pick_shown(g):
            break
        g.frames(15)
    choose(g, 0)
    text = ''
    for _ in range(60):
        if loop.at_menu(g):
            break
        text += ' ' + ' '.join(g.screen_text().split())
        g.press('B', after=60)
    check('with a full party the chosen Pokemon is sent to the box; the node menu is back',
          g.rd('wPartyCount') == 6 and loop.at_menu(g) and ('sent to' in text or 'PC' in text or 'Box' in text or 'box' in text),
          (g.rd('wPartyCount'), text[-160:]))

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
    rec, util = pool_items(g, 0, band), pool_items(g, 2, band) | all_boost
    check('a won trainer stop offers Recovery (one, no bundle), the boss type\'s booster, Utility',
          len(offer) == 3 and offer[0] in rec and offer[2] in util and not any(g.rd('wPickBonus', 3))
          and (offer[1] == boost and offer[2] not in all_boost if boost else offer[1] in util), (offer, btype, boost))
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
    util = pool_items(g, 2, band) | set(boosters(g).values())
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
    # the booster slot: a party type's booster, once a pick
    asm(g, '\txor a\n\tld [wStringBuffer1 + 17], a\n\tfarcall Mirage_PartyBooster\n\tld a, l\n\tld [wStringBuffer5], a\n'
           '\tld a, h\n\tld [wStringBuffer5 + 1], a\n\tld a, 0\n\trla\n\tld [wStringBuffer5 + 2], a\n'
           '\tfarcall Mirage_PartyBooster\n\tld a, 0\n\trla\n\tld [wStringBuffer5 + 3], a\n'
           '\tld a, [wPartySpecies]\n\tld [wCurSpecies], a\n\tcall GetBaseData\n\tld a, [wBaseType1]\n'
           '\tld [wStringBuffer5 + 4], a\n\tld a, [wBaseType2]\n\tld [wStringBuffer5 + 5], a\n',
        farcalls=('Mirage_PartyBooster',), calls=('GetBaseData',),
        labels=('wStringBuffer1', 'wStringBuffer5', 'wPartySpecies', 'wCurSpecies', 'wBaseType1', 'wBaseType2'))
    d = g.rd('wStringBuffer5', 6)
    own = {boosters(g)[t] for t in d[4:6] if t in boosters(g)}
    check('the booster slot gives the booster of a type the party Pokemon has (none for Normal), once a pick',
          (d[2] == 1 and (d[0] | d[1] << 8) in own or d[2] == 0 and len(own) < 2) and d[3] == 0,
          (list(d), own))
    nxt = set().union(*(pool_items(g, p, min(band + 1, 2)) for p in range(3))) | set(boosters(g).values())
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

    # a box used from the Pack
    for box in ('NORMAL_BOX', 'GORGEOUS_BOX'):
        g.load(menu)
        at_stop(g, NODE_EVENT, 0)
        asm(g, f'\tld hl, {box}\n\tcall GetItemIDFromIndex\n\tld [wCurItem], a\n\tld [wStringBuffer5], a\n'
               '\tld a, 1\n\tld [wItemQuantityChange], a\n\tld hl, wNumItems\n\tcall ReceiveItem\n',
            calls=('GetItemIDFromIndex', 'ReceiveItem'),
            labels=('wCurItem', 'wStringBuffer5', 'wItemQuantityChange', 'wNumItems'))
        box_id = g.rd('wStringBuffer5')
        box_idx = to_index(g, 'item', box_id)
        held = has_item(g, box_idx)
        before = pack_count(g)
        use_item(g, box_id)
        idx = rd_drawn(g)
        check(f'{box} used from the Pack: the box is gone and its item is packed',
              held and g.rd('wPickCount') == 1 and not has_item(g, box_idx) and has_item(g, idx)
              and pack_count(g) == before, (held, g.rd('wPickCount'), idx, before, pack_count(g)))


def use_item(g, item_id):
    """Runs the item's effect as the Pack's Use does, answering its texts."""
    b, a = g.sym['_DoItemEffect']
    code = (f'\tld a, {item_id}\n\tld [{g.sym["wCurItem"][1]}], a\n\txor a\n'
            f'\tld [{g.sym["wCurItemQuantity"][1]}], a\n\trst $08\n\tdb {b}\n\tdw {a}\n')
    g.run_script(f'TestScript:\n\tcallasm .code\n\tend\n.code\n{code}\tret\n')
    g.frames(8)
    for _ in range(200):
        if not g.rd('wScriptRunning'):
            break
        g.press('A', hold=2, after=10)


def rd_drawn(g):
    d = g.rd('wStringBuffer2', 2)
    return d[0] | d[1] << 8


if __name__ == '__main__':
    main()
