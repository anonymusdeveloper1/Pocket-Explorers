class_name Grip
extends Seat
## Where an explorer stands who holds the baby penguin (TossField): they can't walk with it. The stick turns them, the hand button
## throws, the jump button puts it down, and then it waddles back to where it began.

var holder := "orange"
var cell := 0
var _yaw := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func field() -> TossField: return machine as TossField
func folds() -> bool: return false
func clip() -> String: return "carry_idle"
func off() -> Vector3: return field().stand_at(cell)
func prompt(who: String) -> String: return "THROW" if who == holder and field().holds() == holder else ""
func ask_word(who: String) -> String: return prompt(who)
func apply(_old: Dictionary, _instant: bool) -> void: pass


func host_use(who: String, down: bool) -> void:
	if down and prompt(who) != "":
		field().tap(who, TossField.THROW)


func host_leave(who: String) -> void:
	if field().holds() == who:
		field().tap(who, 4 + TeamLogic.FOUR.find(who))


func pushed(_who: String, dir: Vector3) -> void:
	var d := (0 if dir.x > 0.0 else 2) if absf(dir.x) > absf(dir.z) else (1 if dir.z > 0.0 else 3)
	if d != field().state.get("dir", 0):
		level.change_seat(machine.id, TossField.TURN + d)


func _process(delta: float) -> void:
	var to := TossField.yaw_of(field().state.get("dir", 0))
	_yaw = lerp_angle(_yaw, to, 1.0 - exp(-14.0 * delta))


func place() -> Transform3D: return Transform3D(Basis(Vector3.UP, _yaw), field().stand_at(cell))
