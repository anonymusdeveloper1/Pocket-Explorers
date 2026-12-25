# Grum, the stone giant of Sleeping Giant.
RAW, HEIGHT, MID = "giant2", 4.4, (0, 0)
JOINT = {"Root": (0, .03, -.21), "Chest": (0, .04, .02), "Head": (0, .02, .17), "Gold": (0, -.175, .01)}
OVER = {"Head": "Chest", "Gold": "Chest"}
for s, k in (("L", 1), ("R", -1)): JOINT.update({"Arm" + s: (k * .225, .05, .18), "Fore" + s: (k * .325, .045, -.01), "Hand" + s: (k * .385, -.03, -.165), "Leg" + s: (k * .155, .0, -.20), "Foot" + s: (k * .155, .0, -.315)}); OVER.update({"Arm" + s: "Chest", "Fore" + s: "Arm" + s, "Hand" + s: "Fore" + s, "Foot" + s: "Leg" + s})
TURNS = {"Chest": (8, 10, 0), "Head": (10, 20, 0), "ArmL": (-30, 0, -15), "ArmR": (-30, 0, 15), "ForeL": (-30, 0, 0), "ForeR": (-30, 0, 0), "HandL": (-20, 0, 0), "HandR": (-20, 0, 0), "Gold": (12, 0, 12)}


def part(c, t): return 1 if c.y < -.155 and math.hypot(c.x, c.z - .01) < .135 and t[0] > .5 and t[0] - t[2] > .25 else 0


def skin(q, over):
    arm = np.where(q.z > .075, q.ax > .203, q.ax > .24) & (q.z > -.38) & (q.z < .30); arm |= q.whole((q.ax > .25) & (q.z < .28), .75) & (q.ax > .19)
    leg = (q.ax > .062) & (q.z < -.175) & ~arm
    over("Chest", ss(-.16, -.02, q.z) * ~arm); over("Head", (q.ax < .128) * ss(.150, .176, q.z) * (q.y < .066) * ~arm)
    for s, e in (("L", q.left), ("R", ~q.left)):
        over("Arm" + s, arm & e); over("Fore" + s, (arm & e) * ss(.015, -.045, q.z)); over("Hand" + s, (arm & e) * ss(-.14, -.19, q.z))
        over("Leg" + s, (leg & e) * ss(-.175, -.215, q.z)); over("Foot" + s, (leg & e) * ss(-.285, -.33, q.z))
    over("Gold", (q.part == 1) * 1.0)


LINES = lambda r, g, b: np.clip((np.minimum(g, b) - r - .38) * 6, 0, 1) * (g > .7)
