# The giant frog of Lily Lagoon. Four ride on its flat back. The hind legs lie folded and stretch out when it leaps.
RAW, HEIGHT, MID = "frog", 1.72, (0, .02)
JOINT = {"Root": (0, .05, -.06), "Head": (0, -.13, .05), "LegFL": (.225, -.17, -.05), "LegFR": (-.225, -.17, -.05), "LegBL": (.27, .33, -.09), "LegBR": (-.27, .33, -.09), "FootBL": (.33, .33, -.235), "FootBR": (-.33, .33, -.235)}
OVER = {"FootBL": "LegBL", "FootBR": "LegBR"}
TURNS = {"Head": (-12, 12, 0), "LegFL": (30, 0, 0), "LegFR": (30, 0, 0), "LegBL": (-30, 0, 0), "LegBR": (-30, 0, 0), "FootBL": (-25, 0, 0), "FootBR": (-25, 0, 0)}


def part(c, t): return 0


def skin(q, over):
    belly = (q.g > .78) & (q.r > .42) # the light skin never belongs to a leg, or it is pulled out into spikes
    toes = ~belly & (q.z < -.16) & (q.y < .17) & (q.y > -.03) & (q.ax > .212)
    hind = ~belly & (q.ax > .250) & (q.y > .06) & (q.z < .10) | toes
    front = ~belly & ((q.ax > .165) & (q.z < -.02) & (q.y < -.055) & ((q.y > -.265) | (q.z < -.20)) | (q.ax > .095) & (q.z < -.215) & (q.y < -.20)) & ~hind
    over("Head", ss(-.085, -.20, q.y) * ss(-.12, .02, q.z) * ~front)
    for s, e in (("L", q.left), ("R", ~q.left)):
        over("LegF" + s, front * e * ss(.0, -.10, q.z)); over("LegB" + s, hind * e * np.maximum(ss(.248, .272, q.ax), toes)); over("FootB" + s, hind * e * np.maximum(ss(-.215, -.245, q.z), (q.y < .16) * (q.z < -.17)))


LINES = lambda r, g, b: np.clip((g - b - .30) * 8, 0, 1) * (r > .66) * (g > .90) * (g > r)
EYES = lambda r, g, b: np.clip((r - b - .35) * 6, 0, 1) * (r > .60) * (r > g)
flow = lambda q: np.abs(q.y) / .5
