"""Crystal Mirage's M1 run loop (engine/events/mirage_run.asm and the MIRAGE maps).

Celebi on the hub starts a classic run: run flags set, party cleared then given the
starter, and the node map is reached with a checkpoint save. Next stop goes to the
placeholder stop and back, marking node 0 done. Continue from the checkpoint save
comes back to the node map with the progress kept. Give up ends the run and goes to
the hub.

usage: test_run_loop.py ROM SYM STATE   (STATE: an overworld state, as boot.py makes)
"""
import os
import sys

from harness import H

ROM, SYM, STATE = sys.argv[1:4]
RESULTS = []
RUN_ACTIVE, RUN_CLASSIC = 1, 2  # game/constants/run_constants.asm


def check(name, ok, info=''):
    RESULTS.append((name, ok))
    print(('PASS ' if ok else 'FAIL ') + name + (f'  [{info}]' if info else ''), flush=True)


def where(g):
    return g.rd('wMapGroup'), g.rd('wMapNumber')


def state(g):
    return dict(map=where(g), party=g.rd('wPartyCount'), run=g.rd('wRunFlags'), node=g.rd('wRunNode'),
                done=g.rd('wRunStageDone'))


def to_node_menu(g):
    for _ in range(8):
        if 'Where to' in g.screen_text():
            return True
        g.press('A', after=120)
    return 'Where to' in g.screen_text()


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    hub = where(g)
    g.run_script('TestScript:\n\twarp HUB_SHORE, 10, 7\n\tend\n'); g.frames(200)
    g.press('U', hold=3, after=30); g.press('A', after=120)
    check('Celebi offers a run', 'Start a run' in g.screen_text() or 'run' in g.screen_text().lower())
    g.press('A', after=150)
    check('mode menu shows Casual and Classic', 'Casual' in g.screen_text() and 'Classic' in g.screen_text())
    g.press('D', after=20); g.press('A', after=150)
    s = state(g)
    check('classic run started', s['run'] == RUN_ACTIVE | RUN_CLASSIC and s['party'] == 0, s)
    for _ in range(25):
        g.press('A', after=90)
        if where(g)[1] == 3:
            break
        if 'nickname' in g.screen_text().lower():
            g.press('B', after=60)
    g.frames(200)
    s = state(g)
    check('node map reached with the starter', s['map'][1] == 3 and s['party'] == 1, s)
    check('checkpoint text shown', 'remember' in g.screen_text(), g.screen_text()[-60:])
    check('node menu shown', to_node_menu(g))

    g.press('A', after=200)
    for _ in range(6):
        g.press('A', after=120)
        if where(g)[1] == 3 and 'Where to' in g.screen_text():
            break
    s = state(g)
    check('a stop marks node 0 done and comes back', s['map'][1] == 3 and s['node'] == 1 and s['done'] == 1, s)
    with open('run_loop.sav', 'wb') as f:
        f.write(bytes(g.cart_ram()))

    g = H(ROM, 'run_loop.sav', SYM)
    g.frames(600)
    for _ in range(3):
        g.press('START', after=120)
    for _ in range(8):
        g.press('A', after=150)
        if g.rd('wMapGroup') and 'Where to' in g.screen_text():
            break
    s = state(g)
    check('Continue lands on the node map with the progress', s['map'][1] == 3 and 'Where to' in g.screen_text()
          and s['node'] == 1 and s['run'] & RUN_ACTIVE, s)

    g.press('D', after=20); g.press('A', after=150)
    check('Give up asks first', 'Give up' in g.screen_text())
    g.press('A', after=150)
    for _ in range(6):
        g.press('A', after=150)
        if where(g)[1] == 2:
            break
    g.frames(200)
    s = state(g)
    check('Give up ends the run on the hub', s['map'] == hub and not s['run'] & RUN_ACTIVE, s)

    os.remove('run_loop.sav')
    bad = [n for n, ok in RESULTS if not ok]
    print(f'{len(RESULTS) - len(bad)}/{len(RESULTS)} passed')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
