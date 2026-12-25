class_name TicktockRig
extends CrawlerRig
## Ticktock, the clockwork beetle: walks like a wind-up toy, exact and with a tiny stop after every
## step. The key on its back and the gears turn with `wound` (turns per second).

var wound := 0.35
var turned := 0.0 ## how far the key has turned, in radians
var _cog := 0.0


func _init() -> void:
	super()
	kind = "ticktock"
	stride = 0.34
	step_time = 0.15
	step_high = 0.20
	bob = 0.07
	joints.merge({"head": [2.6, 0.46], "horn": [2.4, 0.40], "rattle": [3.4, 0.20], "strain": [3.0, 0.8]})
	poses = {
		"flip": {"tilt": 2.75, "sink": -1.28, "limp": 1.0, "head": -0.10, "horn": 0.1},
		"stand": {},
		"walk": {"sink": 0.05},
		"windup": {"lean": -0.14, "sink": 0.20, "head": -0.20, "horn": -0.18, "strain": 1.0},
		"run": {"lean": 0.13, "sink": 0.24, "head": 0.16, "horn": 0.10},
		"rammed": {"lean": 0.38, "sink": -0.12, "head": 0.10, "horn": 0.05, "limp": 0.7},
		"stuck": {"lean": 0.12, "sink": 0.18, "head": 0.12, "strain": 0.6, "spread": 0.12},
		"held": {"lean": 0.08, "sink": 0.26, "head": 0.16, "strain": 0.35, "spread": 0.16},
		"jolt": {"lean": -0.16, "sink": 0.05, "head": -0.24, "horn": -0.10},
		"slow": {"sink": 0.16, "head": 0.12, "horn": 0.06},
		"sleep": {"sink": 0.44, "spread": 0.26, "head": 0.14, "horn": 0.06},
	}
	set_meta("show", [["walk", 2.4, 1.6], ["windup", 0.8, 0.0], ["run", 0.8, 6.0], ["rammed", 0.5, 0.0], ["stuck", 0.8, 0.0]])


func _body(dt: float) -> void:
	var tremble: float = sin(_t * 63.0) * 0.012 * a.strain
	_turn("Head", Basis(Vector3.RIGHT, a.head + a.nod * 0.12 + tremble) * Basis(Vector3.UP, look(dt, "Head", 0.16, 0.1).x))
	_turn("Horn", Basis(Vector3.RIGHT, a.horn + a.nod * 0.10 + tremble * 2.0))
	var r := absf(go("rattle", a.dip * 0.05 + a.strain * 0.02 * sin(_t * 40.0), dt))
	_turn("WingL", Basis(Vector3.BACK, r * 0.5), Vector3(0, r * 0.14, 0))
	_turn("WingR", Basis(Vector3.BACK, -r * 0.5), Vector3(0, r * 0.14, 0))
	turned += dt * wound * TAU
	_cog = fmod(_cog + dt * (wound * 2.0 + absf(ahead) * 0.5) * 2.0, TAU)
	_turn("Gold", Basis(Vector3.UP, turned) * Basis(Vector3.BACK, a.hop * 0.10))
	for s: String in ["L", "R"]:
		_turn("Gear1" + s, Basis(Vector3.RIGHT, _cog))
		_turn("Gear2" + s, Basis(Vector3.RIGHT, -_cog * 1.12 + 0.2))
