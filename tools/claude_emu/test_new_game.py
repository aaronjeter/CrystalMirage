"""The new game's setup pages (engine/menus/new_game_setup.asm), from the title screen's
New Game through Celebi's intro to "<PLAYER>, is it? Nice to meet you!".

Page 1 "Your Trainer": Name, Style, Color, Next. Page 2 "Your Adventure": Difficulty,
Nuzlocke, Back / Start!. Nothing is applied before Start!. Level caps are off (cap 100).

usage: test_new_game.py ROM SYM [case ...]
"""
import os
import sys

import gb
from harness import H
from battle_test import assemble_block, SCRIPT_ORG

ROM, SYM = sys.argv[1:3]
ONLY = sys.argv[3:]
RESULTS = []
SAVE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'start_save.bin')

NUZLOCKE_ON = 4  # constants/ram_constants.asm


def check(name, ok, info=''):
    RESULTS.append((name, ok))
    print(('PASS ' if ok else 'FAIL ') + name + (f'  [{info}]' if info else ''), flush=True)


def flag(g, name):
    lo, hi = assemble_block(f'\tdw {name}', 0, SCRIPT_ORG)[:2]
    ev = lo | hi << 8
    return bool(g.rd(f'wEventFlags+{ev // 8}') >> (ev % 8) & 1)


def to_page1():
    g = H(ROM, SAVE, SYM)
    g.frames(400)
    picked = False
    for i in range(6000):
        g.frames(4)
        s = g.screen_text()
        if 'Your Trainer' in s:
            break
        if 'New Game' in s and not picked:
            g.frames(60); g.press('D', hold=4, after=30); g.press('A', after=20)
            picked = True
            continue
        if i % 15 == 14:
            g.press('A', hold=2, after=2)
    g.frames(60)
    return g


def p(g, keys, after=25):
    for k in keys.split():
        g.press(k, hold=3, after=after)


def text(g):
    return g.screen_text()


def row(g, y):
    return ' '.join(text(g).split('\n')[y].split())


def finish(g):
    """After Start!: on to "Nice to meet you!" (Celebi's last line)."""
    for _ in range(300):
        g.frames(10)
        if 'Nice to meet' in text(g):
            return True
    return False


def name(g):
    out = ''
    for k in range(11):
        c = g.rd(g.sym['wPlayerName'][1] + k)
        if c == 0x50:
            break
        out += chr(c - 0x80 + ord('A')) if 0x80 <= c < 0x9a else chr(c - 0xa0 + ord('a')) if 0xa0 <= c < 0xba else '?'
    return out


def settings(g):
    return dict(
        hard_flag=flag(g, 'EVENT_HARDMODE_ENABLED'), hard=g.rd('wHardMode'),
        cap=g.rd('wLevelCap'),
        nuzlocke=bool(g.rd('wOptions2') & 1 << NUZLOCKE_ON),
        char=g.rd('wPlayerCharacter'), gender=g.rd('wPlayerGender'), name=name(g))


def case_defaults():
    g = to_page1()
    check('page 1 opens on Name with the defaults', row(g, 9) == 'Name Chris' and 'choose' in text(g), repr(row(g, 9)))
    p(g, 'START', after=80)
    check('Start on page 1 goes to page 2', 'Your Adventure' in text(g))
    check('page 2 defaults: Normal, Off',
          [row(g, y) for y in (3, 5)] == ['Difficulty Normal', 'Nuzlocke Off'], [row(g, y) for y in (3, 5)])
    p(g, 'START', after=40)
    ok = finish(g)
    s = settings(g)
    check('defaults applied', ok and not s['hard_flag']
          and s['hard'] == 1 and s['cap'] == 100 and not s['nuzlocke'], s)
    check('default trainer: Chris, named Chris', s['char'] == 1 and s['gender'] == 0 and s['name'] == 'Chris', s)


def case_everything():
    g = to_page1()
    # Style: 3 right; Color: 5 right
    p(g, 'D R R R D R R R R R')
    color = row(g, 11)
    p(g, 'START', after=80)
    # Hard, Nuzlocke On
    p(g, 'R D R')
    shown = 'faints are final' in text(g)
    # Back with B: page 1 keeps its values
    p(g, 'B', after=80)
    back_b = 'Your Trainer' in text(g) and row(g, 11) == color
    check('B on page 2 returns to page 1, values kept', back_b, f'{row(g, 11)!r} vs {color!r}')
    check('page 1 cursor is back on Next', 'adventure' in text(g))
    p(g, 'A', after=80)
    vals = [row(g, y) for y in (3, 5)]
    check('page 2 keeps its values after going back', vals == ['Difficulty Hard', 'Nuzlocke On'], vals)
    # the Back button
    p(g, 'D D')
    on_start = 'Begin your' in text(g)
    check('the buttons row starts on Start!', on_start)
    p(g, 'L A', after=80)
    check('Back button returns to page 1', 'Your Trainer' in text(g))
    p(g, 'START', after=80)
    p(g, 'D D A', after=40)
    ok = finish(g)
    s = settings(g)
    check('Nuzlocke help shown', shown)
    check('every choice applied', ok and s['hard_flag']
          and s['hard'] == 0 and s['cap'] == 100 and s['nuzlocke'], s)
    check('trainer style applied (4th character)', s['char'] == 4, s)


def case_naming():
    g = to_page1()
    p(g, 'A', after=120)
    check('A on Name opens the naming screen', 'DEL' in text(g) or 'END' in text(g))
    p(g, 'A R A R A')
    p(g, 'START', after=40); p(g, 'A', after=200)
    typed = row(g, 9)
    check('typed name shown on page 1', 'Your Trainer' in text(g) and typed.endswith('Abc'), repr(typed))
    p(g, 'D R', after=25)
    check('changing style keeps a typed name', row(g, 9).endswith('Abc'), repr(row(g, 9)))
    p(g, 'START', after=80); p(g, 'START', after=40)
    finish(g)
    check('typed name applied', name(g) == 'Abc', name(g))
    # an untyped name follows the style
    g = to_page1()
    p(g, 'D R')
    check('untyped name follows the style', not row(g, 9).endswith('Chris'), repr(row(g, 9)))


def case_wes():
    """The sixth character: Left from Chris wraps to the last one."""
    g = to_page1()
    p(g, 'D L')
    check('Left from Chris wraps to Wes', row(g, 10) == 'Style Wes' and row(g, 9) == 'Name Wes',
          repr((row(g, 9), row(g, 10))))
    if os.environ.get('SHOTS'):
        g.shot(os.path.join(os.environ['SHOTS'], 'setup_wes.png'), 2)
    p(g, 'R')
    check('Right from Wes wraps to Chris', row(g, 10) == 'Style Chris', repr(row(g, 10)))
    p(g, 'L')
    p(g, 'START', after=80); p(g, 'START', after=40)
    ok = finish(g)
    if os.environ.get('SHOTS'):
        g.shot(os.path.join(os.environ['SHOTS'], 'intro_wes.png'), 2)
    s = settings(g)
    check('Wes applied: character 6, a boy, named Wes', ok and s['char'] == 6 and s['gender'] == 0 and s['name'] == 'Wes', s)


def main():
    gb.LIB  # the library loads with the harness
    cases = dict(defaults=case_defaults, everything=case_everything, naming=case_naming, wes=case_wes)
    for n, f in cases.items():
        if not ONLY or n in ONLY:
            f()
    bad = [n for n, ok in RESULTS if not ok]
    print(f'{len(RESULTS) - len(bad)}/{len(RESULTS)} passed')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
