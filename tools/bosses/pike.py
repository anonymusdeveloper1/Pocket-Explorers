# The hungry pike of Lily Lagoon. Its mouth is open; the lower jaw snaps shut.
RAW, HEIGHT, MID = "pike", .92, (0, 0)
JOINT = {"Root": (0, -.05, 0), "Head": (0, -.17, .01), "Jaw": (0, -.19, -.035), "Tail1": (0, .10, 0), "Tail2": (0, .24, 0), "Tail3": (0, .365, 0)}
OVER = {"Jaw": "Head", "Tail2": "Tail1", "Tail3": "Tail2"}
TURNS = {"Head": (8, 14, 0), "Jaw": (14, 0, 0), "Tail1": (0, 16, 0), "Tail2": (0, 18, 0), "Tail3": (0, 20, 0)}
CUTS = [((0, y, 0), (0, 1, 0), lambda c: True) for y in (-.21, -.17, -.13, .04, .08, .12, .16, .20, .24, .28, .32, .36, .40)]


def part(c, t): return 2 if c.y < -.205 and c.z < -.012 else 0


def skin(q, over):
    over("Head", ss(-.12, -.20, q.y)); over("Tail1", ss(.04, .15, q.y)); over("Tail2", ss(.18, .29, q.y)); over("Tail3", ss(.32, .40, q.y)); over("Jaw", (q.part == 2) * 1.0)


LINES = lambda r, g, b: np.clip((np.minimum(g, b) - r - .25) * 5, 0, 1) * (b > .60)
EYES = lambda r, g, b: np.clip((r - b - .45) * 6, 0, 1) * (r > .75) * (g > .62)
flow = lambda q: np.abs(q.y + .3) / .8
