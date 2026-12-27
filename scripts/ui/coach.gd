class_name Coach
extends FirstSteps
## The hand of the tutorial. For every lesson it shows what a finger does, until you do it yourself. It brings the buttons
## in one after the other, puts a big tick after each lesson, and holds the key that ends the tutorial.

signal leave ## SKIP was tapped

const WORDS := {"walk": "Push the stick", "look": "Drag here", "jump": "Run and jump", "hold": "Keep it pressed", "use": "Tap here", "tap": "Tap the same sign", "compass": "Tap here", "show": "Tap here", "close": "Tap here"}
const WORDS_OFF := {"walk": Vector2(24, -176), "look": Vector2(0, 158), "jump": Vector2(-20, -150), "hold": Vector2(-60, -190), "use": Vector2(-60, -170), "compass": Vector2(70, 124), "show": Vector2(0, 150), "close": Vector2(0, 132), "tap": Vector2(0, -44)}
const YES := 1.25 ## seconds the tick is there
const HAND := 118.0
const READS := 7.0 ## seconds a card with help has been open, then the hand shows how it goes on
const HESITATES := 5.0 ## seconds without a step, then the hand shows which way it goes
const COMPARE := 5.0 ## seconds to find the right one of the three signs yourself, then the hand taps it

var hud: Hud
var _yes := 9.0 ## seconds since a lesson was done...
var _which := 0 ## ...and which one
var _idle := 0.0 ## seconds in which you have not done what the hand shows
var _still := 0.0 ## seconds in which you have not taken a step
var _open_for := 0.0 ## seconds the card with the help is open
var _fresh := "" ## a button that has just come...
var _fresh_for := 0.0 ## ...and how much longer it sends out rings
var _straighten := 0.0 ## the camera still turns back to the front so much longer
var _you := 0.0 ## how much of the sign over your own explorer there is
var _to := Vector2.ZERO ## the way the hand pushes the stick...
var _via := Vector3.INF ## ...the place on the way it means...
var _via_for := 0.0 ## ...and how much longer that holds, before it looks again
var _run_up := 0.0 ## seconds between the push and the jump: at the water both thumbs go down together
var _run_free := true ## nothing stands between you and the other bank...
var _run_look := 0.0 ## ...looked up now and then


func _ready() -> void:
	super()
	for q: Array in Tutorial.LESSONS:
		if q[3] != "":
			controls.later[q[3]] = true
	(level as Tutorial).learned.connect(func(n: int):
		_which = n
		_yes = 0.0
		_straighten = 1.6 if Tutorial.LESSONS[n][0] == "look" else 0.0
		hud.drop_bubble() # what belongs to this lesson is said
		Settings.buzz(40)
		Sfx.play("points", 0.94 + 0.03 * n, -2.0))


## A tick is on the screen: nothing new begins as long as you look at it.
func cheering() -> bool: return _yes < YES


## The button that sends out rings.
func button() -> String:
	if _fresh_for > 0.0:
		return _fresh
	return {"jump": "jump", "hold": "use", "use": "use"}.get(_now, "") if _alpha > 0.1 else ""


## Where SKIP is. Nowhere while a card with help is open: that needs the place.
func skip_place() -> Rect2:
	if level.done or not level.started or hud._note.seen() > 0.05:
		return Rect2()
	return Rect2(size.x - controls._m.z - 298.0, 42.0, 164.0, 68.0)


func _process(delta: float) -> void:
	if not is_instance_valid(level) or not level.is_inside_tree(): # it is being taken down
		return
	_t += delta
	_yes += delta
	_fresh_for -= delta
	_bring()
	var n := _wanted()
	if n in ["walk", "jump"] and level.me().move.length() < 0.3: # what comes is easier to see from the front, and the way of the hand is right only as long as the camera does not turn
		_straighten = maxf(_straighten, 0.1)
	if _straighten > 0.0 and not cheering():
		_straighten = _straighten - delta if controls._look_id < 0 else 0.0
		level.cam_yaw = lerpf(level.cam_yaw, 0.0, 1.0 - exp(-4.0 * delta))
		level.cam_tilt = lerpf(level.cam_tilt, 0.0, 1.0 - exp(-4.0 * delta))
	if n != _now and _alpha <= 0.01:
		_now = n
		_t = 0.0
		_idle = -0.15
	_you = move_toward(_you, 1.0 if (level as Tutorial).now() == "walk" and level.clock > 0.9 and not hud._card.is_large() and not cheering() else 0.0, delta * 4.0)
	_still = 0.0 if level.me().move.length() > 0.2 or level.me().holding != "" else _still + delta
	_idle = -1.2 if _doing() else _idle + delta
	_via_for -= delta
	_open_for = _open_for + delta if hud._note.shown() else 0.0
	_run_look -= delta
	if _run_look <= 0.0 and level.me().is_on_floor():
		_run_look = 0.5
		_run_free = hud.guide.free_run(level.me().global_position, (level as Tutorial).to_the_water(), 3.6)
	if _alpha <= 0.01:
		_via_for = 0.0
	_alpha = move_toward(_alpha, 1.0 if n != "" and n == _now and _idle > 0.0 else 0.0, delta * 5.0)
	queue_redraw()


## The button of this lesson comes.
func _bring() -> void:
	var t := level as Tutorial
	if not t.here() or cheering():
		return
	for q: Array in Tutorial.LESSONS.slice(0, t.lesson + 1):
		if controls.later.erase(q[3]) and q[3] in ["jump", "use"]: # the others are only there from now on
			_fresh = q[3]
			_fresh_for = 3.0
			Sfx.play("open")


func _wanted() -> String:
	if cheering() or hud._card.is_large() or hud._menu or level.me().down: # who sits on the floor can only wait
		return ""
	var g := (level as Tutorial).gesture()
	if g == "jump" and not _run_free: # first to where one can run
		g = ""
	if hud._note.seen() > 0.0: # a card is open
		if g == "tap" and _clear_of_card():
			return "tap"
		if g == "compass" and hud._note.eye.size.x > 0.0:
			return "show"
		return "" if _open_for < READS else ("show" if hud._note.eye.size.x > 0.0 else "close")
	if g == "tap" and not range(3).all(func(i): return Rect2(Vector2.ZERO, size).grow(-40.0).has_point(_sign(i))): # they are not in the picture: back to them, and the camera to the front
		g = ""
		_straighten = maxf(_straighten, 0.1)
	return "walk" if g == "" and _still > HESITATES and _where_to() != Vector3.INF else g


## Where the stick should lead now: out of a red ring, or to what is lit up. Vector3.INF when you are there.
func _where_to() -> Vector3:
	var t := level as Tutorial
	var me := t.me().global_position
	var a: Tutorial.Apples = t.parts.apples
	if a.busy() and a.ring.has(me, 0.3):
		return a.ring.way_out(me, 0.9)
	var to := t.goal()
	if t.at_the_brooks(): # straight over; and before that only as far as the water
		to = Vector3(to.x, 1, me.z) if _now == "jump" else to - Vector3(5.6, 0, 0)
	if to == Vector3.INF and hud.guide.left > 0.3:
		to = hud.guide.first()
	return to if to == Vector3.INF or Vector2(to.x - me.x, to.z - me.z).length() > 1.4 else Vector3.INF


## The next corner on the way there: the hand leads round a post and over the bridge, like the footsteps.
func next_corner() -> Vector3:
	if _via_for <= 0.0:
		_via_for = 0.4
		_via = _where_to()
		var a: Tutorial.Apples = level.parts.apples
		var me := level.me().global_position
		if _via != Vector3.INF and _now != "jump" and not (a.busy() and a.ring.has(me, 0.3)):
			_via = hud.guide.toward(me, _via)
	return _via


## Are the three signs beside the open card, and not behind it?
func _clear_of_card() -> bool:
	return range(3).all(func(i): return not hud._note.place.grow(20.0).has_point(_sign(i)))


## Are you at it already?
func _doing() -> bool:
	match _now:
		"walk":
			return level.me().move.length() > 0.3
		"look":
			return controls._look_id >= 0
		"jump": # only jumping, or only running, does not help
			return level.me().move.length() > 0.3 and (level.me().jump_held or not level.me().is_on_floor())
		"hold", "use":
			return controls._use_id >= 0 or controls._keys_use
	return false


# --- Drawing ---------------------------------------------------------------------------------------

func _draw() -> void:
	if not is_instance_valid(level) or not level.is_inside_tree():
		return
	_skip_key()
	_that_is_you()
	if cheering():
		_tick()
	if _alpha <= 0.01 or _now == "":
		return
	var a := _alpha
	var long := 4.8 if _now == "hold" else 2.3
	var k := fmod(_t, long) / long
	var on := smoothstep(0.0, 0.10, k) * (1.0 - smoothstep(0.88, 1.0, k)) # the hand comes and goes
	var at := _spot()
	var hand := at
	match _now: # what else moves there, and where the hand is
		"walk":
			hand = _push_stick(k, a)
		"look":
			_trail(at - Vector2(104, 0), at + Vector2(104, 0), a, true)
			hand = at - Vector2(104.0 * cos(k * TAU), 0)
			on = 1.0
		"hold": # goes down, and stays down for as long as Coral needs. The ring runs round and is never full: that would look like finished
			var down := smoothstep(0.05, 0.10, k) * (1.0 - smoothstep(0.91, 0.96, k))
			hand = at + Vector2(20, 34) * (1.0 - down)
			on = 1.0
			if down > 0.5:
				draw_arc(at, 97.0, 0, TAU, 56, Color(RoundKey.LINE, 0.55 * a), 15.0, true)
				for i in 3:
					draw_arc(at, 97.0, _t * 3.0 + TAU * i / 3.0, _t * 3.0 + TAU * (i + 0.55) / 3.0, 20, Color(UI.GOLD, a), 10.0, true)
		"jump": # one thumb runs, and while it does the other one jumps: sooner or later, as far as the water is away
			if k < 0.05:
				_run_up = clampf(((level as Tutorial).to_the_water() - 0.75) / Player.SPEED + 0.08, 0.0, 0.85)
			var go := 0.14 + _run_up / long
			var push := smoothstep(go, go + 0.06, k) * (1.0 - smoothstep(0.78, 0.86, k))
			hand = at + Vector2(20, 34) * (1.0 - push)
			on = 1.0
			if level.me().move.length() < 0.3:
				Icons.draw(self, "point", _push_stick(k, a) + Vector2(HAND * 0.16, HAND * 0.44), HAND, Color(1, 1, 1, a * smoothstep(0.0, 0.10, k) * (1.0 - smoothstep(0.88, 1.0, k))))
			if k > go + 0.04:
				RoundKey.wave(self, at, 62.0, UI.GOLD, (1.0 - (k - go - 0.04) / (0.96 - go)) * a)
		"tap" when _compares(): # one of these three: which one stands on your sign
			for i in 3:
				RoundKey.wave(self, _sign(i), 58.0, UI.GOLD, (1.0 - k) * a)
			_say(at, a)
			return
		_: # taps
			var push := smoothstep(0.28, 0.40, k) * (1.0 - smoothstep(0.55, 0.72, k))
			hand = at + Vector2(20, 34) * (1.0 - push)
			on = 1.0
			if k > 0.38:
				RoundKey.wave(self, at, {"compass": 58.0, "show": 78.0, "close": 44.0, "tap": 66.0}.get(_now, 82.0), UI.GOLD, (1.0 - (k - 0.38) / 0.62) * a)
	Icons.draw(self, "point", hand + Vector2(HAND * 0.16, HAND * 0.44), HAND, Color(1, 1, 1, a * maxf(on, 0.0)))
	_say(at, a)


## The stick is dragged to where the way goes. Returns where the finger is.
func _push_stick(k: float, a: float) -> Vector2:
	var way := next_corner()
	var me := level.me().global_position
	var d := (Vector2(way.x - me.x, way.z - me.z) if way != Vector3.INF else Vector2.RIGHT).normalized().rotated(level.eye.heading())
	_to = d if _t < 0.1 or _to == Vector2.ZERO else _to.slerp(d, 0.1)
	var at := controls._stick_center()
	var to := at + _to.normalized() * 82.0
	_trail(at, to, a)
	return at.lerp(to, smoothstep(0.14, 0.42 if _now != "jump" else 0.22, k))


## Where the big sign over one of Coral's buttons is on the screen.
func _sign(i: int) -> Vector2: return level.cam.unproject_position(level.parts["k%d" % i].global_position + Vector3(0, 1.9, 0))


## There is time to look at the signs yourself, as long as nothing was wrong.
func _compares() -> bool: return _t < COMPARE and (level as Tutorial).wrong == 0


## What the finger goes to.
func _spot() -> Vector2:
	match _now:
		"walk":
			return controls._stick_center()
		"look":
			return Vector2(size.x * (0.40 if Settings.left_handed else 0.60), size.y * 0.66)
		"jump":
			return controls._jump_center()
		"compass":
			return compass.position + TaskCard.COMPASS
		"show":
			return hud._note.eye.get_center()
		"close":
			return hud._note.cross
		"tap":
			return _sign((level as Tutorial).answer)
	return controls._use_center()


## On a computer also the key.
func _key(what: String) -> String: return {"walk": "W A S D", "jump": "SPACE", "hold": "E", "use": "E"}.get(what, "") if not OS.has_feature("mobile") else ""


## [the box, the words in it, the key in it]
func _words_size(what: String) -> Vector3:
	var f := UI.title_font()
	var w := f.get_string_size(WORDS[what], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var kw := f.get_string_size(_key(what), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 18.0 if _key(what) != "" else 0.0
	return Vector3(w + kw + 44.0, w, kw)


func _words_at(mid: Vector2, wide: Vector3) -> Rect2:
	var box := Vector2(wide.x, 62.0)
	return Rect2((mid - box * 0.5).clamp(Vector2(14, 14), size - box - Vector2(14, 14)), box)


## Two or three words beside the hand.
func _say(at: Vector2, a: float) -> void:
	var words: String = WORDS[_now]
	var key := _key(_now)
	var wide := _words_size(_now)
	var w := wide.y
	var kw := wide.z
	var off: Vector2 = WORDS_OFF[_now]
	if _now == "walk" and Settings.left_handed: # the way always goes to the right: over a stick at that side the words would hide it
		off = Vector2(-wide.x * 0.5 - 128.0, 44.0)
	if _now == "tap":
		at = _middle_of_three()
	var r := _words_at(at + off, wide)
	KitBox.stamp(get_canvas_item(), "paper", r, Color(1, 1, 1, a))
	UI.write(self, words, Rect2(r.position + Vector2(20, 0), Vector2(w + 4.0, 53)), 26, Color(UI.INK, a), Color.TRANSPARENT, HORIZONTAL_ALIGNMENT_LEFT)
	if key != "":
		var b := Rect2(r.position + Vector2(w + 30.0, 13), Vector2(kw, 28))
		draw_rect(b, Color(UI.INK, 0.14 * a))
		UI.write(self, key, b, 18, Color(UI.INK, 0.75 * a))


## Over the signs: in front of them stands Coral, and there is what she says.
func _middle_of_three() -> Vector2:
	return level.cam.unproject_position(level.parts.k1.global_position + Vector3(0, 2.9, -0.4))


func _skip_key() -> void:
	var r := skip_place()
	if r.size.x <= 0.0:
		return
	KitBox.stamp(get_canvas_item(), "paper", r)
	UI.write(self, "SKIP", Rect2(r.position + Vector2(20, 0), Vector2(74, 59)), 25, UI.INK, Color.TRANSPARENT, HORIZONTAL_ALIGNMENT_LEFT)
	Icons.draw(self, "skip", r.position + Vector2(126, 29), 42.0)


## At the very beginning: which of the two is you?
func _that_is_you() -> void:
	if _you <= 0.0 or level.done:
		return
	var p := level.cam.unproject_position(level.me().get_global_transform_interpolated().origin + Vector3(0, 2.2, 0))
	p.y -= 6.0 * absf(sin(level.clock * 4.0)) + 8.0
	var r := Rect2(p - Vector2(46, 44), Vector2(92, 42))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -6), p + Vector2(13, -6), p + Vector2(0, 13)]), Color(RoundKey.LINE, _you))
	KitBox.stamp(get_canvas_item(), "chip_gold", r, Color(1, 1, 1, _you))
	UI.write(self, "YOU", Rect2(r.position, r.size - Vector2(0, 3)), 25, Color(UI.INK, _you))


## The lesson that is done, with a big tick on it.
func _tick() -> void:
	var u := minf(_yes / 0.30, 1.0)
	var grow := sin(u * PI * 0.62) / sin(PI * 0.62)
	var a := 1.0 - smoothstep(YES - 0.25, YES, _yes)
	var c := Vector2(size.x * 0.5, 232.0)
	RoundKey.disc(self, c + Vector2(0, 5), 92.0 * grow, Color(0.03, 0.02, 0.03, 0.30 * a))
	RoundKey.disc(self, c, 92.0 * grow, Color(RoundKey.LINE, a))
	RoundKey.disc(self, c, 84.0 * grow, Color(RoundKey.FACE, a))
	PicRow.one(self, Tutorial.LESSONS[_which][2], c, 118.0 * grow, a)
	var late := clampf((_yes - 0.18) / 0.26, 0.0, 1.0)
	if late > 0.0:
		Icons.draw(self, "yes", c + Vector2(66, 60), 82.0 * sin(late * PI * 0.62) / sin(PI * 0.62), Color(1, 1, 1, a))
	RoundKey.wave(self, c, 92.0, UI.GOLD, maxf(1.0 - _yes / 0.8, 0.0) * a)
