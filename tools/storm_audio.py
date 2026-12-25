"""Makes the sounds of the storm eagle: voices, wings, thunder, blows, ropes and the storm.
uv run --no-project --with numpy python tools/storm_audio.py <folder with the unpacked packs> [name ...]

Voices and stones are free recordings (CC0, see assets/audio/CREDITS.txt) laid under made
tones, so they sound like one big bird. Everything else is made here. It touches only its
own files; tools/make_audio.py makes the rest of the game's sounds."""
import glob, os, subprocess, sys, wave
import numpy as np

R = 44100; OUT = "assets/audio"
root, only = sys.argv[1], set(sys.argv[2:])
rng = np.random.default_rng(5); U = rng.uniform
T = lambda d: np.arange(int(R * d)) / R


def pad(x, n): return np.pad(x, (0, max(0, n - len(x))))[:n]
def mix(*xs): n = max(len(x) for x in xs); return sum(pad(x, n) for x in xs)
def late(x, s): return np.concatenate([np.zeros(int(R * s)), x])
def noise(d): return rng.uniform(-1, 1, int(R * d))
def band(x, lo, hi, soft=.35):
    lf = np.log2(np.fft.rfftfreq(len(x), 1 / R) + 1e-3)
    g = 1 / (1 + np.exp(np.minimum(-(lf - np.log2(lo)) / soft * 3, 60))) / (1 + np.exp(np.minimum((lf - np.log2(hi)) / soft * 3, 60))); return np.fft.irfft(np.fft.rfft(x) * g, len(x))
def env(x, a=.002, r=.1, hold=0): t = np.arange(len(x)) / R; return x * np.minimum(1, t / a) * np.exp(-np.maximum(0, t - hold) / r)
def curve(d, *pts): # straight lines through (time 0..1, value)
    u = np.linspace(0, 1, int(R * d)); return np.interp(u, [p[0] for p in pts], [p[1] for p in pts])
def smooth(x, ms): n = max(int(R * ms / 1000), 1); return np.convolve(np.pad(x, n, 'edge'), np.ones(n) / n, 'same')[n:-n]
def tone(f): return np.sin(2 * np.pi * np.cumsum(f) / R)
def sweep(a, b, d, s=1.0): return tone(a * (b / a) ** (np.linspace(0, 1, int(R * d)) ** s))
def modal(f, parts, d):
    t = T(d); y = sum(amp * np.sin(2 * np.pi * f * k * U(.99, 1.01) * t + U(0, 6.28)) * np.exp(-t / dec) for k, amp, dec in parts); return y * np.minimum(1, t / .0012) * np.minimum(1, (t[-1] - t) / .01)
def tick(lo, hi, r=.004): return env(band(noise(.06), lo, hi), .0004, r)
def grains(d, n, lo, hi, dec=.006, shape=2.0):
    y = np.zeros(int(R * d) + 2700)
    for _ in range(int(n)): e = env(band(noise(.05), lo * U(.8, 1.2), hi * U(.8, 1.2)), .0004, dec * U(.6, 1.6)) * U(.2, 1); s = int(rng.beta(1.2, shape) * d * R); y[s:s + len(e)] += e
    return y
def room(x, size=.5, wet=.25, damp=5200):
    n = int(R * size * 1.6); t = np.arange(n) / R; ir = band(rng.normal(0, 1, n) * np.exp(-t / (size * .28)), 160, damp); ir[:int(R * .008)] = 0; ir[-int(R * .10):] = 0 # the filter runs round the end: without this there is a ghost echo
    for _ in range(6): ir[int(R * U(.010, .055))] += U(.4, 1) * 6
    ir /= np.sqrt((ir ** 2).sum()); m = len(x) + n; N = 1 << (m - 1).bit_length(); return pad(x, m) + wet * np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(ir, N), N)[:m]
def rec(name, pitch=1.0, lo=60, hi=12000):
    f = [p for e in ("ogg", "wav", "mp3", "flac") for p in glob.glob(f"{root}/**/{name}.{e}", recursive=True)][0]
    x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout, np.float32).astype(float)
    x = band(np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x), lo, hi); s = max(int(np.argmax(np.abs(x) > np.abs(x).max() * .05)) - 90, 0); x = x[s:]
    return x / (np.sqrt((x ** 2).mean()) * 4 + 1e-9)
def loud(x):
    m = x if x.ndim == 1 else x.mean(0); n = min(len(m), int(R * .4)); f = np.fft.rfftfreq(n, 1 / R) + 1e-3; best = 0
    A = 1.26 * f ** 4 * 12194 ** 2 / ((f ** 2 + 20.6 ** 2) * (f ** 2 + 12194 ** 2) * np.sqrt((f ** 2 + 107.7 ** 2) * (f ** 2 + 737.9 ** 2)))
    for s in range(0, max(1, len(m) - n), max(1, n // 3)): best = max(best, np.sqrt((np.abs(np.fft.rfft(m[s:s + n], n) * A) ** 2).sum() * 2) / n)
    return 20 * np.log10(best + 1e-9)
def save(name, x, level, ogg=False):
    x = np.atleast_2d(x); x = x - x.mean(1, keepdims=True)
    if not ogg:
        amp = np.abs(x).max(0); x = x[:, :np.nonzero(amp > amp.max() * .002)[0][-1] + 1]; f = min(int(R * .03), x.shape[1] // 4); x[:, -f:] *= np.linspace(1, 0, f) ** 2; x[:, :30] *= np.linspace(0, 1, 30)
    x = x * 10 ** ((level - loud(x)) / 20); pk = np.abs(x).max()
    if pk > .92: x = np.tanh(x / .92 * 1.05) / np.tanh(max(pk / .92, 1) * 1.05) * .92 # soft, no hard edge
    with wave.open(f"{OUT}/{name}.wav", "wb") as w: w.setnchannels(x.shape[0]); w.setsampwidth(2); w.setframerate(R); w.writeframes((x.T * 32767).astype("<i2").tobytes())
    if ogg: subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", f"{OUT}/{name}.wav", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], check=True); os.remove(f"{OUT}/{name}.wav")
    print("%-16s %.2fs  peak %5.1f dB  loud %5.1f dB" % (name, x.shape[1] / R, 20 * np.log10(np.abs(x).max()), loud(x)))
def make(name, n, level, fn):
    if only and name not in only: return
    for f in glob.glob(f"{OUT}/{name}_[0-9].wav") + glob.glob(f"{OUT}/{name}.wav"): os.remove(f)
    for i in range(n): save(f"{name}_{i + 1}" if n > 1 else name, fn(i), level)


# --- the voice of a very big eagle --------------------------------------------------------------
def screech(d, pts, rasp=.5, breath=.25): # a bright, torn cry; pts: how high it is over time
    f = smooth(curve(d, *pts), 18) * (1 + .010 * np.sin(2 * np.pi * 31 * T(d)) + .02 * smooth(noise(d), 9) * 3)
    y = sum(tone(f * k) * a for k, a in ((.5, .30), (1, 1), (1.503, .22), (2, .62), (3, .34), (4, .16)))
    tear = 1 - rasp * np.clip(.5 + band(noise(d), 45, 130) * 9, 0, 1) # it breaks up many times a second
    air = band(noise(d), 1700, 6200) * breath * 2.2
    return np.tanh((y * tear * .6 + air * tear) * 1.5)
def shape(x, a, r, hold): return env(x, a, r, hold)
BRONZE = [(1, 1, .55), (1.51, .5, .42), (2.03, .6, .40), (2.74, .42, .30), (3.76, .3, .22), (5.4, .22, .14), (8.2, .12, .07)]
SPARK = [(1, 1, .40), (2.32, .4, .25), (4.25, .2, .12)]
STRING = [(1, 1, .16), (2, .5, .10), (3, .3, .07), (4.1, .16, .05)]

make("eagle_scream", 1, -18, lambda i: room(mix(
    shape(screech(1.55, [(0, 1050), (.07, 2350), (.45, 2560), (.75, 2150), (1, 1250)], .42, .15), .02, .42, .85) * 1.15,
    late(rec("scream_02", .80, 300, 9000)[:int(R * 1.15)] * .70, .03), late(rec("scream_01", .70, 250, 8000)[:int(R * 1.2)] * .42, .12),
    late(shape(rec("creature_roar_03", .72, 55, 2600), .02, .5, .7) * 1.05, .02), late(shape(rec("wolf_monster_6", .9, 60, 2200), .05, .4, .6) * .5, .10)), 1.15, .42))
make("eagle_cry", 2, -21, lambda i: room(mix(
    shape(screech(.72, [(0, 1500), (.12, 2850), (.5, 2600 - i * 200), (1, 1750)], .36, .16), .012, .16, .34) * 1.15,
    late(shape(rec("scream_01", 1.12 - i * .1, 400, 9000), .01, .16, .32) * .6, .02), shape(rec("troll_02", .9, 70, 1800), .02, .2, .3) * .55), .7, .30))
make("eagle_hurt", 2, -20, lambda i: room(mix(
    shape(screech(.50, [(0, 2900), (.15, 2500), (.45, 2050 - i * 150), (1, 1150)], .5, .22), .005, .13, .18),
    shape(rec("hurt_02", .86 + i * .12, 300, 9000), .005, .14, .25) * .7, shape(rec("creature_hurt_01", .8, 60, 2400), .005, .16, .2) * .7), .55, .26))
flap = lambda d=.20, a=1.0: mix(shape(band(noise(d), 110, 760), .030, .05, .03), shape(band(noise(d), 900, 3000) * (.55 + .45 * np.sin(2 * np.pi * 34 * T(d))), .02, .045, .02) * .35) * a
make("eagle_down", 1, -21, lambda i: room(mix(
    shape(screech(1.15, [(0, 1700), (.12, 1250), (.4, 980), (.7, 760), (1, 520)], .75, .2), .02, .30, .45) * .75,
    shape(rec("creature_monster_03", .78, 55, 2200), .03, .4, .6) * 1.1, *[late(flap(.22, 1.2 - k * .3), .16 + k * .19) for k in range(3)]), .8, .30))


def leave(i): # three cries, each one further away
    y = []
    for k in range(3):
        c = shape(screech(.62, [(0, 1500), (.12, 2500 - k * 120), (.55, 2250 - k * 150), (1, 1450)], .36, .16), .015, .18, .30)
        c = mix(c, shape(rec("scream_02", .95, 400, 9000), .01, .2, .3) * .5); far = 1 - k * .30
        y.append(late(room(band(c, 260, 7000 * far), .8 + k * .35, .30 + k * .30) * far ** 1.5, k * .72))
    return mix(*y, *[late(flap(.24, .8 - k * .11), .1 + k * .34) for k in range(6)])


make("eagle_flee", 1, -21, leave)
make("eagle_wing", 4, -27, lambda i: mix(
    shape(band(noise(.46), 190, 1050) * (1 + .3 * np.sin(2 * np.pi * U(11, 15) * T(.46))), .085, .085, .05), shape(sweep(U(118, 132), 74, .34, .6), .05, .07, .03) * .16,
    late(shape(band(noise(.34), 1200, 3800) * (.5 + .5 * np.sin(2 * np.pi * U(30, 40) * T(.34))), .05, .06, .03) * .34, .03)))


def rush(d, f0, f1, peak):
    n = int(R * d); u = np.linspace(0, 1, n); y = np.zeros(n)
    for j in range(9): c = f0 * (f1 / f0) ** (j / 8); y += band(noise(d), c * .7, c * 1.5, .3)[:n] * np.exp(-((u - j / 8) / .13) ** 2)
    return y * np.clip(u / peak, 0, 1) ** 1.5 * np.clip((1 - u) / (1 - peak), 0, 1) ** 1.2


make("eagle_dive", 2, -22, lambda i: room(mix(rush(.80, 420, 2700 + i * 300, .72) * 1.6, tone(curve(.62, (0, 2500 - i * 200), (1, 820))) * np.sin(np.pi * np.linspace(0, 1, int(R * .62))) ** 1.5 * .16, late(shape(band(noise(.5), 60, 260), .22, .1, .05) * .9, .12)), .4, .18))

# --- weather and electricity --------------------------------------------------------------------
def clap(i):
    crack = mix(*[late(env(band(noise(.10), U(300, 700), U(5000, 9500)), .0006, U(.010, .030)) * U(.4, 1), s) for s in np.concatenate([[0], np.sort(U(.006, .17, 9))])])
    tear = env(band(noise(.8), 190, 1500), .004, .17, .05) * .9
    d = 3.0; roll = band(noise(d), 32, 170, .4) * (.35 + .65 * np.clip(smooth(np.abs(noise(d)), 90) * 2, 0, 2)) * np.exp(-T(d) / .85) * np.minimum(1, T(d) / .03)
    lumps = mix(*[late(env(band(noise(.7), 40, 260), .05, .16) * U(.4, .9), s) for s in np.sort(U(.25, 1.7, 5))])
    return room(mix(crack * 1.2, tear, roll * 3.0, lumps * 1.3), 1.4, .38, 2600)


make("thunder", 3, -19, clap)
make("zap", 4, -31, lambda i: mix(env(band(noise(.17), 1700, 8800) * (np.sign(np.sin(2 * np.pi * U(95, 210) * T(.17) + 4 * smooth(noise(.17), 6))) * .5 + .5), .0008, .040), env(band(noise(.10), 350, 1200), .001, .020) * .5, tick(2500, 9500, .003) * .8))


def gather(i): # hum and crackle that grow until it falls
    d = 1.15; u = np.linspace(0, 1, int(R * d)); f = 82 * 3.6 ** (u ** 1.4)
    hum = sum(tone(f * k * U(.997, 1.003)) / k for k in (1, 2, 3, 5, 7)) * (.65 + .35 * np.sign(np.sin(2 * np.pi * 50 * T(d))))
    sizz = band(noise(d), 1800, 7600) * (band(noise(d), 20, 90) * 8 > .35 - u * .9) * .5
    shine = tone(1500 * 3.0 ** (u ** 1.8)) * .10
    y = (np.tanh(hum * .8) * .55 + sizz + shine) * u ** 1.5; n = int(R * .03); y[-n:] *= np.linspace(1, 0, n); return room(y, .35, .15)


make("charge", 1, -25, gather)

# --- blows ----------------------------------------------------------------------------------------
make("eagle_slam", 2, -17, lambda i: room(mix(
    env(sweep(118, 36, .60, .55), .0015, .17, .03) * 1.7, env(band(noise(.5), 55, 330), .002, .10) * 2.0, env(band(noise(.45), 320, 2600), .0015, .060) * 1.0,
    late(rec(["stones_01", "stones_04"][i], .72, 120, 9000) * 1.0, .004), late(rec("stones_03", .80, 200, 9000) * .5, .10), late(grains(.95, 46, 700, 4200, .007, 2.4) * .55, .06),
    late(env(band(noise(.6), 900, 5200), .05, .16) * .30, .03)), .75, .26, 4200))
make("crown_hit", 2, -17, lambda i: room(mix(
    modal([415, 466][i], BRONZE, 2.6) * .62, modal([622, 699][i], BRONZE, 2.0) * .30, env(sweep(150, 58, .3, .5), .001, .07) * 1.2, tick(1400, 8200, .007) * 1.3, env(band(noise(.2), 260, 1700), .001, .028) * .9,
    *[late(modal(f, SPARK, .9) * a, s) for f, a, s in ((1568, .16, .07), (2093, .15, .13), (2637, .13, .19), (3136, .11, .26), (4186, .07, .33))]), .8, .30))
make("crown_fly", 1, -28, lambda i: mix(band(noise(1.25), 650, 2700) * (.5 + .5 * np.sin(2 * np.pi * np.cumsum(curve(1.25, (0, 11), (1, 6))) / R)) ** 2 * np.sin(np.pi * np.linspace(0, 1, int(R * 1.25))) ** .7, modal(1175, SPARK, 1.0) * .18))
make("crown_land", 1, -21, lambda i: room(mix(
    *[late(modal(740 * (1 + k * .012), BRONZE, .7) * a, s) for k, (s, a) in enumerate(((0, .8), (.17, .42), (.28, .26), (.355, .16), (.405, .10)))], tick(1500, 8000, .005),
    *[late(modal(f, SPARK, 1.3) * .24, .20 + k * .085) for k, f in enumerate((784, 988, 1175, 1568))]), .9, .30))


# --- ropes ----------------------------------------------------------------------------------------
def creak(d, f0, f1):
    f = curve(d, (0, f0), (.4, f1), (1, f0 * .8)) * (1 + .10 * smooth(noise(d), 14) * 3); saw = (np.cumsum(f) / R) % 1; return band(np.exp(-saw * 9) - .11, 260, 3000)


make("rope_tight", 2, -27, lambda i: room(mix(creak(.42, 62 + i * 10, 150) * np.sin(np.pi * np.linspace(0, 1, int(R * .42))) ** .6 * 1.3, modal([98, 110][i], STRING, .9) * .75, tick(600, 3200, .006) * .5), .3, .15))
make("rope_snap", 2, -22, lambda i: room(mix(tick(1100, 8800, .006) * 1.5, env(band(noise(.14), 700, 6000), .0006, .016), late(rush(.22, 2600, 700, .15) * .8, .01), env(sweep([240, 280][i], 88, .22, .6), .001, .05) * .6), .4, .20))

# --- the storm: fourteen seconds that repeat without a seam ----------------------------------------
if not only or "amb_storm" in only:
    D, L = 14, 16; t = T(L); y = []
    for c in (0, 1):
        slow = lambda k, ph=0.0: .5 + .5 * np.sin(2 * np.pi * k * t / D + ph + c * .9)
        wind = band(noise(L), 110, 850) * (.30 + .70 * (slow(1) * .5 + slow(3, 1.7) * .5) ** 1.6)
        howl = sum(band(noise(L), f * .955, f * 1.045, .05) * slow(k, p) ** 3 * a for f, k, p, a in ((430, 2, .3, 2.4), (560, 3, 2.1, 2.0), (690, 2, 4.0, 1.6), (880, 3, 5.2, 1.0)))
        sleet = band(noise(L), 2600, 8200) * (.05 + .07 * slow(3, 1.7)); y.append(wind * 1.1 + howl + sleet)
    y = np.stack(y)
    for s, p in ((3.1, .25), (9.4, .75)): e = env(band(noise(3.2), 34, 150), .5, .8, .3) * 1.6; q = int(s * R); y[0, q:q + len(e)] += e * (1 - p); y[1, q:q + len(e)] += e * p
    n = int(R * D); k = y.shape[1] - n; f = np.linspace(0, 1, k); y[:, :k] = y[:, :k] * np.sqrt(f) + y[:, n:n + k] * np.sqrt(1 - f); save("amb_storm", y[:, :n], -29, True)
