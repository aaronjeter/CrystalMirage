"""Crystal Mirage's run box (M5 session 3, claude/roguelike-m5.md).

Checks that:
  - a run starts on box 1 (wCurBox 0);
  - with a full party, new Pokemon go to box 1, and only box 1: once its 20 are full,
    the storage system reports full (NewStorageBoxPointer: carry) though other boxes
    are empty;
  - a catch then is refused ("full") and the party stays at 6.

usage: test_run_box.py ROM SYM STATE   (STATE: an overworld state, as boot.py makes)
"""
import sys

from harness import H
import test_run_loop as loop
import test_run_stops as stops
from test_run_stops import asm, check, take, battle_menu, throw_trial_ball, wild_battle

ROM, SYM, STATE = sys.argv[1:4]
NODE_WILD = 1


def storage_full(g):
    asm(g, '\tfarcall NewStorageBoxPointer\n\tld a, 0\n\tjr nc, .no\n\tinc a\n.no\n\tld [wStringBuffer5], a\n',
        farcalls=('NewStorageBoxPointer',), labels=('wStringBuffer5',))
    return g.rd('wStringBuffer5') == 1


def give(g, n):
    for k in range(0, n, 8):
        body = ''.join('\tgivepoke RATTATA, 5\n' for _ in range(min(8, n - k)))
        g.run_script(f'TestScript:\n{body}\tend\n')
        g.frames(30)
        for _ in range(400):
            if not g.rd('wScriptRunning'):
                break
            if 'nickname' in g.screen_text().lower():
                g.press('B', after=40)
            else:
                g.press('A', after=30)
        g.frames(60)


def main():
    g = H(ROM, None, SYM)
    g.load(STATE)
    g.wr('wCurBox', 3)
    loop.start_run(g, classic=True)
    loop.to_menu(g)
    check('a run starts on box 1', g.rd('wCurBox') == 0, g.rd('wCurBox'))
    take(g, NODE_WILD)
    stops.hold_spawns(g)
    g.frames(60)
    give(g, 5)
    check('the party fills to 6', g.rd('wPartyCount') == 6, g.rd('wPartyCount'))
    give(g, 19)
    check('19 more: the storage system still has room', not storage_full(g))
    give(g, 1)
    check('box 1 full (20): the storage system is full in a run, other boxes empty',
          storage_full(g) and g.rd('wCurBox') == 0)
    wild_battle(g)
    t = throw_trial_ball(g)
    g.frames(120)
    check('a catch with the party and the run box full is refused',
          g.rd('wPartyCount') == 6 and not stops.stop_state(g) & stops.STOP_CAUGHT, t[-80:])

    passed = sum(ok for _, ok in stops.RESULTS)
    print(f'{passed}/{len(stops.RESULTS)} passed')
    sys.exit(0 if passed == len(stops.RESULTS) else 1)


if __name__ == '__main__':
    main()
