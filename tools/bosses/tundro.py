# Tundro, the shaggy mammoth of Frozen Falls.
RAW, HEIGHT, MID = "mammoth2", 3.9, (0, .16)
JOINT = {"Root": (0, .28, .08), "Chest": (0, .02, .10), "Head": (0, -.085, .15), "Trunk1": (0, -.265, .0), "Trunk2": (0, -.255, -.125), "Trunk3": (0, -.325, -.225), "Trunk4": (0, -.435, -.195),
    "EarL": (.118, -.115, .20), "EarR": (-.118, -.115, .20), "Tail": (0, .465, -.01), "Gold": (0, -.225, .255)}
OVER = {"Head": "Chest", "Trunk1": "Head", "Trunk2": "Trunk1", "Trunk3": "Trunk2", "Trunk4": "Trunk3", "EarL": "Head", "EarR": "Head", "Gold": "Head"}
for s, k in (("L", 1), ("R", -1)):
    for f, y in (("F", -.01), ("B", .37)): JOINT["Leg" + f + s] = (k * .132, y, -.09); JOINT["Foot" + f + s] = (k * .13, y, -.235); OVER["Leg" + f + s] = "Chest" if f == "F" else "Root"; OVER["Foot" + f + s] = "Leg" + f + s
TURNS = {"Chest": (8, 8, 0), "Head": (12, 15, 0), "EarL": (0, 30, 0), "EarR": (0, 30, 0), "Trunk1": (-20, 10, 0), "Trunk2": (-20, 10, 0), "Trunk3": (-20, 10, 0), "Trunk4": (-20, 10, 0)}
CUTS = [((0, 0, z), (0, 0, 1), lambda c: abs(c.x) < .06 and c.y < -.19) for z in (.02, -.02, -.05, -.08, -.11, -.14, -.17, -.20)] + [((0, y, 0), (0, 1, 0), lambda c: abs(c.x) < .06 and c.z < -.13 and c.y < -.2) for y in (-.28, -.30, -.32, -.34, -.36, -.40, -.42, -.44)] + [((0, y, 0), (0, 1, 0), lambda c: c.z > -.2) for y in (.22, .16, .10, -.05, -.07)]


def part(c, t): return 1 if abs(c.x) < .066 and -.32 < c.y < -.21 and .145 < c.z < .27 and t[0] > .45 and t[0] - t[2] > .22 else 0


def skin(q, over):
    tusk = (q.ax > .055) & (q.y < -.19) & (q.z < .14) & (q.z > -.2)
    over("Chest", ss(.24, .03, q.y)); over("Head", np.maximum(ss(-.045, -.10, q.y) * ss(-.13, -.02, q.z), tusk * ss(-.17, -.21, q.y)))
    trunk = (q.ax < .058) & (q.y < -.205)
    over("Trunk1", trunk * ss(.045, -.035, q.z)); over("Trunk2", trunk * ss(-.085, -.155, q.z) ); low = trunk & (q.z < -.05)
    over("Trunk3", low * ss(-.285, -.355, q.y)); over("Trunk4", low * ss(-.40, -.465, q.y))
    for s, e in (("L", q.left), ("R", ~q.left)):
        over("Ear" + s, e * (q.y > -.145) * (q.y < -.065) * (q.z > .07) * (q.z < .28) * ss(.112, .135, q.ax))
        for f, m in (("F", (q.y > -.10) & (q.y < .085)), ("B", (q.y > .275) & (q.y < .455))): over("Leg" + f + s, m * e * (q.ax > .045) * ss(-.07, -.175, q.z)); over("Foot" + f + s, m * e * (q.ax > .045) * ss(-.205, -.255, q.z))
    over("Tail", (q.ax < .03) * (q.y > .452) * ss(.06, -.03, q.z))
    over("Gold", (q.part == 1) * 1.0)


LINES = lambda r, g, b: np.clip((np.minimum(g, b) - r - .42) * 6, 0, 1) * (g > .75)
EYES = lambda r, g, b: np.clip((r - b - .45) * 5, 0, 1) * (r > .7) * (g < .5)
