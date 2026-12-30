"""One of two linked phones freezes or dies: who stays linked, and how soon is a lost friend noticed?
Windows only (it really stops the process).   usage: [JOBS=3] py tools/freeze_test.py [first port] [project folder]"""
import ctypes, os, re, subprocess, sys, tempfile, threading, time

G = r"D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
BASE = int(sys.argv[1]) if len(sys.argv) > 1 else 48100
ROOT = sys.argv[2] if len(sys.argv) > 2 else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TMP = tempfile.mkdtemp(prefix="px_freeze_")
nt = ctypes.windll.ntdll
nt.NtSuspendProcess.argtypes = nt.NtResumeProcess.argtypes = [ctypes.c_void_p]
LOBBY, LOAD, START, PLAY = ("SOUND chime", 1, 0.0), ("LOADS", 1, 0.0), ("LAUNCH", 1, 0.4), ("LAUNCH", 1, 7.0)
AGAIN = ("LOADS", 2, 0.0)  # PLAY AGAIN, after both have played for a while

# name, who, when, what: seconds to freeze | "kill" | "back" (killed, and joins again at once)
CASES = [
    ("nothing happens", "host", LOBBY, 0),
    ("host silent for 5 s in the lobby", "host", LOBBY, 5),
    ("guest silent for 12 s in the lobby", "guest", LOBBY, 12),
    ("host silent for 12 s while loading", "host", LOAD, 12),
    ("guest silent for 12 s while loading", "guest", LOAD, 12),
    ("guest silent for 8 s in the first moment", "guest", START, 8),
    ("host silent for 12 s after PLAY AGAIN", "host", AGAIN, 12),
    ("guest silent for 12 s after PLAY AGAIN", "guest", AGAIN, 12),
    ("guest dies while both play", "guest", PLAY, "kill"),
    ("guest dies in the lobby and comes back", "guest", LOBBY, "back"),
    ("guest dies after 1 s of play, comes back", "guest", ("LAUNCH", 1, 1.0), "back"),
]
out = {}
turn = threading.Semaphore(int(os.environ.get("JOBS", 3)))  # too many at once start so slowly that they tell nothing


def case(i, name, victim, when, what):
    port, code, ps = BASE + i * 10, f"{TMP}\\{i}.code", {}
    log = lambda r: open(f"{TMP}\\{i}_{r}.log", errors="ignore").read()

    def start(r, *a):
        f = open(f"{TMP}\\{i}_{r}.log", "wb")
        if when is AGAIN: a += ("--replays", "1", "--calm")
        ps[r] = subprocess.Popen([G, "--headless", "--path", ROOT, "--", *a, "--list-sounds", "--world", "creek",
                                  "--seed", "124", "--port", str(port), "--watch", r], stdout=f, stderr=f)

    def until(test, limit):
        t = time.time()
        while time.time() - t < limit:
            if test(): return round(time.time() - t, 1)
            time.sleep(0.02)
        return None

    seen = lambda r: ([l for l in log(r).splitlines() if l.startswith("WATCH")] or [""])[-1]
    linked = lambda r: "peers=2" in seen(r) and "stage=" in seen(r) and "paused=false" in seen(r)
    try:
        start("host", "--auto-host", code, "--stay")
        until(lambda: os.path.exists(code) and os.path.getsize(code), 90)
        digits = open(code).read()
        start("guest", "--auto-guest", code, "--stay")
        if until(lambda: log(victim).count(when[0]) >= when[1], 100) is None:
            out[name] = (False, "never got that far"); return
        time.sleep(when[2])
        if what in ("kill", "back"):
            ps["guest"].kill()
        if what == "kill":
            s = until(lambda: "peers=1" in seen("host") and "paused=true" in seen("host"), 25)
            out[name] = (s is not None and s < 9, f"host noticed after {s} s"); return  # ENet looks after 1, 2, 4 ... s, so 8 at most
        if what == "back":
            start("again", "--rejoin", digits)
            there = (lambda r: "peers=2" in seen(r)) if when is LOBBY else linked
            s = until(lambda: there("again"), 15)  # sooner than the host would notice by itself
            time.sleep(1)
            out[name] = (there("again") and there("host"), f"back after {s} s"); return
        if what:
            h = int(ps[victim]._handle)
            nt.NtSuspendProcess(h); time.sleep(what); nt.NtResumeProcess(h)
        if when is AGAIN:  # both print this only when the second game has run on both sides
            ok = until(lambda: "REPLAYS" in log("host") and "REPLAYS" in log("guest"), 25) is not None
            out[name] = (ok, "both play again" if ok else "NOT linked   guest: " + seen("guest")[12:60]); return
        s = until(lambda: linked("host") and linked("guest"), 20)
        time.sleep(5)  # a line that is about to break does so now
        ok = linked("host") and linked("guest")
        out[name] = (ok, "both play" if ok else "NOT linked   host: %s   guest: %s" % (seen("host")[11:60], seen("guest")[12:60]))
    finally:
        for p in ps.values(): p.kill()
        time.sleep(0.3)
        errors = sum(len(re.findall(r"SCRIPT ERROR|^ERROR", log(r), re.M)) for r in ps)
        if errors: out[name] = (False, out.get(name, ("", ""))[1] + f", {errors} errors in {TMP}")


def one(i, c):
    with turn: case(i, *c)


threads = [threading.Thread(target=one, args=(i, c)) for i, c in enumerate(CASES)]
for t in threads: t.start(); time.sleep(0.15)
for t in threads: t.join()
for c in CASES:
    ok, text = out.get(c[0], (False, "no result"))
    print("PASS" if ok else "FAIL", " ", c[0].ljust(42), text)
sys.exit(0 if all(v[0] for v in out.values()) and len(out) == len(CASES) else 1)
