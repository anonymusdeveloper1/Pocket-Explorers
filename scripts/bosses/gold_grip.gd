class_name GoldGrip
extends Part
## The place on the floor under the golden thing of a boss, for the hand. A boss itself can't have a
## button: it lies at the origin of the world, and its golden thing hangs too high.

var boss: Boss


func _ready() -> void:
	reach = 2.1


func _process(_delta: float) -> void:
	if boss and boss.visible and boss.rig:
		global_position = boss.grip_at()


func prompt(who: String) -> String: return boss.grip_word(who, id) if boss else ""


func host_use(who: String, down: bool) -> void:
	if down and prompt(who) != "":
		boss.gripped(who, id)
