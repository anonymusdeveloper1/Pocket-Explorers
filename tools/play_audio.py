"""Makes the sounds of the things that are only for fun: the clap of a high five and the small animals.
uv run --no-project --with numpy python tools/play_audio.py [name ...]

Everything is made here, no recordings. The helpers come from tools/storm_audio.py."""
import os, sys
sys.argv.insert(1, "")
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "storm_audio.py"), encoding="utf8").read().split("# --- the voice of a very big eagle")[0])
rng = np.random.default_rng(23); U = rng.uniform


def ends(x, a, b): n = len(x); u = np.arange(n) / R; return x * np.minimum(1, u / a) * np.minimum(1, (n / R - u) / b)
def voice(d, pts, forms, top=16, breath=.15): # a throat: overtones, shaped by the mouth
    f = curve(d, *pts); y = sum(tone(f * k) / k ** .4 * sum(w * np.exp(-(np.log2(np.maximum(f * k, 1) / c) / .45) ** 2) for c, w in forms) * (f * k < 11000) for k in range(1, top)); return y + band(noise(d), 900, 5000) * breath


# two gloves: a short, soft clap, and the body of the hands below it
make("clap", 3, -19, lambda i: room(mix(env(band(noise(.12), [900, 760, 1050][i], 5200), .0006, .016) * 1.5, late(env(band(noise(.10), 700, 3600), .0006, .020) * .9, .008), env(sweep(260, 120, .10, .6), .001, .024) * .7), .30, .16))
make("pal_quack", 3, -26, lambda i: mix(*[late(ends(np.tanh(voice(.15, [(0, 330 + 24 * i), (.25, 420 + 24 * i), (1, 270)], ((1150, 1.0), (1900, .8), (3100, .3)), 22) * (.7 + .3 * np.sin(2 * np.pi * 52 * T(.15))) * 1.6), .006, .06) * (1 - .22 * k), k * .17) for k in range([2, 1, 3][i])]))
make("pal_ribbit", 3, -26, lambda i: mix(*[late(ends(voice([.11, .20][k], [(0, [190, 230][k] + 14 * i), (1, [250, 330][k] + 14 * i)], ((520, 1.0), (1500, .7), (2600, .25)), 18) * (.5 + .5 * np.sin(2 * np.pi * [46, 40][k] * T([.11, .20][k]))) ** 1.5, .006, .05), k * .14) for k in range(2)]))
make("pal_squeak", 3, -29, lambda i: mix(*[late(ends(tone(curve(.10, (0, [1500, 1750, 1350][i]), (.4, [2300, 2450, 2100][i]), (1, [1700, 2050, 1500][i])) * (1 + .02 * np.sin(2 * np.pi * 38 * T(.10)))) + .25 * tone(curve(.10, (0, 3000), (.4, 4600), (1, 3400))), .008, .05) * (1 - .2 * k), k * .13) for k in range([2, 3, 2][i])]))
make("pal_hoot", 3, -26, lambda i: room(mix(*[late(ends(voice([.14, .34][k], [(0, 400 + 20 * i), (.3, [470, 500][k] + 20 * i), (1, 390 + 20 * i)], ((480, 1.0), (980, .22)), 5, .05), .03, [.06, .16][k]), k * .20) for k in range(2)]), .4, .18))
# a small run upward, when both have petted it
make("pal_happy", 1, -23, lambda i: room(mix(*[late(modal(784 * 2 ** (s / 12), [(1, 1, .16), (2.0, .4, .09), (3.01, .22, .05)], .5) * (.75 + .06 * k), k * .075) for k, s in enumerate([0, 4, 7, 12, 16])]), .4, .2))
