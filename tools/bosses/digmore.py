# Digmore, the mole of the Crystal Mine.
RAW, HEIGHT, MID = "mole2", 3.4, (0, .05)
JOINT = {"Root": (0, .05, -.28), "Chest": (0, .05, -.10), "Head": (0, .03, .10), "Nose": (0, -.13, .155), "Helmet": (0, .03, .285), "Gold": (0, -.095, .37)}
OVER = {"Head": "Chest", "Nose": "Head", "Helmet": "Head", "Gold": "Helmet"}
for s, k in (("L", 1), ("R", -1)):
    JOINT.update({"Arm" + s: (k * .235, .05, .04), "Hand" + s: (k * .375, .0, -.055), "Leg" + s: (k * .165, .05, -.315), "Crystal" + s: (k * .275, .13, .10)}); OVER.update({"Arm" + s: "Chest", "Hand" + s: "Arm" + s, "Crystal" + s: "Chest"})
TURNS = {"Chest": (10, 10, 0), "Head": (15, 20, 0), "Nose": (15, 15, 0), "Helmet": (12, 0, 8), "ArmL": (-25, 0, 0), "ArmR": (-25, 0, 0), "HandL": (-25, 0, 10), "HandR": (-25, 0, 10), "LegL": (-20, 0, 0), "LegR": (-20, 0, 0)}
CUTS = [((0, 0, z), (0, 0, 1), lambda c: abs(c.x) < .27 and c.z < 0) for z in (-.33, -.35)] + [((s * x, 0, 0), (1, 0, 0), lambda c, s=s: c.x * s > .15 and -.14 < c.z < .15) for s in (1, -1) for x in (.18, .21, .24, .27)]


def part(c, t): return 1 if abs(c.x) < .062 and c.y < -.086 and .30 < c.z < .44 and t[0] > .55 and t[0] - t[2] > .22 else 0


def skin(q, over):
    crystal = q.whole((q.ax > .18) & (q.z > .02) & (q.y > -.01) & (q.b > .75) & (q.g < .6), .8)
    over("Chest", ss(-.27, -.10, q.z)); over("Head", ss(.055, .115, q.z) * (q.ax < .205) * ~crystal); over("Nose", ss(-.128, -.160, q.y) * (q.ax < .105) * (q.z > .07) * (q.z < .24))
    over("Helmet", q.whole(q.z > .279, .9) * 1.0)
    arm = np.where(q.z < -.075, (q.ax > .264) * 1.0, ss(.175, .262, q.ax)) * (q.z < .145) * ~crystal
    claw = (q.b > .7) & (q.g < .75) & (q.ax > .24) & (q.z < .0) & ~crystal
    for s, e in (("L", q.left), ("R", ~q.left)):
        over("Crystal" + s, crystal & e); over("Arm" + s, np.maximum(arm, claw) * e); over("Hand" + s, np.maximum(arm * ss(.0, -.075, q.z) * (q.ax > .27), claw) * e)
        over("Leg" + s, e * (q.ax > .06) * ss(-.305, -.36, q.z) * (q.ax < .262))
    over("Gold", (q.part == 1) * 1.0)


LINES = lambda r, g, b: (r > .93) * (g > .40) * (g < .76) * (b > .85) * 1.0 + (b > .9) * (r < .86) * (r > .45) * (g < .62) * .35
EYES = lambda r, g, b: (r > .90) * (g > .84) * (b > .45) * (b < .74) * 1.0 # the lamp
