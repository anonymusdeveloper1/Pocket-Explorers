# King Nutkin, the squirrel king of the Elder Tree. The tail is the show: six joints along its curl.
RAW, HEIGHT, MID = "squirrel2", 3.4, (0, -.28)
PATH = [(-.13, -.30), (.02, -.27), (.055, -.09), (.08, .07), (.21, .175), (.38, .12), (.435, -.03), (.34, -.09), (.27, -.01)] # the curl, from the side (y, z)
JOINT = {"Root": (0, -.30, -.28), "Chest": (0, -.30, -.14), "Head": (0, -.30, -.005), "Helmet": (0, -.32, .165), "Gold": (0, -.325, .265), "EarL": (.115, -.31, .225), "EarR": (-.115, -.31, .225)}
OVER = {"Head": "Chest", "Helmet": "Head", "Gold": "Helmet", "EarL": "Helmet", "EarR": "Helmet"}
for s, k in (("L", 1), ("R", -1)): JOINT.update({"Arm" + s: (k * .165, -.31, -.01), "Hand" + s: (k * .225, -.31, -.13), "Leg" + s: (k * .11, -.31, -.335)}); OVER.update({"Arm" + s: "Chest", "Hand" + s: "Arm" + s})
AT = (0, 1, 2, 4, 5, 6)
for i, a in enumerate(AT): JOINT["Tail%d" % (i + 1)] = (0,) + PATH[a]; OVER["Tail%d" % (i + 1)] = "Tail%d" % i if i else "Root"
TURNS = {"Chest": (10, 12, 0), "Head": (12, 20, 0), "Helmet": (10, 0, 8), "ArmL": (-25, 0, -10), "ArmR": (-25, 0, 10), "LegL": (-20, 0, 0), "LegR": (-20, 0, 0), **{"Tail%d" % i: (14, 0, 8) for i in range(1, 7)}}
CUTS = [((0, 0, z), (0, 0, 1), lambda c: c.y > -.14) for z in np.arange(-.33, .2, .03)] + [((0, y, 0), (0, 1, 0), lambda c: c.y > .08) for y in np.arange(.10, .46, .03)]


def part(c, t): return 1 if abs(c.x) < .085 and abs(c.y + .325) < .085 and .255 < c.z < .37 and t[0] > .55 and t[0] - t[2] > .3 else 0


def skin(q, over):
    tail = q.y > -.132
    arm = ss(.145, .182, q.ax) * (q.z < .05) * (q.z > -.29) * np.where(q.z < -.185, q.ax > .197, True) * ~tail
    over("Chest", ss(-.26, -.13, q.z) * ~tail); over("Head", ss(-.035, .01, q.z) * ~tail * (q.y < -.14)); over("Helmet", ss(.142, .162, q.z) * ~tail)
    for s, e in (("L", q.left), ("R", ~q.left)):
        over("Ear" + s, e * (q.ax > .082) * (q.z > .225) * (np.abs(q.y + .31) < .05)); over("Arm" + s, arm * e); over("Hand" + s, arm * e * ss(-.085, -.145, q.z)); over("Leg" + s, e * ~tail * (q.ax > .055) * ss(-.325, -.385, q.z))
    p = np.array(PATH); d = np.diff(p, axis=0); long = np.concatenate([[0], np.cumsum(np.linalg.norm(d, axis=1))]); best = np.full(len(q.x), 9.0); run = np.zeros(len(q.x)) # how far along the curl
    for i in range(len(d)):
        a = np.stack([q.y - p[i, 0], q.z - p[i, 1]], 1); t = np.clip(a @ d[i] / (d[i] @ d[i]), 0, 1); e = np.linalg.norm(a - t[:, None] * d[i], axis=1); m = e < best; best[m] = e[m]; run[m] = (long[i] + t * (long[i + 1] - long[i]))[m]
    run = np.where(q.z < -.142, np.minimum(run, long[1] + .06), run) # the thick lower part is close to the curl, but does not belong to it
    for i, a in enumerate(AT): over("Tail%d" % (i + 1), tail * (ss(long[a] - .05, long[a] + .05, run) if i else 1.0))
    over("Gold", (q.part == 1) * 1.0)


LINES = lambda r, g, b: np.clip((g - np.maximum(r, b) - .22) * 6, 0, 1) * (g > .85)
