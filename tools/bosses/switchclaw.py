# Switchclaw, the copper crab of Switchworks. Its big claw is its right one (-X), three levers sit on its left side.
RAW, HEIGHT, MID = "crab", 3.4, (0, .20)
JOINT = {"Root": (0, .20, -.10), "Shell": (0, .20, -.06), "EyeL": (.10, -.075, .03), "EyeR": (-.10, -.075, .03), "Gold": (0, .20, .265),
    "Lever1": (.262, .092, .115), "Lever2": (.262, .192, .115), "Lever3": (.262, .295, .115),
    "BigArm": (-.235, .02, -.10), "BigHand": (-.285, -.075, -.07), "BigFinger": (-.325, -.165, .015), "SmallArm": (.255, .03, -.13), "SmallHand": (.335, -.155, -.125), "SmallFinger": (.345, -.325, -.085)}
OVER = {"EyeL": "Shell", "EyeR": "Shell", "Gold": "Shell", "Lever1": "Shell", "Lever2": "Shell", "Lever3": "Shell", "BigHand": "BigArm", "BigFinger": "BigHand", "SmallHand": "SmallArm", "SmallFinger": "SmallHand"}
LEG = ((.045, .285), (.232, .285), (.40, .27))
for s, k in (("L", 1), ("R", -1)):
    for i, (y, x) in enumerate(LEG): JOINT["Leg%d%s" % (i + 1, s)] = (k * x, y, -.115); JOINT["Foot%d%s" % (i + 1, s)] = (k * (.405 if i < 2 else .335), y if i < 2 else .435, -.125); OVER["Foot%d%s" % (i + 1, s)] = "Leg%d%s" % (i + 1, s)
TURNS = {"Shell": (6, 0, 6), "EyeL": (15, 0, 15), "EyeR": (15, 0, 15), "BigArm": (0, 20, 15), "SmallArm": (0, -20, 15), "BigFinger": (-25, 0, 0), "SmallFinger": (-20, 0, 0)}
CUTS = []


def part(c, t):
    if abs(c.x) < .07 and .13 < c.y < .30 and c.z > .258 and t[0] > .7 and t[0] - t[2] > .3: return 1
    if c.x > .222 and c.z > .06 and any(abs(c.y - y) < .036 for y in (.092, .192, .295)) and c.x > .24 + (.13 - c.z) * .1: return 2
    return 0


def skin(q, over):
    bulb = q.whole((q.ax > .035) & (q.ax < .165) & (q.y < -.066) & (q.y > -.135) & (q.z > 0) & (q.z < .2), .9)
    big = (q.x < -.21) & (q.y < .035) & (q.z < .135) & ~bulb; small = (q.x > .22) & (q.y < .035) & (q.z < -.02) & ~bulb
    claw = q.whole(big) | q.whole(small) | (q.x < -.225) & (q.y < -.03) & (q.ax > .2) | (q.x > .235) & (q.y < -.03) & (q.z < -.02)
    leg = ~claw & (q.z < -.075) & (q.ax > .262) & (q.y > -.02)
    leg |= q.whole((q.ax > .25) & (q.z < -.08) & (q.y > -.02) & ~claw, .75) & ~claw
    over("Shell", ss(-.12, -.05, q.z) * ~leg * ~claw)
    for s, e in (("L", q.left), ("R", ~q.left)): over("Eye" + s, bulb & e)
    for i, y in enumerate((.092, .192, .295)): over("Lever%d" % (i + 1), (q.part == 2) & (np.abs(q.y - y) < .05) & (q.z > .10))
    c = claw & ~q.left; over("BigArm", c * 1.0); t, _ = along(q, (-.27, -.04, 0), (-.30, -.105, 0)); over("BigHand", c * ss(.15, .85, t))
    over("BigFinger", c * (q.z > .012) * ss(-.135, -.185, q.y))
    c = claw & q.left; over("SmallArm", c * 1.0); over("SmallHand", c * ss(-.140, -.172, q.y)); over("SmallFinger", c * (q.z > -.118) * ss(-.322, -.340, q.y))
    for s, e in (("L", q.left), ("R", ~q.left)):
        for i in range(3):
            m = leg & e & (np.abs(q.y - (.045, .232, .43)[i]) < (.085, .10, .10)[i]); over("Leg%d%s" % (i + 1, s), m * 1.0); over("Foot%d%s" % (i + 1, s), m * np.maximum(ss(-.135, -.165, q.z), ss(.385, .425, q.ax) if i < 2 else 0))
    over("Gold", (q.part == 1) * 1.0)


LINES = lambda r, g, b: np.clip((r - g - .28) * 6, 0, 1) * (r > .93) * (b < .32) * (g > .28)
EYES = lambda r, g, b: (r > .90) * (g > .82) * (b > .56) * (b < .76) * 1.0
