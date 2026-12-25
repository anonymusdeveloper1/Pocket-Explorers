# Captain Puff, the pufferfish airship of Skyrail. The model has holes on top and in the chin, so a round body fills it from inside.
RAW, HEIGHT, MID = "pufferfish", 4.0, (0, -.10)
JOINT = {"Root": (0, -.10, .02), "Cap": (0, -.20, .30), "CheekL": (.125, -.36, .03), "CheekR": (-.125, -.36, .03), "FinL": (.275, -.18, .03), "FinR": (-.275, -.18, .03),
    "PropL": (.385, -.11, .03), "PropR": (-.385, 0, .025), "TopFin": (0, .17, .17), "LowFin": (0, .17, -.08), "Tail": (0, .25, .03), "Gold": (0, -.325, -.225),
    "LampL": (.235, -.285, .16), "LampR": (-.235, -.285, .16), "ParcelL": (.245, -.12, -.055), "ParcelR": (-.245, -.15, -.055)}
OVER = {}
TURNS = {"PropL": (0, 0, 40), "PropR": (0, 0, 40), "CheekL": (0, 15, 0), "CheekR": (0, 15, 0), "Tail": (0, 25, 0), "TopFin": (15, 15, 0), "LowFin": (15, 15, 0), "Cap": (12, 0, 10)}
FILL = [((0, -.10, .022), (.232, .292, .240), (.90, .42, .04), (.90, .82, .58), .03)]
CUTS = [((0, y, 0), (0, 1, 0), lambda c: c.y > .18 and abs(c.x) < .1) for y in (.22, .25, .28, .31)]


def part(c, t): return 1 if c.z < -.222 and abs(c.x) < .075 and -.41 < c.y < -.24 and not (c.z > -.25 and t[0] - t[2] > .12 and abs(c.x) > .03) else 0


def skin(q, over):
    for s, e, y in (("L", q.left, -.11), ("R", ~q.left, 0)):
        over("Cheek" + s, e * ss(.150, .085, np.sqrt((q.ax - .13) ** 2 + (q.y + .42) ** 2 * .8 + (q.z - .03) ** 2)))
        over("Fin" + s, e * q.whole((q.ax > .262) & (np.abs(q.y + .18) < .025) & (q.z > -.05) & (q.z < .11), .55) * ss(.262, .285, q.ax))
        over("Prop" + s, e * q.whole((q.ax > .278) & (np.abs(q.y - y) < .045) & (q.z > -.10) & (q.z < .16), .92))
        over("Lamp" + s, e * q.whole((q.ax > .215) & (np.abs(q.y + .285) < .04) & (q.z > .125), .8))
        over("Parcel" + s, e * q.whole((q.ax > .195) & (q.y > -.27) & (q.y < -.03) & (q.z < -.05) & (q.z > -.18), .8))
    thin = q.ax < .016
    over("TopFin", thin * (q.y > .12) * (q.y < .262) * ss(.16, .19, q.z)); over("LowFin", thin * (q.y > .12) * (q.y < .262) * ss(-.06, -.09, q.z)); over("Tail", ss(.215, .275, q.y) * (q.z > -.13) * (q.z < .2))
    over("Cap", q.whole((q.ax < .095) & (q.y > -.33) & (q.y < -.08) & (q.z > .285), .8) * 1.0)
    over("Gold", (q.part == 1) * 1.0)


LINES = lambda r, g, b: np.clip((np.minimum(r, g) - b - .55) * 6, 0, 1) * (g > .72)
EYES = lambda r, g, b: (r > .5) * (g < .16) * (b < .16) * 1.0 # the signal lamps
flow = lambda q: np.abs(q.y + .43) / .8
