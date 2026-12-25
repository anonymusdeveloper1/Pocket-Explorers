# Mossback, the river turtle of Creek Crossing: its shell is a mossy stone bridge.
RAW, HEIGHT, MID = "turtle", 3.5, (0, .07)
JOINT = {"Root": (0, .07, -.24), "Shell": (0, .07, -.15), "Neck": (0, -.225, -.06), "Head": (0, -.31, -.06), "Gold": (0, .065, .188),
    "Tree1": (.215, -.13, .015), "Tree2": (-.115, .43, -.02), "Tree3": (-.265, .33, -.02)}
OVER = {"Head": "Neck", "Gold": "Shell", "Tree1": "Shell", "Tree2": "Shell", "Tree3": "Shell"}
for s, k in (("L", 1), ("R", -1)):
    for f, y in (("F", -.20), ("B", .335)): JOINT["Leg" + f + s] = (k * .275, y, -.175); JOINT["Foot" + f + s] = (k * .275, y, -.29); OVER["Foot" + f + s] = "Leg" + f + s
TURNS = {"Shell": (6, 0, 6), "Neck": (15, 25, 0), "Tree1": (20, 0, 0)}
CUTS = [((0, y, 0), (0, 1, 0), lambda c: abs(c.x) < .14 and c.y < -.2 and c.z < .07) for y in (-.24, -.255, -.27, -.285, -.30)] + [((0, 0, z), (0, 0, 1), lambda c: abs(c.x) > .19 and c.z < -.16) for z in (-.25, -.27, -.29)]


def part(c, t): return 1 if abs(c.x) < .085 and -.01 < c.y < .14 and c.z > .186 and t[0] > .6 and t[0] - t[2] > .3 else 0


def skin(q, over):
    olive = (np.abs(q.r - q.g) < .12) & (q.b < q.g * .62) & (q.g < .62)
    neck = (q.ax < .135) & (q.y < -.20) & (q.z < .065) & (q.z > -.16) & (olive | (q.y < -.262))
    leg = q.whole((q.ax > .19) & (q.z < -.162) & ((q.y < -.10) | (q.y > .235))) | (q.ax > .19) & (q.z < -.175) & ((q.y < -.105) | (q.y > .235)) & (q.z < -.166)
    fall = (q.ax > .37) & (q.y > -.01) & (q.y < .13)
    over("Shell", np.where(fall | (q.y > .43) & (q.ax < .1), 1.0, ss(-.165, -.145, q.z)) * ~neck * ~leg)
    over("Neck", ss(-.228, -.255, q.y) * neck); over("Head", ss(-.282, -.312, q.y) * neck)
    for i, (x, y) in enumerate(((.215, -.13), (-.115, .43), (-.265, .33))): over("Tree%d" % (i + 1), q.whole((np.abs(q.x - x) < .065) & (np.abs(q.y - y) < .065)) * ss(-.07, .02, q.z))
    for s in "LR":
        for f in "FB":
            m = leg & (q.left == (s == "L")) & ((q.y < .05) == (f == "F")); over("Leg" + f + s, m * 1.0); over("Foot" + f + s, m * ss(-.255, -.292, q.z))
    over("Gold", (q.part == 1) * 1.0)


LINES = lambda r, g, b: np.clip((np.minimum(g, b) - r - .35) * 5, 0, 1) * (b > .8)
EYES = lambda r, g, b: np.clip((r - b - .5) * 5, 0, 1) * (r > .85) * (g > .25) * (g < .75) * (b < .2)
