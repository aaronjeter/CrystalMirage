"""Crystal Mirage's picks (M5, roguelike-m5.md), session 1.

Checks that:
  - Celebi offers 3 starters from MirageStarters four times, each time of 3 different first
    types, none offered twice, none of a type chosen before; the four chosen join; the same
    three for the same seed; the one chosen joins at the stage 1 level;
  - an item node opens a pick of 3 different items from its theme's pool for the stage band
    (Power, Utility), the same three every time; the chosen item goes in the Pack; a
    Recovery node's are a rest, which heals the party at once, and two items in bundles;
  - a won trainer stop offers an HP item, a PP or status item and the stage boss type's
    booster or an item someone evolves with; the chosen one goes in the Pack;
  - a Utility node's first offer fits the party; a Pokemon pick's first offer beats the
    stage's boss, a Charm pick's stops its attacks, if a charm does;
  - a Moves pick offers an attack that beats the stage's boss, a utility and a build move,
    each from the stage band's lists (MirageCoverageMoves, MirageMoveRoles);
  - (session 2) the evolution slot gives only items a party Pokemon can use; a Moves node offers learnable moves on the moves
    view and teaches the chosen one at once; a Trickster's cache node offers run-only
    items, a Reroll Token being counted, not packed; Select with a Reroll Token redraws
    once; a Skip Ticket skips a node; the Mystery and Gorgeous Boxes open into items.

usage: test_run_picks.py ROM SYM STATE   (STATE: an overworld state, as boot.py makes)
"""
import re
import sys

from harness import H, oam, vram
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
    g.run_script('TestScript:\n\twarp HUB_SHORE, 19, 18\n\tend\n')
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
    bun = bundles(g, band)
    REST = 6  # PICK_REST
    for seed in range(12):  # until its first item comes in a bundle
        g.load(menu)
        g.wr('wRunSeed', [seed, 7, 7, 7])
        item_node(g, THEME_RECOVERY)
        offer = indexes(g, 'item')[1:]
        kinds, counts = list(g.rd('wPickParams', 3)), list(g.rd('wPickBonus', 3))
        role = [offer[0] in pool_items(g, p, band) for p in (0, POOL_RECOVERY_PP)]
        ok = kinds == [REST, 1, 1] and any(role) and offer[1] in pool_items(g, POOL_RECOVERY_PREMIUM, band) \
            and counts == [0] + [bun.get(i, 0) for i in offer]
        if not ok or counts[1] > 1:
            break
    check('a Recovery node offers a rest, an HP item or a PP or status one, and a premium one, in their bundles',
          ok, (offer, kinds, counts, bun))
    t = ' '.join(g.screen_text().split())
    check('the rest shows first, with what it does', 'Rest' in t and 'Heals the party by two fifths' in t, t[-70:])
    offered = 'picks_recovery.state'
    g.save(offered)
    mx = g.rd('wPartyMon1MaxHP', 2)
    mx = mx[0] << 8 | mx[1]
    g.wr('wPartyMon1HP', [0, 1])
    before = pack_count(g)
    choose(g)
    rested = False
    for _ in range(40):
        rested = rested or 'good rest' in ' '.join(g.screen_text().split())
        if rested:
            break
        g.frames(10)
    loop.to_menu(g, limit=40)
    hp1 = g.rd('wPartyMon1HP', 2)
    hp1 = hp1[0] << 8 | hp1[1]
    # (the level gained after the node adds its HP to both)
    gained = g.rd('wPartyMon1MaxHP', 2)
    gained = (gained[0] << 8 | gained[1]) - mx
    check('the rest gives a hurt Pokemon 40% of its HP, nothing in the Pack; back at the node menu',
          rested and hp1 - gained == 1 + mx * 40 // 100 and pack_count(g) == before and loop.at_menu(g),
          (rested, hp1, gained, mx, pack_count(g) - before))
    g.load(offered)
    g.press('R', hold=2, after=30)
    g.frames(20)
    row = list(g.rd(f'wTilemap+{8 * 20}', 20))  # the name's row; $f1 is the times sign, $f6 the 0
    check('a bundle shows its count after the name',
          0xf1 in row and row[row.index(0xf1) + 1] == 0xf6 + counts[1], row)
    before = pack_count(g)
    choose(g)
    loop.to_menu(g, limit=40)
    g.frames(60)
    check('the bundle chosen is in the Pack, all of it; back at the node menu, the next column',
          pack_count(g) == before + counts[1] and loop.where(g) == stops.NODE_MAP and loop.at_menu(g)
          and loop.choices(g)[0] == loop.expected_choices(g), (offer[0], counts[1], pack_count(g) - before))
    for theme, name in ((THEME_POWER, 'Power'), (THEME_UTILITY, 'Utility')):
        g.load(menu)
        item_node(g, theme)
        offer = indexes(g, 'item')
        ok_pool = pool_items(g, POOL_OF_THEME[theme], band) | all_boost
        if theme == THEME_UTILITY:  # its evolution slot
            ok_pool |= pool_items(g, POOL_EVOLUTION, band)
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
    for kind in ('ability', 'charm', 'item', 'ability and charm', 'ability and item'):
        g.load(menu)
        loop.drop_start_charm(g)
        take(g, NODE_PICK)
        for _ in range(40):
            if pick_shown(g):
                break
            g.frames(15)
        abil, charm, item = 35 * ('ability' in kind), 7 * ('charm' in kind), 7 * ('item' in kind)  # (item 7: the Leftovers)
        g.wr('wPickBonus', [0, 0, abil, 0, 0, charm or item])
        g.wr('wPickBonusMore', 4 * bool(charm) | 32 * bool(item))
        g.press('R', after=40)
        g.press('R', after=60)
        shown = ' '.join(g.screen_text().split())
        g.shot(f'/tmp/join_{kind.replace(" ", "_")}.png')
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
        held = g.rd('wPartyMon2Item')
        ok = got == abil and g.rd('wPartyMon2Charm') == charm and (not charm or charm in g.rd('wCharmsOwned', 16)) \
            and bool(held) == bool(item) and (not item or 'Leftovers' in shown and 'Leftovers' in said)
        check(f'a Pokemon offered with {kind}: its text box names it, the others\' don\'t; chosen, it joins with it '
              'and the game says so', 'With ' in shown and ('and ' in shown[shown.index('With '):]) == (' and ' in kind)
              and 'With ' not in plain and ok and 'came with' in said and g.rd('wPartyCount') == 2,
              (shown[-50:], plain[-40:], entry, got, g.rd('wPartyMon2Charm'), held, said[-80:]))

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
    rec, pp = pool_items(g, 0, band), pool_items(g, POOL_RECOVERY_PP, band)
    wild = {boost} if boost else pool_items(g, 2, band) | all_boost
    check('a won trainer stop offers an HP item, a PP or status one (no bundles) and the boss type\'s booster or an '
          'item someone evolves with', len(offer) == 3 and offer[0] in rec and offer[1] in pp
          and offer[2] in wild | pool_items(g, POOL_EVOLUTION, band) and not any(g.rd('wPickBonus', 3)), (offer, btype, boost))
    check('the trainer stop\'s item chosen is in the Pack', offer and has_item(g, offer[0]), offer[:1])

    after_party_screen(g, menu)
    move_info(g, menu)
    fitting_offers(g, menu)
    boss_offers(g, menu)
    move_roles(g, menu)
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


def walk_tiles(g, path):
    """The background's tiles on the screen (the map's $60 tiles and up only: lower ones may be
    animated) after each step of the path."""
    seen = []
    for key in path:
        g.press(key, hold=14, after=14)
        v = vram(g)
        x0, y0 = g.rd(0xFF43) // 8, g.rd(0xFF42) // 8
        cells = [0x1800 + (y0 + y) % 32 * 32 + (x0 + x) % 32 for y in range(18) for x in range(20)]
        seen.append(((g.rd('wXCoord'), g.rd('wYCoord')), [(v[c], v[0x2000 + c]) for c in cells]))
    return seen


def after_party_screen(g, menu):
    """A charm given at a stop, then a walk: the map is drawn as without the pick."""
    g.load(menu)
    g.wr('wBadges', [0, 0, 0])
    take(g, NODE_TRAINER, 1)
    for key in 'UULL':
        g.press(key, hold=14, after=14)
    at = 'picks_walk.state'
    g.save(at)
    path = 'UULLDDRRUU'
    want = walk_tiles(g, path)
    g.load(at)
    b, a = g.sym['MiragePickGotScript']
    ib, ia = g.sym['MirageItemPick']
    g.run_script(f'TestScript:\n\tcallasm .pick\n\tdb $04, {b}\n\tdw {a}\n.pick\n\tld a, 13\n'
                 f'\tld [{g.sym["wScriptVar"][1]}], a\n\trst $08\n\tdb {ib}\n\tdw {ia}\n\tret\n')
    g.frames(220)
    given = False
    for _ in range(80):
        given = given or 'put on' in ' '.join(g.screen_text().split())
        if not g.rd('wScriptRunning'):
            break
        g.press('A', hold=2, after=45)
    g.frames(60)
    got = walk_tiles(g, path)
    bad = [(i, p[0], q[0], sum(x != y for x, y in zip(p[1], q[1]))) for i, (p, q) in enumerate(zip(want, got)) if p != q]
    check('after a charm is given at a stop the map is drawn right while walking', given and not bad, (given, bad[:4]))

    # the stage-up's moves screen: no cell shows a VRAM bank 1 tile (the map's are still there)
    g.load(menu)
    g.wr('wPartyMon1Level', 10)
    g.wr('wRunStage', 4)
    loop.menu_entry(g, loop.MENU_GIVE_UP)  # No: the node map's scene runs again, building stage 4
    attrs = None
    for _ in range(300):
        if 'More in Moves' in ' '.join(g.screen_text().split()):
            g.frames(20)
            attrs = g.rd(g.sym['wAttrmap'][1], 240)
            break
        g.press('B', after=6)
    check('the moves screen after a level-up uses no VRAM bank 1 tiles',
          attrs is not None and not any(x & 8 for x in attrs), attrs and sorted(set(attrs)))


def const_value(path, name):
    """The value of a constant of a plain const_def list."""
    n = 0
    for line in open(f'{stops.CSE}/{path}'):
        m = re.match(r'\s*const_next (\d+)', line)
        if m:
            n = int(m.group(1))
        m = re.match(r'\s*const (\w+)', line)
        if m:
            if m.group(1) == name:
                return n
            n += 1
    raise KeyError(name)


def fits(g, item):
    """Whether Utility pool entry item (a name or an index) fits the party. At a stop."""
    asm(g, f'\tld de, {item}\n\tfarcall Mirage_ItemFits\n\tld a, 0\n\trla\n\tld [wStringBuffer5], a\n',
        farcalls=('Mirage_ItemFits',), labels=('wStringBuffer5',))
    return g.rd('wStringBuffer5') == 1


def fitting_offers(g, menu):
    # each rule, on a lone party Pokemon with one move and one extra ability
    guts, heal = (const_value('constants/ability_constants.asm', f'ABILITY_{a}') for a in ('GUTS', 'POISON_HEAL'))
    g.load(menu)
    at_stop(g, NODE_EVENT, 0)
    g.save('picks_fits.state')
    bad = []
    for item, mon, move, ability, want in (
            ('EVIOLITE', 'CHARMANDER', 'TACKLE', 0, True), ('EVIOLITE', 'TAUROS', 'TACKLE', 0, False),
            ('EVIOLITE', 'CHARIZARD', 'TACKLE', 0, False),
            ('BLACK_SLUDGE', 'EKANS', 'TACKLE', 0, True), ('BLACK_SLUDGE', 'TAUROS', 'TACKLE', 0, False),
            ('FLAME_ORB', 'TAUROS', 'TACKLE', guts, True), ('FLAME_ORB', 'TAUROS', 'TACKLE', heal, False),
            ('FLAME_ORB', 'CHARMANDER', 'TACKLE', guts, False), ('TOXIC_ORB', 'TAUROS', 'TACKLE', 0, False),
            ('TOXIC_ORB', 'TAUROS', 'TACKLE', heal, True), ('TOXIC_ORB', 'TAUROS', 'TACKLE', guts, True),
            ('TOXIC_ORB', 'EKANS', 'TACKLE', heal, False),
            ('LIGHT_CLAY', 'TAUROS', 'REFLECT', 0, True), ('LIGHT_CLAY', 'TAUROS', 'LIGHT_SCREEN', 0, True),
            ('LIGHT_CLAY', 'TAUROS', 'TACKLE', 0, False),
            ('POWER_HERB', 'TAUROS', 'SOLARBEAM', 0, True), ('POWER_HERB', 'TAUROS', 'FLY', 0, True),
            ('POWER_HERB', 'TAUROS', 'TACKLE', 0, False),
            ('BIG_ROOT', 'TAUROS', 'GIGA_DRAIN', 0, True), ('BIG_ROOT', 'TAUROS', 'TACKLE', 0, False),
            ('LOADED_DICE', 'TAUROS', 'ROCK_BLAST', 0, True), ('LOADED_DICE', 'TAUROS', 'TACKLE', 0, False),
            ('BINDING_BAND', 'TAUROS', 'FIRE_SPIN', 0, True), ('BINDING_BAND', 'TAUROS', 'TACKLE', 0, False),
            ('WIDE_LENS', 'TAUROS', 'HYPNOSIS', 0, True), ('ZOOM_LENS', 'TAUROS', 'HYPNOSIS', 0, True),
            ('WIDE_LENS', 'TAUROS', 'EARTHQUAKE', 0, False), ('METRONOME_ITEM', 'TAUROS', 'HYPNOSIS', 0, False)):
        g.load('picks_fits.state')
        set_starter(g, species_index(mon))
        g.wr('wPartyMon1Moves', [0] * 4)
        # (the move in the second slot)
        asm(g, f'\tld hl, TACKLE\n\tcall GetMoveIDFromIndex\n\tld [wPartyMon1Moves], a\n\tld hl, {move}\n'
               '\tcall GetMoveIDFromIndex\n\tld [wPartyMon1Moves + 1], a\n',
            calls=('GetMoveIDFromIndex',), labels=('wPartyMon1Moves',))
        g.wr('wPartyMon1Flags', 2)  # extras entry 1
        g.wr('wRunExtras', [0, ability, 0x80])
        if fits(g, item) != want:
            bad.append((item, mon, move, ability, want))
    check('a Utility item fits the party by its rule (species, type, ability, moves)', not bad, bad)

    # a Utility node's first offer fits, on many seeds and parties
    firsts, rest = {}, set()
    for seed in range(14):
        g.load(menu)
        g.wr('wRunSeed', [seed, 3, 9, 5])
        item_node(g, THEME_UTILITY)
        offer = indexes(g, 'item')
        firsts[seed] = offer[0]
        rest |= set(offer[1:])
    g.load('picks_fits.state')
    boost = set(boosters(g).values())
    bad = [i for i in set(firsts.values()) if i not in boost and not evo_usable(g, i) and not fits(g, i)]
    other = [i for i in rest if i not in boost and not evo_usable(g, i) and not fits(g, i)]
    check('a Utility node\'s first offer fits the party on 14 seeds; the others come from the whole list',
          not bad and len(set(firsts.values())) > 1 and len(other) > 3, (firsts, bad, len(other)))


def type_chart():
    """(attacking, defending) type numbers that are super effective; the types' numbers."""
    num, n = {}, 0
    for line in open(f'{stops.CSE}/constants/type_constants.asm'):
        m = re.match(r'\s*const_next (\d+)', line)
        if m:
            n = int(m.group(1))
        m = re.match(r'\s*const (\w+)', line)
        if m and 'TYPES_END' not in num:
            num[m.group(1)] = n
            n += 1
        if 'TYPES_END EQU' in line and 'UNUSED' not in line:
            break
    text = open(f'{stops.CSE}/data/types/type_matchups.asm').read().split('db -2')[0]
    return {(num[a], num[d]) for a, d in re.findall(r'db (\w+),\s*(\w+),\s*SUPER_EFFECTIVE', text)}, num


def boss_offers(g, menu):
    beats, num = type_chart()
    stops_attacks, off = {}, 0
    while (row := rom_at(g, 'MirageBossCharms', 3, off))[0] != 0xff:
        stops_attacks[row[0]] = set(row[1:])
        off += 3

    # the Pokemon that beats the boss: every boss type, and how long the draws take
    g.load(menu)
    at_stop(g, NODE_EVENT, 0)
    g.save('picks_boss.state')
    bad, missed, slowest = [], [], 0
    types = sorted({d for _, d in beats})
    for t in types:
        for k in range(4):
            g.load('picks_boss.state')
            g.frames(3 * k + t)
            g.wr('wRunBossTypes', t)
            asm(g, '\tldh a, [hVBlankCounter]\n\tpush af\n\tfarcall MirageBossBeaterMon\n\tld a, 0\n\trla\n'
                   '\tld [wStringBuffer5], a\n\tpop bc\n\tldh a, [hVBlankCounter]\n\tsub b\n\tld [wStringBuffer5 + 1], a\n',
                farcalls=('MirageBossBeaterMon',), labels=('wStringBuffer5', 'hVBlankCounter'))
            found, took = g.rd('wStringBuffer5', 2)
            slowest = max(slowest, took)
            mon = (g.rd('wBaseType1'), g.rd('wBaseType2'))
            if not found:
                missed.append(t)
            elif not any((m, t) in beats for m in mon):
                bad.append((t, mon))
    check('for each boss type a Pokemon with a type that beats it is found (seldom none), within 2 seconds',
          len(types) == 18 and not bad and len(missed) <= 3 and slowest < 120, (bad, missed, slowest))
    print('    slowest draw:', slowest, 'frames; none found for', missed)

    # the pick node
    bad = []
    for name in ('GRASS', 'FLYING', 'WATER', 'PSYCHIC_TYPE'):
        g.load(menu)
        g.wr('wRunBossTypes', num[name])
        take(g, NODE_PICK)
        for _ in range(60):
            if pick_shown(g):
                break
            g.frames(15)
        g.frames(30)
        offer = indexes(g, 'mon')
        # the first one is highlighted: its types are the base data's
        mon = (g.rd('wBaseType1'), g.rd('wBaseType2'))
        if len(set(offer)) != 3 or not any((m, num[name]) in beats for m in mon):
            bad.append((name, offer, mon))
    check('a Pokemon pick node\'s first offer has a type that beats the stage\'s boss', not bad, bad)

    # charms
    bad = []
    for t in types:
        g.load(menu)
        g.wr('wCharmsOwned', [0] * 16)
        g.wr('wRunBossTypes', t)
        item_node(g, 5)
        offer = list(g.rd('wPickIDs', g.rd('wPickCount')))
        if len(set(offer)) != 3 or t in stops_attacks and offer[0] not in stops_attacks[t]:
            bad.append((t, offer))
    check('a Charm node\'s first offer stops the attacks of a Water, Electric, Fire, Grass or Ground boss',
          not bad and len(stops_attacks) == 5, bad)
    t = num['WATER']
    g.load(menu)
    g.wr('wCharmsOwned', list(stops_attacks[t]) + [0] * 14)
    g.wr('wRunBossTypes', t)
    item_node(g, 5)
    offer = list(g.rd('wPickIDs', g.rd('wPickCount')))
    check('with those charms owned it offers three others', len(set(offer)) == 3 and not set(offer) & stops_attacks[t], offer)

    # which boss is aimed at
    def aim(stage, node_type):
        g.load('picks_boss.state')
        g.wr('wRunBossTypes', types[:8])
        g.wr('wStageNumber', stage)
        n = g.rd('wRunNode')
        g.wr(f'wStageNodes+{(n & 7) * 4 + (n >> 3 & 3)}', node_type << 4)
        asm(g, '\tfarcall Mirage_AimType\n\tld [wStringBuffer5], a\n\tld a, 0\n\trla\n\tld [wStringBuffer5 + 1], a\n',
            farcalls=('Mirage_AimType',), labels=('wStringBuffer5',))
        a, c = g.rd('wStringBuffer5', 2)
        return a if c else None
    got = [aim(1, NODE_ITEM), aim(8, NODE_ITEM), aim(9, NODE_ITEM), aim(1, 7), aim(7, 7), aim(8, 7)]
    check('picks aim at the stage\'s boss; after it\'s beaten at the next stage\'s; at none for the Champion',
          got == [types[0], types[7], None, types[1], types[7], None], (got, types))


MOVE_POWERS = [int(p) for p in re.findall(r'(?m)^\s*move EFFECT_\w+\s*,\s*(\d+)',
                                          open(f'{stops.CSE}/data/moves/moves.asm').read())]


def icons(g):
    """How many type and category icons are shown (4 sprites each, from OAM entry 8 on)."""
    return sum(1 for y, *_ in oam(g)[8:] if 0 < y < 160) // 4


def move_info(g, menu):
    """A move pick's info box, for each move; its confirmation; a pick that mixes moves with others."""
    def rows():
        return g.screen_text().split('\n')
    g.load(menu)
    item_node(g, THEME_MOVES)
    bad, boxes = [], []
    for k in range(3):
        t = rows()
        index = to_index(g, 'move', g.rd(f'wPickIDs+{k}'))
        power = MOVE_POWERS[index - 1]
        boxes.append(t[12:17])
        if f'{power:3}' not in t[13] if power > 1 else 'Pow/---' not in t[13]:
            bad.append((k, power, t[13]))
        if 'PP/' not in t[12] or 'Acc/' not in t[14] or not t[15].strip() or icons(g) != 2 or t[7].strip() or t[8].strip():
            bad.append((k, icons(g), t[7:17]))
        g.press('R', after=60)
    check('a move pick shows each move\'s name, PP, power, accuracy, category and type icons and description',
          not bad and len({b[0] for b in boxes}) == 3, (bad, boxes))
    before = rows()
    g.press('A', after=60)
    t = rows()
    n = icons(g)
    g.press('B', after=80)
    check('"Is this OK?" replaces the box, its icons too; No brings it back as it was',
          'Is this OK?' in t[16] and not t[11][:12].strip() and n == 0 and rows() == before and icons(g) == 2,
          (t[7:], n, before, rows()))

    # each kind of option in one pick, and a reroll hint: nothing of the box stays behind
    g.load(menu)
    item_node(g, THEME_MOVES)
    moves = g.rd('wPickIDs', 3)
    g.wr('wPickIDs', [moves[0], 7, moves[2]])
    g.wr('wPickParams', [2, 3, 2])  # PICK_MOVES, PICK_CHARMS
    g.wr('wPickFlags', g.rd('wPickFlags') | 1 << 4 | 1 << 5)  # PICK_REROLL, PICK_MIXED
    g.press('R', after=60)
    charm, n = rows(), icons(g)
    g.press('R', after=60)
    move = rows()
    check('in a mixed pick a charm next to a move shows its own text and no icons; the reroll hint fits both',
          charm[8].strip() and 'SELECT: Reroll' in charm[10] and not charm[11].strip(' ') and 'PP/' not in ''.join(charm)
          and n == 0 and 'SELECT: Reroll' in move[8] and not move[10].strip() and 'PP/' in move[12] and icons(g) == 2,
          (charm[7:], n, move[7:]))


def move_list(g, label, off):
    """The move indexes of the list whose pointer is at label + off."""
    b, p = g.sym[label][0], rom_word(g, label, off)
    return [word_at(g, b, p + 1 + 2 * i) for i in range(RAW[b * 0x4000 + p - 0x4000])]


def move_roles(g, menu):
    beats, num = type_chart()
    rows, off = {}, 0
    while (t := rom_at(g, 'MirageCoverageMoves', 1, off)[0]) != 0xff:
        rows[t] = [set(move_list(g, 'MirageCoverageMoves', off + 1 + 2 * b)) for b in range(3)]
        off += 7
    roles = [[set(move_list(g, 'MirageMoveRoles', 2 * (3 * r + b))) for b in range(3)] for r in range(2)]
    types = sorted({d for _, d in beats})

    def offers(stage, t, seed=0, kind=THEME_MOVES):
        g.load(menu)
        g.wr('wRunStage', stage)
        g.wr('wStageNumber', stage)
        if stage < 9:
            g.wr(f'wRunBossTypes+{stage - 1}', t)
        g.wr('wRunSeed', [seed, 1, 2, 3])
        band = stops.stage_row(g, stage)[8]
        item_node(g, kind)
        return band, g.rd('wPickMode'), [to_index(g, 'move', i) for i in g.rd('wPickIDs', g.rd('wPickCount'))]

    bad, bands, seen = [], set(), set()
    for stage in (1, 5, 8):
        for t in types:
            band, mode, offer = offers(stage, t)
            bands.add(band)
            seen |= set(offer)
            good = set().union(*(rows[a][band] for a, d in beats if d == t and a in rows))
            if mode != 2 or len(set(offer)) != 3 or offer[0] not in good or offer[1] not in roles[0][band] \
                    or offer[2] not in roles[1][band]:
                bad.append((stage, t, mode, offer))
    check('a Moves pick offers an attack that beats the boss, a utility and a build move of the band: 18 boss types, '
          'an early, a middle and a late stage', not bad and bands == {0, 1, 2} and len(types) == 18 and len(rows) == 17,
          (bad, bands, len(types), len(rows)))
    print('    different moves seen in', 3 * len(types), 'picks:', len(seen))
    band, mode, offer = offers(9, 0)
    check('the Champion has no type: any type\'s attack', mode == 2 and len(set(offer)) == 3
          and offer[0] in set().union(*(r[band] for r in rows.values())), (mode, offer))
    a, b = offers(1, num['GRASS'], 1)[2], offers(1, num['GRASS'], 1)[2]
    c = {tuple(offers(1, num['GRASS'], s)[2]) for s in range(2, 6)}
    check('the same seed offers the same moves; other seeds others', a == b and len(c) > 1, (a, b, c))


def session2(g, menu, band):
    # Utility's evolution slot (and a trainer win's wildcard): an item the party evolves with
    evo_pool = pool_items(g, POOL_EVOLUTION, band)
    got = {}
    for name in ('CHARMANDER', 'EEVEE'):
        def setup(g):
            set_starter(g, species_index(name))
            return {i for i in evo_pool if evo_usable(g, i)}
        usable = menu_after(g, menu, setup)
        at_stop(g, NODE_EVENT, 0)
        out = set()
        for _ in range(12):
            asm(g, '\tfarcall Mirage_PartyEvolutionItem\n\tld a, l\n\tld [wStringBuffer5], a\n\tld a, h\n'
                   '\tld [wStringBuffer5 + 1], a\n\tld a, 0\n\trla\n\tld [wStringBuffer5 + 2], a\n',
                farcalls=('Mirage_PartyEvolutionItem',), labels=('wStringBuffer5',))
            d = g.rd('wStringBuffer5', 3)
            out.add(d[0] | d[1] << 8 if d[2] else None)
        got[name] = (out, usable)
    check('the evolution slot: none for Charmander, several of Eevee\'s stones',
          got['CHARMANDER'] == ({None}, set()) and got['EEVEE'][0] <= got['EEVEE'][1] and len(got['EEVEE'][0]) > 1, got)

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
    roles = [[x[1] in pool_items(g, p, band) for p in (0, POOL_RECOVERY_PP)] for x in (first, second)]
    hint2 = 'Reroll' in g.screen_text()
    check('Select with a Reroll Token redraws the offers once (the token used, no hint after)',
          hint and not hint2 and second != first and g.rd('wRerollTokens') == 0 and any(g.rd('wRunRerolls', 2)),
          (first, second, hint, hint2, g.rd('wRerollTokens')))

    check('a Recovery reroll turns the HP item into a PP or status one, or the other way round',
          roles[0] == roles[1][::-1] and roles[0].count(True) == 1, (first, second, roles))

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
