"""Cuts out the photographs of tools/things.gd, gives them a dark soft line and makes them small. Called by tools/things.sh.
python things.py <folder with png> <folder for webp> [name ...]
python things.py --sheet <file.png> <folder with webp> [name ...]    all of them on light, dark and green ground, to look at
"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIZE, LINE = 160, 5.0  # of the finished picture, and how wide the dark line is
DARK = np.array([0.17, 0.08, 0.06])


def grow(a, r):  # the shape, r pixels wider on every side
    out, n = a.copy(), int(np.ceil(r))
    for dx in range(-n, n + 1):
        for dy in range(-n, n + 1):
            if dx * dx + dy * dy <= r * r and (dx or dy):
                out = np.maximum(out, np.roll(np.roll(a, dx, 1), dy, 0))
    return out


def cut(src, to):
    im = np.asarray(Image.open(src).convert("RGBA")).astype(np.float32) / 255  # the colours are multiplied with alpha already
    a = im[..., 3]
    ys, xs = np.where(a > 0.05)
    if len(xs) == 0:
        print("EMPTY", src)
        return
    im = im[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    h, w = im.shape[:2]
    k = 2  # twice as large while the line is drawn
    room = (SIZE - 2 * LINE - 4) * k
    s = room / max(w, h)
    small = [Image.fromarray(im[..., i]).resize((max(1, round(w * s)), max(1, round(h * s))), Image.LANCZOS) for i in range(4)]
    im = np.clip(np.stack([np.asarray(q) for q in small], -1), 0, 1)
    full = np.zeros((SIZE * k, SIZE * k, 4), np.float32)
    y, x = (SIZE * k - im.shape[0]) // 2, (SIZE * k - im.shape[1]) // 2
    full[y:y + im.shape[0], x:x + im.shape[1]] = im
    a = full[..., 3]
    line = grow(a, LINE * k * 0.72)
    line = np.asarray(Image.fromarray((np.clip(line, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(LINE * k * 0.20))) / 255.0 * 0.94
    line = np.maximum(line, a)
    alpha = a + line * (1 - a)
    rgb = full[..., :3] + DARK * (line * (1 - a))[..., None]
    out = np.concatenate([rgb, alpha[..., None]], -1)
    small = [np.asarray(Image.fromarray(out[..., i].astype(np.float32)).resize((SIZE, SIZE), Image.LANCZOS)) for i in range(4)]
    out = np.clip(np.stack(small, -1), 0, 1)
    out[..., :3] = np.where(out[..., 3:] > 0.004, out[..., :3] / np.maximum(out[..., 3:], 0.004), DARK)
    Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(to, quality=88, alpha_quality=95, method=6)


def sheet(to, folder, names):
    names = names or sorted(f[:-5] for f in os.listdir(folder) if f.endswith(".webp"))
    cols, cell = 10, 176
    rows = (len(names) + cols - 1) // cols
    im = Image.new("RGB", (cols * cell, rows * (cell + 70)), (30, 40, 46))
    d = ImageDraw.Draw(im)
    for i, n in enumerate(names):
        x, y = i % cols * cell, i // cols * (cell + 70)
        q = Image.open(f"{folder}/{n}.webp").convert("RGBA")
        d.rectangle([x + 2, y + 2, x + cell - 3, y + cell - 3], fill=(255, 240, 201))
        im.paste(q, (x + 8, y + 8), q)
        for j, (ground, size) in enumerate((((18, 59, 69), 56), ((120, 200, 60), 40), ((255, 240, 201), 30))):
            s = q.resize((size, size), Image.LANCZOS)
            d.rectangle([x + 2 + j * 58, y + cell - 2, x + 58 + j * 58, y + cell + 54], fill=ground)
            im.paste(s, (x + 2 + j * 58 + (56 - size) // 2, y + cell - 2 + (56 - size) // 2), s)
        d.text((x + 6, y + cell + 55), n, fill=(255, 255, 255))
    im.save(to)
    print(to, im.size, len(names))


if sys.argv[1] == "--sheet":
    sheet(sys.argv[2], sys.argv[3], sys.argv[4:])
else:
    src, to = sys.argv[1:3]
    os.makedirs(to, exist_ok=True)
    for n in sys.argv[3:] or sorted(f[:-4] for f in os.listdir(src) if f.endswith(".png")):
        cut(f"{src}/{n}.png", f"{to}/{n}.webp")
