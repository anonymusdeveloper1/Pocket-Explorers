"""Synthesises every sound of Pocket Explorers, so nothing needs a licence.
uv run --no-project --with numpy python tools/make_audio.py assets/audio

Struck things are built from decaying partials (wood, stone, metal, glass each
have their own ratios), the rest from shaped noise. Every sound is brought to a
loudness that fits its job, measured with an ear-like (A) weighting."""
import numpy as np, wave, sys, os, subprocess, glob
out = sys.argv[1]; R = 44100; rng = np.random.default_rng(11)
T = lambda d: np.arange(int(R * d)) / R
def pad(x, n): return np.pad(x, (0, max(0, n - len(x))))[:n] if x.ndim == 1 else np.stack([pad(c, n) for c in x])
def mix(*xs): n = max(len(x) for x in xs); return sum(pad(x, n) for x in xs)
def late(x, s): return np.concatenate([np.zeros(int(R * s)), x])
def noise(d): return rng.uniform(-1, 1, int(R * d))
def band(x, lo, hi, soft=.35):
    f = np.fft.rfftfreq(len(x), 1 / R) + 1e-3; lf = np.log2(f)
    g = 1 / (1 + np.exp(-(lf - np.log2(lo)) / soft * 3)) * 1 / (1 + np.exp((lf - np.log2(hi)) / soft * 3)); return np.fft.irfft(np.fft.rfft(x) * g, len(x))
def env(x, a=.002, r=.1, hold=0): t = np.arange(len(x)) / R; return x * np.minimum(1, t / a) * np.exp(-np.maximum(0, t - hold) / r)
def modal(f, parts, d, a=.0012, spread=.012):
    t = T(d); y = np.zeros(len(t))
    for ratio, amp, dec in parts: y += amp * np.sin(2 * np.pi * f * ratio * (1 + rng.uniform(-spread, spread)) * t + rng.uniform(0, 6.28)) * np.exp(-t / dec)
    return y * np.minimum(1, t / a) * np.minimum(1, (t[-1] - t) / .008) # no click where a long tone is cut
WOOD = [(1, 1, .07), (2.57, .55, .045), (4.95, .28, .025), (7.9, .12, .015)]
STONE = [(1, .8, .035), (1.72, .7, .03), (2.9, .5, .022), (4.4, .35, .015), (6.7, .2, .01)]
METAL = [(1, .8, .30), (2.76, .6, .24), (5.4, .45, .16), (8.93, .25, .10), (11.3, .12, .06)]
GLASS = [(1, 1, .55), (2.32, .5, .35), (4.25, .3, .2), (6.63, .14, .1)]
BELL = [(.5, .3, 1.1), (1, 1, .9), (2, .45, .6), (3.01, .3, .4), (4.2, .16, .25), (5.43, .1, .15)]
MAR = [(1, 1, .28), (3.93, .32, .08), (9.6, .1, .03)]
def sweep(a, b, d, shape=1.0): u = np.linspace(0, 1, int(R * d)) ** shape; return np.sin(2 * np.pi * np.cumsum(a * (b / a) ** u) / R)
def thud(f=90, d=.22, r=.06): return env(sweep(f * 1.9, f * .8, d, .5), .001, r)
def tick(lo=2000, hi=9000, r=.004): return env(band(noise(.05), lo, hi), .0004, r)
def verb(x, size=.5, wet=.25, damp=5000, stereo=True):
    n = int(R * size * 1.6); t = np.arange(n) / R; res = []
    for c in range(2 if stereo else 1):
        ir = rng.normal(0, 1, n) * np.exp(-t / (size * .28)); ir = band(ir, 180, damp); ir[:int(R * .006)] = 0
        for k in range(6): ir[int(R * rng.uniform(.008, .045))] += rng.uniform(.4, 1) * 6
        ir /= np.sqrt((ir ** 2).sum()); m = len(x) + n; N = 1 << (m - 1).bit_length(); w = np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(ir, N), N)[:m]; res.append(pad(x, m) + wet * w)
    return np.stack(res) if stereo else res[0]
def loud(x):
    m = x if x.ndim == 1 else x.mean(0); n = min(len(m), int(R * .4)); k = max(1, len(m) - n); best = 0
    f = np.fft.rfftfreq(n, 1 / R) + 1e-3; A = 1.26 * f ** 4 * 12194 ** 2 / ((f ** 2 + 20.6 ** 2) * (f ** 2 + 12194 ** 2) * np.sqrt((f ** 2 + 107.7 ** 2) * (f ** 2 + 737.9 ** 2)))
    for s in range(0, k, max(1, n // 3)): seg = m[s:s + n]; Y = np.fft.rfft(pad(seg, n)) * A; best = max(best, np.sqrt((np.abs(Y) ** 2).sum() * 2) / n)
    return 20 * np.log10(best + 1e-9)
REPORT = [] # name, seconds, peak dB, loudness dB(A), channels
def save(name, x, level=-25, ogg=False, loop=False):
    x = np.atleast_2d(np.asarray(x, float)); x = x - x.mean(1, keepdims=True)
    if not loop: # trim silence, fade the edges
        amp = np.abs(x).max(0); last = np.nonzero(amp > amp.max() * .0015)[0][-1]; x = x[:, :last + 1]; f = min(int(R * .012), x.shape[1] // 4); x[:, -f:] *= np.linspace(1, 0, f) ** 2; x[:, :40] *= np.linspace(0, 1, 40)
    g = 10 ** ((level - loud(x)) / 20); x = x * g; pk = np.abs(x).max()
    if pk > .89: x = np.tanh(x / pk * 1.35) / np.tanh(1.35) * .89 if pk > 1.6 else x * .89 / pk
    REPORT.append((name, x.shape[1] / R, 20 * np.log10(np.abs(x).max()), loud(x), x.shape[0]))
    w = wave.open(f"{out}/{name}.wav", "wb"); w.setnchannels(x.shape[0]); w.setsampwidth(2); w.setframerate(R); w.writeframes((x.T * 32767).astype("<i2").tobytes()); w.close()
    if ogg: subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f"{out}/{name}.wav", "-c:a", "libvorbis", "-q:a", "4", f"{out}/{name}.ogg"], check=True); os.remove(f"{out}/{name}.wav")
def many(name, n, fn, level): [os.remove(f) for f in glob.glob(f"{out}/{name}_[0-9].wav")]; [save(f"{name}_{i + 1}", fn(i), level) for i in range(n)]
small = lambda x, w=.16: verb(x, .22, w, 4200, False)
U = rng.uniform
for f in glob.glob(out + "/*.wav") + glob.glob(out + "/*.ogg"): os.remove(f)
# --- footsteps: heel and toe on five kinds of ground
def step(lo, hi, body, r, grit=0):
    def one(i): h = env(band(noise(.12), lo, hi), .0015, r); t = late(env(band(noise(.10), lo * 1.4, hi * 1.3), .002, r * .8) * .55, U(.045, .06)); g = band(noise(.14), 3000, 11000) * (rng.random(int(R * .14)) > .985) * grit; return mix(h, t, body(i), env(g, .01, .05))
    return one
many("step_grass", 4, step(700, 5200, lambda i: thud(U(85, 105), .1, .022) * .35, .026, 2.0), -34)
many("step_stone", 4, step(500, 3800, lambda i: modal(U(420, 560), STONE, .12) * .22 + 0, .012), -33)
many("step_wood", 4, step(300, 2200, lambda i: modal(U(175, 235), WOOD, .2) * .5, .012), -31)
many("step_sand", 4, step(1400, 7500, lambda i: thud(70, .08, .02) * .15, .04, 3.0), -35)
many("step_snow", 4, lambda i: mix(*[late(env(band(noise(.05), U(900, 1500), U(3200, 5200)), .003, .014) * U(.5, 1), k * U(.013, .02)) for k in range(6)]), -33)
# --- the explorers: tiny sung syllables
def voice(f0, f1, d, forms, r=.09):
    u = np.linspace(0, 1, int(R * d)); f = f0 * (f1 / f0) ** (u ** .6) * (1 + .012 * np.sin(2 * np.pi * 23 * u * d)); ph = np.cumsum(f) / R; src = sum(np.sin(2 * np.pi * k * ph) / k ** 1.15 for k in range(1, 22)); y = sum(a * band(src, c * .86, c * 1.16, .12) for c, a in forms); return env(mix(y, band(noise(d), 2500, 8000) * .02), .012, r, d * .45)
OH, AH, EE = [(520, 1), (950, .6), (2500, .12)], [(800, 1), (1250, .7), (2700, .16)], [(340, 1), (2300, .5), (3000, .25)]
many("jump_orange", 3, lambda i: small(voice(U(225, 250), U(330, 380), .17, [OH, AH, OH][i])), -29); many("jump_coral", 3, lambda i: small(voice(U(330, 360), U(480, 540), .16, [AH, OH, EE][i])), -29)
many("talk", 6, lambda i: mix(*[late(voice(300 * U(.9, 1.3), 300 * U(.9, 1.35), U(.07, .1), [OH, AH, EE][int(U(0, 3))], .05), k * .085) for k in range(3)]), -31)
many("land", 3, lambda i: small(mix(thud(U(70, 85), .25, .05), env(band(noise(.16), 250, 2600), .001, .03) * .6)), -28)
def splash(big): return lambda i: mix(env(band(noise(.9), 350, 5200), .006, .10 * big), late(env(band(noise(.9), 1200, 9000), .06, .22 * big) * .5, .05), *[late(env(sweep(U(420, 900), U(1100, 2100), .07), .004, .02) * U(.08, .25), U(.08, .5 * big)) for _ in range(int(14 * big))], thud(75, .3, .07) * .7 * big)
many("splash", 2, splash(1.0), -23); many("splash_small", 3, splash(.45), -30)
# --- hands
many("grab", 2, lambda i: small(mix(env(band(noise(.09), 500, 3500), .004, .02) * .5, modal(U(290, 330), WOOD, .2) * .7, late(modal(430, WOOD, .15) * .5, .05))), -28)
many("place", 3, lambda i: small(mix(thud(U(80, 95), .25, .055), modal(U(180, 215), WOOD, .3), modal(U(520, 600), STONE, .12) * .3, tick(1500, 6000) * .4)), -25)
save("lever_on", small(mix(*[late(mix(modal(620 + k * 55, METAL, .09) * .3, tick(1800, 7000)), k * .048) for k in range(4)], late(mix(thud(120, .2, .04), modal(300, WOOD, .2) * .6), .21))), -27)
save("lever_off", small(mix(*[late(mix(modal(760 - k * 60, METAL, .09) * .3, tick(1800, 7000)), k * .042) for k in range(3)], late(mix(thud(100, .2, .04), modal(240, WOOD, .2) * .6), .14))), -28)
many("button", 3, lambda i: small(mix(modal(U(480, 540), STONE, .1) * .7, tick(1600, 6500) * .7, late(modal(U(700, 760), WOOD, .12) * .5, .055))), -28)
save("plate", small(mix(env(band(noise(.25), 200, 1600), .03, .07) * .5, late(mix(thud(85, .25, .05), modal(380, STONE, .12) * .6), .12))), -27)
# --- big moves
creak = lambda d, f: env(sweep(f, f * 1.35, d, 2) * (rng.random(int(R * d)) * .4 + .6) * np.sign(np.sin(2 * np.pi * np.cumsum(np.linspace(22, 46, int(R * d))) / R)) , .05, d * .5)
save("bridge", verb(mix(band(creak(.9, 190), 250, 2600) * .5, *[late(mix(modal(900 - 14 * k, METAL, .06) * .16, tick() * .3), k * .075) for k in range(11)], late(mix(thud(60, .5, .13), modal(140, WOOD, .5), env(band(noise(.3), 200, 2500), .001, .05) * .6), .92)), .4, .2), -23)
save("gate", verb(mix(env(band(noise(1.5), 45, 420), .25, .5, .7) * (1 + .5 * np.sin(2 * np.pi * 11 * T(1.5))), *[late(modal(U(250, 420), STONE, .12) * .3, U(.1, 1.2)) for _ in range(16)], late(mix(*[late(modal(f, BELL, 1.4) * .24, k * .08) for k, f in enumerate((523, 659, 784, 1047))]), .85)), .7, .28), -22)
# --- interface
save("click", mix(modal(920, MAR, .12) * .6, tick(2500, 9000) * .35), -30); save("back", mix(modal(700, MAR, .1), late(modal(520, MAR, .12), .055)) , -31); many("key", 3, lambda i: mix(modal([780, 830, 880][i], WOOD, .1), tick(2200, 8000) * .4), -31)
save("open", mix(env(band(noise(.22), 900, 5000), .07, .06) * .35, late(modal(660, MAR, .3) * .5, .04), late(modal(990, MAR, .3) * .4, .10)), -31); save("close", mix(env(band(noise(.2), 700, 4000), .05, .05) * .35, modal(880, MAR, .25) * .5, late(modal(587, MAR, .3) * .4, .07)), -32)
seq = lambda fs, gap, parts, d, a=1: mix(*[late(modal(f, parts, d) * a, i * gap) for i, f in enumerate(fs) if f])
save("wrong", small(mix(late(modal(233, MAR, .3) + modal(247, MAR, .3) * .7, 0), late(modal(185, MAR, .4) + modal(196, MAR, .4) * .7, .15), thud(70, .2, .05) * .5)), -26)
save("join", verb(mix(seq((523, 659, 784), .09, MAR, .6), late(modal(1568, BELL, 1) * .2, .27)), .5, .25), -25); save("ping_orange", verb(mix(modal(880, BELL, .8), late(modal(1175, BELL, .9), .10)), .5, .3), -25); save("ping_coral", verb(mix(modal(1047, BELL, .8), late(modal(1397, BELL, .9), .10)), .5, .3), -25)
save("chime", verb(mix(seq((784, 988, 1175, 1568), .07, BELL, 1.1, .6), env(band(noise(.6), 6000, 14000), .1, .15) * .06), .7, .3), -24)
save("solved", verb(mix(seq((523, 659, 784, 1047, 1319), .085, MAR, .8), seq((0, 0, 1047, 1319, 1568), .085, BELL, 1.2, .35), late(mix(modal(262, MAR, .9), modal(392, MAR, .9)) * .6, .34)), .7, .28), -23)
save("stage", verb(mix(seq((392, 523, 659, 784, 0, 659, 784, 1047), .115, MAR, .8), seq((0, 0, 0, 784, 0, 0, 1175, 1568), .115, BELL, 1.4, .4), *[late(mix(modal(131, MAR, 1), modal(196, MAR, 1)) * .7, s) for s in (0, .46, .80)]), .8, .3), -22)
win = [(0, 523), (.13, 659), (.26, 784), (.39, 1047), (.62, 784), (.75, 1047), (.88, 1319), (1.1, 1568), (1.36, 1319), (1.49, 1568), (1.62, 2093)]
save("win", verb(mix(*[late(mix(modal(f, MAR, 1.0), modal(f, BELL, 1.4) * .4), s) for s, f in win], *[late(mix(*[modal(f, MAR, 1.2) for f in c]) * .5, s) for s, c in ((0, (131, 196, 262)), (.62, (175, 262, 349)), (1.1, (196, 294, 392)), (1.62, (131, 262, 392, 523)))], *[late(env(band(noise(.5), 5000, 14000), .01, .12) * .12, s) for s in (0, .62, 1.1, 1.62)]), 1.0, .32), -21)
# --- puzzle machines
many("tile", 3, lambda i: small(mix(env(band(noise(.2), 350, 2400), .04, .05) * .5, late(mix(modal(U(430, 520), STONE, .14), thud(110, .15, .03) * .6), .15))), -27)
many("dial", 3, lambda i: small(mix(*[late(mix(modal(U(1050, 1180), METAL, .07) * .3, tick(2000, 8000) * .8), k * .03) for k in range(3)], late(modal(U(560, 600), WOOD, .15), .10))), -28)
many("pour", 2, lambda i: mix(env(band(noise(.95), 300, 2600), .08, .3, .45) * .5, *[late(env(sweep(U(260, 520) * (1 + k * .02), U(620, 980) * (1 + k * .02), U(.05, .09)), .006, .02) * U(.15, .45), .05 + k * .032 + U(0, .02)) for k in range(24)]), -27)
save("flood", verb(mix(env(band(noise(1.4), 120, 1800), .25, .35, .5), *[late(env(sweep(U(180, 400), U(500, 800), .09), .008, .03) * U(.1, .35), U(.1, 1.1)) for _ in range(26)], modal(150, METAL, .5) * .3), .5, .2), -25)
many("mirror", 2, lambda i: small(mix(env(band(noise(.14), 1500, 6500), .03, .03) * .2, late(modal(U(1650, 1850), GLASS, .5) * .7, .09)), .25), -28); save("beam", verb(mix(seq((1319, 1760, 2217), .05, GLASS, .8, .5), env(sweep(700, 2400, .35), .1, .1) * .12), .6, .3), -27)
many("crate", 3, lambda i: small(mix(env(band(noise(.32), 250, 2000) * (1 + .6 * np.sign(np.sin(2 * np.pi * 26 * T(.32)))), .03, .09, .16) * .5, late(mix(modal(U(200, 235), WOOD, .25), thud(100, .2, .04) * .7), .33))), -27)
save("cart", small(mix(*[late(mix(modal(U(800, 1150), METAL, .08) * .28, tick(1500, 7000) * .5, thud(120, .08, .02) * .3), k * .092 + (k % 2) * .03) for k in range(17)], env(band(noise(1.6), 120, 900), .2, .4, .9) * .35)), -27); save("bell", verb(mix(modal(1319, BELL, 1.2), late(modal(1319, BELL, 1.2), .16)), .5, .25), -26)
save("flash", verb(modal(1047, GLASS, .7), .5, .3), -28); many("whoosh", 2, lambda i: env(band(noise(.42), 250, 2200) * np.sin(np.pi * np.linspace(0, 1, int(R * .42))) ** 2, .01, .5), -30)
save("mushroom", verb(mix(env(sweep(300, 640, .10, .6), .004, .035) * .8, late(modal(740, MAR, .5) * .8, .03), late(modal(1110, GLASS, .6) * .25, .06)), .5, .28), -26)
save("stone_on", small(mix(modal(330, STONE, .15) * .6, late(modal(660, MAR, .6), .03), late(modal(990, GLASS, .5) * .25, .05)), .25), -27); save("sink", mix(env(sweep(330, 90, .5, .7), .01, .16) * .6, late(splash(.8)(0), .16), *[late(env(sweep(U(150, 260), U(380, 620), .10), .01, .035) * .4, .35 + k * .075) for k in range(6)]), -24)
many("disc", 2, lambda i: small(mix(modal(U(250, 270), METAL, .7) * .7, modal(U(500, 540), STONE, .1) * .5, thud(95, .2, .04) * .6)), -26)
many("ring", 2, lambda i: verb(mix(*[late(modal(f, GLASS, .5) * .5, k * .055) for k, f in enumerate((659, 784, 880, 988) if i == 0 else (587, 740, 880, 1109))], env(band(noise(.4), 700, 3500), .1, .1) * .15), .4, .25), -27)
many("golem", 3, lambda i: small(mix(thud(U(58, 70), .3, .06), modal(U(210, 250), STONE, .16), env(band(noise(.2), 200, 1500), .01, .04) * .4)), -26); save("crystal", verb(mix(modal(1175, GLASS, .8), modal(1760, GLASS, .6) * .35, tick(4000, 12000) * .2), .6, .32), -27)
save("star", verb(mix(modal(880, BELL, 1.2) * .8, late(modal(1320, GLASS, .9) * .4, .05), late(modal(2640, GLASS, .6) * .14, .09)), .9, .4), -26); many("slab", 3, lambda i: small(mix(env(band(noise(.34), 90, 900) * (1 + .5 * rng.random(int(R * .34))), .03, .1, .16), late(mix(modal(U(170, 200), STONE, .16), thud(75, .2, .05)), .27))), -26); save("scale", small(mix(modal(1480, METAL, .5) * .4, modal(990, METAL, .5) * .5, thud(120, .15, .03) * .4)), -28)
# --- places: 14 second loops whose end folds into their start
def loop(d, fn):
    n = int(R * d); x = np.stack([fn(c) for c in (0, 1)]); k = x.shape[1] - n; f = np.linspace(0, 1, k); x[:, :k] = x[:, :k] * np.sqrt(f) + x[:, n:n + k] * np.sqrt(1 - f); return x[:, :n]
D = 14; L = D + 2
def spots(n, fn, lo=.3, gain=1): # little events, placed left or right, clear of the loop point
    y = np.zeros((2, int(R * L)))
    for _ in range(n): e = fn(); s = int(U(lo, D - 1.6) * R); p = U(.15, .85); e = e[:y.shape[1] - s]; y[0, s:s + len(e)] += e * (1 - p) * gain; y[1, s:s + len(e)] += e * p * gain
    return y
def bed(lo, hi, rate=.2, depth=.35, g=1): return np.stack([band(noise(L), lo, hi) * (1 + depth * np.sin(2 * np.pi * rate * T(L) + c * 1.7)) * g for c in (0, 1)])
def amb(name, y, level): n = int(R * D); k = y.shape[1] - n; f = np.linspace(0, 1, k); y = y.copy(); y[:, :k] = y[:, :k] * np.sqrt(f) + y[:, n:n + k] * np.sqrt(1 - f); save(name, y[:, :n], level, True, True)
bird = lambda f0=2600: mix(*[late(env(sweep(f0 * U(.9, 1.1), f0 * U(1.05, 1.4), U(.05, .09)), .008, .03), k * U(.09, .13)) for k in range(int(U(2, 6)))])
drop = lambda: verb(env(sweep(U(700, 1300), U(1500, 2600), .06), .002, .018), .9, .5, 5000, False)
bub = lambda: env(sweep(U(280, 700), U(700, 1500), U(.04, .08)), .005, .02); gust = lambda: env(band(noise(2.6), 200, 900), .9, .7, .6)
amb("amb_camp", bed(300, 2400, .15, .3, .10) + spots(70, lambda: tick(900, 7000, .006) * U(.3, 1.2), gain=.5) + spots(9, bird, gain=.10), -36); amb("amb_creek", bed(350, 2600, .3, .25, .5) + spots(130, bub, gain=.11) + spots(8, bird, gain=.12), -34)
amb("amb_workshop", bed(60, 260, .5, .2, .6) + spots(14, lambda: small(modal(U(500, 900), METAL, .4) * .4), gain=.35) + np.stack([pad(mix(*[late(tick(1500, 5000) * (.5 if k % 2 else .35), k * .5) for k in range(int(L * 2))]), int(R * L))] * 2) * .4, -36)
amb("amb_coast", np.stack([band(noise(L), 180, 3200) * (.25 + .75 * np.maximum(0, np.sin(2 * np.pi * T(L) / 7 + c * .5)) ** 2) for c in (0, 1)]) + spots(5, lambda: mix(*[late(env(voice(U(900, 1000), U(620, 700), .28, [(1500, 1), (2600, .5)], .15), .03, .1), k * .33) for k in range(3)]), gain=.35), -34)
amb("amb_flood", bed(90, 1100, .22, .3, .6) + spots(40, bub, gain=.14) + spots(12, drop, gain=.2), -35); amb("amb_sky", bed(180, 800, .11, .6, .4) + spots(5, gust, gain=.6) + spots(8, lambda: modal([1047, 1175, 1319, 1568, 1760][int(U(0, 5))], BELL, 1.4), gain=.10), -36)
amb("amb_grove", bed(120, 600, .1, .4, .25) + np.stack([band(noise(L), 4200, 5200, .1) * (np.sin(2 * np.pi * (17 + c) * T(L)) > .2) * (np.sin(2 * np.pi * .31 * T(L) + c) > -.2) * .10 for c in (0, 1)]) + spots(9, lambda: modal([523, 587, 698, 784, 880][int(U(0, 5))], GLASS, 1.4), gain=.13) + spots(3, lambda: voice(420, 380, .4, OH, .2), gain=.10), -36)
amb("amb_mine", bed(45, 240, .07, .4, .8) + spots(16, drop, gain=.3) + spots(5, lambda: small(modal(U(900, 1400), METAL, .3) * .3), gain=.2), -36); amb("amb_night", bed(220, 1000, .09, .6, .4) + spots(5, gust, gain=.7) + spots(10, lambda: modal([1319, 1568, 1760, 2093, 2349][int(U(0, 5))], GLASS, 1.4), gain=.07), -36)
# --- music: three tunes from one small band (marimba, bass, bells, soft pad, brush)
def tune(name, bpm, chords, melody, bars, bell, brush, level, swing=.02):
    q = 60 / bpm; n = int(R * q * 4 * bars); y = np.zeros((2, n + R * 5)); hz = lambda k: 440 * 2 ** ((k - 69) / 12)
    def put(e, beat, g, pan=.5): s = int(beat * q * R); e = e[:y.shape[1] - s]; y[0, s:s + len(e)] += e * g * (1 - pan) * 1.4; y[1, s:s + len(e)] += e * g * pan * 1.4
    for b in range(bars):
        c = chords[b % len(chords)]; B = b * 4; full = b >= bars // 4
        for i in range(8): put(modal(hz(c[[0, 1, 2, 1][i % 4]]), MAR, .5), B + i * .5 + (swing if i % 2 else 0), .16 * (1.15 if i % 4 == 0 else 1), .34)
        put(modal(hz(c[0] - 24), MAR, 1.2), B, .5); put(modal(hz(c[2] - 24), MAR, .9), B + 2, .34)
        for k in c: t = T(q * 4.6); w = np.sin(np.pi * np.linspace(0, 1, len(t))) ** 1.3; put((np.sin(2 * np.pi * hz(k) * t) + .5 * np.sin(2 * np.pi * hz(k) * 1.004 * t)) * w, B, .030, U(.3, .7))
        for i, k in enumerate(melody[b % len(melody)]):
            if k and full: put(modal(hz(k), BELL if bell else MAR, 1.0), B + i * .5 + (swing if i % 2 else 0), .17 if bell else .28, .62)
        if brush and full:
            for i in range(8): put(env(band(noise(.09), 4500, 12000), .004, .018 if i % 2 else .03), B + i * .5, .05 if i % 2 else .08, .7)
            put(thud(62, .2, .05), B, .30); put(thud(62, .2, .05), B + 2.5, .20)
    wet = np.stack([verb(ch, .8, .22, 4500, False)[:y.shape[1]] for ch in y]); wet[:, :R * 5] += wet[:, n:n + R * 5]; save(name, wet[:, :n], level, True, True)
C = [[60, 64, 67], [57, 60, 64], [65, 69, 72], [67, 71, 74], [60, 64, 67], [64, 67, 71], [65, 69, 72], [67, 71, 74]]
M = [[76, 0, 79, 0, 84, 83, 79, 0], [76, 0, 74, 72, 0, 72, 74, 0], [77, 0, 81, 0, 84, 81, 77, 0], [79, 0, 0, 74, 79, 83, 86, 0], [84, 0, 79, 76, 0, 79, 84, 0], [83, 0, 79, 0, 76, 79, 83, 0], [81, 0, 77, 81, 84, 0, 81, 77], [79, 0, 83, 0, 86, 0, 0, 0]]
tune("camp", 104, C, M, 16, False, True, -30)
tune("calm", 84, [[62, 65, 69], [58, 62, 65], [65, 69, 72], [60, 64, 67]], [[74, 0, 0, 77, 0, 0, 81, 0], [0, 0, 77, 0, 74, 0, 0, 0], [76, 0, 0, 77, 0, 0, 72, 0], [0, 0, 0, 0, 74, 0, 72, 0]], 12, False, False, -32)
tune("deep", 72, [[57, 60, 64], [53, 57, 60], [55, 59, 62], [52, 55, 59]], [[76, 0, 0, 0, 83, 0, 81, 0], [0, 0, 0, 77, 0, 0, 0, 0], [74, 0, 0, 0, 79, 0, 78, 0], [0, 0, 76, 0, 0, 0, 0, 0]], 12, True, False, -33)
# ======================================================================================
# Version 0.5: better movement, climbing, gear, and loops for things that move for a while
# ======================================================================================
def grains(d, n, lo, hi, dec=.004, shape=2.0, gain=(.2, 1)): # many tiny impacts: gravel, snow, dry leaves
    y = np.zeros(int(R * d) + 2400)
    for _ in range(int(n)): e = env(band(noise(.03), lo * U(.8, 1.2), hi * U(.8, 1.2)), .0004, dec * U(.6, 1.6)) * U(*gain); s = int(rng.beta(1.3, shape) * d * R); y[s:s + len(e)] += e
    return y
def foot(tex, body, toe=.55, gap=(.060, .080)): # heel first, then a lighter toe
    return lambda i: mix(tex(1.0), body(1.0), late(mix(tex(toe), body(toe * .5)), U(*gap)))[:int(R * .26)] # dry: the place adds its own echo
thump = lambda a, f=(78, 98), r=.024: thud(U(*f), .13, r) * a
many("step_grass", 6, foot(lambda a: mix(env(band(noise(.11), 800, 5200), .010, .026) * .8, grains(.08, 9, 2200, 9000, .003) * .5) * a, lambda a: thump(a * .5)), -33)
many("step_stone", 6, foot(lambda a: mix(tick(900, 4800, .005) * .9, modal(U(390, 520), STONE, .10) * .28, grains(.05, 5, 3000, 9500, .002) * .25) * a, lambda a: thump(a * .55, (95, 120), .018), .45), -32)
many("step_wood", 6, foot(lambda a: mix(modal(U(150, 195), WOOD, .24) * .75, modal(U(310, 370), WOOD, .14) * .28, tick(700, 3400, .005) * .5) * a, lambda a: thump(a * .5, (85, 105), .03), .4), -30)
many("step_sand", 6, foot(lambda a: mix(grains(.10, 46, 1400, 6500, .003) * .5, env(band(noise(.12), 900, 4200), .014, .03) * .4) * a, lambda a: thump(a * .3)), -34)
many("step_snow", 6, foot(lambda a: mix(grains(.10, 30, 700, 3600, .006, 1.6) * .7, env(band(noise(.10), 1100, 2300) * (1 + np.sign(np.sin(2 * np.pi * U(70, 95) * T(.10)))), .008, .03) * .35) * a, lambda a: thump(a * .35, (70, 85), .03), .6, (.07, .09)), -32)
many("step_metal", 6, foot(lambda a: mix(modal(U(410, 520), [(1, .8, .09), (2.76, .45, .07), (5.4, .25, .04), (8.9, .12, .02)], .3) * .5, tick(1200, 5200, .004) * .6) * a, lambda a: thump(a * .6, (100, 130), .02), .4), -32)
many("step_ice", 6, foot(lambda a: mix(modal(U(1050, 1400), [(1, .7, .03), (2.3, .4, .02), (4.2, .2, .012)], .1) * .35, tick(1800, 8000, .004) * .6, env(band(noise(.09), 3200, 8500), .008, .022) * .28) * a, lambda a: thump(a * .5, (90, 115), .02), .5), -33)
many("cloth", 4, lambda i: env(band(noise(.16), 500, 2900) * (1 + .5 * np.sin(2 * np.pi * U(18, 30) * T(.16))), .022, .035), -42)
many("load", 3, lambda i: small(mix(modal(U(210, 260), WOOD, .16) * .5, grains(.09, 4, 700, 2600, .008) * .5, late(modal(U(340, 390), WOOD, .12) * .3, .05))), -37)
def rush(d, f0, f1, peak): # air: a band of noise that wanders from f0 to f1
    n = int(R * d); y = np.zeros(n); k = 9
    for j in range(k): c = f0 * (f1 / f0) ** (j / (k - 1)); w = np.exp(-((np.linspace(0, 1, n) - j / (k - 1)) / .13) ** 2); y += band(noise(d), c * .7, c * 1.5, .3)[:n] * w
    u = np.linspace(0, 1, n); return y * np.clip(u / peak, 0, 1) ** 1.5 * np.clip((1 - u) / (1 - peak), 0, 1) ** 1.3
many("leap", 3, lambda i: rush(U(.24, .30), 380, U(1500, 1900), .35), -36)
many("land", 4, lambda i: small(mix(thud(U(62, 76), .30, .055), env(band(noise(.18), 220, 2300), .001, .032) * .55, grains(.14, 9, 900, 4200, .005) * .25, late(env(band(noise(.12), 500, 2600), .02, .03) * .16, .05))), -27)
# --- climbing: a palm on rock, ice, brass or bark, then the boot finds its place
palm = lambda a=1: env(band(noise(.07), 450, 2600), .0012, .013) * a
grip = lambda f: lambda i: small(mix(f(1), palm(.7), late(f(.45), U(.085, .115))), .14)
many("grip_stone", 5, grip(lambda a: mix(grains(.06, 7, 1800, 7000, .003) * .5, modal(U(300, 380), STONE, .09) * .3, thump(.35, (90, 115))) * a), -31)
many("grip_ice", 5, grip(lambda a: mix(grains(.07, 12, 2200, 8000, .003) * .5, modal(U(1300, 1700), GLASS, .10) * .12, thump(.3, (90, 115))) * a), -31)
many("grip_metal", 5, grip(lambda a: mix(modal(U(560, 700), [(1, .7, .14), (2.76, .4, .10), (5.4, .2, .05)], .35) * .32, tick(1500, 6000) * .4) * a), -31)
many("grip_wood", 5, grip(lambda a: mix(modal(U(190, 250), WOOD, .18) * .5, grains(.06, 5, 900, 3600, .005) * .4) * a), -31)
many("heave_orange", 2, lambda i: small(voice(U(195, 210), U(245, 265), .22, [OH, AH][i], .10)), -30); many("heave_coral", 2, lambda i: small(voice(U(285, 305), U(350, 380), .21, [AH, OH][i], .10)), -30)
save("bump", small(mix(thud(105, .14, .03), palm(.4))), -34)
# --- the six tools
many("gear_hammer", 2, lambda i: small(mix(rush(.26, 260, 900, .7), late(modal(U(300, 330), WOOD, .1) * .15, .02))), -33); many("peg", 3, lambda i: small(mix(modal(U(330, 380), WOOD, .22) * .8, modal(U(1500, 1750), METAL, .25) * .22, tick(1500, 7000) * .6, thud(95, .2, .04) * .8), .2), -25)
many("clang", 2, lambda i: verb(mix(modal(U(480, 530), METAL, .9) * .8, modal(U(1240, 1330), METAL, .5) * .3, tick(1800, 8000) * .5, thud(110, .2, .04) * .5), .5, .2), -25)
many("gear_bow", 2, lambda i: small(mix(late(mix(env(sweep(196, 188, .28) + .5 * sweep(392, 380, .28), .001, .06), tick(900, 4200) * .4), .34), band(creak(.30, 260), 400, 2200) * .12)), -30); many("arrow_hit", 2, lambda i: small(mix(modal(U(260, 300), WOOD, .2) * .7, tick(900, 5200) * .8, late(env(sweep(150, 96, .25) * (1 + np.sin(2 * np.pi * 34 * T(.25))), .002, .07) * .35, .02))), -27)
save("rope", small(mix(rush(.42, 1400, 420, .3) * .8, *[late(modal(U(150, 200), WOOD, .1) * .25, .10 + k * .09) for k in range(4)])), -31)
save("gear_shield", small(mix(rush(.20, 300, 700, .6), modal(620, METAL, .4) * .10)), -33); save("shield_up", small(mix(modal(430, METAL, .7) * .5, modal(655, METAL, .5) * .3, rush(.2, 300, 900, .5) * .5)), -28); save("shield_down", small(mix(modal(330, METAL, .4) * .4, thud(110, .2, .04) * .6, palm(.4))), -30); many("bash", 2, lambda i: small(mix(modal(U(300, 330), METAL, .5) * .6, thud(U(78, 88), .3, .07), env(band(noise(.2), 300, 3000), .001, .03) * .6)), -25)
save("gear_staff", verb(mix(rush(.40, 700, 2600, .8) * .7, seq((1568, 1865, 2349), .08, GLASS, .5, .16)), .4, .25), -32); many("freeze", 2, lambda i: verb(mix(grains(.45, 34, 2400, 11000, .004, 1.4) * .5, seq((1760, 2217, 2637, 3136), .055, GLASS, .7, .2), env(band(noise(.5), 3500, 12000), .05, .14) * .25), .6, .3), -27)
many("melt", 2, lambda i: mix(grains(.18, 14, 1500, 7000, .004) * .4, late(splash(.4)(0) * .8, .08)), -30); save("shatter", verb(mix(grains(.40, 46, 1800, 9500, .005, 2.6) * .8, *[late(modal(U(1400, 3200), GLASS, .3) * .2, U(0, .22)) for _ in range(9)], thud(90, .25, .05) * .5), .5, .22), -25); many("ice_hit", 3, lambda i: small(mix(grains(.12, 14, 1500, 8000, .004) * .6, modal(U(900, 1300), GLASS, .14) * .25, thud(120, .1, .02) * .4)), -31)
many("gear_hook", 2, lambda i: small(mix(rush(.24, 500, 1700, .6), *[late(tick(2000, 7000) * .2, .03 * k) for k in range(6)])), -32); save("chain", small(mix(*[late(mix(modal(U(1500, 2300), METAL, .08) * .22, tick(2200, 9000) * .5) * (1 - k / 26), k * .021) for k in range(20)], late(modal(700, METAL, .3) * .4, .42))), -28)
save("gear_blade", verb(mix(rush(.28, 600, 2400, .5) * .7, modal(2093, GLASS, .5) * .12), .4, .2), -32); save("light_on", verb(mix(seq((880, 1319, 1760), .06, GLASS, .9, .4), env(band(noise(.6), 3000, 9000), .12, .2) * .08), .7, .32), -28); save("light_off", verb(seq((1319, 880), .07, GLASS, .5, .35), .5, .25), -31); save("slash", small(mix(rush(.26, 900, 4200, .35), late(modal(2300, METAL, .3) * .12, .05), late(modal(210, STONE, .15) * .5, .09))), -26)
save("gear_get", verb(mix(seq((523, 784, 1047, 1319), .10, MAR, .8), seq((0, 0, 1047, 1568), .10, BELL, 1.3, .4), late(mix(modal(262, MAR, 1), modal(392, MAR, 1)) * .6, .30)), .7, .28), -23)
# --- parts of the new puzzles
save("leaves", mix(grains(.45, 60, 1200, 6500, .006, 1.8) * .4, env(band(noise(.5), 1500, 6000), .06, .12) * .35), -30); save("stone_out", small(mix(env(band(noise(.34), 90, 900) * (1 + .6 * rng.random(int(R * .34))), .02, .10, .14), late(mix(modal(230, STONE, .14), thud(85, .18, .04)), .26))), -28); save("stone_in", small(mix(env(band(noise(.28), 80, 700) * (1 + .6 * rng.random(int(R * .28))), .02, .08, .10), late(thud(72, .2, .05), .22))), -29)
many("catch", 2, lambda i: small(mix(modal(U(360, 400), METAL, .3) * .35, modal(U(230, 260), WOOD, .2) * .6, thud(100, .15, .03) * .6)), -27); many("nut", 3, lambda i: small(mix(modal(U(270, 330), WOOD, .22) * .9, modal(U(600, 680), WOOD, .1) * .3, late(modal(U(270, 330), WOOD, .14) * .35, .09))), -27); many("plank", 3, lambda i: small(mix(modal(U(210, 250), WOOD, .24), thud(100, .15, .03) * .5, grains(.05, 5, 900, 4200) * .3)), -28); save("thunk", small(mix(modal(190, METAL, .5) * .5, modal(330, STONE, .15) * .4, thud(68, .3, .07))), -26)
save("eagle", verb(mix(*[late(env(mix(sweep(2500, 1700, .5, .7), sweep(3740, 2560, .5, .7) * .4) * (1 + .3 * np.sin(2 * np.pi * 42 * T(.5))), .02, .22, .12), s) * a for s, a in ((0, 1), (.62, .8))]), 1.0, .5), -28); many("tock", 2, lambda i: verb(mix(modal([420, 350][i], WOOD, .25) * .7, modal([840, 700][i], METAL, .2) * .12, tick(900, 4000) * .4), .9, .4), -31)
save("giant_wake", verb(mix(env(band(noise(2.6), 34, 190), .5, .9, .6) * 1.2, late(voice(78, 128, 1.5, [(420, 1), (780, .7), (2100, .06)], .6) * 1.4, .35), *[late(modal(U(180, 330), STONE, .14) * .4, U(.1, 1.8)) for _ in range(18)]), 1.0, .35), -23)
save("gate", verb(mix(late(mix(modal(620, METAL, .3) * .4, thud(90, .25, .05)), 0), late(mix(*[late(modal(f, BELL, 1.4) * .30, k * .08) for k, f in enumerate((523, 659, 784, 1047))]), .55)), .7, .28), -23); save("bridge", small(mix(modal(520, METAL, .3) * .5, tick(1500, 6000) * .5, modal(180, WOOD, .2) * .5)), -28); save("timber", small(mix(thud(58, .5, .12), modal(135, WOOD, .5) * .9, env(band(noise(.3), 200, 2500), .001, .05) * .5, late(modal(170, WOOD, .3) * .3, .09))), -25)
# --- loops: everything in them repeats after exactly `d` seconds, so there is no seam
def around(d, items): # places sounds on a circle in time
    n = int(R * d); y = np.zeros(n)
    for s, e in items: idx = (int(s * R) + np.arange(len(e))) % n; np.add.at(y, idx, e)
    return y
def wob(d, k, depth, ph=0): return 1 + depth * np.sin(2 * np.pi * k * T(d) / d + ph)
def rough(d, f, depth): x = band(noise(d), .5, f, .5); return 1 + depth * x / (np.abs(x).max() + 1e-9)
def each(d, per, f): n = int(round(d * per)); return [(k * d / n + U(0, .012), f(k)) for k in range(n)]
def loopsave(name, x, level): save("loop_" + name, x, level, loop=True)
d = 2.0
loopsave("lift", mix(band(noise(d), 60, 420) * wob(d, 4, .4) * .5, sum(np.sin(2 * np.pi * f * T(d)) * a for f, a in ((58, .10), (116, .07), (174.5, .05), (291, .02))) * wob(d, 3, .3), around(d, each(d, 7, lambda k: mix(modal(U(820, 980), METAL, .08) * .16, tick(1500, 6000) * .22))), around(d, [(U(0, 2), band(creak(.35, U(170, 240)), 250, 2200) * .06) for _ in range(3)])), -30)
loopsave("water", mix(band(noise(d), 260, 2600) * wob(d, 3, .35) * .5, band(noise(d), 1800, 7000) * wob(d, 5, .4, 1) * .12, around(d, [(U(0, 2), env(sweep(U(280, 620), U(700, 1400), .07), .005, .022) * U(.1, .3)) for _ in range(30)])), -30)
loopsave("rail", mix(band(noise(d), 70, 520) * rough(d, 26, .7) * .6, band(noise(d), 1900, 4300) * wob(d, 8, .6) * .10, around(d, [x for k in range(4) for x in ((k * .5, mix(modal(900, METAL, .09) * .3, thud(115, .09, .02) * .5, tick(1500, 7000) * .4)), (k * .5 + .11, mix(modal(1020, METAL, .08) * .22, thud(125, .08, .02) * .35)))])), -29)
loopsave("slab", mix(band(noise(d), 80, 950) * rough(d, 34, .9), around(d, [(U(0, 2), grains(.05, 4, 1500, 6000, .003) * .25) for _ in range(26)])), -28)
loopsave("wood", mix(band(noise(d), 140, 1300) * rough(d, 30, .9) * .6, around(d, [(U(0, 2), band(creak(.3, U(200, 320)), 300, 2400) * .10) for _ in range(6)])), -31)
loopsave("wheel", mix(sum(np.sin(2 * np.pi * f * T(d)) * a for f, a in ((82, .10), (164, .08), (246.5, .05), (410, .03))) * wob(d, 2, .3), band(noise(d), 100, 700) * rough(d, 22, .6) * .3, around(d, each(d, 11, lambda k: mix(modal(U(1150, 1350), METAL, .06) * .22, tick(1800, 8000) * .4)))), -28)
loopsave("roll", mix(band(noise(d), 60, 460) * wob(d, 13, .6) * rough(d, 30, .5), around(d, [(U(0, 2), grains(.06, 5, 800, 3600, .005) * .22) for _ in range(30)])), -29)
loopsave("gate", mix(band(noise(d), 45, 420) * wob(d, 9, .5) * .9, band(creak(d, 120) / (np.exp(-np.maximum(0, T(d) - .05) / (d * .5)) + .1), 200, 1500) * np.sin(np.pi * T(d) / d) ** 2 * .06, around(d, [(U(0, 2), modal(U(250, 420), STONE, .12) * .22) for _ in range(12)])), -28)
loopsave("crank", mix(around(d, each(d, 8, lambda k: mix(modal(U(700, 820), METAL, .07) * .25, tick(1600, 7000) * .6, modal(U(280, 320), WOOD, .06) * .25))), band(noise(d), 200, 1400) * wob(d, 4, .5) * .08), -30)
loopsave("bridge", mix(around(d, each(d, 13, lambda k: mix(modal(U(820, 900), METAL, .06) * .16, tick(1500, 6500) * .3))), band(noise(d), 120, 1100) * rough(d, 24, .8) * .25, around(d, [(U(0, 2), band(creak(.4, U(170, 230)), 250, 2400) * .12) for _ in range(5)])), -28)
# --- places and music of the climbing challenges
amb("amb_ice", bed(260, 1300, .1, .6, .35) + spots(5, gust, gain=.6) + spots(12, lambda: verb(grains(.12, 5, 1800, 9000, .004) * .5, .9, .5, 7000, False), gain=.3) + spots(7, lambda: modal([1568, 1865, 2093, 2489][int(U(0, 4))], GLASS, 1.2), gain=.06), -36)
amb("amb_clock", bed(50, 260, .5, .15, .5) + np.stack([around(L, [(k * 1.0, verb(mix(modal(430 if k % 2 else 360, WOOD, .2) * .5, tick(900, 4200) * .3), .9, .45, 4000, False)) for k in range(int(L))]) * (.9 if c else 1) for c in (0, 1)]) * .5 + np.stack([around(L, each(L, 7, lambda k: tick(2200, 8000) * U(.05, .14))) for c in (0, 1)]) + spots(8, lambda: small(modal(U(600, 1100), METAL, .5) * .3), gain=.2), -35)
snore = lambda: mix(env(band(noise(3.0), 40, 330) * (1 + .7 * np.sin(2 * np.pi * 21 * T(3.0))), 1.1, .5, .9), late(env(band(noise(3.0), 200, 1100), 1.0, .8, .5) * .35, 3.2))
amb("amb_giant", bed(180, 900, .1, .5, .22) + np.stack([around(L, [(.6 + 7 * k, snore()) for k in range(3)])[:int(R * L)] for c in (0, 1)]) * .8 + spots(9, lambda: bird(1900), gain=.07) + np.stack([band(noise(L), 3800, 4600, .1) * (np.sin(2 * np.pi * 14 * T(L)) > .3) * (np.sin(2 * np.pi * .27 * T(L) + c) > .1) * .06 for c in (0, 1)]), -35)
tune("climb", 96, [[57, 60, 64], [65, 69, 72], [60, 64, 67], [67, 71, 74], [57, 60, 64], [62, 65, 69], [64, 67, 71], [64, 68, 71]], [[76, 0, 0, 81, 0, 83, 84, 0], [81, 0, 77, 0, 0, 0, 77, 79], [79, 0, 0, 76, 0, 79, 84, 0], [83, 0, 79, 0, 74, 0, 0, 0], [76, 0, 0, 81, 0, 83, 84, 86], [86, 0, 84, 0, 81, 0, 77, 0], [79, 0, 76, 0, 71, 0, 76, 0], [80, 0, 0, 0, 76, 0, 0, 0]], 16, False, True, -31)
print(f"{len(REPORT)} files"); bad = [r for r in REPORT if r[2] > -.8 or r[1] < .03]
print("too hot or too short:", [b[0] for b in bad]); print("loudness from %.1f to %.1f dB(A), longest %.1fs" % (min(r[3] for r in REPORT), max(r[3] for r in REPORT), max(r[1] for r in REPORT)))

# --- fights and aiming (0.6)
many("draw", 2, lambda i: small(mix(band(creak(.42, 190 + i * 30), 300, 2600) * .7, rush(.40, 500, 1500, .8) * .25)), -33)
many("growl", 3, lambda i: small(band(env(sweep(U(82, 95), U(66, 76), .62) * (1 + .9 * np.sin(2 * np.pi * U(23, 29) * T(.62))) + noise(.62) * .22, .07, .20, .22), 60, 1500), .35), -27)
many("yelp", 3, lambda i: small(voice(U(620, 700), U(330, 390), .19, [AH, OH, AH][i], .06)), -28)
