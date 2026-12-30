"""A phone is put away or its game is closed in the middle of a challenge. The other one has to wait, and then both have
to win the challenge together, from where they were. Windows only (it really stops the process).

  py tools/away_test.py [case ...] [--jobs 3] [--port 45000] [--root folder]

A case is world:who:what:clock, for example mine:host:closed:60
  who    guest or host
  what   closed (the app is gone and is opened again) | sleep (the phone is put away for 9 seconds)
         long (closed for 60 seconds: the other one must still be waiting)
  clock  when, in seconds of the game; or s1, s2: some seconds after stage 2 or 3 has begun; or boss: in the fight
Without a case: the first world in every way, and every other world with a closed host."""
import ctypes, os, re, subprocess, sys, tempfile, threading, time

G = r"D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
A = sys.argv[1:]


def opt(name, other):
    return A[A.index(name) + 1] if name in A else other


ROOT = opt("--root", os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
JOBS, PORT = int(opt("--jobs", 3)), int(opt("--port", 45000))
CASES = [a for a in A if a.count(":") == 3]
if not CASES:
    CASES = ["creek:guest:sleep:30", "creek:host:sleep:30", "creek:guest:closed:30", "creek:host:closed:30", "creek:guest:long:30"]
    CASES += ["%s:%s:closed:boss" % w for w in [("creek", "host"), ("lighthouse", "guest"), ("grove", "host"), ("mine", "host")]]
    CASES += ["%s:host:closed:%s" % (w, c) for w, c in [("switchworks", "30"), ("lighthouse", "s1"), ("floodworks", "s2"), ("skyrail", "s1"),
              ("grove", "30"), ("mine", "s1"), ("observatory", "s2"), ("cliff", "s1"), ("falls", "30"), ("clockwork", "s1"), ("tree", "s2"), ("giant", "30")]]
TMP = tempfile.mkdtemp(prefix="px_away_")
nt = ctypes.windll.ntdll
nt.NtSuspendProcess.argtypes = nt.NtResumeProcess.argtypes = [ctypes.c_void_p]
out, turn = {}, threading.Semaphore(JOBS)


def case(i, name):
    world, victim, what, when = name.split(":")
    other = "host" if victim == "guest" else "guest"
    port, key, ps, logs = PORT + i * 14, "%d_%s" % (i, world), {}, {}
    code = f"{TMP}\\{key}.code"

    def start(r, *a):
        logs.setdefault(r, []).append(f"{TMP}\\{key}_{r}_{len(logs.get(r, []))}.log")
        f = open(logs[r][-1], "wb")
        ps[r] = subprocess.Popen([G, "--headless", "--path", ROOT, "--", *a, "--fast", "--stay", "--patient", "--world", world, "--seed", "9",
                                  "--port", str(port), "--save", f"{TMP}\\{key}_{r}.dat", "--watch", r], stdout=f, stderr=f)

    def log(r): return open(logs[r][-1], errors="ignore").read() if r in logs else ""
    def seen(r): return ([l for l in log(r).splitlines() if l.startswith("WATCH")] or [""])[-1]
    def num(r, k): return float((re.findall(k + r"=(-?[\d.]+)", seen(r)) or ["-1"])[-1])

    def until(test, limit):
        t = time.time()
        while time.time() - t < limit:
            if test(): return True
            if any(re.search(r"STUCK|FAILED", log(r)) for r in ps): return False
            time.sleep(0.05)
        return False

    def then():
        if when == "boss":
            return bool(re.search(r"stage=2 .*boss=(?!still|away|enter|gone|asleep)\w+", seen("host")))
        return num("host", "clock") >= float(when) if when[0] != "s" else num("host", "stage") >= int(when[1])

    with turn:
        try:
            start("host", "--auto-host", code)
            until(lambda: os.path.exists(code) and os.path.getsize(code), 40)
            start("guest", "--auto-guest", code)
            if not until(then, 150):
                out[name] = (False, "never got that far: " + trouble(log("host") + log("guest"))); return
            if when[0] in "sb": time.sleep(2.0)
            was = (num("host", "stage"), num("host", "clock"))
            t0 = time.time()
            if what == "sleep":
                h = int(ps[victim]._handle)
                nt.NtSuspendProcess(h)
                threading.Timer(9.0, nt.NtResumeProcess, (h,)).start()
            else:
                ps[victim].kill()
            waits = until(lambda: "paused=true" in seen(other) and "stage=" in seen(other), 26)
            noticed = time.time() - t0
            if what == "long":
                time.sleep(60)
                waits = waits and "paused=true" in seen(other) and "stage=" in seen(other)
            t1 = time.time()
            if what == "sleep":
                time.sleep(max(9.0 - (t1 - t0), 0)); t1 = t0 + 9.0
            else:
                start(victim, "--go-on", "--bot")
            back = until(lambda: "peers=2" in seen("host") and "paused=false" in seen("host") and "peers=2" in seen("guest") and "paused=false" in seen("guest"), 60)
            took = time.time() - t1
            now = (num("host", "stage"), num("host", "clock"))
            kept = now[0] >= was[0] and now[1] >= was[1] - 25.0
            won = back and until(lambda: all("RESULT" in log(r) and " ok " in log(r) for r in ps), 150)
            ok = waits and back and kept and won
            text = "waits" if waits else "DOES NOT WAIT"
            text += " (noticed after %.0f s)" % noticed
            text += ", back after %.0f s in stage %d at %.0f s (was stage %d at %.0f s)" % (took, now[0], now[1], was[0], was[1]) if back else ", NOT BACK"
            text += "" if kept else ", LOST ITS PLACE"
            text += ", won together" if won else ", NOT WON: " + trouble(log("host") + log("guest"))
            out[name] = (ok, text)
        finally:
            for p in ps.values():
                if p.poll() is None: p.kill()
            time.sleep(0.3)
            all_ = "".join(open(f, errors="ignore").read() for r in logs for f in logs[r])
            errors = re.findall(r"SCRIPT ERROR.*|^ERROR.*", all_, re.M)
            if errors: out[name] = (False, out.get(name, ("", ""))[1] + ", %d errors: %s" % (len(errors), errors[0][:160]))
            print("PASS" if out.get(name, (False,))[0] else "FAIL", " ", name.ljust(32), out.get(name, ("", "no result"))[1], flush=True)


def trouble(text):
    l = [x for x in text.splitlines() if "STUCK" in x or "FAILED" in x or "GO-ON nothing" in x]
    return l[0][:230] if l else "time is up"


threads = [threading.Thread(target=case, args=(i, c)) for i, c in enumerate(CASES)]
for t in threads: t.start(); time.sleep(0.2)
for t in threads: t.join()
good = sum(1 for v in out.values() if v[0])
print("AWAY-TEST %s, %d of %d, logs in %s" % ("ok" if good == len(CASES) else "BAD", good, len(CASES), TMP))
sys.exit(0 if good == len(CASES) else 1)
