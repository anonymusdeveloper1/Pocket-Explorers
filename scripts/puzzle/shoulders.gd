class_name Shoulders
extends Seat
## The shoulders of an explorer (Midnight Meadow). A lighter one climbs up and goes wherever they go. The jump button gets
## them down again.

const TOP := {"orange": 0.65, "coral": 0.68, "cobalt": 0.82, "violet": 0.86} ## from the bone of the head to the top of the hat
const SEAT := {"orange": 0.49, "coral": 0.55, "cobalt": 0.42, "violet": 0.33} ## from the feet, as the game counts them, to what one sits on
const SINK := 0.07 ## a hat gives way a little

var carrier := "cobalt"
var _head := -1


func _ready() -> void:
	reach = 1.6
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func field() -> SpotField: return machine as SpotField
func me_() -> Player: return level.players.get(carrier)


func _process(_delta: float) -> void:
	if me_():
		global_position = me_().global_position


func _move(who: String) -> int: return TeamLogic.FOUR.find(who) * field().l().span() + field().l().many() + TeamLogic.FOUR.find(carrier)


func prompt(who: String) -> String:
	if not field().active() or level.stage != get_meta("stage", -1) or who == carrier or me_() == null or me_().seated():
		return ""
	return "CARRY ME" if not field().l().step(field().state.s, _move(who)).is_empty() else ""


func ask_word(_who: String) -> String: return "CARRY ME"


func host_use(who: String, down: bool) -> void:
	if down and prompt(who) != "":
		machine.press(who, _move(who))


func host_leave(who: String) -> void: machine.press(who, field().l().away(TeamLogic.FOUR.find(who)))
func apply(_old: Dictionary, _instant: bool) -> void: pass


## On top of the head, so that nobody sits inside a hat.
func place() -> Transform3D:
	var p := me_()
	var s := p.avatar.skeleton
	if _head < 0:
		_head = s.find_bone("Head")
	var up := (s.global_transform * s.get_bone_global_pose(_head)).origin
	var x := p.get_global_transform_interpolated().origin
	var deep := 0.45
	for q: Player in level.players.values():
		if q.seat == self:
			deep = SEAT[q.avatar.figure]
	return Transform3D(Basis(Vector3.UP, p.avatar.global_rotation.y), Vector3(lerpf(x.x, up.x, 0.6), up.y + TOP[p.avatar.figure] - SINK - deep, lerpf(x.z, up.z, 0.6)))


## Beside the carrier, where there is room.
func off() -> Vector3:
	var p := me_().global_position
	for d: Vector3 in [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		var to: Vector3 = p + d.normalized() * 1.0
		if me_().test_move(Transform3D(Basis(), p + Vector3(0, 0.1, 0)), to - p) or not level.on_way(to):
			continue
		return Vector3(to.x, level.walk_height(to.x, to.z) + 0.02, to.z)
	return p + Vector3(0, 0.05, 0)
