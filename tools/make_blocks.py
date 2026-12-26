# Paints the faces of all blocks: assets/blocks/blocks.png, a sheet that Godot cuts into a Texture2DArray.
#
#   uv run --no-project --with numpy --with pillow python tools/make_blocks.py [--preview folder]
#   then once: godot --headless --path . --import
#
# One tile covers 2 x 2 metres with 64 little squares to the metre. It holds no colours, only what the shader lays
# over the colour of a world: red how light (128 is as it is), green how much of the second colour, blue and alpha
# which way the surface leans, so bevels catch the sun wherever it stands. Every material has four variants, and the
# shader turns and mirrors them. Row 0 of a tile is the bottom of a wall, or the far side of a floor.
# The order of LAYERS is known to scripts/world/vox.gd (Vox.LAYER) as well.
# It also makes assets/blocks/water.png, the noise the water is made of: red and green soft, blue pure chance.
import os
import sys
import numpy as np
from PIL import Image, ImageDraw

PPM = 64  # little squares to a metre
N = 2 * PPM
VARIANTS = 4
COLS = 8
OUT = "assets/blocks/blocks.png"


class Tile:
    def __init__(self, seed):
        self.v = np.ones((N, N))
        self.a = np.zeros((N, N))
        self.nx = np.zeros((N, N))
        self.ny = np.zeros((N, N))
        self.r = np.random.default_rng(seed)

    def pack(self):
        def c(x):
            return np.clip(np.round(x), 1, 255).astype(np.uint8)
        return np.dstack([c(self.v * 128), c(self.a * 255), c(self.nx * 127 + 128), c(self.ny * 127 + 128)])


# --- Helpers -------------------------------------------------------------------------------------


def px(m):
    return int(round(m * PPM))


def runs(r, n, choices, low, high):
    """Values along an edge that stay the same for a few squares: a hand-made border."""
    out = np.zeros(n, int)
    i = 0
    while i < n:
        k = int(r.integers(low, high + 1))
        out[i:i + k] = r.choice(choices)
        i += k
    return out


def noise(r, cell, amount=1.0):
    """Smooth noise without a seam, -1 to 1, one bump about every `cell` metres."""
    k = max(int(round(2.0 / cell)), 1)
    g = r.uniform(-1, 1, (k, k))
    t = (np.arange(N) + 0.5) / N * k
    i = np.floor(t).astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    i, j = i % k, (i + 1) % k
    rows = g[:, i] * (1 - f) + g[:, j] * f
    return (rows[i] * (1 - f)[:, None] + rows[j] * f[:, None]) * amount


def split(r, w, h, least, most, unit):
    """Cuts a rectangle into uneven ones. Sizes in metres; returns [x0, y0, x1, y1] in little squares."""
    todo = [(0, 0, round(w / unit), round(h / unit))]
    lo, hi = round(least / unit), round(most / unit)
    done = []
    while todo:
        x0, y0, x1, y1 = todo.pop()
        a, b = x1 - x0, y1 - y0
        cut_x = a > hi or (a >= 2 * lo and a >= b and r.random() < 0.45)
        cut_y = b > hi or (b >= 2 * lo and b >= a and r.random() < 0.45)
        if cut_x and a >= 2 * lo and (not cut_y or a >= b):
            c = int(r.integers(lo, a - lo + 1))
            todo += [(x0, y0, x0 + c, y1), (x0 + c, y0, x1, y1)]
        elif cut_y and b >= 2 * lo:
            c = int(r.integers(lo, b - lo + 1))
            todo += [(x0, y0, x1, y0 + c), (x0, y0 + c, x1, y1)]
        else:
            done.append((x0, y0, x1, y1))
    q = px(unit)
    return [[v * q for v in d] for d in done]


def courses(r, heights, least, most, unit=0.25):
    """Rows of blocks like in a wall. heights: how high each row is, from the bottom."""
    out = []
    y = 0
    for h in heights:
        x = 0
        total = round(2.0 / unit)
        cuts = []
        while x < total:
            w = int(r.integers(round(least / unit), round(most / unit) + 1))
            if total - x - w < round(least / unit):
                w = total - x
            if w > round(most / unit) and w >= 2 * round(least / unit):
                w = w // 2
            cuts.append((x, x + w))
            x += w
        for a, b in cuts:
            out.append([px(a * unit), px(y), px(b * unit), px(y + h)])
        y += h
    return out


def stone(t, box, shade=0.05, joint=0.56, wide=1, bevel=2, lean=0.55, chip=0.35, round_=2, tilt=0.03, fade=0.0,
          crack=0.3, spots=0.02, accent=0.5, joint_accent=0.0, blotch=0.03, wear=0.10):
    """One block with a dark joint round it, bevels, worn edges, blotches and maybe a crack."""
    r = t.r
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    X, Y = np.meshgrid(np.arange(w), np.arange(h))
    hold = [0] * 6 + [1] * 3 + [2]
    if r.random() > chip:
        hold = [0] * 8 + [1] * 2
    l = X - runs(r, h, hold, 3, 9)[:, None]
    e = (w - 1 - X) - runs(r, h, hold, 3, 9)[:, None]
    b = Y - runs(r, w, hold, 3, 9)[None, :]
    u = (h - 1 - Y) - runs(r, w, hold, 3, 9)[None, :]
    dx, dy = np.minimum(l, e), np.minimum(b, u)
    d = np.minimum(dx, dy)
    corner = (dx + dy) < round_ + wide * 2 - 1  # rounded corners
    for cx, cy in ((0, 0), (1, 0), (0, 1), (1, 1)):  # sometimes one of them is broken off
        if r.random() < chip * 0.28:
            k = int(r.integers(4, 9))
            q = (X if cx == 0 else w - 1 - X) + (Y if cy == 0 else h - 1 - Y)
            corner |= q < k
    gap = (d < wide) | corner
    v = np.full((h, w), 1.0 + r.normal(0, shade))
    v += (Y / max(h - 1, 1) - 0.5) * 2 * fade
    a = np.full((h, w), r.random() * accent)
    # blotches: patches of a few squares that are a little lighter or darker
    k = px(1 / 16)
    gh, gw = h // k + 2, w // k + 2
    g = r.normal(0, blotch, (gh, gw))
    g += np.kron(r.normal(0, blotch * 0.8, (gh // 2 + 1, gw // 2 + 1)), np.ones((2, 2)))[:gh, :gw]
    v += np.kron(g, np.ones((k, k)))[:h, :w]
    p = r.random((h, w))
    v[p < spots] -= 0.10
    v[p > 1 - spots * 0.8] += 0.08
    nx = np.full((h, w), r.normal(0, tilt))
    ny = np.full((h, w), r.normal(0, tilt))
    for i in range(bevel):
        f = lean * (1 - i / bevel) ** 0.8
        ring = (d == wide + i) & ~gap
        nx[ring & (l == d)] = -f
        nx[ring & (e == d)] = f
        ny[ring & (b == d)] = -f
        ny[ring & (u == d)] = f
        v[ring] += wear * (1 - i / bevel)
        v[ring & (b == d) & (u != d)] -= wear * 0.9 * (1 - i / bevel) if fade else 0.0
    v[gap] = joint + r.normal(0, 0.02)
    a[gap] = joint_accent
    if min(w, h) > px(0.4) and r.random() < crack:
        _crack(r, v, a, gap, w, h)
    s = np.s_[y0:y1, x0:x1]
    t.v[s], t.a[s], t.nx[s], t.ny[s] = v, a, nx, ny


def _crack(r, v, a, gap, w, h, deep=0.26):
    """A thin line that wanders in from an edge, light on one side."""
    x, y = (float(r.integers(3, w - 3)), 1.0) if r.random() < 0.5 else (1.0, float(r.integers(3, h - 3)))
    ang = np.arctan2(h * 0.5 - y, w * 0.5 - x) + r.normal(0, 0.5)
    arms = [(x, y, ang, int(r.integers(px(0.2), px(0.6))))]
    while arms:
        x, y, ang, n = arms.pop()
        for i in range(n):
            q, z = int(round(x)), int(round(y))
            if not (0 <= q < w and 0 <= z < h) or (gap[z, q] and i > 3):
                break
            v[z, q] -= deep * (1 - 0.5 * i / n)
            if z > 0 and not gap[z - 1, q]:
                v[z - 1, q] += 0.05
            x += np.cos(ang)
            y += np.sin(ang)
            if r.random() < 0.25:
                ang += r.normal(0, 0.75)
            if r.random() < 0.03 and n - i > 8:
                arms.append((x, y, ang + r.choice([-1, 1]) * 0.9, (n - i) // 2))


def mosaic(t, cell, shade, accent, merge=0.45, lean=0.0, big=0.0):
    """Little squares, some of them joined, in slightly different shades. No lines between them."""
    r = t.r
    q = px(cell)
    k = N // q
    free = np.ones((k, k), bool)
    for y in range(k):
        for x in range(k):
            if not free[y, x]:
                continue
            w = h = 1
            if r.random() < merge:
                w, h = [(2, 1), (1, 2), (2, 2), (3, 1), (1, 3)][int(r.choice(5, p=[0.32, 0.32, 0.2, 0.08, 0.08]))]
            w, h = min(w, k - x), min(h, k - y)
            while w > 1 and not free[y:y + h, x:x + w].all():
                w -= 1
            while h > 1 and not free[y:y + h, x:x + w].all():
                h -= 1
            free[y:y + h, x:x + w] = False
            s = np.s_[y * q:(y + h) * q, x * q:(x + w) * q]
            t.v[s] += r.normal(0, shade)
            t.a[s] = np.clip(r.normal(accent, accent * 0.7), 0, 1)
            t.nx[s] += r.normal(0, lean)
            t.ny[s] += r.normal(0, lean)
    if big:  # soft patches, small enough that the edge of a tile does not show
        g = noise(r, 0.5, big)
        t.v += g
    return t


def strokes(t, count, long, deep, across=0.5, wide=1):
    """Short straight marks one square wide: blades of grass, scratches."""
    r = t.r
    for _ in range(count):
        n = int(r.integers(px(long * 0.4), px(long) + 1))
        x, y = int(r.integers(0, N)), int(r.integers(0, N))
        q = r.normal(0, deep)
        if r.random() < across:
            t.v[y:y + wide, x:x + n] += q
        else:
            t.v[y:y + n, x:x + wide] += q


def dots(t, count, deep, size=1, accent=None):
    r = t.r
    for _ in range(count):
        x, y = int(r.integers(0, N - size)), int(r.integers(0, N - size))
        t.v[y:y + size, x:x + size] += deep
        if accent is not None:
            t.a[y:y + size, x:x + size] = accent


# --- Materials: soft ones, without any lines --------------------------------------------------------


def grass(t, i):
    """A soft carpet: little squares in nearly the same green, blades between them."""
    mosaic(t, 1 / 8, 0.030, 0.26, 0.45, 0.03)
    fine = Tile(t.r.integers(1 << 30))
    mosaic(fine, 1 / 16, 0.022, 0.16, 0.3)
    t.v += fine.v - 1
    t.a = t.a * 0.7 + fine.a * 0.6
    strokes(t, 420, 0.08, 0.040, 0.2)
    r = t.r
    for _ in range(16):  # a blade that catches the light, with its shadow
        x, y = int(r.integers(2, N - 4)), int(r.integers(2, N - 8))
        n = int(r.integers(3, 7))
        t.v[y:y + n, x:x + 2] += 0.09
        t.a[y:y + n, x:x + 2] = 0.8
        t.v[y + n, x:x + 3] -= 0.10


def leaf(t, i):
    """A hedge seen from above: cushions of leaves with light tips and dark gaps between them."""
    r = t.r
    mosaic(t, 1 / 8, 0.05, 0.12, 0.4, 0.06)
    t.v -= 0.16
    for k in range(120):
        w, h = [px(1 / 8), px(3 / 16), px(1 / 4)][int(r.integers(3))], [px(1 / 8), px(3 / 16)][int(r.integers(2))]
        x, y = int(r.integers(-1, N // 4)) * 4, int(r.integers(-1, N // 4)) * 4
        up = k / 120
        x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, N), min(y + h, N)
        s = np.s_[y0:y1, x0:x1]
        t.v[s] = 0.88 + 0.20 * up + r.normal(0, 0.035)
        t.a[s] = np.clip(0.08 + 0.55 * up * r.random(), 0, 1)
        t.nx[s], t.ny[s] = r.normal(0, 0.10), r.normal(0, 0.10)
        t.v[y0:y1, x0] += 0.05
        t.v[y0, x0:x1] -= 0.12
        if x1 < N:
            t.v[y0:y1, x1 - 1] -= 0.07


def moss(t, i):
    """Soft cushions, a little higher in the middle."""
    r = t.r
    mosaic(t, 1 / 8, 0.045, 0.22, 0.4, 0.03)
    for _ in range(26):
        q = int(r.choice([px(1 / 8), px(3 / 16), px(1 / 4)]))
        x, y = int(r.integers(0, N - q)), int(r.integers(0, N - q))
        Y, X = np.mgrid[0:q, 0:q]
        d = np.minimum(np.minimum(X, q - 1 - X), np.minimum(Y, q - 1 - Y))
        on = np.minimum(X, q - 1 - X) + np.minimum(Y, q - 1 - Y) >= 2
        s = np.s_[y:y + q, x:x + q]
        t.v[s][on] = (1.03 + r.normal(0, 0.03) + np.minimum(d, 3) * 0.015)[on]
        t.a[s][on] = np.clip(r.normal(0.42, 0.15), 0, 1)
        t.nx[s][on] = np.where(X < 2, -0.28, np.where(X > q - 3, 0.28, 0.0))[on]
        t.ny[s][on] = np.where(Y < 2, -0.28, np.where(Y > q - 3, 0.28, 0.0))[on]
    strokes(t, 160, 0.06, 0.04)


def snow(t, i):
    """Nearly plain, with drifts you only see in low light, and a few crystals that sparkle."""
    r = t.r
    mosaic(t, 1 / 8, 0.008, 0.10, 0.5, 0.02)
    g = noise(r, 0.5)
    t.nx += np.gradient(g, axis=1) * 1.6
    t.ny += np.gradient(g, axis=0) * 1.6
    t.a = np.clip(t.a + noise(r, 0.4, 0.20), 0, 1)
    fine = Tile(r.integers(1 << 30))
    mosaic(fine, 1 / 16, 0.008, 0.1, 0.4)
    t.v += fine.v - 1
    dots(t, 26, 0.07, 1, 0.0)
    dots(t, 14, -0.05, 2, 0.8)


def sand(t, i):
    r = t.r
    mosaic(t, 1 / 8, 0.020, 0.25, 0.5, 0.015)
    y = np.arange(N)[:, None] + (np.sin(np.arange(N) / N * 2 * np.pi * int(r.integers(1, 3)) + r.random() * 6) * 3)[None, :]
    w = np.sin(y / N * 2 * np.pi * 8 + r.random() * 6)  # ripples of the wind, here and there
    m = np.clip(noise(r, 0.7) * 1.6, 0, 1)
    t.v += w * 0.022 * m
    t.ny += np.cos(y / N * 2 * np.pi * 8) * 0.07 * m
    g = r.random((N, N))
    t.v[g < 0.03] -= 0.05
    t.v[g > 0.975] += 0.045
    for _ in range(7):  # pebbles
        q = int(r.integers(2, 5))
        x, y = int(r.integers(1, N - 6)), int(r.integers(1, N - 6))
        t.v[y:y + q, x:x + q] = 0.90 + r.random() * 0.28
        t.v[y + q, x:x + q + 1] = 0.84
        t.a[y:y + q, x:x + q] = r.random()


# --- Materials: stone ---------------------------------------------------------------------------------


SLABS = [  # laid by hand, in quarter metres: large and small ones, and never four corners in one point
    [(0, 0, 5, 3), (5, 0, 8, 3), (0, 3, 3, 8), (3, 3, 8, 6), (3, 6, 8, 8)],
    [(0, 0, 3, 4), (3, 0, 8, 2), (3, 2, 6, 5), (6, 2, 8, 5), (0, 4, 3, 8), (3, 5, 8, 8)],
    [(0, 0, 4, 4), (4, 0, 8, 3), (4, 3, 6, 6), (6, 3, 8, 6), (0, 4, 4, 8), (4, 6, 8, 8)],
    [(0, 0, 3, 3), (3, 0, 8, 4), (0, 3, 3, 8), (3, 4, 5, 8), (5, 4, 8, 8)]]


def slabs(t, i):
    """A path of uneven slabs."""
    for b in SLABS[i]:
        stone(t, [px(q * 0.25) for q in b], 0.030, 0.70, 1, 2, 0.40, 0.5, 2, 0.028, 0.0, 0.34, 0.010, 0.55, 0.3, 0.013, 0.06)


def flags(t, i):
    """The floor of a hall: larger and calmer."""
    rows = [[1.0, 1.0], [1.0, 0.5, 0.5], [0.5, 1.0, 0.5], [0.75, 0.5, 0.75]][i]
    for b in courses(t.r, rows, 0.5, 1.25):
        stone(t, b, 0.030, 0.66, 1, 2, 0.40, 0.4, 2, 0.022, 0.0, 0.22, 0.012, 0.8, 0.0, 0.015, 0.055)


def wall(t, i):
    """Blocks of a cliff, light above and dark below."""
    rows = [[1.0, 1.0], [0.5, 1.0, 0.5], [0.75, 0.5, 0.75], [1.0, 1.0]][i]
    for b in courses(t.r, rows, 0.75, 1.25):
        stone(t, b, 0.050, 0.56, 1, 3, 0.55, 0.5, 3, 0.05, 0.055, 0.32, 0.014, 0.8, 0.0, 0.020, 0.11)


def rock(t, i):
    """Rough rock: blocks of all sizes that lean every way."""
    for b in split(t.r, 2.0, 2.0, 0.5, 1.25, 0.125):
        stone(t, b, 0.065, 0.54, 1, 3, 0.60, 0.7, 5, 0.09, 0.05, 0.42, 0.016, 1.0, 0.0, 0.024, 0.11)


def ruin(t, i):
    """Old worked stone with moss in its joints; one of the four still shows a carving."""
    r = t.r
    rows = [[0.5, 0.5, 1.0], [1.0, 0.5, 0.5], [0.5, 0.75, 0.75], [1.0, 1.0]][i]
    for b in courses(r, rows, 0.5, 1.25):
        stone(t, b, 0.045, 0.60, 1, 2, 0.48, 0.9, 3, 0.04, 0.045, 0.55, 0.02, 0.25, 0.9, 0.022, 0.09)
    if i == 3:
        q = px(1 / 16)
        x0, y0 = px(0.25), px(0.25)
        for a, b_, c, d in [(0, 0, 8, 1), (7, 0, 8, 8), (1, 7, 8, 8), (1, 2, 2, 8), (1, 2, 6, 3), (5, 2, 6, 6), (3, 5, 6, 6)]:
            s = np.s_[y0 + b_ * q:y0 + d * q, x0 + a * q:x0 + c * q]
            t.v[s] -= 0.13
            t.a[s] = 0.35
    g = r.random((N // 4, N // 4))  # moss that has settled in little squares
    m = np.kron(((g < 0.06)).astype(float), np.ones((4, 4))) * (np.kron(noise(r, 0.5)[::4, ::4], np.ones((4, 4))) > 0.0)
    t.a = np.maximum(t.a, m * 0.85)


# --- Materials: ice --------------------------------------------------------------------------------------


def _streaks(t, count, light):
    """Slanted bright lines, as in glass."""
    r = t.r
    for _ in range(count):
        x, y, n = int(r.integers(0, N)), int(r.integers(0, N)), int(r.integers(px(0.2), px(0.7)))
        w = int(r.integers(1, 5))
        for k in range(n):
            q, z = x + k // 2 * 2, y + k // 2 * 2
            if q + w < N and z + 1 < N:
                t.v[z:z + 2, q:q + w] += light * (1 - abs(2 * k / n - 1) * 0.4) * 0.5
                t.a[z:z + 2, q:q + w] = 0.9


def ice(t, i):
    """Clear blocks: deeper in the middle, white at the edges."""
    r = t.r
    for x0, y0, x1, y1 in courses(r, [[1.0, 1.0], [1.0, 0.5, 0.5], [0.5, 1.0, 0.5], [0.75, 0.5, 0.75]][i], 0.75, 1.5):
        w, h = x1 - x0, y1 - y0
        X, Y = np.meshgrid(np.arange(w), np.arange(h))
        dx, dy = np.minimum(X, w - 1 - X), np.minimum(Y, h - 1 - Y)
        d = np.minimum(dx, dy)
        s = np.s_[y0:y1, x0:x1]
        base = 1.0 + r.normal(0, 0.035)
        t.v[s] = base + 0.14 * np.exp(-d / 5.0) + (Y / h - 0.5) * 0.07
        t.a[s] = np.clip(0.65 * np.exp(-d / 4.0), 0, 1)
        t.nx[s] = np.where(d == dx, np.where(X < w / 2, -1, 1) * np.clip(0.5 - d * 0.2, 0, 1), 0) + r.normal(0, 0.03)
        t.ny[s] = np.where(d == dy, np.where(Y < h / 2, -1, 1) * np.clip(0.5 - d * 0.2, 0, 1), 0) + r.normal(0, 0.03)
        t.v[s] = np.where((d < 1) | (dx + dy < 3), 0.80, t.v[s])
    _streaks(t, 3, 0.15)
    g = Tile(r.integers(1 << 30))
    mosaic(g, 1 / 8, 0.016, 0.0, 0.5)
    t.v += g.v - 1
    if i % 2 == 0:
        _crack(r, t.v, t.a, np.zeros((N, N), bool), N, N, -0.16)


def frost(t, i):
    """A calm floor of frozen slabs with rime along the joints."""
    r = t.r
    for x0, y0, x1, y1 in courses(r, [[1.0, 1.0], [1.0, 0.5, 0.5], [0.5, 1.0, 0.5], [1.0, 1.0]][i], 0.75, 1.25):
        w, h = x1 - x0, y1 - y0
        X, Y = np.meshgrid(np.arange(w), np.arange(h))
        dx, dy = np.minimum(X, w - 1 - X), np.minimum(Y, h - 1 - Y)
        d = np.minimum(dx, dy)
        s = np.s_[y0:y1, x0:x1]
        rime = runs(r, w * h, [2, 3, 4, 5, 7], 3, 8).reshape(h, w)
        t.v[s] = 1.0 + r.normal(0, 0.022)
        t.a[s] = np.where(d < rime, 0.75, r.random() * 0.15)
        t.nx[s] = np.where((d == dx) & (d < 3), np.where(X < w / 2, -0.3, 0.3), r.normal(0, 0.02))
        t.ny[s] = np.where((d == dy) & (d < 3), np.where(Y < h / 2, -0.3, 0.3), r.normal(0, 0.02))
        t.v[s] = np.where((d < 1) | (dx + dy < 2), 0.84, t.v[s])
    _streaks(t, 1, 0.05)
    g = Tile(r.integers(1 << 30))
    mosaic(g, 1 / 8, 0.010, 0.0, 0.5)
    t.v += g.v - 1
    dots(t, 30, 0.05, 1, 0.9)


# --- Materials: wood -------------------------------------------------------------------------------------


def grain(t, s, w, h, deep=0.05, knots=0.35, base=None):
    """Wood that grows along x in the field s."""
    r = t.r
    v = np.full((h, w), 1.0 if base is None else base)
    a = np.full((h, w), r.random() * 0.35)
    y = 0
    while y < h:  # lines of different length and strength
        x = -int(r.integers(0, px(0.4)))
        q = r.normal(0, deep * 0.5)
        v[y] += q
        while x < w:
            n = int(r.integers(px(0.15), px(0.8)))
            v[y, max(x, 0):max(x + n, 0)] += r.normal(0, deep)
            x += n + int(r.integers(2, px(0.2)))
        y += 1
    v[1:] = v[1:] * 0.72 + v[:-1] * 0.28
    if r.random() < knots and w > px(0.3) and h > px(0.12):  # a knot, and the lines bend round it
        cx, cy = int(r.integers(px(0.1), w - px(0.1))), int(r.integers(px(0.05), h - px(0.05)))
        X, Y = np.meshgrid(np.arange(w) - cx, np.arange(h) - cy)
        d = np.sqrt((X * 0.55) ** 2 + Y ** 2)
        v = np.where(d < 1.6, 0.78, np.where(d < 2.6, 0.94, np.where(d < 3.6, 0.86, np.where(d < 4.6, 1.02, v))))
        a = np.where(d < 3.6, 0.6, a)
    t.v[s] = v
    t.a[s] = a


def boards(t, i):
    """Eight planks along x. The shader takes them one by one, so they all are 0.25 m high and end at the tile."""
    r = t.r
    for k in range(8):
        cuts = [0.0, 2.0] if r.random() < 0.55 else [0.0, float(r.choice([0.75, 1.0, 1.25])), 2.0]
        y0, y1 = px(k * 0.25), px(k * 0.25 + 0.25)
        for a, b in zip(cuts, cuts[1:]):
            x0, x1 = px(a), px(b)
            grain(t, np.s_[y0:y1, x0:x1], x1 - x0, y1 - y0, 0.034, 0.07, 1.0 + r.normal(0, 0.05))
            t.v[y0, x0:x1] = 0.56
            t.v[y0 + 1, x0:x1] -= 0.10
            t.ny[y0 + 1:y0 + 3, x0:x1] = -0.40
            t.v[y1 - 1, x0:x1] += 0.12
            t.ny[y1 - 2:y1, x0:x1] = 0.40
            t.nx[y0 + 1:y1, x0:x1] += r.normal(0, 0.02)
            for e, side in ((x0, 1), (x1 - 1, -1)):
                t.v[y0:y1, e] = 0.64
                t.v[y0 + 1:y1 - 1, e + side] += 0.07
                for z in (y0 + px(0.07), y1 - px(0.08)):  # nails
                    q = e + side * px(0.06)
                    t.v[z:z + 2, q:q + 2] = 0.60
                    t.v[z + 1, q] = 1.05


def bark(t, i):
    """Long plates of bark that run upward, with deep grooves between them. The ribs are the same in all four, and the
    same from both sides, so they go on from tile to tile (the shader does not shift these)."""
    r = t.r
    more = px(1.5)  # painted taller and cut, so that plates run through the seams
    big = Tile(0)
    big.v, big.a, big.nx, big.ny = (np.zeros((N + 2 * more, N)) for _ in range(4))
    big.r = r
    x = 0
    for w in [px(q / 16) for q in (3, 4, 6, 3, 3, 6, 4, 3)]:
        y = -int(r.integers(0, px(1.2)))
        while y < N + 2 * more:
            h = int(r.integers(px(0.6), px(1.6)))
            y0, y1 = max(y, 0), min(y + h, N + 2 * more)
            if y1 - y0 > 6:
                stone(big, [x, y0, x + w, y1], 0.055, 0.52, 1, 3, 0.60, 0.95, 5, 0.06, 0.02, 0.0, 0.0, 0.9, 0.0, 0.0, 0.07)
                f = big.v[y0:y1, x:x + w]
                f[f > 0.62] += np.broadcast_to(r.normal(0, 0.05, (1, w)), f.shape)[f > 0.62]
            y += h
        x += w
    cut = np.s_[more:more + N]
    t.v, t.a, t.nx, t.ny = big.v[cut].copy(), big.a[cut].copy(), big.nx[cut].copy(), big.ny[cut].copy()
    strokes(t, 160, 0.22, 0.05, 0.0)


def chips(t, i):
    """A floor of wood that has been walked on for ages: soft plates, lines in all directions."""
    r = t.r
    for x0, y0, x1, y1 in split(r, 2.0, 2.0, 0.25, 0.75, 0.125):
        stone(t, [x0, y0, x1, y1], 0.035, 0.74, 1, 2, 0.30, 0.5, 2, 0.03, 0.0, 0.0, 0.0, 0.6, 0.2, 0.0, 0.04)
        along = r.random() < 0.7
        k = y1 - y0 if along else x1 - x0
        line = r.normal(0, 0.030, k)
        line = np.convolve(np.pad(line, 1, mode="edge"), [0.25, 0.5, 0.25], "valid") * 1.5
        f = t.v[y0:y1, x0:x1]
        f[f > 0.8] += np.broadcast_to(line[:, None] if along else line[None, :], f.shape)[f > 0.8]


# --- Materials: metal ---------------------------------------------------------------------------------------


def rivet(t, x, y):
    """A round head: light in the middle, a dark ring below it."""
    for dy in range(-4, 5):
        for dx in range(-4, 5):
            z, u = y + dy, x + dx
            if 0 <= z < N and 0 <= u < N:
                d = (dx * dx + dy * dy) ** 0.5
                if d <= 2.6:
                    t.v[z, u] = 1.14 - 0.04 * d
                    t.a[z, u] = 0.0
                    t.nx[z, u], t.ny[z, u] = dx * 0.24, dy * 0.24
                elif d <= 3.7:
                    t.v[z, u] = 0.74
                    t.nx[z, u], t.ny[z, u] = 0.0, 0.0


def _brush(t, s, w, h, deep):
    r = t.r
    v = np.ones((h, w)) + np.repeat(r.normal(0, deep, (h, 1)), w, 1)
    for _ in range(h // 2):
        y, x, n = int(r.integers(0, h)), int(r.integers(0, w)), int(r.integers(px(0.1), px(0.6)))
        v[y, x:x + n] += r.normal(0, deep * 1.6)
    t.v[s] = v


def plates(t, i):
    """Sheets of brass, held by rivets."""
    r = t.r
    for x0, y0, x1, y1 in [[[0, 0, 1, 1], [1, 0, 2, 1], [0, 1, 1, 2], [1, 1, 2, 2]], [[0, 0, 2, 1], [0, 1, 1, 2], [1, 1, 2, 2]], [[0, 0, 1, 2], [1, 0, 2, 1], [1, 1, 2, 2]], [[0, 0, 1, 1], [1, 0, 2, 1], [0, 1, 2, 2]]][i]:
        a, b, c, d = px(x0), px(y0), px(x1), px(y1)
        _plate(t, a, b, c, d, 0.62, 0.016, 0.034)
        for x in range(a + px(0.11), c, px(0.39)):
            for y in (b + px(0.11), d - px(0.11)):
                rivet(t, min(x, c - px(0.11)), y)
        for y in range(b + px(0.5), d - px(0.2), px(0.39)):
            for x in (a + px(0.11), c - px(0.11)):
                rivet(t, x, y)


def _plate(t, a, b, c, d, joint, deep, shade):
    r = t.r
    s = np.s_[b:d, a:c]
    w, h = c - a, d - b
    _brush(t, s, w, h, deep)
    t.v[s] += r.normal(0, shade)
    X, Y = np.meshgrid(np.arange(w), np.arange(h))
    dx, dy = np.minimum(X, w - 1 - X), np.minimum(Y, h - 1 - Y)
    q = np.minimum(dx, dy)
    t.a[s] = np.clip(0.55 * np.exp(-np.maximum(q - 1, 0) / 3.0) + r.random() * 0.12, 0, 1)
    for k, f in ((1, 0.62), (2, 0.35)):
        t.nx[s] = np.where((q == k) & (dx == q), np.where(X < w / 2, -f, f), t.nx[s])
        t.ny[s] = np.where((q == k) & (dy == q), np.where(Y < h / 2, -f, f), t.ny[s])
        t.v[s] = np.where(q == k, t.v[s] + 0.10, t.v[s])
    t.v[s] = np.where((q < 1) | (dx + dy < 3), joint, t.v[s])


def iron(t, i):
    """Dark sheets with braces, and rust along the edges."""
    r = t.r
    for x0, y0, x1, y1 in [[[0, 0, 2, 1], [0, 1, 2, 2]], [[0, 0, 1, 2], [1, 0, 2, 2]], [[0, 0, 1, 1], [1, 0, 2, 1], [0, 1, 2, 2]], [[0, 0, 2, 2]]][i]:
        a, b, c, d = px(x0), px(y0), px(x1), px(y1)
        _plate(t, a, b, c, d, 0.52, 0.020, 0.040)
        if i in (1, 3):  # a brace from corner to corner
            for k in range(d - b):
                x = a + int((c - a - px(0.12)) * k / (d - b))
                f = np.s_[b + k, x:x + px(0.12)]
                if px(0.06) < k < d - b - px(0.06):
                    t.v[f] += 0.10
                    t.v[b + k, x + px(0.12) - 1] -= 0.30
                    t.v[b + k, x] += 0.10
        for x in range(a + px(0.12), c, px(0.44)):
            for y in (b + px(0.12), d - px(0.12)):
                rivet(t, min(x, c - px(0.12)), y)
    g = Tile(r.integers(1 << 30))
    mosaic(g, 1 / 8, 0.020, 0.0, 0.5)
    t.v += g.v - 1


# --- For things built of boxes: without joints, they have their own edges ------------------------------------


def wood_prop(t, i):
    grain(t, np.s_[0:N, 0:N], N, N, 0.034, 0.0)
    r = t.r
    X, Y = np.meshgrid(np.arange(N), np.arange(N))
    for _ in range(2 if i % 2 else 1):  # few knots, the lines bend round them
        cx, cy = int(r.integers(px(0.2), N - px(0.2))), int(r.integers(px(0.1), N - px(0.1)))
        d = np.sqrt(((X - cx) * 0.45) ** 2 + (Y - cy) ** 2)
        t.v = np.where(d < 1.6, 0.80, np.where(d < 2.6, 0.95, np.where(d < 3.4, 0.88, t.v)))
        t.a = np.where(d < 3.4, 0.6, t.a)


def stone_prop(t, i):
    r = t.r
    mosaic(t, 1 / 16, 0.020, 0.25, 0.5, 0.02)
    g = Tile(r.integers(1 << 30))
    mosaic(g, 1 / 8, 0.026, 0.0, 0.6)
    t.v += g.v - 1
    for _ in range(20):  # small places where something broke off
        w, h = int(r.integers(2, 7)), int(r.integers(2, 5))
        x, y = int(r.integers(0, N - 8)), int(r.integers(1, N - 8))
        t.v[y:y + h, x:x + w] -= 0.09
        t.v[y - 1, x:x + w] += 0.07
    for _ in range(3):
        _crack(r, t.v, t.a, np.zeros((N, N), bool), N, N, 0.13)


def metal_prop(t, i):
    _brush(t, np.s_[0:N, 0:N], N, N, 0.016)
    r = t.r
    strokes(t, 14, 0.18, 0.07, 1.0)
    dots(t, 3, -0.05, 2, 0.5)


def cloth_prop(t, i):
    Y, X = np.mgrid[0:N, 0:N]
    t.v += np.where((X // 2 + Y // 2) % 2 == 0, 0.018, -0.018)
    mosaic(t, 1 / 4, 0.012, 0.2, 0.5)
    r = t.r
    for _ in range(3):  # a patch with stitches
        w, h = px(0.2), px(0.2)
        x, y = int(r.integers(0, N - w)), int(r.integers(0, N - h))
        t.v[y:y + h, x:x + w] += r.choice([-0.035, 0.035])
        t.v[y, x:x + w:3] -= 0.12
        t.v[y + h - 1, x:x + w:3] -= 0.12
        t.v[y:y + h:3, x] -= 0.12
        t.v[y:y + h:3, x + w - 1] -= 0.12


def leaf_prop(t, i):
    """For trees and bushes: calm squares, a few of them lighter, so a cube still looks like one cube."""
    r = t.r
    mosaic(t, 1 / 8, 0.030, 0.10, 0.6, 0.05)
    fine = Tile(r.integers(1 << 30))
    mosaic(fine, 1 / 16, 0.018, 0.1, 0.3)
    t.v += fine.v - 1
    for _ in range(46):
        q = int(r.choice([px(1 / 16), px(1 / 8), px(1 / 8)]))
        x, y = int(r.integers(0, (N - q) // 4)) * 4, int(r.integers(1, (N - q) // 4)) * 4
        t.v[y:y + q, x:x + q] += r.uniform(0.03, 0.09)
        t.a[y:y + q, x:x + q] = r.uniform(0.2, 0.7)
        t.v[y - 1, x:x + q] -= 0.08


LAYERS = [grass, leaf, moss, snow, sand, slabs, flags, wall, rock, ruin, ice, frost, boards, bark, chips, plates, iron,
          wood_prop, stone_prop, metal_prop, cloth_prop, leaf_prop]


def paint():
    tiles = []
    for k, f in enumerate(LAYERS):
        for i in range(VARIANTS):
            t = Tile(1000 + k * 37 + i * 7)
            f(t, i)
            # the same mean in every variant, or whole tiles would stand out from far away
            t.v += 1.0 - t.v.mean() if f in (grass, moss, snow, sand, leaf_prop) else (1.0 - np.median(t.v)) * 0.8
            tiles.append(t)
    return tiles


# --- A quick look without the game -------------------------------------------------------------------------------

COLOURS = {  # base, second colour
    "grass": ((0.55, 0.68, 0.20), (0.71, 0.76, 0.26)), "leaf": ((0.42, 0.66, 0.16), (0.68, 0.80, 0.22)), "moss": ((0.20, 0.50, 0.36), (0.34, 0.68, 0.44)),
    "snow": ((0.93, 0.95, 1.0), (0.80, 0.87, 1.0)), "sand": ((0.95, 0.83, 0.58), (0.98, 0.74, 0.46)), "slabs": ((0.84, 0.75, 0.70), (0.80, 0.64, 0.60)),
    "flags": ((0.62, 0.58, 0.68), (0.55, 0.52, 0.66)), "wall": ((0.55, 0.50, 0.60), (0.58, 0.47, 0.50)), "rock": ((0.40, 0.36, 0.50), (0.46, 0.36, 0.48)),
    "ruin": ((0.62, 0.61, 0.53), (0.42, 0.55, 0.26)), "ice": ((0.58, 0.74, 0.94), (0.90, 0.97, 1.0)), "frost": ((0.80, 0.90, 1.0), (0.97, 0.99, 1.0)),
    "boards": ((0.60, 0.36, 0.21), (0.46, 0.24, 0.13)), "bark": ((0.50, 0.33, 0.22), (0.60, 0.38, 0.24)), "chips": ((0.56, 0.38, 0.25), (0.46, 0.29, 0.19)),
    "plates": ((0.74, 0.56, 0.32), (0.55, 0.36, 0.20)), "iron": ((0.36, 0.29, 0.32), (0.50, 0.29, 0.20)), "wood_prop": ((0.68, 0.38, 0.18), (0.50, 0.26, 0.12)),
    "stone_prop": ((0.60, 0.57, 0.66), (0.55, 0.50, 0.60)), "metal_prop": ((1.0, 0.76, 0.12), (0.80, 0.52, 0.08)), "cloth_prop": ((0.97, 0.62, 0.20), (0.90, 0.50, 0.14)), "leaf_prop": ((0.42, 0.64, 0.17), (0.64, 0.76, 0.20))}
FLOOR = ("grass", "moss", "snow", "sand", "slabs", "flags", "frost", "chips", "leaf")


def preview(tiles, folder):
    """Every material on a field of 6 x 4 metres, lit like in the game."""
    os.makedirs(folder, exist_ok=True)
    fields = []
    r = np.random.default_rng(5)
    for k, f in enumerate(LAYERS):
        name = f.__name__
        up = name in FLOOR
        big = np.zeros((2 * N, 3 * N, 4))
        for cy in range(2):
            for cx in range(3):
                t = tiles[k * VARIANTS + int(r.integers(VARIANTS))]
                d = np.dstack([t.v, t.a, t.nx, t.ny]).copy()
                if r.random() < 0.5:
                    d = d[:, ::-1].copy()
                    d[..., 2] *= -1
                if up and r.random() < 0.5:
                    d = d[::-1].copy()
                    d[..., 3] *= -1
                if name in ("grass", "moss", "snow", "sand", "leaf") and r.random() < 0.5:
                    d = d.transpose(1, 0, 2)[..., [0, 1, 3, 2]].copy()
                big[cy * N:(cy + 1) * N, cx * N:(cx + 1) * N] = d
        base, second = (np.array(c) ** 2.2 for c in COLOURS[name])
        col = (base * (1 - big[..., 1:2]) + second * big[..., 1:2]) * big[..., 0:1]
        n = np.dstack([big[..., 2], np.ones(big.shape[:2]), big[..., 3]]) if up else np.dstack([big[..., 2], big[..., 3], np.ones(big.shape[:2])])
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        sun = -np.array([0.378, -0.766, -0.52])
        light = np.clip(n @ sun, 0, None)[..., None] * np.array([1.0, 0.94, 0.80]) * 0.98 + np.array([0.70, 0.78, 1.0]) ** 2.2 * 0.46
        out = np.clip(col * light, 0, 1) ** (1 / 2.2)
        im = Image.fromarray((out * 255).astype(np.uint8))
        if not up:
            im = im.transpose(Image.FLIP_TOP_BOTTOM)
        ImageDraw.Draw(im).text((4, 3), name, fill=(0, 0, 0) if up else (255, 255, 255))
        fields.append(im)
    w, h = fields[0].size
    for page in range(0, len(fields), 6):
        s = Image.new("RGB", (3 * w + 12, 2 * h + 6))
        for i, im in enumerate(fields[page:page + 6]):
            s.paste(im, ((i % 3) * (w + 6), (i // 3) * (h + 6)))
        s.save(f"{folder}/blocks_{page // 6 + 1}.png")


def water():
    r = np.random.default_rng(77)

    def soft(waves):  # smooth, without a seam, spread evenly from 0 to 1
        k = np.arange(64) / 64 * 2 * np.pi
        y, x = np.meshgrid(k, k, indexing="ij")
        f = sum(r.normal() / (a * a + b * b) ** 0.35 * np.cos(a * x + b * y + r.uniform(0, 6.3))
                for a in range(0, waves) for b in range(-waves, waves) if 2 < a * a + b * b < waves * waves)
        return f.ravel().argsort().argsort().reshape(64, 64) / 4095

    im = np.dstack([soft(9), soft(9), r.random((64, 64))])
    Image.fromarray(np.round(im * 255).astype(np.uint8), "RGB").save(OUT.replace("blocks.png", "water.png"), optimize=True)


def main():
    water()
    tiles = paint()
    rows = (len(tiles) + COLS - 1) // COLS
    sheet = np.full((rows * N, COLS * N, 4), 128, np.uint8)
    for i, t in enumerate(tiles):
        y, x = i // COLS * N, i % COLS * N
        sheet[y:y + N, x:x + N] = t.pack()
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    Image.fromarray(sheet, "RGBA").save(OUT, optimize=True)
    print(f"{OUT}: {len(LAYERS)} materials, {len(tiles)} tiles of {N}, sheet {COLS} x {rows}, {os.path.getsize(OUT) // 1024} KB")
    if "--preview" in sys.argv:
        preview(tiles, sys.argv[sys.argv.index("--preview") + 1])


main()
