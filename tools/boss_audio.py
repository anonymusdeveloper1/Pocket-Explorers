"""Makes the voices and noises of the twelve bosses.
uv run --no-project --with numpy python tools/boss_audio.py <folder with the unpacked packs> [name ...]

The helpers come from tools/storm_audio.py. Voices are free recordings (CC0, see
assets/audio/CREDITS.txt), pitched and laid under made tones; the rest is made here."""
import os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "storm_audio.py"), encoding="utf8").read().split("# --- the voice of a very big eagle")[0])
rng = np.random.default_rng(11); U = rng.uniform


def ends(x, a, b): n = len(x); u = np.arange(n) / R; return x * np.minimum(1, u / a) * np.minimum(1, (n / R - u) / b)
def horn(d, pts, bright=1.0, rasp=.35, forms=((620, .9), (1250, .8), (2700, .5))): # brass: many overtones, shaped by a long nose
    f = smooth(curve(d, *pts), 22) * (1 + .012 * np.sin(2 * np.pi * 6.2 * T(d)) + .015 * smooth(noise(d), 12) * 3); n = int(R * d); u = np.linspace(0, 1, n)
    y = np.zeros(n)
    for k in range(1, 26):
        fk = f * k; g = k ** -.55 * sum(w * np.exp(-(np.log2(np.maximum(fk, 1) / c) / .42) ** 2) for c, w in forms) + .05 / k
        y += tone(fk + U(-1, 1)) * g * (1 if k < 9 else bright) * (fk < 9000)
    flutter = 1 - rasp * (.5 + .5 * np.sin(2 * np.pi * np.cumsum(curve(d, (0, 34), (.5, 27), (1, 21))) / R)); air = band(noise(d), 900, 5200) * .5
    return np.tanh((y * .55 + air * np.abs(np.sin(np.pi * u)) * .35) * flutter * 1.7)
def thud(f, g, d=.4, r=.10): return env(sweep(f, g, d, .5), .002, r)


# --- Tundro, the mammoth -------------------------------------------------------------------------
make("trumpet", 2, -18, lambda i: room(mix(
    ends(horn([1.25, .85][i], [[(0, 230), (.10, 395), (.45, 470), (.75, 430), (1, 250)], [(0, 260), (.14, 430), (.6, 400), (1, 235)]][i], 1.0, .40), .03, .22),
    late(ends(horn(.55, [(0, 210), (.3, 330), (1, 190)], .7, .5), .02, .2) * .35, [1.05, .70][i]), rec("creature_roar_02", .62, 60, 1600)[:int(R * 1.2)] * .55), .9, .26))
make("snort", 2, -24, lambda i: mix(ends(band(noise(.34), 260, 2600) * (.5 + .5 * np.sin(2 * np.pi * [38, 31][i] * T(.34))) ** 2, .015, .16) * 1.4, env(sweep(170, 80, .30, .7), .01, .09) * .8, ends(rec("nose", .62, 90, 4200)[:int(R * .5)], .01, .1) * .8))
make("heavy_step", 3, -23, lambda i: mix(thud(U(74, 84), 38, .34, .085) * 1.5, env(band(noise(.30), 60, 420), .003, .055) * 1.2, late(grains(.20, 16, 500, 2600, .006, 2.2) * .30, .02)))
make("ice_slide", 1, -23, lambda i: ends(mix(band(noise(2.2), 700, 4200) * curve(2.2, (0, 1), (.5, .7), (1, .25)) * (.75 + .25 * smooth(noise(2.2), 30) * 6), tone(curve(2.2, (0, 1900), (.4, 1500), (1, 640)) * (1 + .02 * smooth(noise(2.2), 20) * 4)) * curve(2.2, (0, .10), (.6, .06), (1, 0)), band(noise(2.2), 60, 240) * .8), .04, .5))
make("blizzard", 1, -18, lambda i: ends(mix(*[band(noise(1.9), c * .75, c * 1.35, .25) * (.35 + .65 * np.clip(np.interp(np.arange(int(R * 1.9)) / R, np.linspace(0, 1.9, 9), U(.2, 1, 9)), 0, 1)) for c in (240, 420, 760, 1350, 2400)], band(noise(1.9), 45, 150) * 1.4, grains(1.7, 90, 1800, 7000, .004, 1.2) * .5), .10, .7))
make("inhale", 1, -25, lambda i: ends(mix(band(noise(1.4), 350, 1500) * curve(1.4, (0, .1), (.85, 1), (1, .2)), tone(curve(1.4, (0, 90), (1, 210))) * curve(1.4, (0, 0), (.9, .35), (1, 0)), band(noise(1.4), 1500, 4200) * curve(1.4, (0, 0), (.9, .6), (1, 0))), .2, .10))

# --- King Nutkin, the squirrel king ----------------------------------------------------------------
WOOD = [(1, 1, .055), (2.57, .6, .032), (4.9, .35, .02), (7.3, .2, .012)]
make("king_ha", 3, -27, lambda i: mix(ends(rec(["cute_07", "cute_08", "cute_07"][i], [1.32, 1.22, 1.18][i], 250, 8000), .004, .05), late(env(band(noise(.09), 1800, 6000), .004, .03) * .12, .01)))
make("king_chatter", 2, -29, lambda i: mix(*[late(mix(env(tone(curve(.05, (0, 1500 + 260 * np.sin(k * 1.9 + i)), (1, 900))), .002, .013) * .8, tick(1600, 7000, .003) * .5, modal(U(700, 860), WOOD, .08) * .35), k * [.072, .064][i] * (1 + .06 * np.sin(k * 2.3))) * (1 - .035 * k) for k in range(11)]))
make("king_yelp", 2, -24, lambda i: mix(ends(rec(["cute_05", "hurt_03"][i], [1.30, 1.55][i], 300, 9000), .003, .08), ends(tone(curve(.34, (0, 900), (.2, 1500), (1, 620))) * .22, .01, .15)))
make("king_oh", 1, -27, lambda i: room(ends(rec("ooh", .98, 160, 5000), .01, .08), .5, .2))
make("bonk", 2, -21, lambda i: room(mix(modal([310, 272][i], WOOD, .5) * 1.3, modal([620, 560][i], [(1, 1, .09), (1.9, .5, .05)], .4) * .45, tick(700, 4200, .006) * .8, env(sweep(140, 62, .22, .5), .001, .05) * 1.1), .35, .18))

# --- Ticktock, the clockwork beetle ---------------------------------------------------------------
IRON = [(1, 1, .30), (1.48, .7, .24), (2.21, .55, .20), (2.96, .42, .15), (4.13, .30, .10), (5.87, .2, .07)]
def ratchet(d, r0, r1, lo=1400, hi=6200, tone_=780): # teeth of a wheel, r0 to r1 of them a second
    y = np.zeros(int(R * d) + 4000); s = 0.0
    while s < d:
        u = s / d; e = mix(tick(lo, hi, .0035) * U(.7, 1), modal(tone_ * U(.96, 1.04), [(1, .5, .012), (2.7, .3, .008)], .06)); i = int(s * R); y[i:i + len(e)] += e[:len(y) - i] * (.6 + .4 * u if r1 > r0 else 1 - .5 * u); s += 1 / (r0 * (r1 / r0) ** u)
    return y
make("wind_up", 1, -25, lambda i: room(mix(ratchet(1.5, 9, 46), late(tone(curve(1.5, (0, 90), (1, 260))) * curve(1.5, (0, .05), (1, .22)), 0)), .3, .15))
make("run_down", 1, -26, lambda i: room(mix(ratchet(3.6, 26, 2.2, 1100, 5200, 620), ends(tone(curve(3.6, (0, 210), (1, 62))) * curve(3.6, (0, .16), (1, .03)), .05, .6)), .4, .2))
make("ram", 2, -17, lambda i: room(mix(modal([196, 174][i], IRON, 1.1) * .9, modal([523, 470][i], IRON, .7) * .4, env(sweep(120, 40, .45, .55), .0012, .13) * 1.5, tick(900, 7600, .009) * 1.6, late(rec(["metal_01", "metal_02"][i], .7, 120, 8000) * .8, .004), late(grains(.6, 26, 1200, 6500, .008, 2.4) * .4, .05)), .7, .25))
make("buzz", 2, -26, lambda i: ends(mix(np.tanh(sum(tone(curve(.85, (0, 96 + i * 9), (.3, 142 + i * 9), (1, 104)) * k * U(.997, 1.003)) / k for k in range(1, 14)) * .8) * (.6 + .4 * np.sin(2 * np.pi * 24 * T(.85))) * .8, rec(["bug_02", "bug_04"][i], .62, 300, 7000) * .5), .05, .2))

# --- Digmore, the mole with the miner's lamp ------------------------------------------------------
def gravel(d, n=40): return grains(d, n, 300, 2200, .012, 1.4)
def throat(d, pts, forms, rasp=.5): return ends(horn(d, pts, .5, rasp, forms), .05, .25)
OH = ((420, 1.0), (820, .8), (2300, .25)); AH = ((640, 1.0), (1080, .8), (2500, .3)); MM = ((300, 1.0), (760, .35), (1900, .12)); EE = ((360, .8), (2100, 1.0), (3000, .6))
make("mole_grump", 3, -23, lambda i: mix(throat([.42, .36, .50][i], [[(0, 150), (.3, 205), (1, 128)], [(0, 180), (.4, 222), (1, 150)], [(0, 132), (.5, 176), (1, 104)]][i], AH, .9), ends(rec(["dog-growl", "dog-snarl", "dog-growl"][i], [.72, .66, .60][i], 90, 4200), .01, .12) * .9))
make("mole_roar", 1, -19, lambda i: room(mix(throat(1.05, [(0, 118), (.18, 212), (.6, 176), (1, 92)], AH, 1.0), ends(rec("roar_01", .74, 70, 4200)[:int(R * 1.2)], .01, .3) * 1.0, ends(rec("dog-snarl", .5, 80, 3000), .02, .2) * .6), .7, .2))
make("mole_squeal", 2, -22, lambda i: mix(ends(horn([.62, .50][i], [[(0, 420), (.14, 760), (.5, 640), (1, 470)], [(0, 500), (.2, 820), (.7, 600), (1, 520)]][i], .8, .22, EE), .01, .16), ends(rec(["creature_hurt_01", "creature_hurt_02"][i], 1.0, 200, 7000), .003, .1) * .5))
make("mole_whimper", 1, -28, lambda i: mix(*[late(ends(horn(.30, [(0, 520 - k * 40), (.3, 640 - k * 50), (1, 430 - k * 30)], .5, .10, EE), .03, .14) * (1 - .2 * k), k * .34) for k in range(3)]))
make("mole_yawn", 1, -26, lambda i: room(ends(horn(1.6, [(0, 150), (.35, 262), (.6, 244), (1, 118)], .5, .22, ((520, 1.0), (980, .75), (2500, .25))), .25, .5), .5, .15))
make("earth_burst", 2, -17, lambda i: room(mix(thud([92, 104][i], 34, .6, .16) * 1.6, env(band(noise(.7), 90, 900), .004, .16) * 1.1, late(gravel(.9, 70) * .9, .03), late(grains(.9, 26, 1400, 6500, .01, 1.8) * .35, .06)), .6, .2))
make("belly_flop", 1, -20, lambda i: mix(thud(88, 40, .5, .13) * 1.5, env(band(noise(.2), 260, 2600), .001, .035) * 1.1, late(ends(rec("grunt_02", .78, 80, 3800), .003, .08) * .5, .05), late(gravel(.4, 16) * .3, .05)))
make("lamp_out", 1, -25, lambda i: mix(modal(1350, [(1, 1, .02), (2.3, .6, .012)], .1) * 1.2, tick(1800, 7600, .003), late(tone(curve(.42, (0, 1500), (.3, 700), (1, 190))) * curve(.42, (0, .35), (1, 0)), .02), late(band(noise(.3), 2500, 8000) * curve(.3, (0, .14), (1, 0)), .02)))
make("crystal_run", 1, -25, lambda i: room(mix(*[late(modal(1180 * 2 ** (k * [2, 3, 2, 2][k % 4] / 12) * U(.99, 1.01), [(1, 1, .16), (2.76, .45, .08), (5.4, .2, .04)], .5) * (.6 + .05 * k), k * .055) for k in range(11)]), .6, .3))
def digging(d): # five strokes a second, earth and small stones
    x = band(noise(d), 180, 1300) * (.18 + .82 * np.clip(np.sin(2 * np.pi * 5 * T(d)), 0, 1) ** 1.5) + pad(grains(d - .1, int(22 * d), 700, 3000, .01, 1.0) * .35, int(R * d))
    for k in range(int(d * 5)): e = late(thud(U(66, 84), 40, .16, .05) * .8, k * .2)[:len(x)]; x[:len(e)] += e
    return x
def endless(x, d, f=.12): # d seconds that go round: what comes after them fades into the beginning
    n, m = int(R * d), int(R * f); y = x[:n].copy(); u = np.linspace(0, 1, m); y[:m] = y[:m] * u + x[n:n + m] * (1 - u); return y
make("loop_dig", 1, -27, lambda i: endless(digging(2.0), 1.6))

# --- Shroomshell, the glowing snail ----------------------------------------------------------------
def wobble(d, f0, f1, hz, deep, forms, breath=.2): # a slow, wavering voice
    f = curve(d, *f0) * (1 + deep * np.sin(2 * np.pi * hz * T(d)) * curve(d, (0, .2), (.4, 1), (1, .6))); y = sum(tone(f * k) * sum(w * np.exp(-(np.log2(np.maximum(f * k, 1) / c) / .5) ** 2) for c, w in forms) for k in range(1, 14)); return ends(y * .5 + band(noise(d), 500, 2600) * breath * .4, .12, f1)
make("snail_moan", 2, -24, lambda i: room(wobble([1.2, .95][i], [[(0, 190), (.35, 268), (1, 150)], [(0, 230), (.3, 196), (.7, 252), (1, 176)]][i], .35, [5.5, 6.5][i], .045, OH), .7, .28))
make("snail_oof", 2, -24, lambda i: mix(wobble([.42, .36][i], [[(0, 340), (.2, 262), (1, 180)], [(0, 300), (.3, 340), (1, 206)]][i], .14, 9, .05, OH, .4), ends(rec(["creature_slime_01", "creature_slime_03"][i], .9, 120, 5000), .003, .1) * .5))
make("snail_yawn", 1, -26, lambda i: room(wobble(1.9, [(0, 170), (.35, 312), (.6, 286), (1, 132)], .6, 4.2, .035, AH, .5), .7, .25))
make("boing", 2, -24, lambda i: ends(tone([230, 190][i] * (1 + .55 * np.exp(-T(.8) / .2) * np.sin(2 * np.pi * [17, 14][i] * T(.8))) * curve(.8, (0, 1.25), (.3, 1), (1, .9))) * np.exp(-T(.8) / .24) + tone([460, 380][i] * (1 + .55 * np.exp(-T(.8) / .2) * np.sin(2 * np.pi * [17, 14][i] * T(.8)))) * np.exp(-T(.8) / .13) * .4, .003, .1))
make("slime_grab", 2, -25, lambda i: mix(ends(rec(["creature_slime_02", "creature_slime_04"][i], .8, 90, 6000), .003, .1), env(band(noise(.25), 200, 1600) * (.5 + .5 * np.sin(2 * np.pi * 26 * T(.25))), .004, .07) * .6))
make("slime_tear", 1, -25, lambda i: mix(ends(rec("creature_slime_03", 1.15, 150, 8000), .003, .08), late(env(band(noise(.12), 900, 5200), .002, .03) * .7, .06)))
make("squelch", 3, -30, lambda i: ends(rec(["creature_slime_01", "creature_slime_02", "creature_slime_04"][i], [.58, .62, .55][i], 70, 2600)[:int(R * .55)], .01, .2))
make("wave_roll", 1, -22, lambda i: ends(mix(band(noise(1.9), 45, 210) * curve(1.9, (0, 1), (.5, .8), (1, .1)) * 1.6, band(noise(1.9), 200, 900) * curve(1.9, (0, .5), (.4, .35), (1, 0)), pad(gravel(1.6, 60) * .45, int(R * 1.9))), .02, .8))
make("shell_thud", 1, -18, lambda i: room(mix(modal(94, [(1, 1, .30), (1.58, .7, .22), (2.44, .5, .14), (3.7, .3, .08)], .9) * 1.3, thud(84, 36, .5, .14) * 1.4, tick(300, 2600, .012) * .7, late(gravel(.5, 24) * .4, .03)), .6, .22))

# --- Ursa, the star bear --------------------------------------------------------------------------
make("bear_roar", 2, -18, lambda i: room(mix(throat([1.35, 1.0][i], [[(0, 92), (.16, 168), (.55, 142), (1, 74)], [(0, 104), (.2, 184), (.6, 150), (1, 88)]][i], AH, 1.1), ends(rec(["roar_02", "roar_03"][i], [.70, .76][i], 55, 3800)[:int(R * 1.5)], .01, .35) * 1.1, ends(rec(["Growl", "Growl 1"][i], .9, 50, 1800)[:int(R * 1.3)], .05, .4) * .8), .9, .24))
make("bear_growl", 3, -23, lambda i: mix(throat([.70, .60, .85][i], [[(0, 86), (.4, 112), (1, 78)], [(0, 104), (.4, 126), (1, 92)], [(0, 78), (.3, 98), (1, 66)]][i], MM, 1.0), ends(rec("Growl %d" % (i + 1) if i < 2 else "Growl", [1.0, 1.1, .9][i], 60, 2400)[:int(R * .8)], .05, .25) * .9))
make("bear_ha", 2, -24, lambda i: mix(ends(horn(.20, [(0, [196, 176][i]), (.3, [224, 200][i]), (1, [158, 146][i])], .6, .45, AH), .008, .07), ends(band(noise(.16), 700, 3600), .01, .08) * .22))
make("bear_hum", 1, -28, lambda i: room(ends(horn(2.2, [(0, 98), (.25, 131), (.5, 123), (.75, 110), (1, 82)], .3, .18, MM), .3, .8), .7, .2))
make("bear_huff", 3, -27, lambda i: mix(ends(band(noise(.20), 300, 2400) * curve(.20, (0, .2), (.3, 1), (1, 0)), .01, .08), ends(horn(.18, [(0, 98), (1, 72)], .4, .9, MM), .01, .08) * .8))
make("gallop", 3, -21, lambda i: mix(thud(U(76, 86), 38, .30, .08) * 1.4, late(thud(U(66, 74), 34, .32, .09) * 1.2, [.085, .10, .075][i]), env(band(noise(.28), 500, 3600), .002, .05) * .5, late(grains(.22, 26, 1200, 5200, .004, 1.6) * .5, .02)))
make("snow_skid", 1, -22, lambda i: ends(mix(band(noise(1.0), 500, 4200) * curve(1.0, (0, 1), (.4, .7), (1, .1)) * (.7 + .3 * smooth(noise(1.0), 14) * 6), pad(grains(.9, 120, 1100, 5200, .004, 1.2), int(R * 1.0)) * .7, band(noise(1.0), 60, 260) * curve(1.0, (0, 1), (1, .1)) * .9), .02, .35))
make("moon_rise", 1, -23, lambda i: room(mix(*[late(ends(sum(tone(np.full(int(R * 3.4), f * m)) * g for m, g in ((1, .6), (2, .25), (3.01, .10))) * curve(3.4, (0, 0), (.25, 1), (.6, .7), (1, 0)), .3, 1.0) * .5, k * .22) for k, f in enumerate((293.7, 440.0, 554.4, 659.3, 880.0))], *[late(modal(f, [(1, 1, .5), (2.76, .3, .2), (5.4, .12, .08)], 1.4) * .35, .5 + k * .19) for k, f in enumerate((1174.7, 1318.5, 1760.0, 2217.5, 2637.0, 3520.0))]), 1.0, .35))

# --- Mossback, the bridge turtle ------------------------------------------------------------------
make("moss_grumble", 2, -23, lambda i: room(mix(throat([.95, .80][i], [[(0, 82), (.3, 112), (.7, 96), (1, 70)], [(0, 92), (.5, 120), (1, 78)]][i], MM, .9), ends(rec(["monster_04", "monster_07"][i], .84, 60, 2400), .02, .2) * .8), .5, .16))
make("moss_roar", 1, -19, lambda i: room(mix(throat(1.25, [(0, 88), (.2, 158), (.6, 138), (1, 72)], AH, .95), ends(rec("creature_roar_03", .62, 60, 3200)[:int(R * 1.4)], .02, .4) * .9), .8, .22))
make("moss_ouch", 2, -22, lambda i: mix(throat([.52, .44][i], [[(0, 170), (.2, 246), (1, 124)], [(0, 200), (.3, 226), (1, 136)]][i], OH, .5), ends(rec(["grunt_03", "troll_02"][i], .8, 80, 4200), .004, .08) * .7))
make("moss_gargle", 1, -23, lambda i: ends(mix(band(noise(1.3), 320, 1500) * (.45 + .55 * np.sin(2 * np.pi * np.cumsum(curve(1.3, (0, 15), (.6, 24), (1, 19))) / R)) ** 2, horn(1.3, [(0, 120), (.6, 168), (1, 190)], .4, .7, MM) * .7, ends(rec("burble_01", .8, 120, 3200), .02, .2) * .7), .08, .15))
make("moss_yawn", 1, -26, lambda i: room(ends(horn(2.0, [(0, 104), (.35, 186), (.6, 172), (1, 84)], .45, .25, ((480, 1.0), (930, .75), (2400, .25))), .3, .7), .7, .22))
def glug(a, b, d=.16): return env(sweep(a, b, d, .8), .008, d * .5) + env(band(noise(d), 200, 900), .004, d * .3) * .25
make("gulp", 2, -24, lambda i: mix(glug([170, 150][i], [430, 380][i]), late(glug(150, 330) * .8, .24), late(glug(130, 260) * .9, .47), late(env(sweep(260, 110, .22, .6), .01, .09) * .9, .62)))
make("water_jet", 1, -21, lambda i: ends(mix(band(noise(.95), 380, 5200) * curve(.95, (0, .4), (.08, 1), (.6, .8), (1, .1)), band(noise(.95), 90, 420) * curve(.95, (0, 1), (.4, .5), (1, 0)) * 1.1, pad(grains(.9, 60, 900, 5200, .008, 1.2) * .6, int(R * .95))), .015, .3))
make("plate_boing", 1, -20, lambda i: room(mix(modal(118, WOOD, .6) * 1.4, modal(236, WOOD, .4) * .7, ends(tone(150 * (1 + .35 * np.exp(-T(.9) / .22) * np.sin(2 * np.pi * 12 * T(.9)))) * np.exp(-T(.9) / .26), .003, .1) * .9, tick(500, 3800, .008), thud(96, 44, .3, .08)), .4, .15))

# --- Grum, the stone giant -----------------------------------------------------------------------
make("grum_grumble", 2, -23, lambda i: room(mix(throat([1.0, .85][i], [[(0, 96), (.3, 118), (.7, 104), (1, 78)], [(0, 88), (.4, 126), (1, 84)]][i], MM, .75), ends(rec("troll_01", [.52, .47][i], 60, 2600), .01, .1) * .9, gravel(.8, 30) * .30), .6, .2))
make("grum_strain", 2, -23, lambda i: room(mix(throat([.55, .48][i], [[(0, 120), (.25, 168), (1, 150)], [(0, 132), (.3, 176), (1, 128)]][i], AH, .8), ends(rec(["grunt_02", "monster_06"][i], .62, 70, 4200), .005, .08) * 1.0, gravel(.4, 18) * .25), .5, .18))
make("grum_oh", 1, -22, lambda i: room(mix(throat(.85, [(0, 150), (.18, 232), (.5, 190), (1, 104)], OH, .35), ends(rec("ooh", .60, 90, 3800), .01, .08) * .6, late(gravel(.4, 16) * .22, .25)), .7, .22))
make("grum_yawn", 1, -25, lambda i: room(mix(ends(horn(2.3, [(0, 92), (.30, 150), (.55, 164), (.80, 112), (1, 70)], .45, .28, ((480, 1.0), (900, .75), (2400, .25))), .35, .8), ends(band(noise(2.2), 400, 2400) * curve(2.2, (0, .5), (.35, .35), (.6, .15), (1, .3)), .2, .6) * .35), .8, .25))

# --- Lanterna, the octopus with the lamp room -------------------------------------------------------
GLASS = [(1, 1, .55), (2.76, .5, .26), (5.4, .22, .12), (8.9, .1, .06)]
def drops(d, n, lo=300, hi=1100): # drops and bubbles
    y = np.zeros(int(R * d) + 4000)
    for _ in range(n): f = U(lo, hi); e = env(sweep(f, f * U(1.4, 2.1), U(.03, .07)), .003, .022) * U(.2, 1); s = int(U(0, d) * R); y[s:s + len(e)] += e[:len(y) - s]
    return y
make("octo_gurgle", 3, -24, lambda i: mix(wobble([.62, .50, .74][i], [[(0, 150), (.3, 215), (1, 128)], [(0, 190), (.4, 236), (1, 160)], [(0, 128), (.5, 176), (1, 104)]][i], .22, [11, 13, 9][i], .10, OH, .35), ends(rec(["burble_01", "burble_02", "burble_01"][i], [.72, .80, .62][i], 90, 4200)[:int(R * .8)], .01, .15) * .9, drops(.5, 9) * .25))
make("octo_roar", 1, -19, lambda i: room(mix(throat(1.35, [(0, 96), (.2, 196), (.6, 160), (1, 84)], AH, .85), ends(rec("monster_03", .66, 60, 3600)[:int(R * 1.4)], .02, .4) * .9, ends(rec("burble_02", .55, 70, 2600)[:int(R * 1.3)], .05, .3) * .9, late(drops(1.0, 26) * .3, .2)), .9, .26))
make("octo_squeal", 2, -22, lambda i: mix(wobble([.66, .54][i], [[(0, 360), (.16, 640), (.5, 560), (1, 300)], [(0, 420), (.2, 700), (1, 360)]][i], .18, [15, 17][i], .07, EE, .3), ends(rec(["creature_hurt_01", "hurt_04"][i], .92, 160, 6000), .003, .1) * .5, late(drops(.4, 10, 500, 1600) * .3, .1)))
make("octo_sigh", 1, -26, lambda i: room(mix(wobble(2.0, [(0, 210), (.3, 262), (1, 98)], .7, 5, .04, OH, .5), late(drops(1.7, 22, 260, 800) * .4 * np.linspace(1, .3, int(R * 1.7) + 4000), .2)), .7, .22))
make("ink_spit", 2, -23, lambda i: mix(ends(rec(["spit_01", "spit_02"][i], .82, 160, 7000)[:int(R * .5)], .002, .08), env(sweep([330, 280][i], 110, .20, .6), .003, .05) * 1.2, late(ends(band(noise(.36), 500, 3200) * curve(.36, (0, .6), (1, 0)), .02, .12) * .5, .05)))
make("ink_splat", 2, -21, lambda i: mix(ends(rec(["creature_slime_01", "creature_slime_03"][i], [.62, .70][i], 70, 4200)[:int(R * .7)], .002, .2), thud([118, 102][i], 48, .24, .06) * 1.1, env(band(noise(.22), 400, 4200), .001, .04) * .9, late(drops(.55, 14, 260, 900) * .5, .08)))
def rub(d, f0, f1, n): # a wet cloth on glass sticks and slips
    f = curve(d, (0, f0), (.5, f1), (1, f0 * .94)) * (1 + .02 * smooth(noise(d), 9) * 8); return (tone(f) + .5 * tone(f * 2.01) + .3 * tone(f * 3.03)) * (.35 + .65 * np.clip(np.sin(2 * np.pi * n * T(d)), 0, 1)) * np.sin(np.pi * np.linspace(0, 1, int(R * d))) ** .6
make("wipe", 2, -29, lambda i: mix(rub(.52, [820, 960][i], [1230, 1380][i], 9), ends(band(noise(.52), 700, 5200), .08, .2) * .5, late(rub(.40, [1010, 890][i], [760, 700][i], 8) * .8, .50), late(ends(band(noise(.40), 600, 4600), .06, .2) * .4, .50)))
make("light_ring", 1, -23, lambda i: room(mix(*[late(modal(f, GLASS, 1.2) * (.5 + .12 * k), k * .075) for k, f in enumerate((659.3, 987.8, 1318.5, 1975.5))], late(ends(tone(curve(.5, (0, 500), (1, 2600))) * curve(.5, (0, 0), (.8, .16), (1, 0)), .02, .1), 0)), .8, .3))
make("light_gain", 3, -25, lambda i: room(mix(*[late(modal(f * [1, 1.189, 1.335][i], GLASS, .8) * .6, k * .06) for k, f in enumerate((880, 1318.5, 1760))]), .6, .25))
def shimmer(d): y = sum(tone(np.full(int(R * d), f)) * a * (.6 + .4 * np.sin(2 * np.pi * h * T(d) + p)) for f, a, h, p in ((330, .5, 1, 0), (495, .4, 1.5, 1), (660, .4, 2, 2), (990, .28, 2.5, .5), (1320, .22, 3, 1.7), (1980, .12, 4, .8), (2640, .07, 5, 2.4))); return y + band(noise(d), 3000, 9000) * .10
make("loop_ring", 1, -33, lambda i: endless(shimmer(2.4), 2.0))
make("too_bright", 1, -17, lambda i: room(mix(ends(tone(curve(.75, (0, 220), (1, 1760))) * curve(.75, (0, .05), (.95, .6), (1, .2)), .05, .04), ends(band(noise(.75), 900, 7000) * curve(.75, (0, 0), (.95, .7), (1, .2)), .1, .03), late(mix(thud(110, 38, .7, .2) * 1.5, env(band(noise(1.2), 1200, 9000), .002, .22) * .9, *[modal(f, GLASS, 1.8) * .5 for f in (587.3, 880, 1174.7, 1760, 2349.3)]), .74)), .9, .3))
make("tentacle", 2, -21, lambda i: mix(ends(rec(["creature_slime_02", "creature_slime_04"][i], [.70, .62][i], 80, 3600)[:int(R * .45)], .002, .12), thud([132, 116][i], 52, .24, .06) * 1.2, env(band(noise(.16), 700, 5200), .0008, .025) * 1.3, late(ends(band(noise(.5), 500, 3800) * curve(.5, (0, .5), (1, 0)), .02, .2) * .5, .03), late(drops(.4, 10) * .3, .08)))
make("fog_horn", 1, -20, lambda i: room(ends(mix(horn(2.4, [(0, 104), (.04, 110), (.95, 110), (1, 100)], .7, .12, ((330, 1.0), (760, .7), (1700, .3))), horn(2.4, [(0, 157), (.04, 165), (.95, 165), (1, 150)], .5, .12, ((380, .8), (900, .5), (1900, .2))) * .6), .12, .5), 1.0, .35))

make("lamp_tear", 1, -19, lambda i: room(mix(*[late(mix(modal(U(170, 420), IRON, .5) * U(.4, .9), tick(700, 6800, .010) * U(.5, 1)), t) for t in (0, .09, .16, .30, .37, .52, .60)], ends(np.tanh(sum(tone(curve(.95, (0, 210), (.5, 330), (1, 150)) * k * (1 + .03 * smooth(noise(.95), 6) * 6)) / k for k in (1, 2.3, 3.7, 5.1)) * 1.4) * (.35 + .65 * np.clip(smooth(noise(.95), 12) * 9, 0, 1)), .02, .2) * .9, late(thud(112, 44, .4, .1) * 1.2, .62), late(grains(.6, 30, 1800, 7600, .008, 2.0) * .4, .3)), .8, .24))

# --- Captain Puff, the fish who flies like an airship ----------------------------------------------
def rubber(d, f0, f1, n0, n1): # a balloon that is stretched: it creaks in little jerks
    s = np.cumsum(curve(d, (0, n0), (1, n1))) / R; k = np.exp(-(s % 1.0) * 5) * (.6 + .4 * smooth(noise(d), 20) * 8); f = curve(d, (0, f0), (1, f1)) * (1 + .05 * k)
    return (tone(f) + .6 * tone(f * 2.02) + .35 * tone(f * 3.1)) * k
make("puff_swell", 1, -22, lambda i: ends(mix(rubber(1.15, 210, 640, 20, 46) * .8, band(noise(1.15), 300, 2200) * curve(1.15, (0, .2), (.8, .8), (1, 0)), tone(curve(1.15, (0, 92), (1, 236))) * curve(1.15, (0, .2), (.9, .6), (1, 0))), .06, .08))
make("puff_shrink", 1, -22, lambda i: ends(mix(np.tanh(sum(tone(curve(1.3, (0, 176), (.25, 150), (1, 62)) * k * U(.996, 1.004)) / k for k in range(1, 12)) * .8) * (.4 + .6 * np.clip(np.sin(2 * np.pi * np.cumsum(curve(1.3, (0, 44), (.6, 30), (1, 13))) / R), 0, 1)), band(noise(1.3), 600, 5200) * curve(1.3, (0, .8), (.5, .5), (1, .05)) * .8), .008, .25))
make("puff_bwoop", 3, -24, lambda i: mix(ends(horn([.34, .28, .44][i], [[(0, 128), (.6, 262), (1, 208)], [(0, 170), (.7, 330), (1, 300)], [(0, 230), (.5, 140), (1, 118)]][i], .4, .15, OH), .02, .1), drops(.25, 5, 240, 620) * .25, ends(rec(["cute_02", "cute_04", "cute_09"][i], .72, 120, 4200)[:int(R * .5)], .005, .1) * .45))
make("puff_oh", 2, -22, lambda i: mix(ends(horn([.46, .38][i], [[(0, 240), (.18, 520), (.5, 430), (1, 260)], [(0, 300), (.25, 560), (1, 330)]][i], .6, .10, OH), .008, .14), ends(rec(["ooh", "hurt_05"][i], [1.05, 1.0][i], 160, 5200)[:int(R * .6)], .003, .1) * .5, ends(tone([330, 380][i] * (1 + .4 * np.exp(-T(.5) / .12) * np.sin(2 * np.pi * 21 * T(.5)))) * np.exp(-T(.5) / .13), .003, .1) * .4))
make("puff_spit", 2, -21, lambda i: mix(env(sweep([140, 170][i], [520, 610][i], .10, .5), .002, .035) * 1.3, tick(500, 5200, .008) * 1.1, late(ends(band(noise(.45), 420, 3000) * curve(.45, (0, 1), (1, 0)), .01, .2) * .7, .03), ends(rec("spit_03", .75, 120, 6000)[:int(R * .4)], .002, .1) * .6))
make("puff_bounce", 2, -21, lambda i: mix(ends(tone([168, 146][i] * (1 + .5 * np.exp(-T(.6) / .12) * np.sin(2 * np.pi * [19, 16][i] * T(.6))) * curve(.6, (0, 1.3), (.25, 1), (1, .9))) * np.exp(-T(.6) / .17), .002, .08) * 1.1, thud(120, 58, .2, .05) * .9, env(band(noise(.12), 300, 2600), .001, .02) * .8, ends(rubber(.3, 330, 260, 40, 26), .01, .15) * .3))
BELL = [(.5, .5, 1.6), (1, 1, 1.3), (1.19, .55, 1.0), (1.5, .35, .8), (2, .6, .7), (2.51, .3, .45), (3.01, .25, .35), (4.17, .15, .22), (5.43, .1, .15)]
make("station_bell", 2, -18, lambda i: room(mix(modal([392, 440][i], BELL, 3.2), tick(1200, 8000, .004) * .5, late(modal([392, 440][i], BELL, 2.8) * .55, .34)), .9, .22))
make("points", 2, -24, lambda i: room(mix(modal([520, 470][i], IRON, .5) * .6, tick(800, 5600, .008) * 1.2, thud(150, 70, .14, .03), late(mix(modal([690, 640][i], IRON, .4) * .4, tick(1200, 7000, .006), thud(120, 60, .12, .03) * .7), .11)), .3, .15))
make("cart_fly", 1, -22, lambda i: mix(*[late(mix(modal(U(420, 700), IRON, .25) * .5, tick(900, 6000, .006)) * (.9 - .06 * k), .055 * k * (1 - .02 * k)) for k in range(7)], late(ends(band(noise(.9), 300, 2600) * curve(.9, (0, .1), (.3, 1), (1, 0)), .1, .4) * 1.0, .28), late(ends(tone(curve(.9, (0, 320), (.4, 620), (1, 420))) * curve(.9, (0, 0), (.3, .14), (1, 0)), .05, .3), .28)))

def propeller(d): # wooden blades cut the air
    a = np.clip(np.sin(2 * np.pi * 12.5 * T(d)), 0, 1) ** 3; return band(noise(d), 180, 1400) * (.25 + a) * 1.0 + tone(np.full(int(R * d), 100.0)) * (.25 + .3 * a) + tone(np.full(int(R * d), 200.0)) * .12
make("loop_prop", 1, -33, lambda i: endless(propeller(2.0), 1.6))
make("lamp_tick", 1, -27, lambda i: mix(modal(1180, [(1, 1, .05), (2.6, .5, .025), (4.9, .25, .012)], .2), tick(1500, 7600, .003) * .8, late(modal(1570, [(1, .8, .06), (2.7, .4, .03)], .2) * .8, .10)))

# --- Valvejaw, the crocodile with the pipes ---------------------------------------------------------
make("croc_growl", 3, -23, lambda i: mix(throat([.85, .70, 1.0][i], [[(0, 66), (.4, 84), (1, 58)], [(0, 78), (.3, 96), (1, 64)], [(0, 58), (.5, 74), (1, 50)]][i], MM, 1.3), ends(rec(["monster_01", "monster_05", "dog-growl"][i], [.62, .66, .52][i], 50, 2600)[:int(R * 1.0)], .02, .3) * 1.0, late(drops(.5, 8, 160, 420) * .3, .2)))
make("croc_roar", 1, -18, lambda i: room(mix(throat(1.5, [(0, 74), (.18, 142), (.6, 122), (1, 60)], AH, 1.3), ends(rec("creature_roar_01", .60, 50, 3600)[:int(R * 1.6)], .02, .5) * 1.1, ends(rec("dog-snarl", .42, 60, 2600)[:int(R * 1.3)], .03, .3) * .7), .9, .24))
make("croc_snap", 3, -18, lambda i: mix(modal([410, 370, 450][i], [(1, 1, .05), (2.3, .7, .03), (3.9, .5, .018), (6.1, .3, .01)], .3) * 1.4, tick(600, 6800, .010) * 1.6, thud([150, 138, 162][i], 62, .22, .05) * 1.3, late(modal([330, 300, 360][i], [(1, .7, .03), (2.4, .4, .02)], .15) * .6, .045), late(ends(band(noise(.32), 500, 3600) * curve(.32, (0, .5), (1, 0)), .01, .12) * .35, .03)))
make("croc_yelp", 2, -22, lambda i: mix(throat([.50, .42][i], [[(0, 150), (.2, 262), (1, 112)], [(0, 180), (.25, 240), (1, 120)]][i], AH, .8), ends(rec(["creature_hurt_02", "hurt_01"][i], .70, 90, 4800), .003, .1) * .7))
make("hand_pump", 2, -24, lambda i: mix(ends(rub(.34, [610, 690][i], [900, 1010][i], 5), .01, .08) * .35, thud(118, 56, .18, .05) * .9, late(mix(ends(band(noise(.5), 260, 2600) * curve(.5, (0, .3), (.25, 1), (1, .1)), .03, .2) * 1.0, drops(.4, 10, 220, 700) * .5), .16)))
make("lock_doors", 1, -17, lambda i: room(mix(ratchet(.42, 34, 60, 900, 5200, 420) * .5, late(mix(modal(92, IRON, 1.2) * 1.2, modal(236, IRON, .8) * .5, thud(96, 34, .6, .16) * 1.6, tick(500, 5200, .012) * 1.5, ends(band(noise(1.1), 300, 4200) * curve(1.1, (0, 1), (.4, .5), (1, 0)), .004, .4) * .8, late(drops(.9, 24, 200, 700) * .4, .1)), .40)), .8, .25))
make("glass_creak", 2, -25, lambda i: mix(*[late(mix(tick(2200, 9500, .004) * U(.5, 1), modal(U(1900, 3400), [(1, 1, .05), (1.83, .6, .03), (2.9, .4, .02)], .2) * .5), t) for t in ([0, .05, .09, .21, .24, .38], [0, .08, .11, .13, .30, .33, .36])[i]], ends(rub(.45, 1500, 1720, 13), .05, .2) * .18))
make("glass_burst", 1, -16, lambda i: room(mix(thud(104, 36, .6, .16) * 1.5, tick(900, 9500, .02) * 2.0, grains(1.1, 160, 2600, 9800, .010, 3.2) * 1.1, late(mix(*[late(modal(U(1700, 5200), GLASS, .4) * U(.1, .35), U(0, .9)) for _ in range(34)]), .02), late(ends(band(noise(1.4), 200, 3400) * curve(1.4, (0, .3), (.25, 1), (1, 0)), .05, .5) * 1.0, .05)), .7, .22))
make("surge", 1, -18, lambda i: ends(mix(band(noise(2.6), 40, 220) * curve(2.6, (0, .2), (.3, 1), (.7, .6), (1, .05)) * 1.7, band(noise(2.6), 220, 1500) * curve(2.6, (0, .2), (.35, 1), (1, .05)) * .9, band(noise(2.6), 1500, 7000) * curve(2.6, (0, 0), (.4, .7), (1, .1)) * .5, late(pad(drops(1.8, 60, 200, 800) * .35, int(R * 2.0)), .5)[:int(R * 2.6)]), .15, .9))
make("steam", 2, -28, lambda i: ends(band(noise([.9, .7][i]), 2200, 9500) * curve([.9, .7][i], (0, 1), (.2, .7), (1, 0)) * (.8 + .2 * smooth(noise([.9, .7][i]), 15) * 6), .015, .35))
make("valve_squeak", 2, -26, lambda i: mix(ends(rub(.62, [540, 600][i], [830, 760][i], 7), .02, .12) * .7, ratchet(.55, 13, 16, 900, 4800, 520) * .5, modal(260, IRON, .4) * .3))

make("croc_swish", 3, -28, lambda i: ends(mix(band(noise([1.0, .85, 1.15][i]), 220, 1500) * curve([1.0, .85, 1.15][i], (0, 0), (.4, 1), (1, 0)), band(noise([1.0, .85, 1.15][i]), 1500, 5200) * curve([1.0, .85, 1.15][i], (0, 0), (.45, .45), (1, 0)), drops(.6, 7, 200, 640) * .3), .1, .3))
make("falls_dry", 1, -24, lambda i: ends(mix(band(noise(2.4), 300, 5200) * curve(2.4, (0, 1), (.35, .6), (.7, .12), (1, 0)), band(noise(2.4), 80, 320) * curve(2.4, (0, 1), (.3, .4), (.6, 0), (1, 0)) * 1.2, *[late(env(sweep(f, f * 1.7, .06), .003, .025) * .5, t) for f, t in ((420, 1.25), (560, 1.5), (380, 1.72), (610, 1.95), (450, 2.2))]), .05, .5))
make("door_ram", 2, -17, lambda i: room(mix(modal([84, 76][i], IRON, 1.3) * 1.4, modal([211, 190][i], IRON, .8) * .5, thud(90, 32, .5, .14) * 1.7, tick(300, 3200, .014) * 1.0, late(ends(band(noise(.7), 400, 4600) * curve(.7, (0, .8), (1, 0)), .02, .3) * .5, .04)), .8, .25))

# --- the giant frog of Lily Lagoon ------------------------------------------------------------------
def croak(d, f0, f1, p0, p1, forms=OH): # a deep voice that is chopped into pulses, slower toward the end
    p = np.cumsum(curve(d, (0, p0), (1, p1))) / R; chop = np.clip(np.sin(2 * np.pi * p), 0, 1) ** .7
    return ends(throat(d, [(0, f0), (.35, f1), (1, f0 * .9)], forms, .1) * (.12 + chop) + band(noise(d), 300, 1500) * chop * .10, .015, .09)
make("frog_croak", 3, -22, lambda i: room(mix(croak([.34, .30, .40][i], [96, 108, 88][i], [150, 172, 138][i], 34, 27), late(croak([.42, .36, .50][i], [118, 130, 104][i], [186, 205, 160][i], 31, 20, AH) * .9, [.36, .32, .43][i])), .4, .14))
make("frog_hup", 3, -22, lambda i: mix(ends(horn(.24, [(0, [120, 132, 110][i]), (.5, [215, 240, 196][i]), (1, [250, 270, 230][i])], .5, .5, OH), .008, .07), env(band(noise(.20), 200, 1400), .004, .05) * .5, thud(120, 60, .2, .05) * .8))
make("frog_tongue", 2, -23, lambda i: mix(ends(band(noise(.16), 900, 6500) * curve(.16, (0, .2), (.7, 1), (1, .1)), .01, .03) * .8, late(mix(tick(400, 5200, .008) * 1.2, env(sweep([900, 760][i], 240, .10, .7), .002, .03) * .9), .13), late(glug(260, 520, .10) * .5, .17)))
make("frog_gulp", 2, -23, lambda i: mix(glug([190, 170][i], [90, 82][i], .20) * 1.2, late(glug([120, 110][i], [230, 210][i], .16) * .8, .16)))

# --- all of them ----------------------------------------------------------------------------------
make("snore", 2, -30, lambda i: ends(rec("snore", [.66, .58][i], 50, 2400)[:int(R * 1.7)], .15, .4))
