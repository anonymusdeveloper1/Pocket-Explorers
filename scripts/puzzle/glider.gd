class_name Glider
extends Seat
## A disc of light that carries an explorer over a bridge of light (BeamField). They stand on it, and get off at the other end by
## themselves. Every phone moves it on its own.

const SPEED := 5.5

var carries := "orange"
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _off := Vector3.ZERO
var _t := 0.0
var _disc: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_disc = Vox.node([[Vector3.ZERO, Vector3(1.0, 0.10, 0.62), Color.WHITE], [Vector3.ZERO, Vector3(0.62, 0.10, 1.0), Color.WHITE], [Vector3.ZERO, Vector3(0.84, 0.10, 0.84), Color.WHITE]], 0.0)
	_disc.visible = false
	add_child(_disc)


func folds() -> bool: return false
func prompt(_who: String) -> String: return ""
func ask_word(_who: String) -> String: return ""
func lets_go() -> bool: return false
func off() -> Vector3: return _off
func apply(_old: Dictionary, _instant: bool) -> void: pass


func start(from: Vector3, to: Vector3, land: Vector3, col: Color) -> void:
	var p: Player = level.players[carries]
	if p.seat == self: # still on the way from the last one
		p.get_off(true)
	_from = from
	_to = to
	_off = land
	_t = 0.0
	_disc.material_override = Vox.glow(col, 1.7)
	p.sit_on(self)
	Sfx.play("whoosh", 1.25, -6.0, from)


func place() -> Transform3D:
	var d := _to - _from
	return Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), _from.lerp(_to, smoothstep(0.0, 1.0, _t)) + Vector3(0, 0.22, 0))


func _process(delta: float) -> void:
	var p: Player = level.players.get(carries)
	var on := p != null and p.seat == self
	_disc.visible = on
	if not on:
		return
	if p._hop >= 1.0:
		_t += delta * SPEED / maxf(_from.distance_to(_to), 1.0)
	_disc.global_position = place().origin - Vector3(0, 0.05, 0)
	_disc.rotation.y += delta * 3.0
	if _t >= 1.0:
		p.get_off()
