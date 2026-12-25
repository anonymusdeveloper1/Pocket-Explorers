# Lanterna, the octopus of Lighthouse Cove, wears the lamp room of a lighthouse.
RAW, HEIGHT, MID = "octopus", 3.4, (-.03, -.02)
C = (-.03, -.02)
TIP = [(.075, -.49), (-.36, -.36), (-.49, -.045), (-.385, .325), (.005, .495), (.365, .345), (.49, .06), (.305, -.355)] # the ends of the eight arms, seen from above
JOINT = {"Root": (-.03, -.02, -.22), "Mantle": (-.03, -.02, -.145), "Gold": (-.03, -.02, .075)}
OVER = {"Gold": "Mantle"}
for i, (x, y) in enumerate(TIP):
    for j, u in enumerate((.32, .56, .78)): JOINT["Arm%d%s" % (i + 1, "abc"[j])] = (C[0] + (x - C[0]) * u, C[1] + (y - C[1]) * u, -.20); OVER["Arm%d%s" % (i + 1, "abc"[j])] = "Arm%d%s" % (i + 1, "abc"[j - 1]) if j else "Root"
TURNS = {"Mantle": (12, 0, 12), "Gold": (12, 0, 10)}


def part(c, t): return 1 if c.z > .071 and abs(c.x + .03) < .13 and abs(c.y + .02) < .13 else 0


def skin(q, over):
    a = np.arctan2(q.y - C[1], q.x - C[0]); r = np.hypot(q.x - C[0], q.y - C[1]); arm = (q.z < -.068) & (r > .10) | (r > .215)
    ways = np.array([math.atan2(y - C[1], x - C[0]) for x, y in TIP]); long = np.array([math.hypot(y - C[1], x - C[0]) for x, y in TIP])
    d = np.abs((a[None] - ways[:, None] + math.pi) % (2 * math.pi) - math.pi); who = np.argmin(d, 0); u = r / long[who]
    over("Mantle", ss(-.165, -.115, q.z) * ~((r > .215) | (q.z < -.13) & (r > .16)))
    for i in range(8):
        m = arm & (who == i)
        over("Arm%da" % (i + 1), m * ss(.26, .40, u) * ss(-.075, -.10, q.z - (r > .22) * .3)); over("Arm%db" % (i + 1), m * ss(.50, .62, u)); over("Arm%dc" % (i + 1), m * ss(.72, .84, u))
    over("Gold", (q.part == 1) * 1.0)


LINES = lambda r, g, b: np.clip((np.minimum(r, g) - b - .35) * 5, 0, 1) * (g > .72)
EYES = lambda r, g, b: (r > .93) * (g > .86) * (b > .42) * (b < .80) * 1.0 # the light behind the glass
flow = lambda q: np.hypot(q.x - C[0], q.y - C[1]) / .5
