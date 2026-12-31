class_name Stool
extends Seat
## One of the cushions on the big leaf. From the rim one gets onto the nearest one with SIT. From there the stick leads to the
## next free one in that direction, and jump leads back to the rim.

const DEEP := 0.46

var slot := 0


func _ready() -> void:
	index = -5
	reach = 6.4 # every free one on this side of the leaf; the nearest counts


func leaf() -> LeafFloor: return machine as LeafFloor


func prompt(who: String) -> String:
	return "SIT" if not level.players[who].seated() and leaf().can(who, leaf().move_of(who, slot)) and leaf().is_free(slot) else ""


func host_use(who: String, down: bool) -> void:
	if down and prompt(who) != "":
		machine.tap(who, leaf().move_of(who, slot))


func apply(_old: Dictionary, _instant: bool) -> void: pass
func place() -> Transform3D:
	var t := leaf().cushion(slot)
	return Transform3D(t.basis, t.origin - t.basis.y.normalized() * DEEP)


func off() -> Vector3: return leaf().rim(slot)
func host_leave(who: String) -> void: machine.tap(who, leaf().move_of(who, -1))


func pushed(who: String, dir: Vector3) -> void:
	var to := leaf().next_to(slot, dir)
	if to >= 0:
		level.change_seat(machine.id, leaf().move_of(who, to))
	else:
		level.me().avatar.kick(1.4)
		Sfx.play("bump", 1.2, -6.0, global_position)
