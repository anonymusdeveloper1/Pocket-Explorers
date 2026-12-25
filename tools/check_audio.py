"""Checks what can be checked about the sounds without ears.
uv run --no-project --with numpy python tools/check_audio.py [--control]
 - every name the scripts play exists, and every file is used
 - loops have no seam, nothing is silent, clipped or far too loud for its job
--control breaks one loop and one name on purpose; the check must notice both."""
import numpy as np, wave, glob, os, re, sys
D = "assets/audio"; control = "--control" in sys.argv
def read(p): w = wave.open(p); x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32768; return x.reshape(-1, w.getnchannels()).mean(1), w.getframerate()
have = {}
for p in glob.glob(D + "/*.wav") + glob.glob(D + "/*.ogg"):
    n = os.path.splitext(os.path.basename(p))[0]; m = re.match(r"(.+)_\d$", n); have.setdefault(m.group(1) if m and p.endswith("wav") else n, []).append(p)
code = "\n".join(open(p, encoding="utf8").read() for p in glob.glob("scripts/**/*.gd", recursive=True))
used = set(re.findall(r'(?:Sfx\.(?:play|jingle|loop_stream)|Hum\.on)\((?:[^"\n]*?, )?"(\w+)"', code)) | set(re.findall(r'"((?:amb_|loop_)\w+)"', code)) | set(re.findall(r'\["amb_\w+", "(\w+)"', code)) | set(re.findall(r'Hum\.on\([^\n]*"(\w+)"\)', code))
used |= {"step_" + k for k in ("grass", "wood", "sand", "snow", "stone", "metal", "ice")} | {"grip_" + k for k in ("stone", "ice", "metal", "wood")} | {"gear_" + k for k in ("hammer", "bow", "shield", "staff", "hook", "blade")}
used |= {a + b for a in ("jump_", "heave_", "ping_") for b in ("orange", "coral")} | {"lever_on", "lever_off", "shield_up", "shield_down", "light_on", "light_off", "stone_out", "stone_in", "key", "click", "tile", "button"}
used |= set(re.findall(r'\b(?:sound|voice|_say|_voice)\("(\w+)"', code)) | set(re.findall(r'assets/audio/([a-z_]+?)_%d\.wav', code)) # bosses that play their sounds through a function of their own
used -= {"jump_", "step_", "grip_", "gear_", "heave_", "ping_"}
if control: used.add("not_there")
bad = [f"NO FILE for {n}" for n in sorted(used) if n not in have]
idle = sorted(n for n in have if n not in used)
for n, ps in have.items():
    for p in ps:
        if not p.endswith("wav"): continue
        x, r = read(p); peak = np.abs(x).max(); rms = np.sqrt((x ** 2).mean())
        if peak < .003: bad.append(f"SILENT {p}")
        if peak > .995: bad.append(f"CLIPPED {p}")
        if n.startswith("step_") and len(x) / r > .45: bad.append(f"LONG STEP {p} {len(x) / r:.2f}s")
        if n.startswith("loop_"):
            if control and n == "loop_slab": x = x.copy(); x[: len(x) // 2] *= np.linspace(0, 1, len(x) // 2)
            jump = abs(x[0] - x[-1]); usual = np.percentile(np.abs(np.diff(x)), 99.5); k = r // 10
            a, b = np.sqrt((x[:k] ** 2).mean()), np.sqrt((x[-k:] ** 2).mean()); blocks = [np.sqrt((x[i:i + k] ** 2).mean()) for i in range(0, len(x) - k, k)]
            if jump > usual * 2 or max(a, b) / min(a, b) > 3 and min(a, b) < min(blocks[1:-1]) * .8: bad.append(f"SEAM in {n}: step {jump:.3f} (usual {usual:.3f}), ends {a:.3f} and {b:.3f}")
print(f"{sum(len(v) for v in have.values())} files, {len(have)} sounds, {len(used)} used by the game"); print("never used:", " ".join(idle) or "-"); print("\n".join(sorted(bad)) if bad else "no problems found")
