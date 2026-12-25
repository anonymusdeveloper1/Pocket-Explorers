class_name Parcel
extends Weight
## One of the parcels Captain Puff has stolen. There is only one at a time. Both explorers can carry
## it, and unlike other weights it has no pad of its own: it lies wherever it came down.
## state.at is "none" (he has it), "fall" (on its way from him to the floor), "ground" or "pad" (it
## lies at `pos`), "held", "scale" (in the cart), "shot" (from the ramp into the air), or "back" (it
## bounces back to the station). A flight goes from `from` to `pos` in the time from t0 to t1.

const PAPER := Color(0.80, 0.58, 0.34)
const BAND := Color(0.20, 0.42, 0.86)

var boss: CaptainPuff
var _trail := StormTrail.new(0.42, Color(1.0, 0.98, 0.90))
var _from := Vector3.ZERO ## the middle of it in the last picture


static func first() -> Dictionary:
	return {"at": "none", "by": "", "on": "", "pos": MailRail.STOP, "from": MailRail.STOP, "t0": 0.0, "t1": 0.0, "track": 0, "since": 0.0, "high": 4.0}


static func boxes(s := 1.0) -> Array:
	var b := [[Vector3(0, 0.40, 0), Vector3(0.80, 0.80, 0.80), PAPER], [Vector3(0, 0.40, 0), Vector3(0.84, 0.84, 0.20), BAND], [Vector3(0, 0.40, 0), Vector3(0.20, 0.84, 0.84), BAND],
		[Vector3(0, 0.86, 0), Vector3(0.22, 0.12, 0.22), Props.GOLD], [Vector3(0.17, 0.89, 0), Vector3(0.16, 0.14, 0.14), Props.GOLD], [Vector3(-0.17, 0.89, 0), Vector3(0.16, 0.14, 0.14), Props.GOLD],
		[Vector3(0.24, 0.62, 0.41), Vector3(0.20, 0.22, 0.03), Color(0.96, 0.94, 0.88)], [Vector3(-0.24, 0.22, 0.41), Vector3(0.22, 0.10, 0.03), Color(0.96, 0.94, 0.88)]]
	return b.map(func(q): return [q[0] * s, q[1] * s, q[2]])


func _ready() -> void:
	home = position
	_visual = Vox.node(boxes(), 0.04)
	add_child(_visual)
	add_child(_trail)
	visible = false


func lies() -> bool: return state.at in ["ground", "pad"]


func prompt(who: String) -> String:
	return "GRAB" if lies() and level.players[who].carrying == "" else ""


func host_use(who: String, down: bool) -> void:
	if state.at != "scale": # from the cart nobody takes it out again
		super(who, down)


func _put_down(who: String) -> void:
	super(who)
	if state.at == "scale":
		level.set_state(id, {"since": level.clock})


func apply(old: Dictionary, instant: bool) -> void:
	home = state.pos # wherever it was last
	super(old, instant)
	visible = state.at != "none"
	if instant or old.get("at", "") == state.at:
		return
	match state.at:
		"scale":
			Fx.sparkle(level, MailRail.STOP + Vector3(0, 1.0, 0), Props.GOLD, 14)
			_trail.clear()
		"ground":
			_trail.clear()
			if old.get("at", "") in ["fall", "back"]:
				Sfx.play("crate", 0.95, 2.0, state.pos)
				Fx.dust(level, state.pos, 14)
				Fx.ring(level, state.pos + Vector3(0, 0.08, 0), Color(1.0, 0.86, 0.45), 2.6, 0.5)
				_visual.scale = Vector3(1.35, 0.60, 1.35)
				_visual.create_tween().tween_property(_visual, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		"back":
			Sfx.play("whoosh", 0.95, 0.0, state.from)


func _process(delta: float) -> void:
	var mid := Vector3.INF
	var spin := 0.0
	match state.at:
		"held":
			super(delta)
			return
		"scale":
			global_transform = (level.parts[state.on] as MailRail).seat_at()
			_visual.position.y = 0.0
			return
		"fall", "back":
			var u := clampf((level.clock - float(state.t0)) / maxf(float(state.t1) - float(state.t0), 0.01), 0.0, 1.0)
			mid = (state.from as Vector3).lerp(state.pos + Vector3(0, MailRail.HALF, 0), u) + Vector3(0, float(state.high) * 4.0 * u * (1.0 - u), 0)
			spin = (1.0 - u) * (TAU if state.at == "fall" else TAU * 2.0)
		"shot":
			var t := level.clock - float(state.t0)
			mid = boss.in_flight(state.track, t)
			spin = -0.7 - t * 9.0
	if mid == Vector3.INF:
		_visual.position.y = 0.0
		return
	var way := (mid - _from) * Vector3(1, 0, 1)
	var side := Vector3.UP.cross(way).normalized() if way.length() > 0.001 else Vector3.RIGHT
	global_transform = Transform3D(Basis(side, spin), mid) * Transform3D(Basis(), Vector3(0, -MailRail.HALF, 0))
	_from = mid
	_trail.power = 1.0
	_trail.add(mid, delta)
