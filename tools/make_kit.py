# Paints the pieces all menus are built from into one picture: assets/ui/kit.svg, and writes down
# where each piece lies: scripts/ui/kit_map.gd. KitBox stretches them, corners stay as they are.
#
#   uv run --no-project python tools/make_kit.py      afterwards let Godot import it
#
# One picture for everything keeps the menus cheap for a phone. Units are points of the 1280 by 720
# screen; Godot takes it in with two pixels for each, so it is sharp on bigger screens too.
# The look is the owner's menu concept: dark edge, thick lip below, soft gradient, light rim on top.

import math
import os

from make_icons import fill, ink, rr, pg, el, clip, line, f, body, low, shine

HERE = os.path.dirname(os.path.abspath(__file__))
SVG = os.path.join(HERE, "..", "assets", "ui", "kit.svg")
MAP = os.path.join(HERE, "..", "scripts", "ui", "kit_map.gd")
WIDE = 512
GAP = 5

# face at the top, face at the bottom, edge, lip
COLORS = {
	"gold": ("#ffe066", "#fdae1f", "#5d2a12", "#b9650f"),
	"teal": ("#3fe0c4", "#05a797", "#0b3a40", "#076a62"),
	"paper": ("#fffaf0", "#fdd694", "#5b2c1f", "#96593f"),
	"red": ("#ff9a66", "#ee5637", "#5a1f16", "#a93322"),
	"navy": ("#3f828e", "#1c4d5c", "#0c2a33", "#143f4b"),
	"wood": ("#f3a65c", "#d26c2a", "#54261a", "#7d3a22"),
	"green": ("#5be6ab", "#1dac73", "#0c463a", "#157a58"),
	"grey": ("#dcd7cf", "#b3aca2", "#6b645c", "#8d857b"),
	"lila": ("#c096f5", "#8250cc", "#35205c", "#5c3897"),
}

pieces = []  # name, w, h, room around it, the borders that keep their size, painting
defs = []


def grad(y0, y1, *stops):
	"""A gradient from top to bottom; a stop is (place, colour) or (place, colour, opacity)."""
	n = "g%d" % len(defs)
	s = "".join('<stop offset="%s" stop-color="%s"%s/>' % (f2(t[0]), t[1], ' stop-opacity="%s"' % t[2] if len(t) > 2 else "") for t in stops)
	defs.append('<linearGradient id="%s" gradientUnits="userSpaceOnUse" x1="0" y1="%s" x2="0" y2="%s">%s</linearGradient>' % (n, f(y0), f(y1), s))
	return "url(#%s)" % n


def f2(x): return ("%.2f" % x).rstrip("0").rstrip(".") or "0"


def shadow(w, h, r, far=5, dark=0.05, drop=3.0):
	return "".join('<path d="%s" fill="#1a0c08" opacity="%s"/>' % (rr(-i * 0.9, drop + i * 0.4, w + i * 1.8, h + i * 0.7, r + i * 0.9), dark) for i in range(far, -1, -1))


def rim(x, y, w, h, r, light=0.9, dark=0.26, t=2.4):
	"""The light that catches the upper edge, and the shade on the lower one."""
	d = rr(x + t / 2, y + t / 2, w - t, h - t, max(r - t / 2, 1))
	a = grad(y, y + h, (0, "#ffffff", light), (0.16, "#ffffff", light * 0.55), (0.42, "#ffffff", 0))
	b = grad(y, y + h, (0.62, "#3a1206", 0), (0.92, "#3a1206", dark * 0.7), (1, "#3a1206", dark))
	return ink(d, t, a) + ink(d, t, b)


def slab(kind, w, h, lip, r, edge=3.4, sh=True, light=0.9):
	"""A button: edge, lip, face."""
	top, low_, dark, lipc = COLORS[kind]
	s = shadow(w, h, r) if sh else ""
	s += fill(rr(0, 0, w, h, r), dark)
	if lip:
		s += fill(rr(edge, h * 0.4, w - 2 * edge, h * 0.6 - edge, max(r - edge, 2)), lipc)
		s += fill(rr(0, 0, w, h - lip, r), dark)
	face = h - lip - 2 * edge
	s += fill(rr(edge, edge, w - 2 * edge, face, max(r - edge, 2)), grad(edge, edge + face, (0, top), (1, low_)))
	return s + rim(edge, edge, w - 2 * edge, face, max(r - edge, 2), light)


def piece(name, w, h, border, svg, room=(0, 0, 0, 0)):
	"""border: left, top, right, bottom; room: how far the painting reaches over its edge (the shadow)."""
	pieces.append((name, w, h, border, room, svg))


ROOM = (6, 4, 6, 9)
for k in COLORS:
	piece(k, 60, 66, (21, 20, 21, 27), slab(k, 60, 66, 8, 13), ROOM)
	piece(k + "_in", 60, 58, (21, 20, 21, 20), slab(k, 60, 58, 0, 13, 3.4, True, 0.45), ROOM)
for k in COLORS:  # for small things: keys, ticks, knobs
	piece(k + "_s", 40, 45, (15, 14, 15, 19), slab(k, 40, 45, 5, 10, 2.8), ROOM)

# boards: a frame of wood, and the sheet of paper in it
w, h, lip = 84, 96, 11
s = shadow(w, h, 22, 7, 0.05, 4) + fill(rr(0, 0, w, h, 22), COLORS["wood"][2]) + fill(rr(4, 40, w - 8, h - 44, 18), "#7a3420") + fill(rr(0, 0, w, h - lip, 22), COLORS["wood"][2])
s += fill(rr(4, 4, w - 8, h - lip - 8, 18), grad(4, h - lip - 4, (0, "#f0a055"), (1, "#cf6b2b"))) + rim(4, 4, w - 8, h - lip - 8, 18, 0.75, 0.3, 2.6)
piece("frame", w, h, (32, 32, 32, 43), s, (8, 5, 8, 13))
w, h = 60, 60
s = fill(rr(0, 0, w, h, 14), "#6e3522") + fill(rr(3.2, 3.2, w - 6.4, h - 6.4, 11), grad(3, h - 3, (0, "#fde2a8"), (0.45, "#fff5da"), (1, "#fddfa4")))
s += ink(rr(5, 5, w - 10, h - 10, 9), 3.2, grad(3, h - 3, (0, "#b06a35", 0.38), (0.3, "#b06a35", 0)))
piece("sheet", w, h, (20, 24, 20, 20), s)

# the walkie-talkie: a big yellow body, its screen and what sticks out of it
w, h, lip = 96, 108, 12
top, low_, dark, lipc = COLORS["gold"]
s = shadow(w, h, 26, 7, 0.05, 4) + fill(rr(0, 0, w, h, 27), dark) + fill(rr(4, 40, w - 8, h - 44, 23), "#c0640c") + fill(rr(0, 0, w, h - lip, 27), dark)
s += fill(rr(4, 4, w - 8, h - lip - 8, 23), grad(4, h - lip - 4, (0, "#ffe169"), (1, "#fdb224"))) + rim(4, 4, w - 8, h - lip - 8, 23, 0.85, 0.24, 3)
piece("radio", w, h, (36, 36, 36, 48), s, (8, 5, 8, 13))
w, h = 64, 64
s = fill(rr(0, 0, w, h, 15), dark) + fill(rr(3, 3, w - 6, h - 6, 12), grad(3, h - 3, (0, "#7d4413"), (1, "#d98f20"))) + fill(rr(7, 7, w - 14, h - 14, 9), "#0c2a30")
s += fill(rr(9.5, 9.5, w - 19, h - 19, 7), grad(9, h - 9, (0, "#17424b"), (1, "#26696b")))
piece("lcd", w, h, (22, 22, 22, 22), s)
piece("lcd_bad", w, h, (22, 22, 22, 22), s.replace(defs[-1].split('"')[1], "BAD"))
defs.append('<linearGradient id="BAD" gradientUnits="userSpaceOnUse" x1="0" y1="9" x2="0" y2="55"><stop offset="0" stop-color="#6d1c1c"/><stop offset="1" stop-color="#a3322a"/></linearGradient>')
piece("cell", 30, 30, (10, 10, 10, 10), fill(rr(0, 0, 30, 30, 6), "#0a2c34", ' opacity="0.72"'))
piece("cell_on", 30, 30, (10, 10, 10, 10), fill(rr(0, 0, 30, 30, 6), "#0a2c34", ' opacity="0.72"') + ink(rr(1.5, 1.5, 27, 27, 5), 3, "#8ff5e0"))
s = body(rr(8, 2, 40, 26, 7), "#2f6470", fill("M0 0H22V40H0Z", "#417d89") + low(20, "#1d4652"), 4) + body(rr(14, 26, 28, 54, 3), "#234f5b", fill("M0 20H24V90H0Z", "#33707d"), 4)
s += body(pg([(2, 76), (54, 76), (56, 122), (0, 122)], 6), "#1d4652", fill("M0 70H16V130H0Z", "#2f6470") + "".join(ink(line((4, y), (60, y)), 3, "#0f2f38") for y in (90, 101, 112)), 4)
piece("antenna", 56, 122, (0, 0, 0, 0), s, (3, 3, 3, 0))
s = body(rr(12, 2, 84, 28, 8), "#e2733a", fill("M0 0H130V13H0Z", "#ff9a60") + "".join(ink(line((x, 0), (x, 40)), 4, "#b44d22") for x in range(24, 90, 12)), 4) + body(rr(0, 24, 108, 24, 7), "#24505c", low(37, "#173b46"), 4)
piece("dial", 108, 46, (0, 0, 0, 0), s, (3, 3, 3, 0))
s = body(rr(0, 0, 24, 130, 7), "#24505c", "".join(ink(line((0, y), (30, y)), 4, "#122f39") for y in range(18, 120, 13)), 4)
piece("grip", 24, 130, (0, 0, 0, 0), s, (3, 3, 3, 3))

# switches and bars
for n, col, inner in (("on", "#17756a", "#0f5a52"), ("off", "#957059", "#7b5843")):
	piece("switch_" + n, 50, 40, (19, 18, 19, 18), fill(rr(0, 0, 50, 40, 18), "#4a1f14") + fill(rr(3.2, 3.2, 43.6, 33.6, 15), grad(3, 37, (0, inner), (0.4, col), (1, col))))
piece("track", 40, 40, (13, 13, 13, 13), fill(rr(0, 0, 40, 40, 11), "#3f190f") + fill(rr(2.6, 2.6, 34.8, 34.8, 9), grad(3, 37, (0, "#5a2c1f"), (1, "#7a4632"))))
piece("bar_on", 24, 26, (8, 8, 8, 8), fill(rr(0, 0, 24, 26, 5), grad(0, 26, (0, "#58ecd2"), (1, "#0fa897"))) + ink(rr(1, 1, 22, 24, 4), 2, grad(0, 26, (0, "#ffffff", 0.7), (0.5, "#ffffff", 0))))
piece("bar_off", 24, 26, (8, 8, 8, 8), fill(rr(0, 0, 24, 26, 5), grad(0, 26, (0, "#a88560"), (1, "#bd9a72"))))

# tags over somebody's head, chips, dark glass over the picture
piece("glass", 48, 48, (16, 16, 16, 16), fill(rr(0, 0, 48, 48, 13), "#0a2a33", ' opacity="0.95"') + fill(rr(2.8, 2.8, 42.4, 42.4, 10.5), grad(3, 45, (0, "#1f5561"), (1, "#123d49")), ' opacity="0.96"') + ink(rr(4, 4, 40, 40, 9.5), 1.8, grad(3, 45, (0, "#ffffff", 0.34), (0.4, "#ffffff", 0))))
for n, a, b, e in (("green", "#eaffb0", "#c0ef7d", "#175e50"), ("paper", "#fff7e0", "#ffe3ae", "#5b2c1f"), ("teal", "#5fead2", "#22c0aa", "#0b3a40"), ("gold", "#ffe37a", "#ffc02c", "#5d2a12"), ("navy", "#3a7884", "#225767", "#0c2a33"), ("red", "#ffa27c", "#f3694a", "#5a1f16"), ("grey", "#dcd7cf", "#bcb5ab", "#6b645c")):
	piece("chip_" + n, 40, 36, (14, 13, 14, 15), shadow(40, 36, 10, 3, 0.05, 1.5) + fill(rr(0, 0, 40, 36, 10), e) + fill(rr(2.6, 2.6, 34.8, 30.8, 7.6), grad(3, 33, (0, a), (1, b))) + ink(rr(3.7, 3.7, 32.6, 28.6, 6.6), 1.8, grad(3, 33, (0, "#ffffff", 0.85), (0.45, "#ffffff", 0))), (4, 2, 4, 6))
piece("tip", 22, 14, (0, 0, 0, 0), fill(pg([(0, 0), (22, 0), (11, 14)], 1.5), "#0a2a33") + fill(pg([(3, -2), (19, -2), (11, 9.5)], 1), "#143f4b"))

# the sign post of the first screen, and the bushes at its foot
s = body(rr(0, 0, 46, 60, 7), "#c17334", fill("M0 0H12V60H0Z", "#d78a45") + fill("M36 0H46V60H36Z", "#9d5626") + ink("M17 0V60M31 0V60", 2.2, "#a35a28") + ink("M24 0V60", 1.8, "#d58a48"), 4)
piece("post", 46, 60, (15, 14, 15, 14), s, (2, 2, 2, 2))


def vox(cx, cy, k, tone):
	t, l, r = {"light": ("#c8f03c", "#90c922", "#549a14"), "mid": ("#8bd634", "#62b81f", "#358413"), "dark": ("#62b722", "#4a9d18", "#28700f"), "white": ("#ffffff", "#fbe9cd", "#c9a06a"), "gold": ("#ffd75a", "#ffae2a", "#b85a0f")}[tone]
	h = k * 0.52
	return fill(pg([(cx, cy - 2 * h), (cx + k, cy - h), (cx, cy), (cx - k, cy - h)], 0), t) + fill(pg([(cx - k, cy - h), (cx, cy), (cx, cy + k), (cx - k, cy + k - h)], 0), l) + fill(pg([(cx + k, cy - h), (cx, cy), (cx, cy + k), (cx + k, cy + k - h)], 0), r)


def bloom(cx, cy, k): return vox(cx, cy - k * 1.3, k, "white") + vox(cx - k * 1.45, cy, k, "white") + vox(cx + k * 1.45, cy, k, "white") + vox(cx, cy + k * 0.25, k * 1.1, "gold") + vox(cx, cy + k * 1.6, k, "white")


piece("bush_l", 136, 78, (0, 0, 0, 0), vox(15, 34, 14, "mid") + vox(27, 15, 14, "light") + vox(56, 50, 22, "dark") + vox(92, 34, 19, "mid") + vox(34, 36, 17, "light") + vox(112, 56, 22, "light") + bloom(72, 38, 9))
piece("bush_r", 90, 78, (0, 0, 0, 0), vox(31, 16, 15, "light") + vox(66, 30, 12, "dark") + vox(20, 34, 14, "mid") + vox(44, 32, 16, "light") + vox(68, 53, 20, "mid") + vox(24, 55, 23, "light") + bloom(49, 20, 7))

# lines around pictures
w = 56
piece("ring", w, w, (20, 20, 20, 20), '<path d="%s" fill="none" stroke="#5d2a12" stroke-width="9"/><path d="%s" fill="none" stroke="%s" stroke-width="5.4"/>' % (rr(4.5, 4.5, w - 9, w - 9, 15), rr(4.5, 4.5, w - 9, w - 9, 15), grad(0, w, (0, "#ffe57c"), (1, "#ffb01f"))))
piece("photo", w, w, (20, 20, 20, 20), '<path d="%s" fill="none" stroke="#54261a" stroke-width="9"/><path d="%s" fill="none" stroke="%s" stroke-width="5"/>' % (rr(4.5, 4.5, w - 9, w - 9, 15), rr(4.5, 4.5, w - 9, w - 9, 15), grad(0, w, (0, "#f0a055"), (1, "#cf6b2b"))))
piece("slot", 40, 40, (14, 14, 14, 14), fill(rr(0, 0, 40, 40, 10), "#6e3522", ' opacity="0.30"') + fill(rr(2.5, 2.5, 35, 35, 8), "#b98753", ' opacity="0.42"') + ink(rr(4, 4, 32, 32, 7), 2.4, grad(3, 37, (0, "#6e3522", 0.45), (0.5, "#6e3522", 0))))

s = fill(rr(0, 1.5, 40, 40, 11), "#8a4f24", ' opacity="0.28"') + fill(rr(0, 0, 40, 40, 11), "#c98f4e") + fill(rr(2.2, 2.2, 35.6, 35.6, 9), grad(2, 38, (0, "#fffdf6"), (1, "#ffeecb")))
piece("card", 40, 40, (14, 14, 14, 14), s, (0, 0, 0, 2))

# small things that keep their size
s = shadow(15, 16, 5, 2, 0.08, 1) + fill(rr(0, 0, 15, 16.5, 5), "#5d2a12") + fill(rr(2, 2, 11, 11, 3.2), grad(2, 13, (0, "#ffe9a8"), (1, "#f0a83c"))) + ink(line((5, 9.8), (10, 5.2)), 2.2, "#8a4a17")
piece("screw", 15, 16.5, (0, 0, 0, 0), s, (3, 2, 3, 4))
piece("gleam", 26, 6, (3, 0, 3, 0), fill(rr(0, 0, 26, 6, 3), "#ffffff"))
for n, c, d in (("led_on", "#a6f35c", "#4fb81f"), ("led_off", "#ff8a6b", "#d8402a"), ("led_wait", "#ffe07a", "#f0a01c")):
	piece(n, 22, 22, (0, 0, 0, 0), fill(el(11, 11, 11), "#5d2a12") + fill(el(11, 11, 8), d) + fill(el(10.4, 10, 6), c) + fill(el(8.5, 7.8, 2.2), "#ffffff", ' opacity="0.85"'))


def pack(boxes):
	"""Finds a place for every box: the lowest free spot, tall ones first."""
	sky = [(0, WIDE, GAP)] # from, to, height that is taken so far
	out = {}
	for n, w, h in sorted(boxes, key=lambda b: (-b[2], -b[1])):
		best = None
		for i, (x, _e, _y) in enumerate(sky):
			if x + w > WIDE:
				continue
			y = max(q[2] for q in sky if q[0] < x + w and q[1] > x)
			if best is None or (y, x) < best:
				best = (y, x)
		y, x = best
		out[n] = (x + GAP, y)
		new = []
		for q in sky:
			if q[1] <= x or q[0] >= x + w:
				new.append(q)
				continue
			if q[0] < x:
				new.append((q[0], x, q[2]))
			if q[1] > x + w:
				new.append((x + w, q[1], q[2]))
		new.append((x, x + w, y + h))
		sky = sorted(new)
	return out, max(q[2] for q in sky)


def main():
	places, high = pack([(p[0], math.ceil(p[1] + p[4][0] + p[4][2]) + GAP, math.ceil(p[2] + p[4][1] + p[4][3]) + GAP) for p in pieces])
	high = (high + GAP + 3) // 4 * 4
	out, table = "", []
	for name, w, h, border, room, svg in pieces:
		x, y = places[name]
		out += '<g transform="translate(%s %s)">%s</g>\n' % (f(x + room[0]), f(y + room[1]), svg)
		table.append((name, x, y, w + room[0] + room[2], h + room[1] + room[3], border, room))
	with open(SVG, "w", encoding="utf-8", newline="\n") as h_:
		h_.write('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><defs>%s</defs>\n%s</svg>\n' % (WIDE, high, WIDE, high, "".join(defs), out))
	if not os.path.exists(SVG + ".import"):
		with open(SVG + ".import", "w", encoding="utf-8", newline="\n") as h_:
			h_.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://assets/ui/kit.svg"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\nsvg/scale=2.0\n')
	with open(MAP, "w", encoding="utf-8", newline="\n") as h_:
		h_.write("class_name KitMap\n## Where the pieces lie in assets/ui/kit.svg. Written by tools/make_kit.py, don't change it by hand.\n## place in the picture, the borders that keep their size, how far the painting reaches over the edge\n\nconst PIECES := {\n")
		for name, px, py, tw, th, b, r in sorted(table):
			h_.write('\t"%s": [Rect2(%s, %s, %s, %s), Vector4(%s, %s, %s, %s), Vector4(%s, %s, %s, %s)],\n' % (name, f(px), f(py), f(tw), f(th), *[f(v) for v in b], *[f(v) for v in r]))
		h_.write("}\n")
	print(len(pieces), "pieces,", WIDE, "by", high)


if __name__ == "__main__":
	main()
