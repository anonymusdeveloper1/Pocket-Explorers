# Draws every symbol of the menus and hints: assets/ui/icons/<name>.svg, 128 by 128.
# They all come from here, so that outline, colours and light stay the same everywhere.
#
#   uv run --no-project python tools/make_icons.py            all of them
#   uv run --no-project python tools/make_icons.py heart key  only these
#
# Afterwards let Godot import them, and look at them with tools/icon_sheet.gd.
# The style is the owner's menu concept: a thick warm dark outline, two or three flat
# colours, darker at the bottom, one light spot at the top left.

import math
import os
import sys

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ui", "icons")

INK = "#4a1f14"
CREAM, CREAM_D = "#fff6dc", "#ffd894"
PAPER, PAPER_D = "#fff0c9", "#f2cd8c"
GOLD, GOLD_D, GOLD_L = "#ffc22e", "#f59a16", "#ffe58a"
TEAL, TEAL_D, TEAL_L = "#17bda7", "#0d8f84", "#8ff5e0"
NAVY, NAVY_L = "#123b45", "#2b6673"
WOOD, WOOD_D, WOOD_L = "#d9783a", "#ab5222", "#f2a662"
ORANGE, ORANGE_D, ORANGE_L = "#ff8c1a", "#dd6508", "#ffb85c"
CORAL, CORAL_D, CORAL_L = "#f7665c", "#cf4144", "#ffa89b"
GREEN, GREEN_D, GREEN_L = "#35c98a", "#1b9b68", "#a4f5cb"
RED, RED_D = "#f26b47", "#cb4426"
LILA, LILA_D, LILA_L = "#a06be0", "#7a46bd", "#d2b0ff"
STONE, STONE_D, STONE_L = "#a49cb4", "#7b7390", "#cdc7d8"
SKIN, SKIN_D = "#ffcfa6", "#f0aa7d"
HAIR, HAIR_D = "#7b3f2b", "#5c2a1d"
RUBY, RUBY_D = "#a03042", "#7a2133"
SKY = "#bdeefc"

_n = 0  # for the names of the clip paths


# --- Paths ---------------------------------------------------------------------------

def f(x):
	s = "%.1f" % x
	return s[:-2] if s.endswith(".0") else s


def pg(pts, r=4.0, close=True):
	"""A polygon with soft corners. r may be a list, one for each corner."""
	n = len(pts)
	d = ""
	for i, p in enumerate(pts):
		a, b = pts[i - 1], pts[(i + 1) % n]
		rr_ = r[i] if isinstance(r, (list, tuple)) else r
		if not close and i in (0, n - 1):
			d += ("M" if i == 0 else "L") + f(p[0]) + " " + f(p[1])
			continue
		la, lb = math.dist(a, p), math.dist(b, p)
		k = min(rr_, la * 0.5, lb * 0.5)
		s = (p[0] + (a[0] - p[0]) * k / la, p[1] + (a[1] - p[1]) * k / la)
		e = (p[0] + (b[0] - p[0]) * k / lb, p[1] + (b[1] - p[1]) * k / lb)
		d += ("M" if d == "" else "L") + "%s %s" % (f(s[0]), f(s[1]))
		if k > 0.05:
			d += "Q%s %s %s %s" % (f(p[0]), f(p[1]), f(e[0]), f(e[1]))
	return d + ("Z" if close else "")


def rr(x, y, w, h, r=6.0):
	return pg([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], r)


def el(cx, cy, rx, ry=None):
	ry = rx if ry is None else ry
	return "M%s %sA%s %s 0 1 1 %s %sA%s %s 0 1 1 %s %sZ" % (f(cx - rx), f(cy), f(rx), f(ry), f(cx + rx), f(cy), f(rx), f(ry), f(cx - rx), f(cy))


def hole(cx, cy, r):
	"""A circle drawn the other way round: inside another shape it is an opening."""
	return "M%s %sA%s %s 0 1 0 %s %sA%s %s 0 1 0 %s %sZ" % (f(cx - r), f(cy), f(r), f(r), f(cx + r), f(cy), f(r), f(r), f(cx - r), f(cy))


def at(cx, cy, r, deg):
	a = math.radians(deg)
	return (cx + r * math.cos(a), cy + r * math.sin(a))


def arc(cx, cy, r, a0, a1):
	"""An open arc, degrees clockwise from the right."""
	p, q = at(cx, cy, r, a0), at(cx, cy, r, a1)
	big = 1 if abs(a1 - a0) > 180 else 0
	return "M%s %sA%s %s 0 %d %d %s %s" % (f(p[0]), f(p[1]), f(r), f(r), big, 1 if a1 > a0 else 0, f(q[0]), f(q[1]))


def line(*pts):
	return "M" + "L".join("%s %s" % (f(p[0]), f(p[1])) for p in pts)


def stars(cx, cy, big, small, n, turn=-90.0, r=4.0):
	return pg([at(cx, cy, big if i % 2 == 0 else small, turn + i * 180.0 / n) for i in range(n * 2)], r)


def plus_(cx, cy, arm, t, turn=0.0, r=4.0):
	pts = [(-t, -arm), (t, -arm), (t, -t), (arm, -t), (arm, t), (t, t), (t, arm), (-t, arm), (-t, t), (-arm, t), (-arm, -t), (-t, -t)]
	c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
	rs = [r if i % 3 != 2 else 1.0 for i in range(12)]
	return pg([(cx + x * c - y * s, cy + x * s + y * c) for x, y in pts], rs)


def arrow(cx, cy, turn, long, head, shaft, deep, r=4.0):
	"""A chunky arrow around its middle: turn 0 points to the right."""
	h = long * 0.5
	pts = [(-h, -shaft), (h - deep, -shaft), (h - deep, -head), (h, 0), (h - deep, head), (h - deep, shaft), (-h, shaft)]
	c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
	return pg([(cx + x * c - y * s, cy + x * s + y * c) for x, y in pts], [r, 1, r, r, r, 1, r])


# --- Painting ------------------------------------------------------------------------

def fill(d, col, more=""):
	return '<path d="%s" fill="%s"%s/>' % (d, col, more)


def ink(d, w=7.0, col=INK, cap="round"):
	return '<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="%s"/>' % (d, col, f(w), cap)


def ringed(cx, cy, r, r2, col, inner="", w=7.0):
	"""A ring that is really open in the middle."""
	d = el(cx, cy, r) + hole(cx, cy, r2)
	return fill(d, col) + clip(d, inner) + ink(el(cx, cy, r), w) + ink(el(cx, cy, r2), w)


def shine(d, w=5.0, a=0.8):
	return '<path d="%s" fill="none" stroke="#fff" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round" opacity="%s"/>' % (d, f(w), a)


def clip(d, inner):
	global _n
	_n += 1
	return '<clipPath id="c%d"><path d="%s"/></clipPath><g clip-path="url(#c%d)">%s</g>' % (_n, d, _n, inner)


def low(y, col):
	"""Everything below y in a darker colour."""
	return fill("M-20 %sH148V148H-20Z" % f(y), col)


def body(d, col, inner="", w=7.0):
	"""A shape with its own outline; inner is cut off at its edge."""
	return fill(d, col) + (clip(d, inner) if inner else "") + ink(d, w)


def fuse(parts, over="", w=7.0):
	"""Shapes that melt into one, with one outline around all of them.
	A part is (path, colour), (path, colour, inner) or (path, colour, width of a line)."""
	a, b = "", ""
	for p in parts:
		if len(p) == 3 and not isinstance(p[2], str):
			a += ink(p[0], p[2] + 2 * w)
			b += ink(p[0], p[2], p[1])
		else:
			a += fill(p[0], INK) + ink(p[0], 2 * w)
			b += fill(p[0], p[1]) + (clip(p[0], p[2]) if len(p) == 3 else "")
	return a + b + over


def turn(s, deg, cx=64, cy=64):
	return '<g transform="rotate(%s %s %s)">%s</g>' % (f(deg), f(cx), f(cy), s)


def put(s, dx, dy, k=1.0):
	"""The same picture smaller, with its corner at dx, dy."""
	return '<g transform="translate(%s %s) scale(%s)">%s</g>' % (f(dx), f(dy), k, s)


def flip(s):
	return '<g transform="translate(128 0) scale(-1 1)">%s</g>' % s


# --- Things that come back in several pictures ------------------------------------------

def cube(cx, cy, s, top, left, right, w=6.0, more=""):
	"""A block seen from the corner; s is half its width."""
	h = s * 0.52
	t = [(cx - s, cy - h), (cx, cy - 2 * h), (cx + s, cy - h), (cx, cy)]
	v = s * 1.02
	out = [(cx - s, cy - h), (cx, cy - 2 * h), (cx + s, cy - h), (cx + s, cy - h + v), (cx, cy + v), (cx - s, cy - h + v)]
	o = pg(out, 4)
	return fill(o, left) + clip(o, fill(pg([(cx, cy), (cx + s + 9, cy - h - 5), (cx + s + 9, cy + v), (cx, cy + v + 9)], 0), right) + fill(pg(t, 0), top) + more) + ink(line((cx - s, cy - h), (cx, cy), (cx + s, cy - h)), w * 0.72) + ink(line((cx, cy), (cx, cy + v)), w * 0.72) + ink(o, w)


def crate(cx, cy, s, w=6.0): return cube(cx, cy, s, WOOD_L, WOOD, WOOD_D, w)
def goldcube(cx, cy, s, w=6.0): return cube(cx, cy, s, GOLD_L, GOLD, GOLD_D, w)
def stonecube(cx, cy, s, w=6.0): return cube(cx, cy, s, STONE_L, STONE, STONE_D, w)


def glove(cuff=GOLD, cuff_d=GOLD_D):
	"""The open hand of the concept, thumb on the left."""
	hand = fuse([
		(rr(33, 26, 20, 56, 9), CREAM), (rr(53, 12, 20, 66, 9), CREAM), (rr(73, 22, 20, 56, 9), CREAM),
		(pg([(42, 96), (9, 68), (22, 51), (46, 70)], 8), CREAM),
		(pg([(33, 58), (93, 58), (93, 86), (81, 104), (50, 104), (33, 88)], 8), CREAM, low(90, CREAM_D)),
	], ink(line((53, 38), (53, 62)), 5.5) + ink(line((73, 36), (73, 62)), 5.5) + shine(line((60, 21), (60, 34)), 4.5, 0.9))
	return hand + body(rr(43, 101, 46, 18, 5), cuff, low(111, cuff_d), 6)


def bust(cx, top, k, col, dark, light):
	"""Head and shoulders in one colour; k is the size (1 = 60 wide)."""
	def x(v): return cx + v * k
	def y(v): return top + v * k
	sh = "M%s %sQ%s %s %s %sH%sQ%s %s %s %sV%sH%sZ" % (f(x(-34)), f(y(74)), f(x(-34)), f(y(48)), f(x(-12)), f(y(48)), f(x(12)), f(x(34)), f(y(48)), f(x(34)), f(y(74)), f(y(86)), f(x(-34)))
	hd = rr(x(-20), y(0), 40 * k, 40 * k, 14 * k)
	return fuse([(sh, col, low(y(68), dark)), (hd, col, low(y(28), dark))], shine(line((x(-10), y(9)), (x(-1), y(9))), 5 * k) + ink(line((x(-9), y(46)), (x(9), y(46))), 5.5 * k), 7)


def bubble_(x, y, w, h, tail, col, inner="", r=16):
	"""tail: "l" or "r", at which end the bubble points down."""
	t = [(x + 20, y + h - 4), (x + 14, y + h + 22), (x + 48, y + h - 4)] if tail == "l" else [(x + w - 20, y + h - 4), (x + w - 14, y + h + 22), (x + w - 48, y + h - 4)]
	return fuse([(pg(t, 3), col), (rr(x, y, w, h, r), col, inner)])


def heart_(cx, cy, k, col, dark, light=0.85):
	p = [(0, 48), (-49, 2), (-49, -20), (-31, -40), (-14, -40), (0, -26), (14, -40), (31, -40), (49, -20), (49, 2)]
	d = pg([(cx + x * k, cy + y * k) for x, y in p], [5 * k, 7 * k, 7 * k, 7 * k, 7 * k, 1, 7 * k, 7 * k, 7 * k, 7 * k])
	return body(d, col, fill(pg([(cx - 60 * k, cy + 14 * k), (cx + 20 * k, cy + 14 * k), (cx + 49 * k, cy - 30 * k), (cx + 60 * k, cy + 60 * k), (cx - 60 * k, cy + 60 * k)], 0), dark) + (shine(line((cx - 34 * k, cy - 14 * k), (cx - 34 * k, cy - 18 * k), (cx - 25 * k, cy - 27 * k)), 8 * k, light) if light else ""))


def boot(dx, dy, k=1.0, col=ORANGE, dark=ORANGE_D):
	d = pg([(22, 6), (62, 6), (62, 34), (92, 44), (104, 58), (104, 76), (22, 76)], [6, 6, 8, 12, 8, 2, 2])
	s = body(d, col, low(54, dark) + fill(rr(18, 0, 50, 20, 0), CREAM)) + ink(line((24, 21), (60, 21)), 5)
	s += body(rr(16, 72, 94, 20, 7), CREAM, low(84, CREAM_D))
	return put(s, dx, dy, k)


def mini_face(cx, cy, k):
	"""Orange, very small: cap, face, two eyes."""
	x, y, w, h = cx - 20 * k, cy - 20 * k, 40 * k, 40 * k
	s = body(rr(x, y, w, h, 12 * k), SKIN, fill("M%s %sH%sV%sH%sZ" % (f(x - 3), f(y - 3), f(x + w + 3), f(y + 17 * k), f(x - 3)), ORANGE) + fill("M%s %sH%sV%sH%sZ" % (f(x - 3), f(y - 3), f(x + w + 3), f(y + 7 * k), f(x - 3)), ORANGE_L), 6)
	s += ink(line((x + 2, y + 18 * k), (x + w - 2, y + 18 * k)), 5)
	return s + "".join(fill(rr(cx + e * k - 3.2 * k, y + 23.5 * k, 6.4 * k, 10 * k, 2.5), INK) for e in (-8.5, 8.5))


def mini_arrow(cx, cy, deg, col=GOLD, dark=GOLD_D, k=1.0):
	d = arrow(cx, cy, deg, 44 * k, 20 * k, 8 * k, 22 * k, 3 * k)
	return body(d, col, low(cy + 2, dark), 6)


# --- The pictures ------------------------------------------------------------------------

ICONS = {}


def icon(fn):
	ICONS[fn.__name__.strip("_")] = fn
	return fn


# Menus

@icon
def play(): return body(pg([(33, 17), (112, 64), (33, 111)], 11), CREAM, low(66, CREAM_D) + shine(line((44, 40), (44, 52)), 6, 1))


@icon
def pause():
	return "".join(body(rr(x, 18, 32, 92, 9), CREAM, low(76, CREAM_D) + shine(line((x + 11, 32), (x + 11, 46)), 6, 1)) for x in (24, 72))


@icon
def replay():
	return fuse([(arc(66, 74, 35, -90, 186), CREAM, 17.0), (pg([(70, 12), (70, 66), (28, 39)], 5), CREAM)], ink(arc(66, 74, 35, 20, 150), 17, CREAM_D, "butt") + shine(line((46, 37), (58, 29)), 5, 1))


@icon
def back(): return body(arrow(64, 64, 180, 104, 46, 21, 48, 6), CREAM, low(68, CREAM_D) + shine(line((34, 56), (50, 40)), 5, 1))


@icon
def next(): return body(pg([(32, 24), (50, 8), (104, 64), (50, 120), (32, 104), (68, 64)], 6), CREAM, low(66, CREAM_D) + shine(line((48, 23), (62, 38)), 5, 1))


@icon
def skip(): # past all of this
	two = [(pg([(12, 26), (62, 64), (12, 102)], 9), CREAM, low(66, CREAM_D)), (pg([(58, 26), (108, 64), (58, 102)], 9), CREAM, low(66, CREAM_D)), (rr(100, 24, 16, 80, 5), CREAM, low(66, CREAM_D))]
	return "".join(body(d, c, i) for d, c, i in two) + shine(line((23, 42), (23, 52)), 5, 1)


@icon
def learn(): # a graduation cap
	s = body(pg([(30, 58), (98, 58), (98, 90), (64, 108), (30, 90)], 9), NAVY_L, low(88, NAVY))
	s += body(pg([(64, 16), (122, 46), (64, 76), (6, 46)], 7), TEAL, fill("M6 46L64 76L122 46V60L64 90L6 60Z", TEAL_D) + shine(line((34, 42), (58, 30)), 5))
	return s + ink(line((64, 46), (104, 58), (104, 84)), 12) + ink(line((64, 46), (104, 58), (104, 84)), 5, GOLD) + body(rr(95, 82, 18, 28, 5), GOLD, low(98, GOLD_D), 6)


@icon
def close(): return body(el(64, 64, 55), RED, low(74, RED_D) + shine(arc(64, 64, 43, 198, 236), 6)) + body(plus_(64, 64, 34, 9.5, 45, 4), CREAM, "", 6)


@icon
def check():
	return body(pg([(10, 68), (28, 50), (51, 72), (99, 20), (118, 38), (52, 109)], 5), CREAM, fill(pg([(0, 70), (28, 62), (52, 88), (130, 14), (130, 128), (0, 128)], 0), CREAM_D) + shine(line((24, 66), (29, 61)), 5, 1))


@icon
def cross(): return body(plus_(64, 64, 58, 14, 45, 6), CREAM, low(68, CREAM_D) + shine(line((32, 28), (42, 38)), 5, 1))


@icon
def yes(): return body(rr(10, 10, 108, 108, 24), GREEN, low(84, GREEN_D) + shine(line((26, 34), (26, 32), (34, 24), (48, 24)), 6)) + put(check(), 25, 25, 0.62)


@icon
def no(): return body(rr(10, 10, 108, 108, 24), RED, low(84, RED_D) + shine(line((26, 34), (26, 32), (34, 24), (48, 24)), 6)) + body(plus_(64, 64, 38, 10, 45, 4), CREAM, low(66, CREAM_D), 6)


@icon
def plus(): return body(plus_(64, 64, 50, 16, 0, 7), CREAM, low(68, CREAM_D) + shine(line((58, 24), (58, 36)), 5, 1))


@icon
def add(): return body(el(64, 64, 55), GREEN, low(76, GREEN_D) + shine(arc(64, 64, 43, 198, 236), 6)) + body(plus_(64, 64, 36, 11, 0, 5), CREAM, low(68, CREAM_D), 6)


@icon
def gear():
	pts = []
	for i in range(8):
		a = i * 45.0
		for r, da in ((40, -15.5), (55, -11.5), (55, 11.5), (40, 15.5)):
			pts.append(at(64, 64, r, a + da - 90))
	d = pg(pts, 3.5) + el(64, 64, 17)
	hole = '<path d="%s" fill="%s" fill-rule="evenodd"/>' % (d, CREAM)
	global _n
	_n += 1
	inner = '<clipPath id="c%d"><path d="%s" clip-rule="evenodd"/></clipPath><g clip-path="url(#c%d)">%s</g>' % (_n, pg(pts, 3.5), _n, low(70, CREAM_D) + shine(arc(64, 64, 33, 200, 240), 6, 1))
	return fill(pg(pts, 3.5), CREAM) + inner + ink(pg(pts, 3.5)) + body(el(64, 64, 17), WOOD, low(64, WOOD_D))


@icon
def camp():
	side = pg([(54, 34), (92, 40), (120, 102), (80, 108)], [2, 5, 5, 2])
	front = pg([(54, 34), (80, 108), (10, 108)], [4, 5, 5])
	s = body(line((54, 34), (54, 10)) + "", INK, "", 6)
	s += body(pg([(56, 6), (86, 14), (56, 26)], 3), CORAL, low(17, CORAL_D), 5.5)
	s += body(rr(4, 102, 120, 18, 8), GREEN, low(112, GREEN_D), 6)
	s += body(side, ORANGE, fill(pg([(66, 34), (80, 36), (106, 110), (90, 112)], 0), ORANGE_L) + fill(pg([(80, 108), (120, 80), (130, 110)], 0), ORANGE_D))
	s += body(front, CREAM, fill(pg([(54, 34), (80, 108), (68, 108)], 0), CREAM_D))
	s += body(pg([(53, 62), (66, 107), (34, 107)], [4, 2, 2]), NAVY, fill(pg([(53, 62), (44, 108), (30, 108)], 0), TEAL_D), 5.5)
	return s


@icon
def map():
	a = pg([(10, 32), (45, 18), (45, 98), (10, 112)], [5, 1, 1, 5])
	b = pg([(45, 18), (82, 32), (82, 112), (45, 98)], 1)
	c = pg([(82, 32), (118, 18), (118, 98), (82, 112)], [1, 5, 5, 1])
	s = body(a, PAPER, fill(pg([(0, 84), (46, 60), (46, 120), (0, 120)], 0), GREEN_L)) + body(b, PAPER_D, fill(pg([(40, 60), (90, 84), (90, 120), (40, 110)], 0), GREEN)) + body(c, PAPER, fill(pg([(80, 84), (120, 74), (120, 120), (80, 120)], 0), GREEN_L))
	s += '<path d="M22 88Q34 60 52 68T84 62" fill="none" stroke="%s" stroke-width="7" stroke-linecap="round" stroke-dasharray="11 11"/>' % CORAL_D
	return s + put(pin(), 66, 4, 0.52)


@icon
def radio():
	s = body(pg([(38, 18), (54, 18), (54, 54), (38, 54)], 5), NAVY_L, shine(line((44, 26), (44, 36)), 4, 0.5))
	s += body(rr(74, 40, 18, 20, 4), CORAL, low(50, CORAL_D), 6)
	s += body(rr(26, 52, 74, 70, 13), GOLD, low(105, GOLD_D) + shine(line((36, 70), (36, 68), (41, 62)), 5))
	s += body(rr(39, 65, 48, 21, 5), TEAL_L, low(77, TEAL), 6)
	s += ink(line((41, 97), (61, 97)), 5.5) + ink(line((41, 109), (61, 109)), 5.5)
	s += body(el(81, 103, 8.5), CORAL, "", 5.5)
	s = turn(s, -7, 64, 90)
	return put(s + fuse([(arc(46, 36, 19, -72, -8), CREAM, 6.0), (arc(46, 36, 35, -56, -14), CREAM, 6.0)], "", 5), 6, 1)


@icon
def wifi():
	return fuse([(arc(64, 100, 78, -131, -49), TEAL, 13.0), (arc(64, 100, 52, -134, -46), TEAL, 13.0), (arc(64, 100, 27, -138, -42), TEAL, 13.0), (el(64, 102, 9), GOLD)], ink(arc(64, 100, 78, -129, -105), 5, TEAL_L) + ink(arc(64, 100, 52, -131, -105), 5, TEAL_L), 6)


@icon
def wifi_off():
	c, d = "#b9aea6", "#d8d0c8"
	s = fuse([(arc(64, 100, 78, -131, -49), c, 13.0), (arc(64, 100, 52, -134, -46), c, 13.0), (arc(64, 100, 27, -138, -42), c, 13.0), (el(64, 102, 9), c)], ink(arc(64, 100, 78, -129, -105), 5, d) + ink(arc(64, 100, 52, -131, -105), 5, d), 6)
	return s + body(plus_(92, 88, 29, 9, 45, 4), RED, low(90, RED_D), 6)


def phone_(screen, dark, more="", w=7.0):
	return body(rr(32, 8, 64, 112, 14), CREAM, low(100, CREAM_D), w) + body(rr(42, 22, 44, 74, 5), screen, fill(pg([(42, 78), (88, 44), (88, 100), (42, 100)], 0), dark) + more, 5) + ink(line((58, 108), (70, 108)), 5.5)


@icon
def phone(): return phone_(TEAL, TEAL_D, shine(line((50, 32), (50, 48)), 5, 0.7))


@icon
def phones():
	a = turn(put(phone_(ORANGE, ORANGE_D, "", 9), -13, 22, 0.80), -9, 38, 74)
	b = turn(put(phone_(CORAL, CORAL_D, "", 9), 39, 22, 0.80), 9, 90, 74)
	return a + b + put(wifi(), 40, -2, 0.38)


@icon
def key():
	s = fuse([(rr(52, 55, 68, 18, 5), GOLD, low(65, GOLD_D)), (rr(84, 64, 13, 26, 3), GOLD_D), (rr(105, 64, 13, 20, 3), GOLD_D), (el(36, 64, 28), GOLD, low(72, GOLD_D))])
	s += body(el(34, 64, 10), INK, "", 0.1) + shine(arc(36, 64, 19, 200, 250), 5)
	return turn(s, 42)


@icon
def home():
	s = body(rr(84, 16, 16, 34, 3), STONE, low(36, STONE_D), 6)
	s += body(pg([(24, 54), (104, 54), (104, 116), (24, 116)], 6), CREAM, low(98, CREAM_D))
	s += body(pg([(64, 10), (122, 60), (110, 72), (64, 34), (18, 72), (6, 60)], [6, 5, 5, 2, 5, 5]), CORAL, fill(pg([(64, 22), (130, 72), (120, 90), (64, 40), (0, 90), (0, 72)], 0), CORAL_D) + shine(line((38, 38), (56, 23)), 5))
	s += body(pg([(52, 82), (76, 82), (76, 116), (52, 116)], [6, 6, 1, 1]), WOOD, low(104, WOOD_D), 6)
	return s


@icon
def flag():
	s = body(el(40, 112, 30, 10), GREEN, low(112, GREEN_D), 6)
	s += body(pg([(44, 14), (112, 14), (96, 42), (112, 70), (44, 70)], 5), CORAL, low(50, CORAL_D) + shine(line((56, 26), (74, 26)), 5))
	s += body(stars(71, 42, 16, 8, 5, -90, 2), GOLD, "", 5)
	return s + body(rr(34, 6, 13, 106, 5), WOOD, fill("M42 0H60V128H42Z", WOOD_D), 6)


@icon
def info():
	s = body(el(64, 64, 55), TEAL, low(76, TEAL_D) + shine(arc(64, 64, 43, 198, 236), 6))
	return s + body(rr(53, 24, 22, 20, 7), CREAM, "", 6) + body(rr(53, 54, 22, 48, 7), CREAM, low(82, CREAM_D), 6)


@icon
def question():
	d = "M37 42A27 25 0 1 1 78 63Q65 71 65 84"
	return fuse([(d, GOLD, 21.0), (el(65, 109, 12), GOLD, low(110, GOLD_D))], ink("M88 52Q84 60 78 63Q65 71 65 84", 21, GOLD_D) + ink("M37 42A27 25 0 1 1 85 53", 21, GOLD) + shine(arc(63, 42, 27, 200, 252), 5))


@icon
def bulb():
	rays = "".join(ink(line(at(64, 58, 45, a), at(64, 58, 52, a)), 14) + ink(line(at(64, 58, 45, a), at(64, 58, 52, a)), 5.5, GOLD) for a in (-90, -45, 0, 180, 225))
	s = body(pg([(49, 84), (79, 84), (79, 106), (72, 119), (56, 119), (49, 106)], 4), STONE_L, low(103, STONE) + ink(line((46, 99), (82, 99)), 5))
	s += body("M64 26A32 32 0 0 1 83 84Q81 87 81 92H47Q47 87 45 84A32 32 0 0 1 64 26Z", GOLD, fill("M40 80Q64 66 100 36V106H40Z", GOLD_D) + fill(el(56, 51, 23, 21), GOLD_L) + shine(arc(64, 58, 21, 190, 240), 6, 1))
	return rays + s + ink(line((53, 65), (60, 73), (68, 65), (75, 73)), 5.5)


@icon
def book():
	s = body(rr(24, 10, 86, 108, 10), TEAL, fill("M24 0H42V128H24Z", TEAL_D) + low(104, TEAL_D) + shine(line((52, 22), (70, 22)), 5))
	s += body(pg([(82, 10), (100, 10), (100, 52), (91, 43), (82, 52)], 1), CORAL, "", 5.5)
	s += body(rr(50, 62, 46, 34, 5), CREAM, low(82, CREAM_D), 5.5) + ink(line((60, 74), (86, 74)), 5) + ink(line((60, 85), (76, 85)), 5)
	for y in (26, 52, 78, 102):
		s += ink(line((14, y), (32, y)), 13) + ink(line((14, y), (32, y)), 4.5, GOLD_L)
	return s


@icon
def clue():
	s = body(pg([(14, 12), (92, 12), (92, 100), (76, 94), (60, 102), (44, 94), (28, 102), (14, 96)], [6, 6, 3, 2, 3, 2, 3, 3]), PAPER, low(82, PAPER_D))
	s += ink(line((28, 32), (76, 32)), 6, "#b9793f") + ink(line((28, 50), (48, 50)), 6, "#b9793f") + ink(line((28, 68), (42, 68)), 6, "#b9793f")
	s += fuse([(line((94, 98), (112, 116)), WOOD, 12.0)], "", 6)
	s += body(el(76, 78, 31), GOLD, low(84, GOLD_D)) + body(el(76, 78, 20), SKY, shine(arc(76, 78, 11, 190, 250), 5, 1), 6)
	return s


@icon
def show():
	rays = "".join(ink(line(at(64, 86, a[1], a[0]), at(64, 86, a[2], a[0])), 14) + ink(line(at(64, 86, a[1], a[0]), at(64, 86, a[2], a[0])), 5.5, GOLD) for a in ((180, 46, 56), (0, 46, 56), (212, 45, 56), (-32, 45, 56)))
	return rays + goldcube(64, 90, 31, 7) + body(arrow(64, 32, 90, 54, 29, 13, 30, 4), CORAL, low(34, CORAL_D) + shine(line((58, 12), (58, 22)), 5))


@icon
def pin():
	d = "M64 121C46 94 24 74 24 48A40 40 0 0 1 104 48C104 74 82 94 64 121Z"
	return body(d, CORAL, fill("M64 130C52 96 96 84 98 30H130V130Z", CORAL_D) + shine(arc(64, 48, 28, 192, 240), 6)) + body(el(64, 48, 15), CREAM)


@icon
def speech():
	return bubble_(8, 14, 112, 74, "l", CREAM, low(70, CREAM_D)) + "".join(body(el(x, 51, 8), TEAL, "", 5) for x in (36, 64, 92))


def robot_face(x, y, w, h, eye=9.0, smile=True, ow=6.0):
	s = body(rr(x, y, w, h, h * 0.3), NAVY, fill(pg([(x, y), (x + w * 0.55, y), (x + w * 0.3, y + h), (x, y + h)], 0), NAVY_L), ow)
	for k in (0.27, 0.73):
		s += fill(rr(x + w * k - eye * 0.7, y + h * 0.22, eye * 1.4, eye * 1.9, eye * 0.6), TEAL_L)
	if smile:
		s += ink("M%s %sQ%s %s %s %s" % (f(x + w * 0.38), f(y + h * 0.72), f(x + w * 0.5), f(y + h * 0.88), f(x + w * 0.62), f(y + h * 0.72)), eye * 0.55, TEAL_L)
	return s


@icon
def robot():
	s = ink(line((64, 10), (64, 22)), 6) + body(el(64, 11, 6.5), GOLD, "", 5.5)
	s += fuse([(line((32, 82), (18, 96)), STONE_L, 11.0), (line((96, 82), (110, 96)), STONE_L, 11.0), (line((52, 100), (52, 116)), STONE_L, 13.0), (line((76, 100), (76, 116)), STONE_L, 13.0)], "", 6)
	s += body(rr(36, 70, 56, 36, 10), TEAL, low(92, TEAL_D) + shine(line((46, 80), (54, 80)), 5)) + body(el(72, 88, 6), GOLD, "", 4.5)
	s += body(rr(24, 20, 80, 54, 16), CREAM, low(60, CREAM_D))
	return s + robot_face(34, 31, 60, 32, 8)


@icon
def friend(): return bust(58, 22, 1.12, GOLD, GOLD_D, GOLD_L) + heart_(98, 30, 0.46, CORAL, CORAL_D)


@icon
def you(): return bust(64, 40, 0.92, GREEN, GREEN_D, GREEN_L) + body(arrow(64, 20, 90, 32, 23, 9, 19, 3), GOLD, low(20, GOLD_D), 6)


def padlock(col, dark, shackle):
	s = ink(shackle, 27) + ink(shackle, 13, STONE_L)
	s += body(rr(20, 56, 88, 62, 13), col, low(96, dark) + shine(line((34, 76), (34, 74), (40, 68), (48, 68)), 5))
	return s + fill(el(64, 80, 9), INK) + ink(line((64, 82), (64, 98)), 8)


@icon
def lock(): return padlock(GOLD, GOLD_D, "M40 60V38A24 24 0 0 1 88 38V60")


@icon
def unlock(): return padlock(GREEN, GREEN_D, "M40 60V34A24 24 0 0 1 88 34V40")


@icon
def clock():
	s = body(el(64, 66, 54), GOLD, low(80, GOLD_D) + shine(arc(64, 66, 47, 200, 240), 5))
	s += body(el(64, 66, 38), CREAM, fill("M20 90Q64 76 106 60V120H20Z", CREAM_D), 6)
	for a in (0, 90, 180, 270):
		s += ink(line(at(64, 66, 29, a), at(64, 66, 31, a)), 5.5)
	return s + ink(line((64, 42), (64, 66), (80, 76)), 8.5) + fill(el(64, 66, 6.5), CORAL)


@icon
def star():
	d = stars(64, 68, 58, 28, 5, -90, 7)
	return body(d, GOLD, fill(pg([(64, 68), (130, 40), (130, 130), (0, 130), (0, 100)], 0), GOLD_D) + fill(pg([(64, 6), (64, 68), (30, 60)], 0), GOLD_L) + shine(line((56, 38), (52, 48)), 5, 0.9))


@icon
def crown():
	d = pg([(14, 40), (40, 64), (64, 24), (88, 64), (114, 40), (104, 108), (24, 108)], [4, 3, 5, 3, 4, 8, 8])
	s = body(d, GOLD, low(88, GOLD_D) + fill(pg([(64, 24), (64, 90), (40, 64)], 0), GOLD_L) + shine(line((26, 62), (29, 78)), 5))
	s += ink(line((26, 88), (102, 88)), 5.5)
	for x, y, c in ((14, 36, CORAL), (64, 18, TEAL), (114, 36, CORAL)):
		s += body(el(x + (4 if x == 14 else -4 if x == 114 else 0), y, 9.5), c, "", 6)
	return s + body(pg([(64, 58), (75, 71), (64, 84), (53, 71)], 2), CORAL, "", 5)


@icon
def heart(): return heart_(64, 66, 1.1, "#f5484c", "#c9293d")


@icon
def heart_empty(): return heart_(64, 66, 1.1, "#8d7672", "#6d5753", 0.25)


@icon
def warning():
	s = body(pg([(64, 6), (124, 114), (4, 114)], 13), GOLD, low(92, GOLD_D) + shine(line((50, 48), (58, 34)), 5))
	return s + fill(pg([(54, 42), (74, 42), (70, 80), (58, 80)], 4), INK) + fill(el(64, 95, 8.5), INK)


def spark(cx, cy, r, col=GOLD_L, dark=GOLD, w=6.0):
	k = r * 0.16
	d = "M%s %sQ%s %s %s %sQ%s %s %s %sQ%s %s %s %sQ%s %s %s %sZ" % tuple(f(v) for v in (cx, cy - r, cx + k, cy - k, cx + r, cy, cx + k, cy + k, cx, cy + r, cx - k, cy + k, cx - r, cy, cx - k, cy - k, cx, cy - r))
	return body(d, col, fill(pg([(cx, cy), (cx + r, cy - 3), (cx + r, cy + r), (cx - 3, cy + r)], 0), dark), w)


@icon
def sparkle(): return spark(52, 72, 46, CREAM, GOLD) + spark(98, 30, 23, CREAM, GOLD) + spark(104, 101, 16, CREAM, GOLD, 5)


@icon
def lifebuoy():
	s = ""
	for i in range(4):
		a = i * 90 + 45
		s += fill("M64 64L%s %sA70 70 0 0 1 %s %sZ" % (*[f(v) for v in at(64, 64, 70, a - 21)], *[f(v) for v in at(64, 64, 70, a + 21)]), "#f5524c")
	s += '<path d="M0 88Q64 128 128 80V128H0Z" fill="%s" opacity="0.17"/>' % INK + shine(arc(64, 64, 45, 190, 250), 5, 0.9)
	for i in range(4):
		for d in (-21, 21):
			a = i * 90 + 45 + d
			s += ink(line(at(64, 64, 20, a), at(64, 64, 60, a)), 5)
	return ringed(64, 64, 55, 24, CREAM, s)


@icon
def swap():
	return body(arrow(66, 38, 0, 104, 30, 13, 42, 5), ORANGE, low(42, ORANGE_D) + shine(line((26, 33), (44, 33)), 5)) + body(arrow(62, 91, 180, 104, 30, 13, 42, 5), CORAL, low(95, CORAL_D) + shine(line((62, 86), (90, 86)), 5))


@icon
def flip():
	"""What is on top goes to the bottom, and the other way round."""
	return body(arrow(38, 66, 270, 104, 30, 13, 42, 5), GOLD, shine(line((33, 60), (33, 82)), 5)) + body(arrow(91, 62, 90, 104, 30, 13, 42, 5), GOLD, shine(line((86, 24), (86, 46)), 5))


def finger(cuff=GOLD, cuff_d=GOLD_D):
	"""A hand that points up with one finger."""
	hand = fuse([
		(rr(40, 8, 22, 80, 10), CREAM), (rr(60, 48, 19, 40, 8), CREAM), (rr(78, 53, 18, 38, 8), CREAM), (rr(94, 60, 16, 34, 7), CREAM),
		(pg([(46, 98), (16, 72), (26, 57), (48, 70)], 8), CREAM),
		(pg([(40, 70), (110, 74), (108, 90), (96, 106), (56, 106), (40, 92)], 8), CREAM, low(93, CREAM_D)),
	], ink(line((61, 60), (61, 76)), 5.5) + ink(line((79, 64), (79, 78)), 5.5) + ink(line((95, 70), (95, 80)), 5.5) + shine(line((48, 18), (48, 34)), 4.5, 1))
	return hand + body(rr(50, 103, 52, 18, 5), cuff, low(113, cuff_d), 6)


@icon
def point(): return finger()


@icon
def backspace():
	s = body(pg([(6, 64), (40, 22), (122, 22), (122, 106), (40, 106)], [8, 8, 9, 9, 8]), CREAM, low(76, CREAM_D) + shine(line((48, 34), (64, 34)), 5, 1))
	return s + ink(line((62, 48), (94, 80)), 11) + ink(line((94, 48), (62, 80)), 11)


@icon
def signal():
	return fuse([(rr(12 + i * 28, 88 - i * 24, 20, 28 + i * 24, 5), TEAL, low(100, TEAL_D) + shine(line((18 + i * 28, 97 - i * 24), (18 + i * 28, 101 - i * 24)), 4, 0.6)) for i in range(4)], "", 6)


@icon
def stages():
	s = body(rr(94, 6, 9, 50, 3), WOOD, "", 5.5) + body(pg([(99, 8), (74, 17), (99, 28)], 2), CORAL, low(18, CORAL_D), 5.5)
	for x, y, c, d, l in ((80, 50, GOLD, GOLD_D, GOLD_L), (43, 72, TEAL, TEAL_D, TEAL_L), (6, 94, ORANGE, ORANGE_D, ORANGE_L)):
		s += body(pg([(x, y), (x + 41, y), (x + 41, 121), (x, 121)], 5), c, fill("M%s %sH%sV%sH%sZ" % (f(x), f(y), f(x + 41), f(y + 11), f(x)), l) + low(max(y + 26, 108), d))
	return s


@icon
def boss():
	s = body(pg([(40, 44), (12, 34), (8, 6), (30, 20), (58, 28)], [2, 8, 3, 6, 2]), CREAM, low(24, CREAM_D)) + body(pg([(88, 44), (116, 34), (120, 6), (98, 20), (70, 28)], [2, 8, 3, 6, 2]), CREAM, low(24, CREAM_D))
	s += body(pg([(30, 26), (98, 26), (114, 46), (114, 96), (98, 118), (30, 118), (14, 96), (14, 46)], 10), LILA, low(92, LILA_D) + shine(line((34, 38), (50, 38)), 6))
	s += body(pg([(24, 50), (56, 64), (52, 78), (30, 76)], 5), GOLD_L, "", 5.5) + body(pg([(104, 50), (72, 64), (76, 78), (98, 76)], 5), GOLD_L, "", 5.5)
	s += fill(rr(40, 63, 9, 13, 3), INK) + fill(rr(79, 63, 9, 13, 3), INK)
	m = pg([(32, 88), (96, 88), (88, 108), (40, 108)], 5)
	return s + body(m, INK, fill(pg([(38, 86), (52, 86), (45, 100)], 1), CREAM) + fill(pg([(76, 86), (90, 86), (83, 100)], 1), CREAM) + fill(pg([(57, 110), (71, 110), (64, 97)], 1), CREAM), 6)


@icon
def trophy():
	s = fuse([(arc(28, 38, 17, 60, 300), GOLD, 9.0), (arc(100, 38, 17, -120, 120), GOLD, 9.0)], "", 6)
	s += body(pg([(56, 74), (72, 74), (76, 100), (52, 100)], 2), GOLD_D, "", 6)
	s += body(rr(34, 98, 60, 20, 6), NAVY_L, low(109, NAVY), 6)
	s += body(pg([(28, 10), (100, 10), (96, 56), (78, 80), (50, 80), (32, 56)], [5, 5, 12, 10, 10, 12]), GOLD, fill("M64 90Q92 70 88 0H130V100Z", GOLD_D) + shine(line((40, 24), (42, 44)), 6))
	return s + body(stars(64, 40, 18, 9, 5, -90, 2), CREAM, "", 5)


# Settings

@icon
def music():
	return fuse([(el(32, 98, 20, 16), LILA, low(102, LILA_D)), (el(92, 86, 20, 16), LILA, low(90, LILA_D)), (rr(41, 26, 11, 74, 2), LILA), (rr(101, 14, 11, 74, 2), LILA), (pg([(41, 24), (112, 8), (112, 34), (41, 50)], 4), LILA, fill(pg([(41, 24), (112, 8), (112, 18), (41, 34)], 0), LILA_L))], shine(line((22, 94), (26, 89)), 5))


def speaker():
	return body(pg([(8, 46), (32, 46), (64, 18), (64, 110), (32, 82), (8, 82)], 6), CREAM, low(66, CREAM_D) + shine(line((52, 40), (52, 52)), 5, 1)) + ink(line((32, 48), (32, 80)), 5)


@icon
def sound(): return speaker() + fuse([(arc(66, 64, 22, -46, 46), TEAL, 10.0), (arc(66, 64, 44, -46, 46), TEAL, 10.0)], "", 6)


@icon
def sound_low(): return speaker() + fuse([(arc(66, 64, 22, -46, 46), TEAL, 10.0)], "", 6)


@icon
def music_off(): return put(music(), 0, 0, 0.94) + body(plus_(96, 92, 25, 8, 45, 4), RED, low(94, RED_D), 6)


@icon
def sound_off(): return speaker() + body(plus_(98, 64, 27, 8.5, 45, 4), RED, low(66, RED_D), 6)


@icon
def vibrate():
	z = [(20, 34), (11, 46), (20, 58), (11, 70), (20, 82), (11, 94)]
	return fuse([(line(*z), GOLD, 7.0), (line(*[(128 - x, y) for x, y in z]), GOLD, 7.0)], "", 5.5) + put(phone(), 14, 8, 0.78)


@icon
def left_hand():
	return flip(glove(TEAL, TEAL_D))


@icon
def camera():
	s = body(pg([(44, 34), (52, 14), (80, 14), (88, 34)], 5), CREAM, low(26, CREAM_D))
	s += body(rr(6, 32, 116, 80, 15), TEAL, low(92, TEAL_D) + shine(line((20, 46), (32, 46)), 5)) + body(rr(94, 44, 16, 12, 4), GOLD, "", 5)
	return s + body(el(64, 72, 31), CREAM, low(82, CREAM_D)) + body(el(64, 72, 18), NAVY_L, fill(el(70, 80, 18), NAVY) + shine(arc(64, 72, 10, 190, 250), 5, 0.9), 6)


@icon
def sign():
	s = "".join(body(rr(x, 70, 15, 50, 4), WOOD_D, "", 6) for x in (24, 89))
	s += body(rr(8, 16, 112, 72, 8), WOOD, low(76, WOOD_D)) + body(rr(21, 32, 86, 42, 4), PAPER, low(64, PAPER_D), 6)
	s += body(rr(4, 8, 120, 18, 6), GOLD, low(17, GOLD_D), 6)
	return s + ink(line((36, 46), (92, 46)), 6, "#b9793f") + ink(line((36, 60), (72, 60)), 6, "#b9793f")


@icon
def bubble():
	return bubble_(8, 10, 112, 82, "l", CREAM, low(76, CREAM_D)) + robot_face(27, 27, 74, 46, 10)


def compass_(k=1.0, dx=0.0, dy=0.0):
	s = body(el(64, 64, 55), GOLD, low(78, GOLD_D) + shine(arc(64, 64, 48, 200, 240), 5))
	s += body(el(64, 64, 39), TEAL, low(72, TEAL_D), 6)
	for a in (0, 90, 180, 270):
		s += ink(line(at(64, 64, 31, a), at(64, 64, 33, a)), 5, CREAM)
	n = body(pg([(64, 24), (77, 64), (51, 64)], 2), CORAL, "", 5) + body(pg([(64, 104), (77, 64), (51, 64)], 2), CREAM, "", 5) + body(el(64, 64, 6), GOLD, "", 4.5)
	return put(s + turn(n, 32), dx, dy, k)


@icon
def compass(): return compass_()


@icon
def task():
	s = body(rr(30, 34, 94, 62, 12), NAVY_L, low(80, NAVY))
	s += ink(line((82, 53), (108, 53)), 8, GOLD) + ink(line((82, 74), (108, 74)), 8, CREAM)
	return s + compass_(0.64, 0, 24)


# What one does

@icon
def hold(): return glove()


@icon
def grab():
	s = goldcube(64, 90, 33, 7)
	hand = fuse([
		(rr(34, 24, 60, 38, 12), CREAM), (rr(29, 34, 20, 48, 9), CREAM, low(66, CREAM_D)), (rr(54, 36, 20, 52, 9), CREAM, low(72, CREAM_D)), (rr(79, 34, 20, 48, 9), CREAM, low(66, CREAM_D)),
	], ink(line((51.5, 50), (51.5, 64)), 5.5) + ink(line((76.5, 50), (76.5, 64)), 5.5) + shine(line((44, 34), (58, 34)), 5, 1))
	return s + body(rr(42, 6, 44, 20, 5), TEAL, low(17, TEAL_D), 6) + hand


@icon
def waterdrop():
	return body("M64 7C64 7 21 55 21 82A43 40 0 0 0 107 82C107 55 64 7 64 7Z", "#38b6f4", low(86, "#1d86d6") + shine(line((38, 78), (38, 74), (48, 55)), 7, 0.9))


@icon
def drop():
	return body(rr(8, 104, 112, 15, 6), STONE_L, low(112, STONE), 6) + body(arrow(64, 80, 90, 42, 25, 10, 24, 3), GOLD, low(82, GOLD_D), 6) + crate(64, 34, 27, 7)


def plate(cx, cy, s, inner=TEAL, w=6.0):
	"""The gold frame on the floor where something belongs."""
	h = s * 0.52
	a = [(cx - s, cy), (cx, cy - h), (cx + s, cy), (cx, cy + h)]
	b = [(cx - s, cy), (cx, cy - h), (cx + s, cy), (cx + s, cy + 10), (cx, cy + h + 10), (cx - s, cy + 10)]
	c = [(cx - s * 0.62, cy), (cx, cy - h * 0.62), (cx + s * 0.62, cy), (cx, cy + h * 0.62)]
	return body(pg(b, 4), GOLD_D, "", w) + body(pg(a, 4), GOLD, "", w * 0.8) + body(pg(c, 2), inner, "", w * 0.8)


@icon
def place(): return plate(64, 82, 56) + crate(64, 48, 28, 7) + mini_arrow(20, 34, 90, k=0.8) + mini_arrow(108, 34, 90, k=0.8)


@icon
def push():
	s = body(pg([(12, 100), (116, 100), (110, 122), (18, 122)], 5), STONE, low(112, STONE_D), 6) + body(pg([(30, 80), (98, 80), (108, 102), (20, 102)], [8, 8, 3, 3]), CORAL, low(94, CORAL_D) + shine(line((40, 87), (50, 87)), 5), 6)
	return s + put(turn(finger(), 180), 18, 0, 0.70)


@icon
def turn_():
	"""A valve wheel with four spokes, and an arrow that goes round it."""
	spokes = [line(at(64, 66, 4, a), at(64, 66, 26, a)) for a in (45, 135, 225, 315)]
	s = ringed(64, 66, 34, 23, GOLD, low(74, GOLD_D) + shine(arc(64, 66, 29, 200, 250), 4), 5.5)
	s = "".join(ink(d, 13) for d in spokes) + "".join(ink(d, 5, GOLD_D) for d in spokes) + s + body(el(64, 66, 8.5), CORAL, "", 5)
	head = [at(64, 66, 36, 326), at(64, 66, 71, 326), at(64, 66, 53, 370)]
	return fuse([(arc(64, 66, 52, 130, 332), TEAL, 10.0), (pg(head, 3), TEAL)], ink(arc(64, 66, 52, 190, 235), 4.5, TEAL_L), 6) + s


@icon
def pull():
	rope = line((64, 18), (64, 58))
	s = ink(rope, 25) + ink(rope, 11, WOOD_L)
	for y in (18, 32):
		s += ink(line((60, y + 4), (68, y - 4)), 4.5)
	hand = fuse([(rr(36, 42, 56, 17, 8), CREAM), (rr(34, 57, 60, 17, 8), CREAM), (rr(38, 72, 54, 16, 8), CREAM, low(80, CREAM_D))], ink(line((48, 58), (80, 58)), 5.5) + ink(line((48, 73), (80, 73)), 5.5) + shine(line((46, 50), (54, 50)), 4.5, 1))
	return s + hand + body(arrow(64, 108, 90, 34, 27, 10, 21, 3), GOLD, low(108, GOLD_D), 6)


@icon
def climb():
	s = body(pg([(124, 5), (94, 5), (94, 34), (80, 34), (80, 66), (94, 66), (94, 92), (76, 92), (76, 122), (124, 122)], 5), STONE, fill("M108 0H130V130H108Z", STONE_D) + fill("M94 0H130V13H94ZM80 34H106V43H80ZM76 92H106V101H76Z", STONE_L))
	limbs = [(line((50, 56), (66, 44), (86, 26)), SKIN, 11.0), (line((44, 82), (62, 82), (72, 62)), TEAL, 13.0), (line((44, 82), (50, 100), (68, 108)), TEAL, 13.0), (line((50, 58), (45, 82)), ORANGE, 24.0), (line((52, 60), (68, 66), (76, 50)), SKIN, 11.0)]
	s += fuse(limbs, "", 6)
	s += body(rr(36, 14, 32, 32, 12), HAIR, fill("M30 0H70V32H30Z", ORANGE) + fill("M30 0H70V20H30Z", ORANGE_L), 6)
	return s + mini_arrow(20, 58, -90, GREEN, GREEN_D, 0.8)


@icon
def jump():
	return body(arrow(64, 50, -90, 88, 42, 16, 44, 6), CREAM, low(62, CREAM_D) + shine(line((52, 32), (62, 20)), 5, 1)) + body(rr(18, 104, 92, 16, 7), CREAM, low(113, CREAM_D))


@icon
def run():
	s = fuse([(line((16, 34), (38, 34)), GOLD, 8.0), (line((10, 57), (32, 57)), GOLD, 8.0), (line((16, 80), (34, 80)), GOLD, 8.0)], "", 5.5)
	return s + turn(boot(24, 18, 0.90), -8, 64, 80)


@icon
def read():
	s = body(pg([(4, 30), (64, 40), (124, 30), (124, 108), (64, 118), (4, 108)], 6), TEAL, low(104, TEAL_D))
	s += body("M64 34Q42 14 14 22V94Q42 88 64 106Z", CREAM, fill("M50 0H70V120H50Z", CREAM_D)) + body("M64 34Q86 14 114 22V94Q86 88 64 106Z", CREAM, low(82, CREAM_D))
	c = "#b9793f"
	for y in (42, 58, 74):
		s += ink("M27 %dQ40 %d 51 %d" % (y - 2, y - 2, y + 5), 5.5, c) + ink("M101 %dQ88 %d 77 %d" % (y - 2, y - 2, y + 5), 5.5, c)
	return s


@icon
def help():
	def arm(c, d):
		return fuse([(rr(0, 51, 38, 26, 6), c, low(65, d)), (rr(34, 47, 46, 34, 11), CREAM)], "", 6.5)
	over = "".join(body(rr(54 + i * 9, 42 if i % 2 else 44, 11, 28, 5), CREAM, "", 5) for i in range(3))
	s = '<g transform="rotate(180 64 64)">%s</g>' % arm(CORAL, CORAL_D) + arm(ORANGE, ORANGE_D) + over
	return put(turn(s, 45), -4, 4) + mini_arrow(99, 28, -90, GREEN, GREEN_D, 1.05)


@icon
def highfive():
	s = body(stars(64, 40, 36, 19, 9, -90, 2), GOLD_L, "", 6)
	a = turn(put(glove(ORANGE, ORANGE_D), -1, 30, 0.76), 24, 50, 78)
	return s + a + '<g transform="translate(128 0) scale(-1 1)">%s</g>' % turn(put(glove(CORAL, CORAL_D), -1, 30, 0.76), 24, 50, 78)


@icon
def pet(): # a hand on the head of a small animal
	s = body(el(19, 66, 15), WOOD, fill(el(19, 66, 6), "#ff9ea8"), 6) + body(el(101, 66, 15), WOOD, fill(el(101, 66, 6), "#ff9ea8"), 6)
	s += body(rr(14, 56, 92, 65, 22), WOOD_L, low(106, WOOD), 7) + body(rr(44, 97, 32, 18, 8), CREAM, "", 5) + fill(rr(53, 97, 14, 8, 3), INK)
	s += fill(rr(29, 80, 12, 18, 4), INK) + fill(rr(79, 80, 12, 18, 4), INK) + fill(rr(32, 83, 4, 5, 2), "#fff") + fill(rr(82, 83, 4, 5, 2), "#fff")
	hand = fuse([(rr(26, 26, 56, 30, 12), CREAM), (rr(20, 40, 18, 27, 8), CREAM, low(58, CREAM_D)), (rr(38, 43, 18, 28, 8), CREAM, low(60, CREAM_D)), (rr(56, 40, 18, 27, 8), CREAM, low(58, CREAM_D))], ink(line((38, 50), (38, 60)), 5) + ink(line((56, 50), (56, 60)), 5))
	return s + put(body(rr(34, 7, 40, 21, 5), TEAL, low(18, TEAL_D), 7) + hand, 12, 4, 0.88) + heart_(106, 26, 0.42, "#f5484c", "#c9293d")


@icon
def talk():
	a = bubble_(6, 8, 78, 52, "l", ORANGE, low(46, ORANGE_D) + shine(line((20, 22), (32, 22)), 5), 14)
	b = bubble_(42, 48, 80, 52, "r", CORAL, low(86, CORAL_D), 14)
	return a + b + "".join(fill(el(x, 74, 6.5), CREAM) for x in (62, 82, 102)) + fill(rr(24, 30, 36, 8, 4), CREAM)


@icon
def aim():
	s = ink(el(64, 64, 36), 23) + "".join(ink(line(at(64, 64, 28, a), at(64, 64, 51, a)), 22) for a in (0, 90, 180, 270))
	s += ink(el(64, 64, 36), 10, CREAM) + ink(arc(64, 64, 36, 20, 160), 10, CREAM_D) + "".join(ink(line(at(64, 64, 28, a), at(64, 64, 51, a)), 9, CORAL) for a in (0, 90, 180, 270))
	return s + body(el(64, 64, 8.5), CORAL, "", 6)


@icon
def shoot():
	s = fuse([(line((76, 10), (40, 64), (76, 118)), CREAM, 3.5)], "", 4)
	s += fuse([("M76 10Q124 64 76 118", WOOD, 11.0)], ink("M90 34Q104 64 90 94", 11, WOOD_D), 6)
	s += fuse([(line((30, 64), (100, 64)), WOOD_L, 7.0)], "", 5.5)
	s += body(pg([(98, 46), (126, 64), (98, 82)], 3), STONE_L, low(64, STONE), 6) + body(pg([(8, 48), (26, 48), (40, 64), (26, 80), (8, 80), (18, 64)], 3), CORAL, low(64, CORAL_D), 6)
	return turn(s, -38)


@icon
def hit():
	s = body(stars(38, 94, 31, 16, 8, -90, 2), GOLD, fill(el(38, 94, 12), CREAM), 6)
	h = fuse([(rr(40, 34, 84, 14, 5), WOOD, low(41, WOOD_D))], "", 6)
	h += body(rr(16, 6, 40, 68, 8), STONE_L, fill("M38 0H70V90H38Z", STONE) + shine(line((26, 18), (26, 28)), 5)) + body(rr(16, 29, 40, 22, 1), GOLD, fill("M38 0H70V90H38Z", GOLD_D), 5.5)
	return s + turn(h, -14, 64, 64)


@icon
def block():
	d = "M64 6L114 22V60C114 92 90 112 64 122C38 112 14 92 14 60V22Z"
	i = "M64 24L97 35V60C97 82 81 96 64 103C47 96 31 82 31 60V35Z"
	return body(d, GOLD, low(76, GOLD_D) + shine(line((24, 40), (24, 30), (38, 25)), 5)) + body(i, TEAL, fill("M64 0H128V128H64Z", TEAL_D), 6) + body(stars(64, 61, 20, 10, 5, -90, 2), CREAM, "", 5)


@icon
def throw():
	s = '<path d="M38 60Q42 20 74 22" fill="none" stroke="%s" stroke-width="17" stroke-linecap="round"/>' % INK + '<path d="M38 60Q42 20 74 22" fill="none" stroke="%s" stroke-width="6.5" stroke-linecap="round" stroke-dasharray="9 12"/>' % GOLD_L
	s += body(el(94, 34, 27), SKY, fill(el(86, 26, 22), "#f2fdff") + shine(arc(94, 34, 16, 195, 250), 5, 1))
	return s + turn(put(glove(), 4, 50, 0.62), 14, 40, 94)


@icon
def wait():
	g = pg([(30, 20), (98, 20), (94, 44), (72, 64), (94, 84), (98, 108), (30, 108), (34, 84), (56, 64), (34, 44)], [2, 2, 10, 5, 10, 2, 2, 10, 5, 10])
	s = body(g, SKY, fill(pg([(36, 40), (92, 40), (66, 63), (66, 90), (100, 110), (28, 110), (62, 90), (62, 63)], 0), GOLD) + fill(pg([(64, 92), (110, 112), (64, 112)], 0), GOLD_D) + shine(line((42, 26), (42, 32)), 5, 1))
	return s + body(rr(20, 6, 88, 18, 6), WOOD, low(16, WOOD_D)) + body(rr(20, 104, 88, 18, 6), WOOD, low(114, WOOD_D))


@icon
def look():
	d = "M4 66Q34 24 64 24T124 66Q94 106 64 106T4 66Z"
	s = body(d, "#fffdf4", fill("M0 66Q30 34 64 34T128 66V0H0Z", CREAM_D))
	return s + body(el(64, 66, 27), TEAL, low(74, TEAL_D), 6) + fill(el(64, 66, 13), INK) + fill(el(74, 55, 7.5), "#fff")


@icon
def together():
	return bust(38, 38, 0.92, ORANGE, ORANGE_D, ORANGE_L) + bust(90, 38, 0.92, CORAL, CORAL_D, CORAL_L) + heart_(64, 20, 0.40, "#f5484c", "#c9293d")


@icon
def same_time():
	s = body(arrow(28, 97, -40, 50, 23, 10, 24, 3), ORANGE, low(97, ORANGE_D), 6) + body(arrow(100, 97, 220, 50, 23, 10, 24, 3), CORAL, low(97, CORAL_D), 6)
	return s + put(clock(), 22, -4, 0.66)


@icon
def step_on():
	return plate(60, 87, 52, TEAL) + boot(18, 3, 0.80) + mini_arrow(108, 30, 90, k=0.85)


@icon
def carry():
	s = fuse([(line((34, 60), (32, 88), (48, 106)), SKIN, 12.0), (line((94, 60), (96, 88), (80, 106)), SKIN, 12.0), (pg([(42, 100), (86, 100), (90, 121), (38, 121)], 5), TEAL)], "", 6)
	s += mini_face(64, 84, 1.0)
	c = rr(22, 6, 84, 48, 6)
	return s + body(c, WOOD, low(38, WOOD_D) + fill("M20 0H108V18H20Z", WOOD_L) + ink(line((24, 19), (104, 19)), 5) + ink(line((24, 41), (104, 41)), 5) + ink(line((34, 41), (94, 19)), 5))


@icon
def ride():
	s = fuse([(line((10, 68), (22, 68)), GOLD, 7.0), (line((9, 88), (24, 88)), GOLD, 7.0)], "", 5)
	s += mini_face(74, 42, 1.12)
	s += body(pg([(32, 60), (121, 60), (111, 100), (43, 100)], 6), GOLD, low(82, GOLD_D) + shine(line((46, 70), (62, 70)), 5))
	return s + "".join(body(el(x, 106, 13), NAVY_L, "", 6) + fill(el(x, 106, 5), CREAM) for x in (56, 98))


@icon
def swap_turns():
	def half(c, d): return fuse([(arc(64, 64, 42, 192, 318), c, 16.0), (pg([(76, 38), (118, 20), (114, 66)], 4), c)], "", 6.5)
	return half(ORANGE, ORANGE_D) + '<g transform="rotate(180 64 64)">%s</g>' % half(CORAL, CORAL_D)


@icon
def quiet():
	s = body(el(64, 62, 54), GOLD, low(84, GOLD_D) + shine(arc(64, 62, 43, 198, 236), 6))
	s += ink("M30 48Q38 56 46 48", 7) + ink("M82 48Q90 56 98 48", 7) + ink("M50 78Q64 84 78 78", 7)
	hand = fuse([(rr(55, 60, 18, 46, 8), CREAM), (rr(46, 92, 44, 32, 10), CREAM, low(112, CREAM_D))], ink(line((74, 98), (74, 108)), 5) + shine(line((61, 68), (61, 76)), 4, 1), 6)
	return s + hand


@icon
def count():
	one, two, three = "M17 46L28 37V90", "M49 48A14 13 0 1 1 73 58L49 90H77", "M92 43Q97 38 104 38A12 12.5 0 0 1 104 63A13 13.5 0 0 1 104 90Q95 90 91 83"
	return fuse([(one, GOLD, 11.0), (two, TEAL, 11.0), (three, CORAL, 11.0)], "", 5.5)


def way(deg): return body(arrow(64, 64, deg, 104, 48, 20, 52, 7), GOLD, (low(66, GOLD_D)) + {0: shine(line((22, 56), (44, 56)), 5), 180: shine(line((34, 54), (50, 38)), 5), -90: shine(line((38, 48), (56, 28)), 5), 90: shine(line((56, 22), (56, 44)), 5)}[deg])


@icon
def left(): return way(180)
@icon
def right(): return way(0)
@icon
def up(): return way(-90)
@icon
def down(): return way(90)


# Heads

def shell(*ds):
	"""The thick outline around several shapes; inside they get thinner lines."""
	return "".join(fill(d, INK) + ink(d, 9.5) for d in ds)


def eye(x, y, w=13.0, h=22.0):
	return fill(rr(x - w / 2, y - h / 2, w, h, 5), "#33160f") + fill(rr(x - w / 2 + 2.5, y - h / 2 + 3.5, 5, 6.5, 2), "#fff")


def mouth(cx, y):
	d = "M%s %sH%sQ%s %s %s %sQ%s %s %s %sZ" % (f(cx - 12), f(y), f(cx + 12), f(cx + 12), f(y + 15), f(cx), f(y + 15), f(cx - 12), f(y + 15), f(cx - 12), f(y))
	return body(d, "#8c1f1f", fill(el(cx, y + 14, 8, 6), CORAL), 4.5)


@icon
def orange_head():
	hair = pg([(14, 56), (114, 56), (114, 88), (106, 88), (106, 102), (22, 102), (22, 88), (14, 88)], 4)
	face = rr(24, 50, 80, 71, 20)
	pom = rr(52, 6, 26, 20, 8)
	dome = pg([(18, 54), (18, 38), (26, 38), (26, 26), (40, 26), (40, 18), (90, 18), (90, 26), (102, 26), (102, 38), (110, 38), (110, 54)], 5)
	brim = pg([(12, 38), (116, 38), (116, 62), (12, 62)], 9)
	fringe = pg([(18, 56), (110, 56), (110, 82), (100, 82), (100, 70), (87, 70), (87, 76), (73, 76), (73, 69), (57, 69), (57, 75), (43, 75), (43, 69), (31, 69), (31, 84), (18, 84)], 2.5)
	s = shell(hair, face, pom, dome, brim)
	s += body(hair, HAIR, low(84, HAIR_D), 4.5) + body(face, SKIN, low(110, SKIN_D), 5)
	s += fill(rr(28, 96, 15, 9, 4), "#ff9d8a") + fill(rr(85, 96, 15, 9, 4), "#ff9d8a")
	s += eye(47, 88) + eye(81, 88) + mouth(64, 101)
	s += body(fringe, HAIR, low(71, HAIR_D), 5)
	s += body(pom, ORANGE_L, low(16, ORANGE), 4.5)
	s += body(dome, ORANGE, fill("M88 0H128V60H88Z", ORANGE_D) + fill("M10 0H56V32H10Z", ORANGE_L) + ink("M44 26V40M66 18V40M88 26V40", 4, ORANGE_D), 4.5)
	s += body(brim, ORANGE_L, low(53, ORANGE) + ink("M28 38V62M45 38V62M64 38V62M83 38V62M100 38V62", 4, ORANGE_D), 5)
	return s + body(rr(33, 43, 18, 15, 3), CREAM, "", 4)


@icon
def coral_head():
	tail = pg([(72, 32), (72, 18), (84, 18), (84, 6), (107, 6), (107, 13), (117, 13), (117, 30), (123, 30), (123, 63), (117, 63), (117, 80), (107, 80), (107, 92), (92, 92), (92, 62)], 5)
	back = pg([(12, 60), (88, 60), (88, 112), (12, 112)], 6)
	face = rr(14, 40, 72, 74, 20)
	hair = pg([(23, 14), (70, 14), (70, 19), (83, 19), (83, 29), (92, 29), (92, 101), (81, 101), (81, 59), (71, 59), (71, 52), (58, 52), (58, 58), (43, 58), (43, 52), (30, 52), (30, 60), (19, 60), (19, 101), (7, 101), (7, 33), (13, 33), (13, 22), (23, 22)], 4)
	scarf = pg([(14, 107), (86, 107), (94, 115), (88, 124), (12, 124), (6, 115)], 4)
	tie = pg([(73, 16), (89, 20), (86, 44), (69, 38)], 4)
	s = shell(tail, back, face, hair, scarf)
	s += body(tail, RUBY, fill("M107 0H130V100H107Z", RUBY_D) + low(74, RUBY_D) + fill("M84 0H107V19H84ZM72 18H90V28H72Z", "#c04a5a") + ink("M107 20V42M97 49H113M105 62V78", 3.5, "#5d1826"), 4.5)
	s += body(back, RUBY_D, "", 4) + body(face, SKIN, low(104, SKIN_D), 5)
	s += fill(rr(19, 85, 14, 9, 4), "#ff8f80") + fill(rr(67, 85, 14, 9, 4), "#ff8f80")
	s += eye(36, 75, 13, 23) + eye(64, 75, 13, 23) + mouth(50, 89)
	s += body(hair, RUBY, fill("M74 0H128V128H74Z", RUBY_D) + fill("M20 0H54V24H20Z", "#c04a5a") + ink("M50 24V42M32 32V44M13 44V60", 3.5, RUBY_D), 5)
	s += body(tie, TEAL, fill(pg([(68, 32), (92, 40), (86, 52), (66, 44)], 0), TEAL_D) + shine(line((80, 24), (79, 29)), 4, 0.8), 5)
	return s + body(scarf, TEAL, low(116, TEAL_D) + shine(line((24, 112), (42, 112)), 4, 0.7), 5)


@icon
def ai_head():
	s = ink(line((64, 14), (64, 32)), 7) + body(el(64, 14, 9), GOLD, shine(arc(64, 14, 4, 190, 260), 3, 1), 6)
	s += body(rr(6, 60, 20, 32, 7), TEAL, low(77, TEAL_D)) + body(rr(102, 60, 20, 32, 7), TEAL, low(77, TEAL_D))
	s += body(rr(15, 30, 98, 91, 25), CREAM, low(102, CREAM_D) + shine(line((29, 52), (29, 50), (39, 41), (50, 41)), 6, 1))
	return s + robot_face(27, 52, 74, 49, 11.5, True, 6)


FIT = {"bulb": 0.96, "clue": 0.96, "count": 0.98, "look": 0.96, "pull": 0.98, "question": 0.97, "quiet": 0.95, "radio": 0.95, "read": 0.96, "ride": 0.97, "robot": 0.96, "run": 0.97, "same_time": 0.96, "talk": 0.97, "task": 0.97, "throw": 0.96, "together": 0.95, "trophy": 0.96, "turn": 0.97, "wifi": 0.96, "wifi_off": 0.96, "lock": 0.97, "unlock": 0.93, "drop": 0.95, "climb": 0.96, "step_on": 0.97, "coral_head": 0.97}  # so that nothing is cut off at the edge


BIG = ["orange_head", "coral_head", "ai_head", "phones", "camp", "radio", "trophy", "crown"]  # shown large in the menus


def settings(name):
	"""How Godot takes it in: 160 pixels (big ones 256) with smaller copies, so it stays sharp and clean at every size."""
	path = os.path.join(OUT, name + ".svg.import")
	if not os.path.exists(path):
		with open(path, "w", encoding="utf-8", newline="\n") as h:
			h.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://assets/ui/icons/%s.svg"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\nsvg/scale=%s\n' % (name, "2.0" if name in BIG else "1.25"))


def main():
	os.makedirs(OUT, exist_ok=True)
	global _n
	want = sys.argv[1:]
	for name, fn in ICONS.items():
		if want and name not in want:
			continue
		_n = 0
		k = FIT.get(name, 1.0)
		s = '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">%s</svg>\n' % (fn() if k == 1.0 else put(fn(), 64 - 64 * k, 64 - 64 * k, k))
		with open(os.path.join(OUT, name + ".svg"), "w", encoding="utf-8", newline="\n") as h:
			h.write(s)
		settings(name)
	print(len(ICONS), "icons")


if __name__ == "__main__":
	main()
