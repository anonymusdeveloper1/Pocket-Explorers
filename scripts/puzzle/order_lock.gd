class_name OrderLock
extends Machine
## Dials in a row. Set the symbols in the order the clues describe, then check.
## Even places belong to Orange, odd ones to Coral.

var gap := 1.9
var _faces: Array = []
var _lamps: Array = []


class Rules extends Logic:
	var clues: Clues

	static func from(c: Clues) -> Rules:
		var r := Rules.new()
		r.clues = c
		r.cfg = c.cfg
		return r

	func start() -> Array:
		var a := []
		for i in clues.n:
			a.append((cfg.answer[i] + 1 + i % 2) % clues.n)
		return a + [0]
	func moves() -> int: return clues.n + 1
	func who(m: int) -> String: return "" if m == clues.n else ("orange" if m % 2 == 0 else "coral")
	func step(s: Array, m: int) -> Array:
		var r := s.duplicate()
		if m < clues.n:
			r[m] = (r[m] + 1) % clues.n
			r[clues.n] = 0
		else:
			r[clues.n] = 1
		return r
	func won(s: Array) -> bool: return s[clues.n] == 1 and s.slice(0, clues.n) == cfg.answer
	func solve(from_s: Array, _cap := 0, _b: Array = []) -> Array:
		var out := []
		for i in clues.n:
			for k in posmod(cfg.answer[i] - from_s[i], clues.n):
				out.append(i)
		return out + [clues.n]


func _ready() -> void:
	pass


func place(i: int) -> Vector3:
	return Vector3((i - (rounds[0].clues.n - 1) * 0.5) * gap, 0, 0)


func _load_round(_instant: bool) -> void:
	if _faces.size() > 0:
		return
	for i in rounds[0].clues.n:
		var c := Props.who_color("orange" if i % 2 == 0 else "coral")
		var p := place(i)
		add_child(Vox.node([[p + Vector3(0, 0.75, -0.9), Vector3(1.5, 1.5, 0.5), Props.GREY], [p + Vector3(0, 1.5, -0.9), Vector3(1.6, 0.18, 0.6), c], [p + Vector3(0, 0.78, -0.63), Vector3(1.15, 1.15, 0.08), Color(0.10, 0.16, 0.22)]], 0.05))
		var holder := Node3D.new()
		holder.position = p + Vector3(0, 0.78, -0.55)
		add_child(holder)
		_faces.append(holder)
		var num := Glyphs.label(str(i + 1), 0.55)
		num.position = p + Vector3(0, 1.95, -0.9)
		add_child(num)
		body(Vector3(1.6, 1.6, 0.6), p + Vector3(0, 0.8, -0.9))


func _show(old: Array, instant: bool) -> void:
	for i in _faces.size():
		var f: Node3D = _faces[i]
		if f.get_meta("k", -1) != state.s[i]:
			f.set_meta("k", state.s[i])
			clear(f)
			f.add_child(Glyphs.node(state.s[i], 0.85))
			if not instant:
				Sfx.play("dial", 1.0, 0.0, global_position)
				f.scale = Vector3(1, 0.1, 1)
				f.create_tween().tween_property(f, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not instant and state.s[-1] == 1 and old[-1] == 0 and not logic().won(state.s):
		Sfx.play("wrong", 1.0, 0.0, global_position)
		level.shake(0.15)
		level.toast.emit("Not the right order. Compare your clues again")


func move_time() -> float: return 0.12 if state.s[-1] == 0 else 0.8


## Clue lines for one explorer, in words that fit the place.
static func lines(c: Clues, who: String, time := false) -> Array:
	var out := []
	for k: Array in c.cfg[who]:
		var a: int = k[1]
		match k[0]:
			"left": out.append([a, "comes some time before" if time else "is somewhere left of", k[2]])
			"just": out.append([a, "comes right before" if time else "is directly left of", k[2]])
			"next": out.append([a, "is right before or after" if time else "is next to", k[2]])
			"apart": out.append([a, "is not right before or after" if time else "is not next to", k[2]])
			"gap": out.append([a, "and", k[2], "have exactly %d between them" % k[3]])
			"not": out.append([a, "is not number %d" % (k[2] + 1)])
			"mid": out.append([a, "is neither first nor last"])
	return out
