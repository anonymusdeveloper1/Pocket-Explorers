class_name Saddle
extends Seat
## One of the four seats on the giant frog. The part itself is the stone on the shore from which one gets on: there somebody
## presses RIDE. Up there the hand button makes the frog do what only they can.

const WORDS := ["HOP", "LEAP", "TURN", "TONGUE"]
const DEEP := 0.50 ## so much lower than the seat are the feet, as the game counts them


func _ready() -> void:
	reach = 1.5
	var c := Props.who_color(only)
	add_child(Vox.node([[Vector3(0, 0.05, 0), Vector3(1.15, 0.12, 1.15), Props.GREY], [Vector3(0, 0.10, 0), Vector3(0.90, 0.10, 0.90), c], [Vector3(0, 0.14, 0), Vector3(0.42, 0.06, 0.42), c.lightened(0.35)]], 0.03))


func pond() -> FrogPond: return machine as FrogPond
func by() -> String: return state.get("by", "")


func prompt(who: String) -> String:
	if pond().solved() or who != only:
		return ""
	if by() == who:
		return WORDS[index]
	return "RIDE" if by() == "" and pond().home() and not level.players[who].seated() else ""


func host_use(who: String, down: bool) -> void:
	if not down or prompt(who) == "":
		return
	if by() == who:
		pond().tap(who, index)
	else:
		level.set_state(id, {"by": who})


func host_leave(who: String) -> void:
	if by() != who:
		return
	if pond().home():
		level.set_state(id, {"by": ""})
	else:
		level.event.rpc("say", id, "You can only get off at the shore")


func apply(_old: Dictionary, instant: bool) -> void:
	seat_for(only, by() == only, instant)


func place() -> Transform3D:
	var t := pond().rig.back(index)
	return Transform3D(t.basis, t.origin - t.basis.y.normalized() * DEEP)


func off() -> Vector3:
	return pond().ashore(index) if pond().solved() else global_position + Vector3(0, 0.12, 0)
