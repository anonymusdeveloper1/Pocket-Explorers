class_name KingNutkinRig
extends BipedRig
## King Nutkin, the squirrel king. The tail is the show: six joints that trail behind every
## movement and swing past the body when he stops. `curl` rolls it tighter, below zero it opens.


func _init() -> void:
	super()
	kind = "king_nutkin"
	stride = 0.30
	step_time = 0.20
	step_high = 0.18
	sway = 0.10
	joints.merge({"curl": [1.3, 0.34], "tail": [1.4, 0.36], "helmet": [2.8, 0.20], "crown": [3.2, 0.09], "ears": [3.2, 0.26]})
	poses = {
		"swat": {"lean": 0.10, "sink": 0.10, "twist": 1.5, "head_y": -0.9, "tail": 0.2, "curl": -0.4, "ears": -0.3, "out_l": 0.5, "out_r": 0.5},
		"nap": {"lean": -0.06, "sink": 0.16, "chest": 0.20, "head": 0.55, "up_l": 0.35, "up_r": 0.35, "in_l": 0.6, "in_r": 0.6, "spread": 0.16, "tail": 0.55, "curl": 0.9, "ears": 0.6},
		"stand": {"up_l": 0.10, "up_r": 0.10},
		"walk": {"lean": 0.08, "up_l": 0.25, "up_r": 0.25},
		"proud": {"lean": -0.08, "chest": -0.14, "head": -0.16, "up_l": 0.30, "up_r": 0.30, "out_l": 0.75, "out_r": 0.75, "bend_l": 0.4, "bend_r": 0.4, "tail": 0.10},
		"squat": {"lean": 0.18, "sink": 0.18, "head": -0.18, "up_l": -0.55, "up_r": -0.55, "out_l": 0.2, "out_r": 0.2, "tail": 0.45, "curl": 0.8, "spread": 0.10},
		"leap": {"lean": 0.20, "chest": -0.14, "head": -0.16, "up_l": 2.2, "up_r": 2.2, "limp": 1.0, "tail": 0.45, "curl": -1.6, "ears": -0.7},
		"land": {"lean": 0.16, "sink": 0.20, "chest": 0.12, "head": 0.10, "up_l": 0.5, "up_r": 0.5, "out_l": 0.5, "out_r": 0.5, "spread": 0.12, "tail": 0.30, "curl": 0.4},
		"aim": {"lean": -0.14, "twist": -0.75, "chest": -0.06, "head_y": 0.65, "up_r": 2.55, "bend_r": 0.55, "out_r": 0.25, "up_l": 1.1, "out_l": 0.2, "tail": -0.2, "ears": -0.4},
		"throw": {"lean": 0.26, "twist": 0.75, "chest": 0.12, "head_y": -0.45, "up_r": 0.85, "bend_r": -0.05, "up_l": -0.35, "out_l": 0.4, "tail": 0.2},
		"big_nut": {"lean": -0.08, "sink": 0.06, "tail": 0.35, "chest": -0.10, "head": -0.06, "up_l": 2.55, "up_r": 2.55, "in_l": 0.55, "in_r": 0.55, "bend_l": 0.15, "bend_r": 0.15, "spread": 0.10, "ears": -0.5, "curl": 0.5},
		"dizzy": {"lean": -0.05, "sink": 0.18, "chest": 0.14, "head": 0.20, "up_l": 0.15, "up_r": 0.15, "out_l": 0.4, "out_r": 0.4, "spread": 0.20, "tail": 0.40, "curl": 0.5, "ears": 0.7},
		"crown_hit": {"lean": -0.10, "tail": 0.35, "curl": 0.4, "tilt": 0.14, "head": -0.20, "head_r": 0.50, "up_l": 0.9, "up_r": 0.9, "out_l": 0.9, "out_r": 0.9, "ears": 0.8},
		"grope": {"head": 0.10, "up_l": 2.55, "up_r": 2.55, "in_l": 0.9, "in_r": 0.9, "bend_l": 0.55, "bend_r": 0.55, "ears": 0.4},
		"bow": {"lean": 0.52, "chest": 0.24, "head": 0.24, "up_r": 1.0, "in_r": 0.9, "bend_r": 0.6, "up_l": -0.3, "out_l": 0.5, "tail": -0.5},
	}
	set_meta("show", [["walk", 1.8, 1.8], ["squat", 0.45, 0.0], ["leap", 0.5, 3.6], ["land", 0.5, 0.0], ["aim", 0.7, 0.0], ["throw", 0.5, 0.0]])


func _body(dt: float) -> void:
	var l := look(dt, "Head", 0.9, 0.4, 1.5)
	var dizzy := Vector2(sin(_t * 5.0), cos(_t * 5.0)) * (0.18 if _pose == "dizzy" else 0.0)
	_turn("Head", Basis(Vector3.UP, a.head_y + l.x + dizzy.x) * Basis(Vector3.RIGHT, a.head + l.y + a.nod * 0.28 + dizzy.y) * Basis(Vector3.BACK, a.head_r + dizzy.x))
	var h := go("helmet", a.nod * 0.10 + a.dip * 0.05, dt)
	_turn("Helmet", Basis(Vector3.RIGHT, h) * Basis(Vector3.BACK, h * 0.4), Vector3(0, absf(a.hop) * 0.08 - a.dip * 0.02, 0))
	var c := go("crown", 0.0, dt)
	_turn("Gold", Basis(Vector3.BACK, c) * Basis(Vector3.RIGHT, c * 0.6), Vector3(0, absf(a.hop) * 0.10, 0))
	var ear: float = a.ears + a.hop * 1.2 + maxf(life(5.0, 1.5) - 0.5, 0.0) * 0.5
	_turn("EarL", Basis(Vector3.BACK, -ear * 0.5) * Basis(Vector3.RIGHT, -ear * 0.4))
	_turn("EarR", Basis(Vector3.BACK, ear * 0.5) * Basis(Vector3.RIGHT, -ear * 0.4))
	arm("L", "ArmL", "HandL", dt)
	arm("R", "ArmR", "HandR", dt)
	var rise := clampf(-speed.y * 0.05, -0.6, 0.6)
	chain(dt, ["Tail1", "Tail2", "Tail3", "Tail4", "Tail5", "Tail6"], a.tail * 0.8 + a.curl * 0.9 + rise + a.dip * 0.10, a.twist * -0.5, 1.6, [0.045, 0.45, 0.7, 0])
