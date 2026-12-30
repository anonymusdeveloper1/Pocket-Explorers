class_name HighFive
extends Part
## Just for fun, and it always takes both: one raises a hand, the friend claps it. It stands between the two
## explorers wherever they go. It never comes before anything that matters, see `Level.toy`.

const NEAR := 2.0 ## so close together they have to stand
const WAITS := 5.0 ## seconds a hand stays up

var _left := 0.0
var _rest := 0.0
var _sign := Node3D.new() ## over the raised hand, for the friend


func _ready() -> void:
	reach = 1.7
	_sign.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sign.visible = false
	add_child(_sign)
	Glyphs.row(_sign, ["highfive"], 0.80)


func _hands_free(who: String) -> bool:
	var p: Player = level.players[who]
	return not (p.down or p.frozen or p.holding != "" or p.carrying != "" or p.mount or p.cling or p.aim_on or p.tool_on) and p.platform_id == ""


## Can the two do it here and now? far: how far apart they may be
func fits(far := NEAR) -> bool:
	if level.done or not level.started or level.players.size() < 2 or level.fighting() or not _hands_free("orange") or not _hands_free("coral"):
		return false
	var a: Vector3 = level.players.orange.global_position
	var b: Vector3 = level.players.coral.global_position
	return absf(a.y - b.y) < 0.8 and Vector2(a.x - b.x, a.z - b.z).length() < far and level.on_way((a + b) * 0.5) # no hop into the water between them


func prompt(who: String) -> String:
	if state.up == who or _rest > 0.0 or not fits():
		return ""
	return "HIGH FIVE" if state.up == "" else "CLAP"


## Does the friend hold up a hand for this explorer?
func asks(who: String) -> bool: return state.up == level.other(who) and fits()


func host_use(who: String, down: bool) -> void:
	if not down or _rest > 0.0 or state.up == who or not fits(NEAR + 1.0): # the host sees the guest a moment late
		return
	if state.up == "":
		_left = WAITS
		level.set_state(id, {"up": who})
	else:
		level.set_state(id, {"up": "", "n": state.n + 1})


func apply(old: Dictionary, instant: bool) -> void:
	if instant:
		return
	if state.n != old.n:
		_clap()
	elif state.up != "" and state.up != old.up:
		var p: Player = level.players[state.up]
		p.avatar.kick(2.4)
		p.step_to(level.players[level.other(state.up)].global_position, 9.0) # only turns to the friend
		Sfx.play("cloth", 1.15, 2.0, p.global_position)
		if state.up != level.active:
			Settings.buzz(25)


## Both hop toward each other and clap in the air.
func _clap() -> void:
	_rest = 1.3
	var a: Player = level.players.orange
	var b: Player = level.players.coral
	var mid := (a.global_position + b.global_position) * 0.5
	var out := a.hop_to(mid, 0.47) * 0.36 # there the hands meet
	b.hop_to(mid, 0.47)
	await get_tree().create_timer(0.17, false).timeout
	if not is_inside_tree():
		return
	mid = (a.global_position + b.global_position) * 0.5
	Sfx.play("clap", 1.0, 0.0, mid)
	Settings.buzz(45)
	Fx.sparkle(level, mid + out + Vector3(0, 1.25, 0), Props.ORANGE, 14)
	Fx.sparkle(level, mid + out + Vector3(0, 1.25, 0), Props.CORAL, 14)
	Fx.ring(level, Vector3(mid.x, minf(a.global_position.y, b.global_position.y) + 0.06, mid.z), Color(1, 0.86, 0.4, 0.8), 2.2, 0.4)


func _physics_process(delta: float) -> void:
	if level.players.size() < 2:
		return
	global_position = (level.players.orange.global_position + level.players.coral.global_position) * 0.5
	_rest -= delta
	for who: String in level.players:
		level.players[who].hand_up = state.up == who
	if state.up != "" and level.is_host():
		_left -= delta
		if _left <= 0.0 or not fits(NEAR + 1.0):
			level.set_state(id, {"up": ""})


func _process(_delta: float) -> void:
	_sign.visible = state.up != ""
	if _sign.visible:
		var p: Player = level.players[state.up]
		_sign.global_position = p.get_global_transform_interpolated().origin + Vector3(0, 2.95 + 0.06 * sin(Time.get_ticks_msec() * 0.008), 0)
