#!/usr/bin/env python3
"""Builds the title screen's scene from its colour pictures.

    python3 tools/title_scene.py .            write the generated files
    python3 tools/title_scene.py . --check    fail if they are out of date

Reads (all in gfx/title/):
    scene.png    160x64: the picture below the logo, without the Pokemon
    celebi.png   the Pokemon on the left, on the sky colour
    mew.png      the Pokemon on the right, on the sky colour
    title.pal    the palettes; the scene may use BG palettes SCENE_PALS

Writes:
    scene_static.png   tiles that never change (VRAM bank 0, from tile STATIC_TILE)
    scene_anim.png     tiles of the cells the floating Pokemon touch (VRAM bank 1)
    scene_map.asm      attributes, one tilemap per frame and the frame order

Every 8x8 cell must fit one palette in all frames. The pictures use the palettes' exact
colours (a 5-bit value v is v * 8 + v / 4 in the picture). Colour 0 of every scene
palette is the sky colour, which is also the Pokemon pictures' background.
"""
import os
import re
import sys

from PIL import Image

SCENE_W, SCENE_H = 20, 8          # cells
SCENE_PALS = (0, 3, 4, 5, 6)      # BG palettes the scene may use
STATIC_TILE = 0x1c                # first free tile after the logo in vTiles2, bank 0
STATIC_MAX = 0x7f - STATIC_TILE   # tile $7f stays blank
ANIM_MAX = 256

# name, x, y of the picture's top left corner in scene.png
MONS = (('celebi', 22, 3), ('mew', 102, 4))
# how far down each Pokemon is in each frame, and the order the frames play in
FRAMES = ((0, 2), (1, 1), (2, 0))
FRAME_ORDER = (0, 1, 2, 1)


def read_palettes(path):
	colors = []
	with open(path, encoding='utf-8') as f:
		for line in f:
			m = re.match(r'\s*RGB\s+(\d+)\s*,\s*(\d+)\s*,\s*(\d+)', line)
			if m:
				colors.append(tuple(int(v) for v in m.groups()))
	return [colors[i * 4:i * 4 + 4] for i in range(8)]


def load(path):
	im = Image.open(path).convert('RGB')
	w, h = im.size
	data = im.tobytes()
	return w, h, [[tuple(v >> 3 for v in data[(y * w + x) * 3:(y * w + x) * 3 + 3])
	               for x in range(w)] for y in range(h)]


def build(root):
	gfx = os.path.join(root, 'gfx', 'title')
	pals = read_palettes(os.path.join(gfx, 'title.pal'))
	sky = pals[SCENE_PALS[0]][0]
	for p in SCENE_PALS:
		if pals[p][0] != sky:
			sys.exit(f'title.pal: palette {p}\'s first colour must be the sky colour {sky}')

	w, h, scene = load(os.path.join(gfx, 'scene.png'))
	if (w, h) != (SCENE_W * 8, SCENE_H * 8):
		sys.exit(f'scene.png must be {SCENE_W * 8}x{SCENE_H * 8}')
	mons = [(x, y) + load(os.path.join(gfx, name + '.png')) for name, x, y in MONS]

	frames = []
	for offsets in FRAMES:
		pic = [row[:] for row in scene]
		for (x0, y0, mw, mh, mon), dy in zip(mons, offsets):
			for y in range(mh):
				for x in range(mw):
					if mon[y][x] != sky:
						pic[y0 + dy + y][x0 + x] = mon[y][x]
		frames.append(pic)

	def cell(pic, cx, cy):
		return tuple(pic[cy * 8 + j][cx * 8 + i] for j in range(8) for i in range(8))

	errors = []
	static_tiles, anim_tiles = [], []
	attrs = [[0] * SCENE_W for _ in range(SCENE_H)]
	maps = [[[0] * SCENE_W for _ in range(SCENE_H)] for _ in frames]
	pending = []  # static cells, placed once the animated tiles are counted
	for cy in range(SCENE_H):
		for cx in range(SCENE_W):
			cells = [cell(pic, cx, cy) for pic in frames]
			used = set().union(*cells)
			pal = next((p for p in SCENE_PALS if used <= set(pals[p])), None)
			if pal is None:
				errors.append(f'cell ({cx}, {cy}) (x {cx * 8}, y {cy * 8}): colours '
				              f'{sorted(used)} fit no scene palette')
				continue
			attrs[cy][cx] = pal
			tiles = [tuple(pals[pal].index(c) for c in data) for data in cells]
			if len(set(tiles)) == 1:
				pending.append((cx, cy, tiles[0]))
				continue
			attrs[cy][cx] |= 8  # VRAM bank 1
			for f, tile in enumerate(tiles):
				if tile not in anim_tiles:
					anim_tiles.append(tile)
				maps[f][cy][cx] = (0x80 + anim_tiles.index(tile)) & 0xff
	if errors:
		sys.exit('\n'.join(errors))

	for cx, cy, tile in pending:
		if tile not in static_tiles:
			static_tiles.append(tile)
		n = static_tiles.index(tile)
		if n < STATIC_MAX:
			value = STATIC_TILE + n
		else:
			# no room left in bank 0: after the animated tiles in bank 1
			if tile not in anim_tiles:
				anim_tiles.append(tile)
			value = (0x80 + anim_tiles.index(tile)) & 0xff
			attrs[cy][cx] |= 8
		for m in maps:
			m[cy][cx] = value
	static_tiles = static_tiles[:STATIC_MAX]
	if len(anim_tiles) > ANIM_MAX:
		sys.exit(f'too many tiles: {len(anim_tiles)} in bank 1 (at most {ANIM_MAX})')

	def sheet(tiles):
		rows = max(1, (len(tiles) + 15) // 16)
		im = Image.new('P', (128, rows * 8), 0)
		im.putpalette([255, 255, 255, 170, 170, 170, 85, 85, 85, 0, 0, 0])
		for n, tile in enumerate(tiles):
			for i, v in enumerate(tile):
				im.putpixel((n % 16 * 8 + i % 8, n // 16 * 8 + i // 8), v)
		return im

	def rows(grid):
		return ''.join('\tdb ' + ', '.join(f'${v:02x}' for v in row) + '\n' for row in grid)

	asm = ('; Generated by tools/title_scene.py from scene.png, celebi.png, mew.png and title.pal.\n'
	       '\n'
	       f'\tassert TITLE_SCENE_STATIC_TILE == ${STATIC_TILE:02x}\n'
	       '\n'
	       f'; {len(static_tiles)} tiles in scene_static.png, {len(anim_tiles)} in scene_anim.png\n'
	       '\n'
	       'TitleSceneAttrs:\n' + rows(attrs) + '\n'
	       'TitleSceneFrames:\n')
	for f, m in enumerate(maps):
		asm += f'; frame {f}\n' + rows(m)
	asm += ('\nTitleSceneFrameOrder:\n\tdb ' + ', '.join(str(f) for f in FRAME_ORDER) + '\n'
	        f'\tassert {len(FRAME_ORDER)} == 4\n')
	return {
		os.path.join(gfx, 'scene_static.png'): sheet(static_tiles),
		os.path.join(gfx, 'scene_anim.png'): sheet(anim_tiles),
		os.path.join(gfx, 'scene_map.asm'): asm,
	}


def main():
	args = [a for a in sys.argv[1:] if a != '--check']
	check = '--check' in sys.argv[1:]
	root = args[0] if args else '.'
	stale = []
	for path, new in build(root).items():
		if isinstance(new, str):
			old = None
			if os.path.exists(path):
				with open(path, encoding='utf-8', newline='') as f:
					old = f.read().replace('\r\n', '\n')
			if old != new:
				stale.append(path)
				if not check:
					with open(path, 'w', encoding='utf-8', newline='\n') as f:
						f.write(new)
		else:
			old = None
			if os.path.exists(path):
				im = Image.open(path)
				old = (im.size, im.convert('L').tobytes())
			if old != (new.size, new.convert('L').tobytes()):
				stale.append(path)
				if not check:
					new.save(path)
	if check and stale:
		sys.exit('out of date (run tools/title_scene.py): ' + ', '.join(stale))
	if not check:
		print('written: ' + (', '.join(os.path.basename(p) for p in stale) or 'nothing changed'))


if __name__ == '__main__':
	main()
