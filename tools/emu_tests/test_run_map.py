"""Crystal Mirage's node map (M3, roguelike-m3.md; engine/events/mirage_map.asm).

Checks that:
  - the screen draws every stage as its data says, for SEEDS seeds x 9 stages: each node's
    icon at its place, each route between two columns of stops across or to the next lane
    (read back from the tiles alone, so no route can be mistaken for another), the routes
    to the boss, and nothing else on the map;
  - the palettes: the nodes the player can take, the cursor, the dimmed rest, the boss;
    after a node is taken, the trail and the routes from where the player is;
  - the cursor: Up and Down go over the nodes the player can take, Left and Right look at
    the other columns (then Up and Down over the column), B goes back; A takes only a node
    the player can take;
  - the info box: a node's name, the party's level now and after it; the boss's name, type and
    its team's level (the level MirageLoadBoss then gives it);
  - SELECT: nothing without a Skip Ticket or on the boss; with one it asks, B keeps the
    ticket, A skips the node (the ticket used, the next column, the party's level raised);
  - START's menu: Map closes it; the party, the Pack and the charms open and come back (to
    the menu, then the map); Run info; Give up asks first; the map comes up with the menu open.

usage: test_run_map.py ROM SYM STATE [SEEDS]   (STATE: an overworld state, as boot.py makes)
"""
import random
import sys

from harness import H
import test_run_loop as loop
import test_run_stops as stops
from test_run_stops import check, take

ROM, SYM, STATE = sys.argv[1:4]
SEEDS = int(sys.argv[4]) if len(sys.argv) > 4 else 40

# the tiles (mirage_map.asm)
LINE_TILE, LANE_TILE = 0x40, 0x50
LINE_W, LINE_E, LINE_N = 1, 2, 4
LANE_ACROSS, LANE_UP, LANE_DOWN = 1, 2, 4
DOWN_1, UP_3 = 0x56, 0x57
MID_A_TILE, MID_B_TILE = 0x58, 0x5c  # + the routes through: MID_DOWN, MID_UP
MID_DOWN, MID_UP = 1, 2
BLANK = 0x7f
PAL_TEXT, PAL_OPEN, PAL_DIM, PAL_TRAIL, PAL_CURSOR, PAL_BOSS = 7, 1, 2, 3, 4, 5
ICON_HIDDEN, ICON_CENTER, ICON_WILD_BOSS, ICON_BOSS, ICON_CHAMPION, ICON_PICK = 10, 11, 12, 13, 14, 15
NODE_WILD, NODE_TRAINER, NODE_ITEM, NODE_EVENT, NODE_CENTER, NODE_WILD_BOSS, NODE_BOSS, NODE_PACT, NODE_PICK = range(1, 10)


def row_of(slot):
    return 1 + 3 * slot


def tilemap(g):
    t = g.rd(0xC4A0, 360)
    return [t[y * 20:(y + 1) * 20] for y in range(18)]


def attrmap(g):
    b, a = g.sym['wAttrmap']
    t = g.rd(a, 360)
    return [t[y * 20:(y + 1) * 20] for y in range(18)]


def icon_of(byte, stage):
    kind, param = byte >> 4, byte & 15
    if kind == NODE_ITEM:
        return 2 + param
    return {NODE_WILD: 0, NODE_TRAINER: 1, NODE_EVENT: ICON_HIDDEN, NODE_CENTER: ICON_CENTER,
            NODE_WILD_BOSS: ICON_WILD_BOSS, NODE_BOSS: ICON_CHAMPION if stage == 9 else ICON_BOSS,
            NODE_PACT: ICON_HIDDEN, NODE_PICK: ICON_PICK}[kind]


def edge_list(nodes, edges):
    return {(i, (i // 4 + 1) * 4 + t) for i in range(16) if nodes[i] for t in range(4) if edges[i] >> t & 1}


def expected_map(nodes, edges, stage):
    """Rows 1-11 of the tilemap, from the stage's data."""
    m = [[BLANK] * 20 for _ in range(18)]

    def lines(y, x, base, bits):
        m[y][x] = (base if m[y][x] == BLANK else m[y][x]) | bits
    for i, byte in enumerate(nodes):
        if byte:
            y, x, t = row_of(i % 4), i // 4 * 4 + 1, icon_of(byte, stage) * 2
            m[y][x], m[y][x + 1], m[y + 1][x], m[y + 1][x + 1] = t, t + 1, t + 32, t + 33
    for a, b in sorted(edge_list(nodes, edges)):
        c, s, t = a // 4, a % 4, b % 4
        x, ys, yt = c * 4 + 3, row_of(s), row_of(t)
        if c == 3:  # to the boss: a shared line
            lines(yt, x, LINE_TILE, LINE_E)
            lines(yt, x + 1, LINE_TILE, LINE_W | LINE_E)
            lines(ys, x, LINE_TILE, LINE_W)
            for y in range(min(ys, yt) + 1, max(ys, yt) + 1):
                lines(y, x, LINE_TILE, LINE_N)
        elif s == t:
            lines(ys, x, LANE_TILE, LANE_ACROSS)
            lines(ys, x + 1, LANE_TILE, LANE_ACROSS)
        elif t == s + 1:
            m[ys + 1][x] = DOWN_1
            lines(ys + 2, x, MID_A_TILE, MID_DOWN)
            lines(ys + 2, x + 1, MID_B_TILE, MID_DOWN)
            lines(yt, x + 1, LANE_TILE, LANE_DOWN)
        else:
            assert t == s - 1, (a, b)
            lines(ys, x, LANE_TILE, LANE_UP)
            lines(ys - 1, x, MID_A_TILE, MID_UP)
            lines(ys - 1, x + 1, MID_B_TILE, MID_UP)
            m[ys - 2][x + 1] = UP_3
    return m[1:12]


def read_routes(m):
    """The routes between columns of stops, read from the tiles alone (m: the whole tilemap)."""
    out = set()

    def lane(y, x):
        return m[y][x] - LANE_TILE if LANE_TILE <= m[y][x] < LANE_TILE + 6 else 0

    def mid(y, x, base, bit):
        return base < m[y][x] <= base + 3 and (m[y][x] - base) & bit
    for c in range(3):
        x = c * 4 + 3
        for s in range(4):
            y = row_of(s)
            if lane(y, x) & LANE_ACROSS and lane(y, x + 1) & LANE_ACROSS:
                out.add((c * 4 + s, c * 4 + 4 + s))
            if lane(y, x) & LANE_UP and mid(y - 1, x, MID_A_TILE, MID_UP) and mid(y - 1, x + 1, MID_B_TILE, MID_UP) \
                    and m[y - 2][x + 1] == UP_3:
                out.add((c * 4 + s, c * 4 + 4 + s - 1))
            if s < 3 and m[y + 1][x] == DOWN_1 and mid(y + 2, x, MID_A_TILE, MID_DOWN) \
                    and mid(y + 2, x + 1, MID_B_TILE, MID_DOWN) and lane(y + 3, x + 1) & LANE_DOWN:
                out.add((c * 4 + s, c * 4 + 4 + s + 1))
    return out


def cursor(g):
    return g.rd('wStringBuffer5')


def info(g):
    return [''.join(r).strip() for r in g.screen_text().split('\n')[13:17]]


def node_pal(g, i):
    a = attrmap(g)
    y, x = row_of(i % 4), i // 4 * 4 + 1
    return {a[y][x], a[y][x + 1], a[y + 1][x], a[y + 1][x + 1]}


def route_pals(g):
    """Per pair of columns, the palettes of the route tiles between them."""
    a, m = attrmap(g), tilemap(g)
    return [{a[y][x] for y in range(1, 12) for x in (c * 4 + 3, c * 4 + 4) if m[y][x] != BLANK} for c in range(4)]


def reopen(g):
    """Run info and back: the node map's script runs again (the stage rebuilt from the seed)."""
    loop.menu_entry(g, loop.MENU_INFO)
    for _ in range(200):
        if loop.at_menu(g):
            break
        g.press('B', after=40)
    g.frames(20)


def stage_data(g):
    return list(g.rd('wStageNodes', 20)), list(g.rd('wStageEdges', 20))


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    loop.start_run(g, classic=True)
    loop.to_menu(g)
    g.frames(30)
    menu = 'map_menu.state'
    g.save(menu)

    # ---- the drawing, over many stages
    g.wr('wPartyMon1Level', 100)  # (no level-ups between the stages)
    rnd = random.Random(11)
    bad_map, bad_routes, bad_head, shapes = [], [], [], set()
    themes = ('Forest', 'Meadow', 'Coast', 'Cave', 'Volcano', 'Snowfield', 'Ruins', 'Peak')
    for k in range(SEEDS):
        seed = [rnd.randrange(256) for _ in range(4)]
        for stage in range(1, 10):
            g.wr('wRunSeed', seed)
            g.wr('wRunStage', stage)
            g.wr('wRunNode', 0)
            g.wr('wRunStageDone', [0, 0])
            reopen(g)
            nodes, edges = stage_data(g)
            m = tilemap(g)
            if m[1:12] != expected_map(nodes, edges, stage) and len(bad_map) < 3:
                bad_map.append((seed, stage))
            want = {(a, b) for a, b in edge_list(nodes, edges) if a < 12}
            if read_routes(m) != want and len(bad_routes) < 3:
                bad_routes.append((seed, stage, sorted(read_routes(m) ^ want)))
            head = ''.join(g.screen_text().split('\n')[0]).split()
            ok = head == ['Champion'] if stage == 9 else head[:2] == ['Stage', str(stage)] and head[2] in themes
            if not ok and len(bad_head) < 3:
                bad_head.append((seed, stage, head))
            shapes.add((sum(1 for n in nodes[:16] if n), any(nodes[c * 4 + 3] for c in range(4)), stage == 9))
    check(f'{SEEDS * 9} stages are drawn as their data says (icons, routes, nothing else)', not bad_map, bad_map)
    check('the routes between stops can be read back from the tiles alone', not bad_routes, bad_routes)
    check('the header names the stage and its theme ("Champion" for the last)', not bad_head, bad_head)
    check('the stages drawn include side nodes, 2-lane columns and the Champion\'s',
          any(s[1] for s in shapes) and any(s[2] for s in shapes) and len({s[0] for s in shapes}) > 4, len(shapes))

    # ---- palettes and the cursor, at a stage's start
    g.load(menu)
    nodes, edges = stage_data(g)
    idx, kinds = loop.choices(g)
    others = [i for i in range(20) if nodes[i] and i not in idx and nodes[i] >> 4 != NODE_BOSS]
    boss = next(i for i in range(20) if nodes[i] >> 4 == NODE_BOSS)
    check('the cursor starts on the first node the player can take', cursor(g) == idx[0], (cursor(g), idx))
    check('palettes: the cursor, the nodes to take, the dimmed rest, the boss',
          node_pal(g, idx[0]) == {PAL_CURSOR} and all(node_pal(g, i) == {PAL_OPEN} for i in idx[1:])
          and all(node_pal(g, i) == {PAL_DIM} for i in others) and node_pal(g, boss) == {PAL_BOSS},
          [(i, node_pal(g, i)) for i in range(20) if nodes[i]])
    seen = []
    for _ in range(len(idx) + 1):
        g.press('D', after=30)
        seen.append(cursor(g))
    check('Down goes over the nodes to take and back to the first', seen == idx[1:] + idx[:1] + idx[1:2],
          (seen, idx))
    g.press('U', after=30)
    check('Up goes back', cursor(g) == idx[0], cursor(g))
    g.press('U', after=30)
    check('Up from the first goes to the last', cursor(g) == idx[-1], (cursor(g), idx))
    g.press('B', after=30)
    lv = g.rd('wPartyMon1Level')
    t = info(g)
    check('the info box: the node\'s name, the party\'s level now and after it',
          t[0] == 'Pok mon' and t[1] == 'Pick 1 of 3 to' and t[3] == f'Party: Lv{lv} to {lv + 1}', t)  # (stage 1's first column)
    g.press('R', after=30)
    col1 = cursor(g)
    g.press('A', after=60)
    check('Right looks at the next column; A does nothing on a node that can\'t be taken yet',
          col1 // 4 == 1 and nodes[col1] and loop.at_menu(g) and g.rd('wRunNode') == 0 and cursor(g) == col1,
          (col1, g.rd('wRunNode')))
    column = [i for i in range(4, 8) if nodes[i]]
    seen = [cursor(g)]
    for _ in range(4):
        g.press('D', after=30)
        seen.append(cursor(g))
    check('looking around, Down goes over the column and stops at its last node',
          seen[-1] == column[-1] and all(i in column for i in seen), (seen, column))
    for _ in range(5):
        g.press('R', after=30)
    t = info(g)
    # (a boss Pokémon is two levels above the party, a trainer's team one)
    raid = g.rd('wRunStage') in loop.STAGE_RAIDS
    lv_boss = loop.node_level_past(g, 3) + (2 if raid else 1)
    check('Right ends on the boss: its name, its type and its level (a trainer: its team\'s)',
          cursor(g) == boss and t[0] == 'Boss' and t[1].strip() and t[2].endswith(' type')
          and t[3] == (f'Its level: Lv{lv_boss}' if raid else f'Its team: Lv{lv_boss}'),
          (cursor(g), t))
    g.press('SEL', after=60)
    check('SELECT does nothing on the boss', loop.at_menu(g) and 'Skip' not in ' '.join(info(g)))
    g.press('L', after=30)
    g.press('B', after=30)
    check('B goes back to the first node to take', cursor(g) == idx[0], cursor(g))

    # ---- taking a node: the trail
    g.press('A', after=200)
    for _ in range(60):  # (a wild stop: left through Mew)
        if loop.where(g) != loop.NODE_MAP:
            break
        g.frames(10)
    loop.leave_stop(g)
    loop.to_menu(g)
    g.frames(30)
    idx2, _ = loop.choices(g)
    gaps = route_pals(g)
    check('after a node: it\'s on the trail, the next nodes are open, the cursor on the first',
          node_pal(g, idx[0]) == {PAL_TRAIL} and cursor(g) == idx2[0] and node_pal(g, idx2[0]) == {PAL_CURSOR}
          and all(node_pal(g, i) == {PAL_OPEN} for i in idx2[1:])
          and all(node_pal(g, i) == {PAL_DIM} for i in idx[1:]), (idx, idx2, node_pal(g, idx[0])))
    check('the routes from where the player is are in the open palette, the others dimmed',
          PAL_OPEN in gaps[0] and all(p == {PAL_DIM} for p in gaps[1:]), gaps)
    check('the party\'s level in the info box follows', info(g)[3].startswith(f'Party: Lv{lv + 1} to '), info(g))
    after = 'map_after.state'
    g.save(after)

    # ---- the second node taken: the route between the two is the trail's
    g.press('A', after=200)
    for _ in range(40):
        if loop.at_menu(g) or loop.where(g) != loop.NODE_MAP:
            break
        g.press('A', after=60)
    if loop.where(g) != loop.NODE_MAP:
        loop.leave_stop(g)
    loop.to_menu(g)
    g.frames(30)
    gaps = route_pals(g)
    check('the route between two nodes taken is in the trail\'s palette; the open ones are the next',
          PAL_TRAIL in gaps[0] and PAL_OPEN not in gaps[0] and PAL_OPEN in gaps[1]
          and node_pal(g, idx2[0]) == {PAL_TRAIL}, gaps)

    # ---- SELECT and the Skip Ticket
    g.load(after)
    g.press('SEL', after=60)
    check('SELECT without a Skip Ticket does nothing', loop.at_menu(g) and 'Skip' not in ' '.join(info(g)))
    g.wr('wSkipTickets', 1)
    g.press('SEL', after=60)
    asked = 'Skip Ticket' in ' '.join(info(g))
    g.press('B', after=60)
    check('SELECT with one asks; B keeps it', asked and g.rd('wSkipTickets') == 1 and loop.at_menu(g)
          and info(g)[3].startswith('Party'), info(g))
    node = g.rd('wRunNode')
    g.press('SEL', after=60)
    g.press('A', after=120)
    t = ' '.join(g.screen_text().split())
    loop.to_menu(g)
    g.frames(30)
    check('A skips the node: the ticket used, the next column, the level raised',
          'Skipped' in t and g.rd('wSkipTickets') == 0 and g.rd('wRunNode') != node
          and g.rd('wRunNode') & 7 == idx2[0] // 4 and loop.where(g) == loop.NODE_MAP
          and loop.choices(g)[0] == loop.expected_choices(g)
          and g.rd('wPartyMon1Level') == loop.node_level(g), (t[-30:], g.rd('wSkipTickets'), g.rd('wRunNode')))

    # ---- START's menu
    g.load(after)
    g.press('START', after=60)
    t = ' '.join(g.screen_text().split())
    check('START opens the menu', all(w in t for w in ('Map', 'Party', 'Pack', 'Charms', 'Run info', 'Give up')), t[:60])
    g.press('B', after=60)
    check('B closes it', loop.at_menu(g))
    # the menu is open when the map comes up (here: back from Run info), on Map
    loop.menu_entry(g, loop.MENU_INFO)
    up = False
    for _ in range(40):
        t = ' '.join(g.screen_text().split())
        if 'Give up' in t and 'Map' in t:
            up = True
            break
        g.press('B', after=40)
    g.frames(30)
    was_open = up and not loop.at_menu(g) and g.rd('wMenuCursorY') == 1
    g.press('A', after=60)
    check('the map comes up with its menu open on Map; A closes it', was_open and loop.at_menu(g), (up, was_open))
    for entry, word, name in ((loop.MENU_PARTY, '0123456789', 'the party'), (loop.MENU_PACK, 'Cancel', 'the Pack'),
                              (loop.MENU_CHARMS, 'Cancel', 'the charms')):
        loop.menu_entry(g, entry, after=200)
        opened = word in ' '.join(g.screen_text().split()) and not loop.at_menu(g)
        for _ in range(6):
            if loop.at_menu(g):
                break
            g.press('B', after=120)
        g.frames(30)
        idx3, _ = loop.choices(g)
        check(f'{name} opens from the menu and comes back to the map',
              opened and loop.at_menu(g) and cursor(g) == idx3[0] == idx2[0]
              and tilemap(g)[1:12] == expected_map(*stage_data(g), g.rd('wRunStage')), (opened, cursor(g), idx3))
    # a charm given from the map
    loop.drop_start_charm(g)
    g.wr('wCharmsOwned', [1] + [0] * 15)
    loop.menu_entry(g, loop.MENU_CHARMS, after=200)
    for key in ('A', 'A', 'A', 'A', 'A'):
        if g.rd('wPartyMon1Charm'):
            break
        g.press(key, after=150)
    for _ in range(8):
        if loop.at_menu(g):
            break
        g.press('B', after=120)
    check('a charm can be put on from the map\'s menu', g.rd('wPartyMon1Charm') == 1 and loop.at_menu(g),
          g.rd('wPartyMon1Charm'))
    loop.menu_entry(g, loop.MENU_GIVE_UP)
    asked = 'Give up' in g.screen_text()
    g.press('B', after=90)
    loop.to_menu(g)
    check('Give up asks first; No comes back to the map', asked and loop.at_menu(g) and g.rd('wRunFlags') & 1)

    passed = sum(ok for _, ok in stops.RESULTS)
    print(f'{passed}/{len(stops.RESULTS)} passed')
    sys.exit(0 if passed == len(stops.RESULTS) else 1)


if __name__ == '__main__':
    main()
