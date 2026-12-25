# Ursa, the star bear of the Observatory.
RAW, HEIGHT, MID = "bear", 3.0, (0, .10)
JOINT = {"Root": (0, .30, .05), "Chest": (0, -.02, .07), "Neck": (0, -.175, .08), "Head": (0, -.25, .07), "Gold": (0, -.385, .165), "EarL": (.135, -.305, .185), "EarR": (-.135, -.305, .185)}
OVER = {"Neck": "Chest", "Head": "Neck", "Gold": "Head", "EarL": "Head", "EarR": "Head"}
for s, k in (("L", 1), ("R", -1)):
    for f, y in (("F", -.065), ("B", .325)): JOINT["Leg" + f + s] = (k * .18, y, .0); JOINT["Foot" + f + s] = (k * .18, y, -.17); OVER["Leg" + f + s] = "Chest" if f == "F" else "Root"; OVER["Foot" + f + s] = "Leg" + f + s
TURNS = {"Chest": (10, 8, 0), "Neck": (15, 15, 0), "Head": (15, 18, 0)}
CUTS = [((0, y, 0), (0, 1, 0), lambda c: c.z > -.15) for y in (.24, .20, .16, .12, .08, .04, -.13, -.15, -.17, -.19, -.21, -.23, -.25)] + [((0, 0, z), (0, 0, 1), lambda c: abs(c.x) > .08 and (c.y < .05 or c.y > .2)) for z in (.05, .02, -.01, -.04, -.13, -.15, -.17, -.19)]


def part(c, t): return 1 if c.y < -.36 and abs(c.x) < .066 and .095 < c.z < .24 and t[0] > .5 and t[0] - t[2] > .25 else 0


def skin(q, over):
    front = (q.z > -.125) | (q.y < -.21) & (q.z > -.2)
    over("Chest", ss(.24, .03, q.y)); over("Neck", ss(-.125, -.205, q.y) * front * ss(-.14, -.10, q.z)); over("Head", ss(-.205, -.255, q.y) * front)
    for s, e in (("L", q.left), ("R", ~q.left)):
        over("Ear" + s, e * (q.ax > .10) * (q.y > -.34) * (q.y < -.28) * ss(.165, .19, q.z))
        for f, m in (("F", (q.y > -.215) & (q.y < .045)), ("B", (q.y > .20) & (q.y < .43))): over("Leg" + f + s, m * e * ss(.095, .125, q.ax) * ss(.085, -.05, q.z)); over("Foot" + f + s, m * e * (q.ax > .09) * ss(-.13, -.19, q.z))
    over("Gold", (q.part == 1) * 1.0)


LINES = lambda r, g, b: np.clip((r - b + .03) * 14, 0, 1) * (r > .78) * (g > .74)
EYES = lambda r, g, b: np.clip((np.minimum(g, b) - r - .22) * 6, 0, 1) * (g > .78)
