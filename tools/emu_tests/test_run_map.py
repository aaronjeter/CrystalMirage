"""Crystal Mirage's node map (roguelike-m3.md, roguelike-fights.md; engine/events/mirage_map.asm).

Checks that:
  - the screen draws every stage as its data says, for SEEDS seeds x 9 stages, with the
    stage's start at the bottom, on arrival and after looking up to the last row: each node
    in view at its place, each route between two rows of stops straight up or to the next
    slot (read back from the tiles alone, so no route can be mistaken for another), the
    routes to the boss, an arrow where rows are out of view, and nothing else on the map;
  - the palettes: the nodes the player can take, the cursor, the dimmed rest, the boss;
    after a node is taken, the trail and the routes from where the player is;
  - the cursor: Left and Right go over the nodes the player can take, Up and Down look at
    the other rows (then Left and Right over the row, the view following), B goes back; A
    takes only a node the player can take;
  - the info box: a node's name, the party's level now and after it, a line about it; the
    boss's name, its team's level (the level MirageLoadBoss then gives it) and its type;
  - SELECT: nothing without a Skip Ticket or on the boss; with one it asks, B keeps the
    ticket, A skips the node (the ticket used, the next row, the party's level raised);
  - START's menu: Map closes it; the party, the Pack and the charms open and come back (to
    the menu, then the map); Run info; Give up asks first; the map comes up with the menu open.

usage: test_run_map.py ROM SYM STATE [SEEDS]   (STATE: an overworld state, as boot.py makes)
"""
import random
import re
import sys

from harness import H
import test_run_loop as loop
import test_run_stops as stops
from test_run_stops import check, take

ROM, SYM, STATE = sys.argv[1:4]
SEEDS = int(sys.argv[4]) if len(sys.argv) > 4 else 40

# the tiles (mirage_map.asm): groups of 8, a group's first tile + the lines the tile holds
ROUTE_A, ROUTE_B, ROUTE_M, BOSS_L, BOSS_R = 0x40, 0x48, 0x50, 0x58, 0x60
STRAIGHT, EAST, WEST = 1, 2, 4
RUN_EAST, RUN_WEST = 1, 2
BOSS_UP, BOSS_DOWN, BOSS_LINE = 1, 2, 4
BLANK, ARROW_UP, ARROW_DOWN = 0x7f, 0xd8, 0xee
COLUMNS, ROWS_SHOWN, MAP_TOP, MAP_END = 7, 4, 1, 14  # the map's rows on the screen: MAP_TOP to MAP_END - 1
PAL_TEXT, PAL_OPEN, PAL_DIM, PAL_TRAIL, PAL_CURSOR, PAL_BOSS = 7, 1, 2, 3, 4, 5
ICON_HIDDEN, ICON_CENTER, ICON_WILD_BOSS, ICON_BOSS, ICON_CHAMPION, ICON_PICK = 10, 11, 12, 13, 14, 15
NODE_WILD, NODE_TRAINER, NODE_ITEM, NODE_EVENT, NODE_CENTER, NODE_WILD_BOSS, NODE_BOSS, NODE_PACT, NODE_PICK = range(1, 10)


def view_of(g):
    """The row of the map (a column of wStageNodes) shown lowest."""
    return g.rd(f'wStringBuffer5+{7 + COLUMNS}')


def place(i, view):
    """Where node i's icon starts (y, x), or None if its row is out of view."""
    up = i // 4 - view
    return (MAP_END - 2 - 3 * up, 1 + 5 * (i % 4)) if 0 <= up < ROWS_SHOWN else None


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
    if kind == NODE_TRAINER and param:
        return 42  # the pair's icon, among the route tiles
    return {NODE_WILD: 0, NODE_TRAINER: 1, NODE_EVENT: ICON_HIDDEN, NODE_CENTER: ICON_CENTER,
            NODE_WILD_BOSS: ICON_WILD_BOSS, NODE_BOSS: ICON_CHAMPION if stage == 9 else ICON_BOSS,
            NODE_PACT: ICON_HIDDEN, NODE_PICK: ICON_PICK}[kind]


def edge_list(nodes, edges):
    return {(i, (i // 4 + 1) * 4 + t) for i in range((COLUMNS - 1) * 4) if nodes[i] for t in range(4) if edges[i] >> t & 1}


def expected_map(nodes, edges, stage, view):
    """The map's rows of the tilemap, from the stage's data and the view."""
    m = [[BLANK] * 20 for _ in range(18)]

    def lines(y, x, base, bits):
        m[y][x] = (base if m[y][x] == BLANK else m[y][x]) | bits
    for i, byte in enumerate(nodes):
        if byte and place(i, view):
            (y, x), t = place(i, view), icon_of(byte, stage) * 2
            m[y][x], m[y][x + 1], m[y + 1][x], m[y + 1][x + 1] = t, t + 1, t + 32, t + 33
    for a, b in sorted(edge_list(nodes, edges)):
        if not place(a, view):
            continue
        y, x = place(a, view)
        y -= 1  # the row of routes over the node
        s, t = a % 4, b % 4
        if a // 4 == COLUMNS - 2:  # to the boss: a shared line
            if s == t:
                lines(y, x, BOSS_L, BOSS_UP | BOSS_DOWN)
                lines(y, x + 1, BOSS_R, BOSS_UP | BOSS_DOWN)
                continue
            step = 1 if t > s else -1
            near, far = (x + 1, x) if step > 0 else (x, x + 1)  # the node's tile on the boss's side, the other
            lines(y, far, BOSS_L if step > 0 else BOSS_R, BOSS_DOWN)
            lines(y, near, BOSS_R if step > 0 else BOSS_L, BOSS_DOWN | BOSS_LINE)
            bx = 1 + 5 * t
            bnear, bfar = (bx, bx + 1) if step > 0 else (bx + 1, bx)
            for xx in range(near + step, bnear, step):
                role = (xx - 1) % 5
                lines(y, xx, BOSS_L if role == 0 else BOSS_R if role == 1 else ROUTE_M,
                      BOSS_LINE if role < 2 else RUN_EAST)
            lines(y, bnear, BOSS_L if step > 0 else BOSS_R, BOSS_UP | BOSS_LINE)
            lines(y, bfar, BOSS_R if step > 0 else BOSS_L, BOSS_UP)
        elif s == t:
            lines(y, x, ROUTE_B, STRAIGHT)
            lines(y, x + 1, ROUTE_A, STRAIGHT)
        elif t == s + 1:
            lines(y, x + 1, ROUTE_A, EAST)
            for xx in range(x + 2, x + 5):
                lines(y, xx, ROUTE_M, RUN_EAST)
            lines(y, x + 5, ROUTE_B, EAST)
        else:
            assert t == s - 1, (a, b)
            lines(y, x, ROUTE_B, WEST)
            for xx in range(x - 3, x):
                lines(y, xx, ROUTE_M, RUN_WEST)
            lines(y, x - 4, ROUTE_A, WEST)
    if view:
        m[MAP_END - 1][19] = ARROW_DOWN
    if view < COLUMNS - ROWS_SHOWN:
        m[MAP_TOP][19] = ARROW_UP
    return m[MAP_TOP:MAP_END]


def read_routes(m, view):
    """The routes between the rows of stops in view, read from the tiles alone (m: the whole
    tilemap)."""
    out = set()

    def has(y, x, base, bit):
        return 0 <= x < 20 and base <= m[y][x] < base + 8 and (m[y][x] - base) & bit
    for c in range(view, min(view + ROWS_SHOWN, COLUMNS - 2)):
        for s in range(4):
            y, x = place(c * 4 + s, view)
            y -= 1
            if has(y, x, ROUTE_B, STRAIGHT) and has(y, x + 1, ROUTE_A, STRAIGHT):
                out.add((c * 4 + s, c * 4 + 4 + s))
            if has(y, x + 1, ROUTE_A, EAST) and all(has(y, xx, ROUTE_M, RUN_EAST) for xx in range(x + 2, x + 5)) \
                    and has(y, x + 5, ROUTE_B, EAST):
                out.add((c * 4 + s, c * 4 + 4 + s + 1))
            if has(y, x, ROUTE_B, WEST) and all(has(y, xx, ROUTE_M, RUN_WEST) for xx in range(x - 3, x)) \
                    and has(y, x - 4, ROUTE_A, WEST):
                out.add((c * 4 + s, c * 4 + 4 + s - 1))
    return out


def cursor(g):
    return g.rd('wStringBuffer5')


def info(g):
    return [''.join(r).strip() for r in g.screen_text().split('\n')[15:17]]


def levels(g):
    """The numbers after "Lv" at the end of the info box's first line."""
    m = re.search(r'Lv(\d+)(?:\D(\d+))?$', info(g)[0])
    return [int(x) for x in m.groups() if x] if m else []


def node_pal(g, i):
    """The palettes of node i's icon (None: its row is out of view)."""
    a = attrmap(g)
    if not place(i, view_of(g)):
        return None
    y, x = place(i, view_of(g))
    return {a[y][x], a[y][x + 1], a[y + 1][x], a[y + 1][x + 1]}


def route_pals(g):
    """Per row of the map in view (its column of wStageNodes), the palettes of the route tiles
    over it."""
    a, m, v = attrmap(g), tilemap(g), view_of(g)
    ys = {c: place(c * 4, v)[0] - 1 for c in range(v, min(v + ROWS_SHOWN, COLUMNS - 1))}
    return {c: {a[y][x] for x in range(19) if m[y][x] != BLANK} for c, y in ys.items()}


def reopen(g):
    """Run info and back: the node map's script runs again (the stage rebuilt from the seed)."""
    loop.menu_entry(g, loop.MENU_INFO)
    for _ in range(200):
        if loop.at_menu(g):
            break
        g.press('B', after=40)
    g.frames(20)


def stage_data(g):
    return list(g.rd('wStageNodes', COLUMNS * 4)), list(g.rd('wStageEdges', COLUMNS * 4))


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
    bad_map, bad_routes, bad_head, bad_view, shapes, views = [], [], [], [], set(), set()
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
            seen = set()
            for look in (False, True):
                if look:  # up to the last row
                    for _ in range(COLUMNS):
                        g.press('U', after=12)
                    g.frames(20)
                m, v = tilemap(g), view_of(g)
                if not place(cursor(g), v) and len(bad_view) < 3:
                    bad_view.append((seed, stage, cursor(g), v))
                if m[MAP_TOP:MAP_END] != expected_map(nodes, edges, stage, v) and len(bad_map) < 3:
                    bad_map.append((seed, stage, v))
                seen |= read_routes(m, v)
            views.add(v)
            want = {(a, b) for a, b in edge_list(nodes, edges) if a < (COLUMNS - 2) * 4}
            if seen != want and len(bad_routes) < 3:
                bad_routes.append((seed, stage, sorted(seen ^ want)))
            head = ''.join(g.screen_text().split('\n')[0]).split()
            ok = head == ['Champion'] if stage == 9 else head[:2] == ['Stage', str(stage)] and head[2] in themes
            if not ok and len(bad_head) < 3:
                bad_head.append((seed, stage, head))
            shapes.add((sum(1 for n in nodes[:(COLUMNS - 1) * 4] if n), any(nodes[c * 4 + 3] for c in range(COLUMNS - 1)), stage == 9))
    check(f'{SEEDS * 9} stages are drawn as their data says (icons, routes, nothing else)', not bad_map, bad_map)
    check('the routes between stops can be read back from the tiles alone', not bad_routes, bad_routes)
    check('the view follows the cursor up to the last row (the boss in view)',
          not bad_view and views == {COLUMNS - ROWS_SHOWN}, (bad_view, views))
    check('the header names the stage and its theme ("Champion" for the last)', not bad_head, bad_head)
    check('the stages drawn include side nodes, 2-lane columns and the Champion\'s',
          any(s[1] for s in shapes) and any(s[2] for s in shapes) and len({s[0] for s in shapes}) > 4, len(shapes))

    # ---- palettes and the cursor, at a stage's start
    g.load(menu)
    nodes, edges = stage_data(g)
    idx, kinds = loop.choices(g)
    others = [i for i in range(COLUMNS * 4) if nodes[i] and i not in idx and nodes[i] >> 4 != NODE_BOSS]
    boss = next(i for i in range(COLUMNS * 4) if nodes[i] >> 4 == NODE_BOSS)
    check('the cursor starts on the first node the player can take', cursor(g) == idx[0], (cursor(g), idx))
    check('palettes: the cursor, the nodes to take, the dimmed rest (the boss is out of view)',
          node_pal(g, idx[0]) == {PAL_CURSOR} and all(node_pal(g, i) == {PAL_OPEN} for i in idx[1:])
          and all(node_pal(g, i) in ({PAL_DIM}, None) for i in others) and node_pal(g, boss) is None,
          [(i, node_pal(g, i)) for i in range(COLUMNS * 4) if nodes[i]])
    seen = []
    for _ in range(len(idx) + 1):
        g.press('R', after=30)
        seen.append(cursor(g))
    check('Right goes over the nodes to take and back to the first', seen == idx[1:] + idx[:1] + idx[1:2],
          (seen, idx))
    g.press('L', after=30)
    check('Left goes back', cursor(g) == idx[0], cursor(g))
    g.press('L', after=30)
    check('Left from the first goes to the last', cursor(g) == idx[-1], (cursor(g), idx))
    g.press('B', after=30)
    lv = g.rd('wPartyMon1Level')
    t = info(g)
    check('the info box: the node\'s name, the party\'s level now and after it, a line about it',
          t[0].startswith('Pok mon ') and levels(g) == [lv, lv + 1] and t[1] == '1 of 3 joins you.', t)  # (stage 1's first row)
    g.press('U', after=30)
    col1 = cursor(g)
    g.press('A', after=60)
    check('Up looks at the next row; A does nothing on a node that can\'t be taken yet',
          col1 // 4 == 1 and nodes[col1] and loop.at_menu(g) and g.rd('wRunNode') == 0 and cursor(g) == col1,
          (col1, g.rd('wRunNode')))
    column = [i for i in range(4, 8) if nodes[i]]
    seen = [cursor(g)]
    for _ in range(4):
        g.press('R', after=30)
        seen.append(cursor(g))
    check('looking around, Right goes over the row and stops at its last node',
          seen[-1] == column[-1] and all(i in column for i in seen), (seen, column))
    for _ in range(COLUMNS):
        g.press('U', after=30)
    t = info(g)
    # (a boss Pokémon is two levels above the party, a trainer's team one)
    raid = g.rd('wRunStage') in loop.STAGE_RAIDS
    lv_boss = loop.node_level_past(g, COLUMNS - 2) + (2 if raid else 1)
    check('Up ends on the boss, in view: its name, its level (a trainer: its team\'s) and its type',
          cursor(g) == boss and place(boss, view_of(g)) and len(t[0].split()) >= 2 and levels(g) == [lv_boss]
          and t[1].endswith(' type'), (cursor(g), view_of(g), t))
    g.press('SEL', after=60)
    check('SELECT does nothing on the boss', loop.at_menu(g) and 'Skip' not in ' '.join(info(g)))
    g.press('D', after=30)
    check('Down from the boss: the view stays, the boss in its own palette',
          cursor(g) // 4 == COLUMNS - 2 and view_of(g) == COLUMNS - ROWS_SHOWN and node_pal(g, boss) == {PAL_BOSS},
          (cursor(g), view_of(g), node_pal(g, boss)))
    g.press('B', after=30)
    check('B goes back to the first node to take, the view to the start', cursor(g) == idx[0] and view_of(g) == 0,
          (cursor(g), view_of(g)))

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
          PAL_OPEN in gaps[0] and all(p == {PAL_DIM} for c, p in gaps.items() if c), gaps)
    check('the party\'s level in the info box follows', levels(g)[:1] == [lv + 1], info(g))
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
    arrived = view_of(g)
    g.press('D', after=30)
    g.press('D', after=30)  # look back down to the first row
    gaps = route_pals(g)
    check('the view starts at the row the player is at; looking back down, the route between two nodes taken '
          'is in the trail\'s palette and the open ones are the next',
          arrived == 1 and view_of(g) == 0 and PAL_TRAIL in gaps[0] and PAL_OPEN not in gaps[0]
          and PAL_OPEN in gaps[1] and node_pal(g, idx2[0]) == {PAL_TRAIL}, (arrived, view_of(g), gaps))

    # ---- SELECT and the Skip Ticket
    g.load(after)
    g.press('SEL', after=60)
    check('SELECT without a Skip Ticket does nothing', loop.at_menu(g) and 'Skip' not in ' '.join(info(g)))
    g.wr('wSkipTickets', 1)
    g.press('SEL', after=60)
    asked = 'Skip Ticket' in ' '.join(info(g))
    g.press('B', after=60)
    check('SELECT with one asks; B keeps it', asked and g.rd('wSkipTickets') == 1 and loop.at_menu(g)
          and len(levels(g)) == 2, info(g))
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
              and tilemap(g)[MAP_TOP:MAP_END] == expected_map(*stage_data(g), g.rd('wRunStage'), view_of(g)),
              (opened, cursor(g), idx3))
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

    # the Champion's stage
    g.load(menu)
    g.wr('wRunStage', 9)
    g.wr('wRunNode', 0)
    loop.menu_entry(g, loop.MENU_GIVE_UP)
    g.press('B', after=60)
    g.frames(120)
    loop.to_menu(g)
    for _ in range(COLUMNS):
        g.press('U', after=30)
    check('the Champion is at the party\'s level', levels(g) == [g.rd('wBaseLevel')] == [68], (info(g), g.rd('wBaseLevel')))

    passed = sum(ok for _, ok in stops.RESULTS)
    print(f'{passed}/{len(stops.RESULTS)} passed')
    sys.exit(0 if passed == len(stops.RESULTS) else 1)


if __name__ == '__main__':
    main()
