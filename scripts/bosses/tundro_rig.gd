class_name TundroRig
extends WalkerRig
## Tundro, the shaggy mammoth: a heavy four-beat step, a trunk of four joints, ears that flap, and a
## bell on its forehead that swings on its own. `curl` rolls the trunk in, below zero it is raised.


func _init() -> void:
	super()
	kind = "tundro"
	short = 0.34
	stride = 0.62
	step_time = 0.46
	step_high = 0.30
	bob = 0.07
	joints.merge({"curl": [1.5, 0.46], "trunk_y": [1.4, 0.44], "ears": [1.7, 0.30], "bell": [1.6, 0.10], "bell_p": [1.6, 0.10]})
	poses = {
		"sleep": {"lean": 0.02, "sink": 0.38, "chest": 0.05, "head": 0.16, "front": 0.9, "reach": 1.50, "spread": 0.45, "curl": -1.30, "ears": 0.1},
		"scrabble": {"lean": -0.05, "sink": 0.24, "chest": -0.06, "head": -0.16, "front": 1.0, "hind": 0.8, "reach": 0.95, "paddle": 1.0, "spread": 0.40, "curl": -1.9, "ears": 0.9},
		"stand": {"head": 0.03},
		"walk": {"head": 0.06, "curl": 0.10},
		"scrape": {"lean": 0.05, "sink": 0.16, "chest": 0.10, "head": 0.18, "curl": -1.60, "ears": 0.9},
		"run": {"lean": 0.03, "sink": 0.10, "head": 0.12, "curl": -1.55, "ears": -0.25},
		"brake": {"lean": -0.14, "sink": 0.42, "chest": -0.08, "head": -0.10, "spread": 0.26, "curl": -0.50, "ears": 0.7},
		"slip": {"lean": 0.05, "sink": 0.34, "chest": 0.03, "head": -0.22, "front": 1.0, "reach": 1.50, "spread": 0.55, "curl": -2.60, "ears": 1.0, "tilt": 0.05},
		"dizzy": {"lean": 0.02, "sink": 0.36, "chest": 0.04, "head": 0.10, "front": 0.8, "reach": 1.50, "spread": 0.60, "curl": -1.60, "ears": 0.35, "tilt": 0.03},
		"breathe_in": {"lean": -0.08, "chest": -0.14, "head": -0.30, "curl": -2.50, "ears": 0.9},
		"blow": {"lean": 0.08, "sink": 0.18, "chest": 0.08, "head": 0.12, "curl": -1.55, "ears": -0.2, "spread": 0.12},
		"stamp_up": {"lean": -0.42, "chest": -0.10, "head": 0.20, "front": 1.0, "reach": 0.75, "curl": -1.0, "ears": 0.8},
		"happy": {"head": -0.22, "curl": -2.40, "ears": 1.0},
	}
	set_meta("show", [["walk", 3.0, 1.6], ["scrape", 0.8, 0.0], ["run", 0.9, 6.0, true], ["brake", 0.7, 1.4]])


func _body(dt: float) -> void:
	var l := look(dt, "Head", 0.5, 0.3, 0.8)
	var dizzy := Vector2(sin(_t * 3.4), cos(_t * 3.4)) * (0.14 if _pose == "dizzy" else 0.0)
	_turn("Head", Basis(Vector3.UP, a.neck_y + l.x * 0.8 + dizzy.x) * Basis(Vector3.RIGHT, a.head + l.y * 0.7 + a.nod * 0.22 + life(2.0) * 0.02 + dizzy.y * 0.5) * Basis(Vector3.BACK, dizzy.x * 0.5))
	chain(dt, ["Trunk1", "Trunk2", "Trunk3", "Trunk4"], a.curl, l.x * 0.3, 1.0, [0.05, 0.35, 0.6, 1])
	var ear: float = a.ears + a.hop * 0.8 + maxf(life(4.0, 0.8), 0.0) * 0.18 + sin(_t * 9.0) * clampf(ahead * 0.02, 0.0, 0.10)
	_turn("EarL", Basis(Vector3.UP, ear))
	_turn("EarR", Basis(Vector3.UP, -ear))
	_turn("Tail", Basis(Vector3.BACK, sin(_t * 2.2) * 0.18) * Basis(Vector3.RIGHT, clampf(ahead * 0.10, -0.2, 0.8) + a.hop * 0.3))
	var f_ahead := push.dot(Vector3(sin(_yaw_was), 0, cos(_yaw_was)))
	_turn("Gold", Basis(Vector3.BACK, go("bell", clampf(aside * 0.05 + spin * 0.15, -0.5, 0.5), dt)) * Basis(Vector3.RIGHT, go("bell_p", clampf(f_ahead * 0.03, -0.5, 0.5) - a.head * 0.4, dt)))
