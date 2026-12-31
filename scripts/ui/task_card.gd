class_name TaskCard
extends Control
## The task at the upper left: what to do as a row of pictures, the sentence small below it, and the stages as tiles: done,
## now, later, and the crown for the boss. It folds into the compass. The compass opens the hint card; when nothing has
## happened for a while it says so with a bulb.

const PX := 60.0 ## height of the pictures
const LEFT := 106.0
const HIGH := 104.0
const COMPASS := Vector2(46, 50)
const LONG := 80.0 ## seconds with the same task until the compass offers help
const HELD := [0.24, 1.75, 0.5] ## seconds: it pops up in the middle, stays there, and flies to its place
const LARGE := 1.65

var level: Level
var text := ""
var _told := "" ## the same with the names of those who play
var pics: Array = []
var news := false ## a task you have not seen yet, while it is folded
var open := 1.0 ## how far it is unfolded
var covered := 0.0 ## a card with help covers this place
var wide := 420.0 ## where its right end is
var _big := PX
var _letters := 20
var _since := 9.0 ## seconds since the task is new
var _stuck := 0.0
var _hop := 0.0
var _seen := [] ## what it looked like when it was painted last
var offer := "" ## a small picture on the compass: there is something to see
var home := Vector2.ZERO ## its place
var _held := 99.0 ## seconds since it was held up large in the middle, see `hold_up`


func _init(l: Level) -> void:
	level = l
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Another task. True when it really is a new one.
func put(t: String) -> bool:
	if t == text:
		return false
	text = t
	pics = Phrases.pictures(t, level, level.active)
	t = Cast.tell(t)
	_told = t
	_big = PX
	while PicRow.wide(pics, _big) > 420.0:
		_big -= 1.0
	_letters = 20
	var f := UI.body_font()
	while _letters > 14 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters).x > 420.0:
		_letters -= 1
	wide = maxf(LEFT + maxf(maxf(PicRow.wide(pics, _big), f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters).x), 190.0) + 62.0, 300.0)
	_since = 0.0
	_stuck = 0.0
	return true


## In the tutorial the task always stays on the screen, whatever the settings say.
func pinned() -> bool: return Settings.task_open or level is Tutorial
## A new lesson: the task is shown large in the middle, then it flies to where it always is.
func hold_up(late := 0.0) -> void: _held = -late
func is_large() -> bool: return _held < HELD[1] + HELD[2] * 0.7
func helped() -> void: _stuck = 0.0
func offers_help() -> bool: return _stuck > LONG
## Places inside the card, for fingers.
func sheet() -> Rect2: return Rect2(40, 0, wide - 40, HIGH)
func cross() -> Vector2: return Vector2(wide - 28.0, 28.0)


func jump() -> void: _hop = 1.0


func _process(delta: float) -> void:
	open = move_toward(open, 1.0 if pinned() else 0.0, delta * 5.0)
	if _held < 9.0:
		_held = _held + delta if is_large() or _held < HELD[1] + HELD[2] else 99.0
		var k := 1.0 - smoothstep(0.0, 1.0, (_held - HELD[1]) / HELD[2])
		var pop := sin(clampf(_held / HELD[0], 0.0, 1.0) * PI * 0.62) / sin(PI * 0.62)
		scale = Vector2.ONE * lerpf(1.0, LARGE * maxf(pop, 0.01), k)
		position = home.lerp(Vector2((get_parent_control().size.x - (wide + 6.0) * scale.x) * 0.5, 262.0 - 60.0 * scale.y), k)
	_since += delta
	_hop = maxf(_hop - delta * 1.8, 0.0)
	_stuck += delta if not level is Tutorial else 0.0
	if offers_help() and fmod(_stuck, 6.0) < delta:
		_hop = 1.0
	var look := [open, covered, level.stage, level.fighting(), level.solved(2) if level.stage == 2 else false, offer, (level as Tutorial).lesson if level is Tutorial else 0]
	if look != _seen or _since < 1.6 or _hop > 0.0 or news or offers_help(): # otherwise nothing moves
		_seen = look
		queue_redraw()


func _draw() -> void:
	var k := smoothstep(0.0, 1.0, open)
	var a := 1.0 - covered
	if a <= 0.01:
		return
	if k > 0.01:
		var pop := 1.0 + 0.05 * sin(clampf(_since / 0.35, 0.0, 1.0) * PI)
		draw_set_transform(Vector2(40.0 * (1.0 - pop) - 46.0 * (1.0 - k), HIGH * 0.5 * (1.0 - pop)), 0.0, Vector2(pop, pop))
		KitBox.stamp(get_canvas_item(), "navy", sheet(), Color(1, 1, 1, 0.90 * k * a))
		if _since < 1.2: # new: it lights up
			draw_rect(Rect2(52, 6, wide - 64, HIGH - 22), Color(1.0, 0.86, 0.35, 0.30 * (1.0 - _since / 1.2) * k * a))
		PicRow.paint(self, pics, Vector2(LEFT, 40), _big, k * a, _since)
		var f := UI.body_font()
		draw_string(f, Vector2(LEFT + 1, 88.0), _told, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters, Color(0.02, 0.10, 0.12, 0.7 * k * a))
		draw_string(f, Vector2(LEFT, 86), _told, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters, Color(UI.CREAM, k * a))
		_stages(k * a)
		if not level is Tutorial:
			RoundKey.cross(self, cross(), 14.0, Color(0.13, 0.36, 0.41), k * a)
		draw_set_transform(Vector2.ZERO)
	var s := 94.0 * (lerpf(0.90, 1.0, k) + 0.16 * absf(sin(_hop * TAU)) * _hop)
	RoundKey.disc(self, COMPASS + Vector2(0, 5), s * 0.49, Color(0.03, 0.02, 0.03, 0.34 * a))
	Icons.draw(self, "compass", COMPASS, s, Color(1, 1, 1, a))
	if news:
		var c := COMPASS + Vector2(34, -34)
		RoundKey.disc(self, c, 14.0 + sin(Time.get_ticks_msec() * 0.006) * 1.2, Color(0.27, 0.14, 0.11, a))
		RoundKey.disc(self, c, 10.5, Color(UI.GOLD, a))
	elif offers_help():
		PicRow.badge(self, "bulb", COMPASS + Vector2(32, 30), 40.0 + 2.0 * sin(Time.get_ticks_msec() * 0.006), a)
	elif offer != "":
		Icons.draw(self, offer, COMPASS + Vector2(33, 31), 38.0, Color(1, 1, 1, a))


## The tutorial has no boss and no stages that matter, but one small tile for every lesson.
func _lessons(a: float) -> void:
	var now := (level as Tutorial).lesson
	var w := minf(29.0, (wide - LEFT - 30.0) / Tutorial.LESSONS.size())
	for i in Tutorial.LESSONS.size():
		var r := Rect2(LEFT + i * w, HIGH - 9.0, w - 3.0, 25)
		KitBox.stamp(get_canvas_item(), "chip_green" if i < now else ("chip_gold" if i == now else "chip_grey"), r, Color(1, 1, 1, a))
		if i < now:
			Icons.draw(self, "check", r.get_center() - Vector2(0, 1), 17.0, Color(1, 1, 1, a))


## Done, now, later. The last one is the boss.
func _stages(a: float) -> void:
	if level is Tutorial:
		_lessons(a)
		return
	var fight: bool = level.stage == 2 and (level.fighting() or level.puzzle_done(2) or level is Cliff and (level as Cliff).section() == null)
	var now := 3 if fight else level.stage
	for i in 4 if level.has_boss() else 3:
		var r := Rect2(LEFT + i * 37.0, HIGH - 11.0, 33, 29)
		var done: bool = i < now or level.done or i == 3 and fight and level.solved(2)
		KitBox.stamp(get_canvas_item(), "chip_green" if done else ("chip_gold" if i == now else "chip_grey"), r, Color(1, 1, 1, a))
		if done:
			Icons.draw(self, "check", r.get_center() - Vector2(0, 1), 21.0, Color(1, 1, 1, a))
		elif i == 3:
			Icons.draw(self, "crown", r.get_center() - Vector2(0, 1), 24.0, Color(1, 1, 1, a if i == now else a * 0.75))
		else:
			UI.write(self, str(i + 1), Rect2(r.position, r.size - Vector2(0, 2)), 17, Color(UI.INK, a if i == now else a * 0.7))
