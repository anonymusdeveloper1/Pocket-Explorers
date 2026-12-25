# Ticktock, the clockwork rhinoceros beetle of the Clockwork Tower.
RAW, HEIGHT, MID = "beetle", 3.4, (0, .08)
JOINT = {"Root": (0, .08, -.15), "Head": (0, -.07, .07), "Horn": (0, -.30, .06), "WingL": (.09, -.03, .20), "WingR": (-.09, -.03, .20), "Gold": (0, .145, .215)}
OVER = {"Horn": "Head"}
for s, k in (("L", 1), ("R", -1)):
    JOINT.update({"Gear1" + s: (k * .29, -.09, -.095), "Gear2" + s: (k * .265, .215, -.10)})
    for i, (y, yy) in enumerate(((-.13, -.19), (.06, .06), (.245, .30))): JOINT["Leg%d%s" % (i + 1, s)] = (k * .215, y, -.30); JOINT["Foot%d%s" % (i + 1, s)] = (k * (.345 if i != 1 else .36), yy, -.30); OVER["Foot%d%s" % (i + 1, s)] = "Leg%d%s" % (i + 1, s)
TURNS = {"Head": (8, 10, 0), "Horn": (10, 0, 0), "WingL": (0, 0, -6), "WingR": (0, 0, 6), "Gold": (0, 40, 0), **{"Gear%d%s" % (i, s): (40, 0, 0) for i in (1, 2) for s in "LR"}}


def part(c, t):
    if abs(c.x) < .03 and -.065 < c.y < .36 and c.z > .205 and t[0] > .55 and t[0] - t[2] > .25: return 1
    if abs(c.x) > .238 and .085 < c.y < .345 and -.232 < c.z < .012 and t[0] - t[2] > .06 and math.hypot(c.y - .215, c.z + .10) < .135: return 2
    return 0


def skin(q, over):
    gear = q.whole((q.ax > .243) & (q.y > -.25) & (q.y < .07) & (q.z > -.25) & (q.z < .05), .9); leg = q.whole((q.ax > .19) & (q.z < -.25), .9) | (q.ax > .235) & (q.z < -.258)
    plate = (q.y > -.052) & (q.y < .392) & (q.z > -.068) & (q.ax > .016) & ~gear & (q.part == 0) & (q.r - q.g < .12) | (q.y > -.052) & (q.y < .392) & (q.z > -.06) & (q.ax > .05) & (q.r > .5) & (q.g < .4) & ~gear
    over("Head", ss(-.035, -.062, q.y) * ss(-.078, -.056, q.z) * ~gear * ~plate); over("Horn", (q.ax < .105) * ss(-.275, -.315, q.y) * (q.z > -.04))
    for s, e in (("L", q.left), ("R", ~q.left)):
        over("Wing" + s, plate * e * ss(-.07, -.03, q.z)); over("Gear1" + s, gear & e); over("Gear2" + s, (q.part == 2) & e)
        for i, (lo, hi) in enumerate(((-.27, -.06), (-.02, .13), (.17, .38))): m = leg & e & (q.y > lo) & (q.y < hi); over("Leg%d%s" % (i + 1, s), m * 1.0); over("Foot%d%s" % (i + 1, s), m * ss(.315, .355, q.ax))
    over("Gold", (q.part == 1) * 1.0)


LINES = lambda r, g, b: np.clip((r - np.maximum(g, b) - .42) * 5, 0, 1) * (r > .62)
EYES = lambda r, g, b: (r > .93) * (g > .52) * (g < .82) * (b > .50) * (b < .80) * 1.0
