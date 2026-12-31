class_name PikeRig
extends BossRig
## The pike of Lily Lagoon: it winds its way through the water and snaps.
## Joints: pitch (nose down), head (down), jaw (open).


func _init() -> void:
	super()
	kind = "pike"
	joints = {"pitch": [2.2, 0.60], "head": [2.4, 0.50], "jaw": [3.4, 0.42]}
	poses = {"swim": {"jaw": -0.10}, "lurk": {"jaw": 0.10, "head": -0.10}, "jump": {"pitch": -1.0, "jaw": 0.55, "head": -0.30}, "dive": {"pitch": 0.9, "jaw": -0.22}}


func _move(dt: float) -> void:
	_turn("Root", Basis(Vector3.RIGHT, a.pitch))
	_turn("Head", Basis(Vector3.UP, clampf(spin * 0.10, -0.3, 0.3)) * Basis(Vector3.RIGHT, a.head))
	_turn("Jaw", Basis(Vector3.RIGHT, a.jaw))
	var fast := clampf(speed.length() * 0.16, 0.10, 0.34)
	chain(dt, ["Tail1", "Tail2", "Tail3"], 0.0, 0.0, 1.0, [fast, 1.5 + fast * 3.0, 0.9, 1])
