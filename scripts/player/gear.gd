class_name Gear
## The six tools of challenges 9 to 13: how they look in the hand and on the
## back, their animation, their button and their effects. In a tool's own space
## the grip is at the origin, +Y runs along the handle and -Z points at the target.

const KINDS := {
	"hammer": {"name": "Peg hammer", "word": "HAMMER", "anim": "swing", "hit": 0.29, "color": Color(1.0, 0.72, 0.20)},
	"bow": {"name": "Rope bow", "word": "SHOOT", "anim": "shoot", "hit": 0.44, "color": Color(0.55, 0.90, 0.35)},
	"shield": {"name": "Round shield", "word": "SHIELD", "anim": "guard", "hit": 0.10, "color": Color(0.35, 0.75, 1.0)},
	"staff": {"name": "Frost staff", "word": "FREEZE", "anim": "cast", "hit": 0.46, "color": Color(0.50, 0.92, 1.0)},
	"hook": {"name": "Grapple hook", "word": "HOOK", "anim": "throw", "hit": 0.27, "color": Color(1.0, 0.55, 0.35)},
	"blade": {"name": "Sun blade", "word": "LIGHT", "anim": "raise", "hit": 0.10, "color": Color(1.0, 0.90, 0.45)},
}
## Pixel pictures for the button, 9 by 9: # light, + metal, o wood, . empty.
const ICONS := {
	"hammer": ".+++++++.+#######++#######+.+++++++.....o........o........o........o........o....",
	"bow": "..ooo......#.oo.....#..oo....#...o..+++++++#...#...o....#..oo....#.oo.....ooo....",
	"shield": "..+++++...+#####+.+##+++##++#+++++#++#++#++#++#+++++#++##+++##+.+#####+...+++++..",
	"staff": "....#.......###.....#####.....###.......#........o........o........o........o....",
	"hook": "+...+...++...+...++...+...+.++.+.++....+++.......+........o........o........o....",
	"blade": "....#.......###......###......###......###......###....+++++++....o.o......ooo...",
}
const STEEL := Color(0.72, 0.74, 0.84)


static func color(kind: String) -> Color: return KINDS[kind].color


## A bare bow has no string: in the hand it gets one that can be pulled.
static func boxes(kind: String, who := "orange", bare := false) -> Array:
	var c := Props.who_color(who)
	var w := Props.WOOD
	var d := Props.WOOD_D
	match kind:
		"hammer":
			return [[Vector3(0, 0.22, 0), Vector3(0.085, 0.86, 0.085), w], [Vector3(0, -0.05, 0), Vector3(0.11, 0.22, 0.11), d], [Vector3(0, 0.62, 0), Vector3(0.25, 0.26, 0.40), STEEL], [Vector3(0, 0.62, -0.24), Vector3(0.31, 0.32, 0.14), STEEL.darkened(0.18)], [Vector3(0, 0.62, 0.24), Vector3(0.31, 0.32, 0.14), STEEL.darkened(0.18)], [Vector3(0, 0.62, 0), Vector3(0.29, 0.10, 0.20), c], [Vector3(0, 0.78, 0), Vector3(0.13, 0.08, 0.13), Props.GOLD]]
		"bow":
			var b := [[Vector3(0, 0, 0), Vector3(0.10, 0.26, 0.10), d], [Vector3(0, 0, -0.02), Vector3(0.12, 0.10, 0.12), c]]
			for s: float in [-1.0, 1.0]:
				b.append([Vector3(0, s * 0.22, -0.02), Vector3(0.09, 0.20, 0.09), w])
				b.append([Vector3(0, s * 0.37, 0.05), Vector3(0.08, 0.16, 0.09), w])
				b.append([Vector3(0, s * 0.48, 0.13), Vector3(0.07, 0.13, 0.09), w.lightened(0.1)])
				b.append([Vector3(0, s * 0.54, 0.19), Vector3(0.09, 0.07, 0.09), Props.GOLD])
			if not bare:
				b.append([Vector3(0, 0, 0.19), Vector3(0.022, 1.06, 0.022), Color(0.96, 0.94, 0.86)])
			return b
		"shield":
			var b := [[Vector3(0, 0, -0.10), Vector3(0.62, 0.62, 0.08), c], [Vector3(0, 0, -0.10), Vector3(0.82, 0.40, 0.08), c], [Vector3(0, 0, -0.10), Vector3(0.40, 0.82, 0.08), c], [Vector3(0, 0, -0.16), Vector3(0.44, 0.44, 0.07), Color(0.98, 0.95, 0.88)], [Vector3(0, 0, -0.21), Vector3(0.22, 0.22, 0.08), Props.GOLD]]
			for i in 8:
				var a := TAU * i / 8.0 + PI / 8
				b.append([Vector3(cos(a) * 0.40, sin(a) * 0.40, -0.12), Vector3(0.16, 0.16, 0.10), STEEL])
			b.append([Vector3(0, 0, -0.02), Vector3(0.08, 0.34, 0.08), d])
			return b
		"staff":
			var ice := Color(0.50, 0.92, 1.0)
			return [[Vector3(0, 0.05, 0), Vector3(0.075, 1.10, 0.075), Color(0.52, 0.60, 0.86)], [Vector3(0, 0.0, 0), Vector3(0.10, 0.22, 0.10), c], [Vector3(0, 0.60, 0), Vector3(0.20, 0.08, 0.20), Color(0.90, 0.94, 1.0)], [Vector3(0.10, 0.72, 0), Vector3(0.07, 0.22, 0.07), Color(0.90, 0.94, 1.0)], [Vector3(-0.10, 0.72, 0), Vector3(0.07, 0.22, 0.07), Color(0.90, 0.94, 1.0)], [Vector3(0, 0.79, 0), Vector3(0.15, 0.26, 0.15), ice, true], [Vector3(0, 0.79, 0), Vector3(0.22, 0.13, 0.22), ice, true]]
		"hook":
			return [[Vector3(0, -0.04, 0), Vector3(0.09, 0.26, 0.10), d], [Vector3(0, 0.10, -0.10), Vector3(0.15, 0.15, 0.40), Props.GREY_D], [Vector3(0, 0.10, 0.02), Vector3(0.24, 0.24, 0.16), w], [Vector3(0, 0.10, 0.02), Vector3(0.27, 0.12, 0.19), c], [Vector3(0, 0.10, -0.34), Vector3(0.08, 0.08, 0.14), STEEL], [Vector3(0, 0.10, -0.42), Vector3(0.36, 0.08, 0.08), STEEL], [Vector3(0.16, 0.10, -0.36), Vector3(0.07, 0.09, 0.14), Props.GOLD], [Vector3(-0.16, 0.10, -0.36), Vector3(0.07, 0.09, 0.14), Props.GOLD], [Vector3(0, 0.24, -0.38), Vector3(0.08, 0.20, 0.08), Props.GOLD]]
		"blade":
			var sun := Color(1.0, 0.93, 0.62)
			return [[Vector3(0, -0.02, 0), Vector3(0.08, 0.24, 0.08), d], [Vector3(0, -0.16, 0), Vector3(0.13, 0.09, 0.13), Props.GOLD], [Vector3(0, 0.13, 0), Vector3(0.12, 0.08, 0.38), Props.GOLD], [Vector3(0, 0.13, 0), Vector3(0.14, 0.12, 0.12), c], [Vector3(0, 0.50, 0), Vector3(0.07, 0.68, 0.19), sun, true], [Vector3(0, 0.88, 0), Vector3(0.06, 0.12, 0.12), sun, true], [Vector3(0, 0.50, 0), Vector3(0.09, 0.62, 0.06), STEEL.lightened(0.3)]]
	return []


static func model(kind: String, who := "orange", bare := false) -> MeshInstance3D:
	var n := Vox.node(boxes(kind, who, bare), 0.018)
	n.name = "Gear"
	return n


## How the tool lies on the back, in the standing model's space.
static func on_back(kind: String, who: String) -> Transform3D:
	var z: float = {"orange": -0.47, "cobalt": -0.44, "violet": -0.24}.get(who, -0.17)
	var tilt: float = {"hammer": 0.62, "bow": 0.55, "shield": 0.0, "staff": 0.55, "hook": 0.4, "blade": PI - 0.62}[kind]
	var at := Vector3(0, {"hammer": 0.62, "bow": 0.86, "shield": 0.84, "staff": 0.78, "hook": 0.72, "blade": 1.12}[kind], z)
	if kind == "hammer":
		at.x = 0.16
	if kind == "blade":
		at.x = 0.22
	var b := Basis(Vector3.BACK, tilt)
	if kind == "hook":
		b = b * Basis(Vector3.RIGHT, PI / 2)
	return Transform3D(b.scaled(Vector3.ONE * 0.94), at)


## Tool space to the hand bone: the bone's Y runs along the hand, its Z is the
## side of the thumb.
static func in_hand() -> Transform3D:
	return Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(0, 0.07, 0))


const ARROW := [[Vector3(0, 0, 0), Vector3(0.05, 0.05, 0.86), Color(0.85, 0.47, 0.22)], [Vector3(0, 0, -0.48), Vector3(0.13, 0.13, 0.17), STEEL], [Vector3(0, 0, 0.36), Vector3(0.19, 0.04, 0.16), Color(1.0, 0.36, 0.33)], [Vector3(0, 0, 0.36), Vector3(0.04, 0.19, 0.16), Color(1.0, 0.36, 0.33)]]


static func draw_icon(ci: CanvasItem, kind: String, c: Vector2, size: float, dim := 1.0) -> void:
	var u := size / 9.0
	var s: String = ICONS[kind]
	for i in 81:
		var ch := s[i]
		if ch != ".":
			var col: Color = {"#": color(kind).lightened(0.35), "+": color(kind), "o": Color(0.78, 0.50, 0.28)}[ch]
			ci.draw_rect(Rect2(c + Vector2(i % 9 - 4.5, i / 9 - 4.5) * u, Vector2(u + 0.7, u + 0.7)), Color(col, dim))


# --- Effects -------------------------------------------------------------------------

## A small bolt of boxes that flies from a to b.
static func bolt(at: Node3D, a: Vector3, b: Vector3, list: Array, time: float, done := Callable()) -> void:
	var n := Vox.node(list, 0.01)
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	at.add_child(n)
	n.global_position = a
	if a.distance_to(b) > 0.05:
		n.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.BACK)
	var t := n.create_tween()
	t.tween_property(n, "global_position", b, time)
	t.tween_callback(func():
		n.queue_free()
		if done.is_valid():
			done.call())


static func arrow(at: Node3D, a: Vector3, b: Vector3, done := Callable()) -> void:
	bolt(at, a, b, [[Vector3.ZERO, Vector3(0.06, 0.06, 0.80), Props.WOOD], [Vector3(0, 0, -0.46), Vector3(0.14, 0.14, 0.18), STEEL], [Vector3(0, 0, 0.36), Vector3(0.20, 0.05, 0.16), Props.CORAL], [Vector3(0, 0, 0.36), Vector3(0.05, 0.20, 0.16), Props.CORAL]], clampf(a.distance_to(b) / 26.0, 0.06, 0.4), done)


## The thrown hammer turns over and over, and comes back to the hand.
static func hurl(at: Node3D, a: Vector3, b: Vector3, who: String, done := Callable()) -> void:
	var n := model("hammer", who)
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	at.add_child(n)
	n.global_position = a
	var there := clampf(a.distance_to(b) / 24.0, 0.10, 0.75)
	n.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.BACK)
	var spin := n.create_tween().set_loops()
	spin.tween_property(n, "rotation:x", -TAU, 0.32).as_relative()
	var t := n.create_tween()
	t.tween_property(n, "global_position", b, there)
	t.tween_callback(func():
		if done.is_valid():
			done.call())
	t.tween_property(n, "global_position", a, there * 0.9).set_ease(Tween.EASE_IN)
	t.tween_callback(n.queue_free)


static func frost(at: Node3D, a: Vector3, b: Vector3, done := Callable()) -> void:
	var ice := Color(0.60, 0.95, 1.0)
	bolt(at, a, b, [[Vector3.ZERO, Vector3(0.26, 0.26, 0.26), ice, true], [Vector3(0, 0, 0.3), Vector3(0.18, 0.18, 0.18), ice, true], [Vector3(0, 0, 0.55), Vector3(0.10, 0.10, 0.10), ice, true]], clampf(a.distance_to(b) / 18.0, 0.08, 0.5), done)
	for i in 5:
		Fx.sparkle(at, a.lerp(b, i / 5.0), ice, 5)


## A chain that shoots out, holds for `hold` seconds and comes back. `aim` may
## be a node, then the chain follows it.
static func chain(at: Node3D, from: Callable, to: Callable, hold: float) -> void:
	var links: Array[Node3D] = []
	for i in 14:
		var l := Vox.node([[Vector3.ZERO, Vector3(0.13, 0.13, 0.13), STEEL if i % 2 else Props.GREY_D]] if i < 13 else [[Vector3.ZERO, Vector3(0.20, 0.20, 0.20), STEEL], [Vector3(0.14, 0.05, 0), Vector3(0.10, 0.22, 0.10), Props.GOLD], [Vector3(-0.14, 0.05, 0), Vector3(0.10, 0.22, 0.10), Props.GOLD]], 0.01)
		l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		at.add_child(l)
		links.append(l)
	var place := func(k: float):
		if not from.is_valid() or not to.is_valid():
			return
		var a: Variant = from.call()
		var b: Variant = to.call()
		if a == null or b == null: # what it held is gone
			return
		for i in links.size():
			links[i].global_position = a.lerp(b, k * (i + 1) / links.size())
	place.call(0.0)
	var t := links[0].create_tween()
	t.tween_method(place, 0.0, 1.0, 0.11)
	t.tween_method(func(_x: float): place.call(1.0), 0.0, 1.0, hold)
	t.tween_method(place, 1.0, 0.0, 0.12)
	t.tween_callback(func():
		for l in links:
			l.queue_free())
