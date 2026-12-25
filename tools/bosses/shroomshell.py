# Shroomshell, the snail of Glow Grove. The raw model looks to the side, so it is turned.
RAW, TURN, HEIGHT, MID = "snail2", 90, 3.8, (-.02, .05)
JOINT = {"Root": (-.02, .05, -.37), "Foot1": (-.02, -.24, -.38), "Foot3": (-.02, .32, -.38), "Neck": (-.02, -.32, -.27), "Head": (-.02, -.38, -.10), "EyeL": (.075, -.41, .06), "EyeR": (-.13, -.41, .06),
    "Shell": (-.02, .08, -.30), "Gold": (-.03, .11, .205), "Shroom1": (-.12, -.085, .15), "Shroom2": (.085, -.085, .15), "Shroom3": (-.02, .345, .09), "Shroom4": (-.035, .405, -.36)}
OVER = {"Neck": "Foot1", "Head": "Neck", "EyeL": "Head", "EyeR": "Head", "Gold": "Shell", "Shroom1": "Shell", "Shroom2": "Shell", "Shroom3": "Shell", "Shroom4": "Foot3"}
TURNS = {"Shell": (7, 0, 10), "Neck": (18, 12, 0), "Head": (18, 15, 0), "Foot1": (8, 10, 0), "Foot3": (10, 12, 0)}
CUTS = [((0, y, 0), (0, 1, 0), lambda c: c.z < -.3) for y in (-.28, -.2, -.12, -.04, .04, .12, .2, .28, .36, .43)] + [((0, 0, z), (0, 0, 1), lambda c: c.y < -.26) for z in (-.33, -.29, -.25, -.21, -.17, -.13, -.09)]


def part(c, t): return 1 if abs(c.x + .03) < .135 and -.01 < c.y < .235 and c.z > .192 and t[0] > .55 and t[0] - t[2] > .2 else 0


def skin(q, over):
    low = ss(-.29, -.335, q.z); front = ss(-.215, -.265, q.y)
    over("Foot1", low * ss(-.02, -.26, q.y)); over("Foot3", low * ss(.12, .34, q.y))
    over("Neck", front * ss(-.37, -.28, q.z)); over("Head", ss(-.24, -.28, q.y) * ss(-.21, -.10, q.z))
    for s, e in (("L", q.x > -.02), ("R", q.x <= -.02)): over("Eye" + s, e * (q.y < -.34) * ss(.052, .085, q.z))
    over("Shell", (1 - low) * (1 - front) * ss(-.325, -.295, q.z))
    pinkish = (np.abs(q.g - np.minimum(q.r, q.b)) > .12) | (q.g > .55)
    for i, (x, y, z) in enumerate(((-.12, -.085, .24), (.09, -.085, .22))): over("Shroom%d" % (i + 1), q.whole((np.abs(q.x - x) < .078) & (np.abs(q.y - y) < .075) & (q.z > .10), .7) * ss(.125, .16, q.z))
    over("Shroom3", q.whole((q.y > .28) & (q.z > .03) & (q.r > .5) & (q.b > .5), .7) * 1.0); over("Shroom4", q.whole((q.y > .355) & (q.y < .47) & (q.z > -.385) & (q.z < -.24), .8) * 1.0)
    over("Gold", (q.part == 1) * 1.0)


LINES = lambda r, g, b: np.clip((np.minimum(r, b) - g - .60) * 5, 0, 1) * (r > .8)
EYES = lambda r, g, b: np.clip((np.minimum(g, b) - r - .45) * 4, 0, 1) * .6 + np.clip((np.minimum(r, b) - g - .4) * 4, 0, 1) * (r > .7) * .35 # the mushrooms glow a little
flow = lambda q: np.hypot(q.y - .08, q.z + .1) / .5
