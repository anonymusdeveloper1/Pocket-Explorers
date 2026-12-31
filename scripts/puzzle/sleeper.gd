class_name Sleeper
extends Pal
## An animal that sleeps in the garden at night (GardenField). Where light falls on it, it wakes up. It is no toy: nobody pets it.

const LIDS := {"duck": [Vector3(0.09, 0.19, 0.18), Vector3(0.085, 0.10, 0.02)], "bunny": [Vector3(0.09, 0.16, 0.18), Vector3(0.08, 0.11, 0.02)], "mouse": [Vector3(0.09, 0.15, 0.20), Vector3(0.08, 0.10, 0.02)]}

var lit := false
var _lids: Node3D
var _snore := Node3D.new()
var _alarm := Node3D.new()
var _up := 0.0 ## 0 asleep, 1 awake


func _ready() -> void:
	super()
	visible = true
	var c: Color = COATS[kind][coat % 3]
	c = c if kind == "duck" else c.lightened(0.05)
	var b := _two(LIDS[kind][0], LIDS[kind][1], c)
	b += _two(LIDS[kind][0] + Vector3(0, -0.02, 0.012), Vector3(0.07, 0.016, 0.01), INK) # a closed eye is a line
	_lids = Vox.node(b, 0.0)
	_head.add_child(_lids)
	add_child(_snore)
	Glyphs.row(_snore, [["z"]], 0.34, Color(0.70, 0.84, 1.0))
	add_child(_alarm)
	Glyphs.row(_alarm, [["!"]], 0.62, Color(1.0, 0.36, 0.28))


func prompt(_who: String) -> String: return ""
func apply(_old: Dictionary, _instant: bool) -> void: pass


func wake(yes: bool) -> void:
	if yes == lit:
		return
	lit = yes
	if yes:
		_hop = 0.0
		Sfx.play(VOICE[kind][0], VOICE[kind][1], 0.0, global_position)


func _process(delta: float) -> void:
	_t += delta
	_up = move_toward(_up, 1.0 if lit else 0.0, delta * (6.0 if lit else 1.6))
	_lids.visible = _up < 0.5
	_head.rotation.x = lerpf(0.42 + 0.03 * sin(_t * 1.7), -0.15, _up)
	_head.rotation.y = 0.35 * sin(_t * 5.0) * _up
	var up := 0.0
	if _hop >= 0.0:
		_hop += delta / 0.34
		up = 0.22 * sin(minf(_hop, 1.0) * PI)
		if _hop >= 1.0:
			_hop = -1.0
	var squash := lerpf(0.90 + 0.05 * sin(_t * 1.7), 1.04, _up)
	_turn.position = Vector3(0, 0.34 * squash + up, 0)
	_turn.scale = Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash))
	var k := fmod(_t * 0.45, 1.0)
	_snore.position = Vector3(0.22 + 0.20 * k, 0.75 + 0.55 * k, 0.1)
	_snore.scale = Vector3.ONE * maxf(sin(k * PI) * (1.0 - _up), 0.001)
	_alarm.position = Vector3(0, 1.12 + 0.05 * sin(_t * 9.0), 0)
	_alarm.scale = Vector3.ONE * maxf(_up, 0.001)
