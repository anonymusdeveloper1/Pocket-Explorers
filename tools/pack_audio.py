"""Puts free recordings (CC0) in place of sounds that were made by program.
uv run --no-project --with numpy python tools/pack_audio.py <folder with the unpacked packs> [--check]

Every recording is cut to its first strong moment, shortened, faded, and set to the
loudness of the sound it replaces, so the mix of the game stays as it was.
Sources and licences are listed in assets/audio/CREDITS.txt.
"""
import glob, os, subprocess, sys, wave
import numpy as np

R = 44100
root, out = sys.argv[1], "assets/audio"
# name in the game: ([recordings], longest in seconds, pitch, lowpass in Hz, loudness when there is nothing to match)
USE = {
    "step_stone": (["Fantozzi-StoneL1", "Fantozzi-StoneR1", "Fantozzi-StoneL2", "Fantozzi-StoneR2", "Fantozzi-StoneL3", "Fantozzi-StoneR3"], .26, 1, 9000, -31),
    "step_sand": (["Fantozzi-SandL1", "Fantozzi-SandR1", "Fantozzi-SandL2", "Fantozzi-SandR2", "Fantozzi-SandL3", "Fantozzi-SandR3"], .28, 1, 9000, -31),
    "step_snow": ([f"Corsica_S-Walking_on_snow_covered_gravel_{i:02d}" for i in (2, 4, 6, 8, 10, 12)], .30, 1, 9000, -31),
    "growl": (["dog-growl", "dog-snarl", "dog-grumble"], .72, .86, 7000, -26),
    "yelp": (["hurt_03", "hurt_04", "hurt_05"], .42, 1.12, 9000, -27),
    "roar": (["creature_roar_01", "creature_roar_02"], 1.05, .80, 6000, -24),
    "arrow_hit": (["wood_01", "wood_02"], .26, 1, 12000, -27),
    "plank": (["wood_03", "wood_05"], .38, 1, 9000, -28),
    "peg": (["item_wood_01", "item_wood_03", "metal_01"], .40, 1, 10000, -26),
    "chain": (["chain_01", "chain_02"], .50, 1, 10000, -30),
    "stone_hit": (["stones_04", "stones_01"], .55, .9, 8000, -26),
}


def find(name):
    for ext in ("flac", "wav", "ogg", "mp3"):
        for base in (name, name.replace("_", " ")):
            hit = sorted(glob.glob(f"{root}/**/{base}.{ext}", recursive=True))
            if hit: return hit[0]
    raise SystemExit("missing recording " + name)


def load(f):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(float)


def loud(x):  # A-weighted level in dB over the loudest 100 ms
    n = int(R * .1)
    x = np.pad(x, (0, max(0, n - len(x))))
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / R), 1.0)
    a = 12194 ** 2 * f ** 4 / ((f ** 2 + 20.6 ** 2) * np.sqrt((f ** 2 + 107.7 ** 2) * (f ** 2 + 737.9 ** 2)) * (f ** 2 + 12194 ** 2)) * 1.2589
    y = np.fft.irfft(np.fft.rfft(x) * a, len(x)) ** 2
    c = np.concatenate([[0], np.cumsum(y)])
    return 10 * np.log10(max((c[n:] - c[:-n]).max() / n, 1e-12))


def shape(x, longest, pitch, low):
    if pitch != 1:
        x = np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x)
    s = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / R)
    x = np.fft.irfft(s * (1 / (1 + (f / low) ** 4)) * (1 - 1 / (1 + (f / 55) ** 4)), len(x))
    start = max(int(np.argmax(np.abs(x) > np.abs(x).max() * .06)) - int(R * .002), 0)
    x = x[start:start + int(R * longest)].copy()
    n = min(int(R * .07), len(x) // 3)
    x[-n:] *= np.linspace(1, 0, n) ** 1.5
    x[:int(R * .001)] *= np.linspace(0, 1, int(R * .001))
    return x


def read(f):
    with wave.open(f) as w:
        d = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float) / 32768
        return d.reshape(-1, w.getnchannels()).mean(axis=1)


for name, (files, longest, pitch, low, level) in USE.items():
    was = sorted(glob.glob(f"{out}/{name}_[0-9].wav") + glob.glob(f"{out}/{name}.wav"))
    aim = float(np.mean([loud(read(f)) for f in was])) if was else level
    line = []
    for i, f in enumerate(files):
        x = shape(load(find(f)), longest, pitch, low)
        x *= 10 ** ((aim - loud(x)) / 20)
        x *= min(1, .97 / max(np.abs(x).max(), 1e-9))
        line.append(f"{len(x) / R:.2f}s {loud(x):.0f}dB")
        if "--check" not in sys.argv:
            with wave.open(f"{out}/{name}_{i + 1}.wav", "wb") as w:
                w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
                w.writeframes((x * 32767).astype(np.int16).tobytes())
    print(f"{name:10s} was {len(was)} files, aim {aim:5.1f} dB: " + ", ".join(line))
