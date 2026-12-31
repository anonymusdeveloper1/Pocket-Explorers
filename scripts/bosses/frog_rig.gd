class_name FrogRig
extends BossRig
## The giant frog of Lily Lagoon. It crouches, flies with its hind legs stretched out, and lands softly. Four sit on its back.
## Joints: pitch (the trunk, nose down), head (down), head_y (to its left), front and hind (legs back), foot (hind feet back).

const BACK := [Vector3(0.36, 0.60, 0.26), Vector3(-0.36, 0.60, 0.26), Vector3(0.36, 0.60, -0.56), Vector3(-0.36, 0.60, -0.56)] ## the seats, seen from the bone "Root"
var puff := 0.0 ## 1: its throat is full of air


func _init() -> void:
	super()
	kind = "frog"
	joints = {"pitch": [1.8, 0.55], "head": [2.0, 0.50], "head_y": [1.8, 0.60], "front": [2.6, 0.60], "hind": [3.2, 0.62], "foot": [3.0, 0.60]}
	poses = {
		"sit": {}, "crouch": {"pitch": 0.10, "head": 0.10, "front": -0.10},
		"up": {"pitch": -0.34, "head": -0.10, "front": 0.75, "hind": 1.05, "foot": 0.55}, "down": {"pitch": 0.16, "head": -0.22, "front": -0.55, "hind": 0.55, "foot": 0.30},
		"lick": {"pitch": -0.06, "head": -0.26}, "look": {"head": -0.10, "head_y": 0.5}, "fright": {"pitch": -0.30, "head": -0.35, "front": -0.7},
	}


func _move(_dt: float) -> void:
	var breath := life(0.0)
	_turn("Root", Basis(Vector3.BACK, clampf(-aside * 0.02, -0.12, 0.12)) * Basis(Vector3.RIGHT, a.pitch + a.nod * 0.05), Vector3(0, -a.dip * 0.05 + breath * 0.010, 0))
	_turn("Head", Basis(Vector3.UP, a.head_y - spin * 0.05) * Basis(Vector3.RIGHT, a.head + a.nod * 0.10 + life(1.0) * 0.018))
	for s: String in ["L", "R"]:
		_turn("LegF" + s, Basis(Vector3.RIGHT, a.front))
		_turn("LegB" + s, Basis(Vector3.RIGHT, a.hind))
		_turn("FootB" + s, Basis(Vector3.RIGHT, a.foot))


## Where a rider sits, in the world.
func back(i: int) -> Transform3D: return Transform3D(lies("Root"), at_bone("Root", BACK[i]))
func mouth() -> Vector3: return at_bone("Head", Vector3(0, -0.10, 0.98))
