# Valvejaw, the crocodile of Floodworks, with copper pipes and a valve wheel on its back. Its tail lies curled to its left.
RAW, HEIGHT, MID = "crocodile2", 2.6, (-.07, .02)
JOINT = {"Root": (-.07, .10, -.06), "Chest": (-.07, -.06, -.04), "Neck": (-.07, -.145, .02), "Head": (-.07, -.205, .05), "Jaw": (-.07, -.20, .03), "Gold": (-.07, .05, .185),
    "Tail1": (-.07, .22, -.02), "Tail2": (-.07, .345, -.08), "Tail3": (.0, .43, -.12), "Tail4": (.12, .405, -.13), "Tail5": (.20, .29, -.14)}
OVER = {"Neck": "Chest", "Head": "Neck", "Jaw": "Head", "Tail2": "Tail1", "Tail3": "Tail2", "Tail4": "Tail3", "Tail5": "Tail4"}
for s, x in (("L", .075), ("R", -.225)):
    for f, y in (("F", -.07), ("B", .13)): JOINT["Leg" + f + s] = (x, y, -.07); JOINT["Foot" + f + s] = (x, y - .01, -.165); OVER["Leg" + f + s] = "Chest" if f == "F" else "Root"; OVER["Foot" + f + s] = "Leg" + f + s
TURNS = {"Chest": (8, 8, 0), "Neck": (12, 15, 0), "Head": (12, 15, 0), "Jaw": (18, 0, 0), "Gold": (0, 0, 40), **{"Tail%d" % i: (0, 18, 0) for i in range(1, 6)}}
TURNS["Gold"] = (0, 40, 0)
CUTS = [((0, y, 0), (0, 1, 0), lambda c: c.y < -.1) for y in (-.125, -.145, -.165, -.185, -.205)] + [((0, y, 0), (0, 1, 0), lambda c: c.y > .2 and c.x < .02) for y in (.23, .26, .29, .32, .35, .38)]


def part(c, t): return 1 if c.z > .183 and (c.x + .07) ** 2 + (c.y - .05) ** 2 < .012 and t[0] > .7 and t[0] - t[2] > .35 else 0


def skin(q, over):
    x = q.x + .07; ax = np.abs(x)
    tail_side = (q.y > .33) | (q.x > .01) & (q.y > .27) | (q.y > .05) & (q.y <= .27) & (q.x > .145 + np.maximum(.2 - q.y, 0) * .6) | (q.y > .264) & (q.y <= .27) & (q.x > .125) # its tip lies right beside the left hind foot; the last one: a flake of the copper ring at the tip, or it is stretched into a plate
    leg = ~tail_side & (ax > .118) & (q.z < -.045)
    front = leg & (q.y < .02); back = leg & (q.y > .045) & (q.y < .24)
    over("Chest", ss(.05, -.03, q.y) * ~tail_side); over("Neck", ss(-.118, -.165, q.y)); over("Head", ss(-.170, -.205, q.y) * ss(-.12, -.06, q.z))
    over("Jaw", ss(-.195, -.215, q.y) * (q.z < .047 - .0 * q.y) * (q.z > -.09) * ((q.z < .012) | (q.r > .55)))
    over("Tail1", np.maximum(ss(.19, .25, q.y) * (q.x < .03), tail_side)); over("Tail2", np.maximum(ss(.315, .375, q.y) * (q.x < .0), tail_side & (q.x > .0)))
    over("Tail3", tail_side * ss(-.045, .015, q.x) * ((q.y > .30) | (q.x > .06))); over("Tail4", tail_side * ss(.085, .14, q.x)); over("Tail5", tail_side * (q.x > .10) * ss(.335, .27, q.y))
    for s, e in (("L", q.x > -.07), ("R", q.x <= -.07)):
        for f, m in (("F", front), ("B", back)): over("Leg" + f + s, m * e * ss(-.045, -.085, q.z)); over("Foot" + f + s, m * e * ss(-.145, -.18, q.z))
    over("Gold", (q.part == 1) * 1.0)


LINES = lambda r, g, b: np.clip((np.minimum(g, b) - r - .45) * 5, 0, 1) * (b > .80)
EYES = lambda r, g, b: np.clip((r - b - .55) * 6, 0, 1) * (r > .85) * (g > .25) * (g < .55)
flow = lambda q: np.abs(q.y - .05) / .55
