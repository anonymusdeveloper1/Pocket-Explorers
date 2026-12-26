extends RefCounted
## The strips of Lighthouse Cove, see tools/how.gd.

const Talk := preload("res://tools/how/switchworks.gd") ## speech bubbles, small numbers, heads that turn to the camera


func _show(t: HowTool, id: String) -> void: t.lv.parts[id].visible = true


# --- 1: harbour lock -------------------------------------------------------------------------

## The five windows of the lock show these symbols. Window i stands at x = 8.7 + 1.9 i.
func _lock(t: HowTool, s: Array) -> void:
	Talk.calm(t)
	for id: String in ["b0", "b0o", "b0c"]:
		t.hide(id)
	var m: OrderLock = t.lv.parts.lock
	m.state.s = s + [0]
	m.apply({}, true)


## Orange knows something about two symbols, Coral about two others.
func s1_1(t: HowTool) -> void:
	_lock(t, [2, 4, 0, 3, 1])
	_show(t, "b0o")
	_show(t, "b0c")
	t.move("b0o", 10.0, 0.0)
	t.move("b0c", 15.0, 0.0)
	t.put("orange", 11.3, 1.2, Vector3(14.4, 1, 3.2))
	t.put("coral", 13.7, 1.2, Vector3(10.4, 1, 3.2))
	await t.wait(0.3)
	t.pose("orange", "cast", 0.4)
	t.pose("coral", "wave", 0.65)
	t.only_labels(["b0o", "b0c"])
	t.look(Vector3(12.5, 2.9, 8.4), Vector3(12.5, 2.2, 0.6), 33)
	Talk.glance(t, "orange", 0.5)
	Talk.glance(t, "coral", 0.5)
	Talk.says(t, "orange", [0, 1], Vector2(24, -72))
	Talk.says(t, "coral", [3, 4], Vector2(-24, -72))


## Who may turn which window: the colour says it.
func s1_2(t: HowTool) -> void:
	_lock(t, [2, 4, 0, 3, 1])
	t.put("orange", 9.65, -3.2, "lock_0")
	t.put("coral", 15.35, -3.2, "lock_3")
	await t.wait(0.3)
	t.pose("orange", "hold", 0.6)
	t.pose("coral", "hold", 0.6)
	t.only_labels()
	t.look(Vector3(12.3, 6.4, 3.2), Vector3(12.3, 1.85, -4.2), 40)
	Talk.glance(t, "orange", 1.15)
	Talk.glance(t, "coral", 0.8)
	for i in 5:
		Talk.tag(t, "%d%s" % [i + 1, "c" if i % 2 else "o"], Vector3(8.7 + i * 1.9, 2.95, -5.1), 20.0)
	t.arrow([Vector3(8.7, 2.1, -3.3), Vector3(8.7, 2.2, -4.7)], t.ORANGE, 0.0, 12)
	t.arrow([Vector3(14.4, 2.1, -3.3), Vector3(14.4, 2.2, -4.7)], t.CORAL, 0.0, 12)


## What the clues say: this one is left of that one.
func s1_3(t: HowTool) -> void:
	_lock(t, [0, 1, 4, 2, 3])
	t.put("orange", 7.5, -2.9, Vector3(10, 1, -1.4))
	t.put("coral", 11.55, -3.2, "lock_1")
	await t.wait(0.3)
	t.pose("orange", "cast", 0.4)
	t.pose("coral", "hold", 0.6)
	t.only_labels()
	t.look(Vector3(9.4, 4.0, 3.2), Vector3(9.6, 2.1, -4.4), 36)
	Talk.glance(t, "orange", 0.4)
	Talk.glance(t, "coral", 0.8)
	Talk.says(t, "orange", [0, 1], Vector2(24, -70))


## Both say yes, then somebody presses the button.
func s1_4(t: HowTool) -> void:
	_lock(t, [2, 4, 0, 3, 1])
	t.put("orange", 17.2, -2.8, "lock_5")
	t.put("coral", 19.7, -2.6, "lock_5")
	await t.wait(0.3)
	t.pose("orange", "hold", 0.6)
	t.pose("coral", "wave", 0.65)
	t.only_labels()
	t.look(Vector3(18.3, 3.6, 3.6), Vector3(18.1, 2.1, -4.0), 34)
	Talk.glance(t, "orange", 0.7)
	Talk.glance(t, "coral", 0.7)
	Talk.says(t, "orange", ["yes"], Vector2(-12, -66), 54)
	Talk.says(t, "coral", ["yes"], Vector2(12, -66), 54)
	t.icon("push", "lock_5", 1.75, 60)


# --- 2: mirrors ------------------------------------------------------------------------------

## A field of our own: the light starts at the left end of `row`; mirrors, crystals and the lamp house stand on [column,
## row]. s: how each mirror stands: 0 is /, 1 is \, 2 lies flat. knobs: the buttons that stay
func _field(t: HowTool, row: int, mirrors: Array, crystals: Array, house: Vector2i, s: Array, knobs: Array) -> Machines.MirrorField:
	Talk.calm(t)
	var m: Machines.MirrorField = t.lv.parts.mirrors
	m.rounds[0].cfg = {"row": row, "mirrors": mirrors, "goal": s, "first": s, "crystals": crystals, "prism": house}
	m.state.s = s
	m.apply({}, true)
	t.hide("b1")
	for i in 10:
		if t.lv.parts.has("mirrors_%d" % i) and not i in knobs:
			t.hide("mirrors_%d" % i)
	return m


## The middle of a cell of the field. up: metres above the quay, the light runs at 1
func _at(x: int, z: int, up := 1.0) -> Vector3: return Vector3(32.55 + x * 1.9, 1.0 + up, -7.45 + z * 1.9)


## A bent arrow round the foot of a mirror.
func _spin(t: HowTool, at: Vector3, col: Color, r := 1.3) -> void:
	var way := []
	for k in 11:
		var a := deg_to_rad(lerpf(160, 28, k / 10.0))
		way.append(at + Vector3(cos(a), 0, sin(a)) * r)
	t.arrow(way, col, 0.0, 11)


## The button turns the mirror with the same number, and the light goes another way.
func s2_1(t: HowTool) -> void:
	_field(t, 4, [Vector2i(2, 4)], [Vector2i(2, 2)], Vector2i(8, 0), [0], [0])
	t.move("mirrors_0", 34.7, 4.9)
	t.put("orange", 33.7, 4.8, "mirrors_0")
	await t.wait(0.3)
	t.pose("orange", "hold", 0.6)
	t.only_labels()
	t.look(Vector3(34.9, 7.4, 10.8), Vector3(34.5, 1.6, 1.3), 36)
	Talk.glance(t, "orange", 0.8)
	_spin(t, _at(2, 4, -0.65), t.ORANGE)
	Talk.tag(t, "1o", Vector3(34.7, 1.42, 5.25), 19.0)
	Talk.tag(t, "1o", _at(2, 4, -0.1) + Vector3(0, 0, 0.55), 19.0)


## A mirror that lies flat lets the light pass.
func s2_2(t: HowTool) -> void:
	_field(t, 4, [Vector2i(8, 1), Vector2i(2, 4)], [Vector2i(4, 4)], Vector2i(8, 0), [0, 2], [1])
	t.move("mirrors_1", 37.2, 4.9)
	t.put("coral", 38.3, 4.8, "mirrors_1")
	await t.wait(0.3)
	t.pose("coral", "hold", 0.6)
	t.only_labels()
	t.look(Vector3(36.6, 5.6, 11.4), Vector3(36.6, 1.7, 1.0), 36)
	Talk.glance(t, "coral", 0.7)
	Talk.tag(t, "2c", Vector3(37.2, 1.42, 5.25))
	Talk.tag(t, "2c", _at(2, 4, -0.1) + Vector3(0, 0, 0.55))
	t.arrow([_at(1, 4, 1.7), _at(3, 4, 1.7)], t.GOLD, 0.0, 14)


## The light runs through all three crystals.
func s2_3(t: HowTool) -> void:
	_field(t, 3, [Vector2i(2, 3), Vector2i(2, 5)], [Vector2i(0, 3), Vector2i(1, 3), Vector2i(4, 5)], Vector2i(6, 5), [1, 1], [])
	t.put("orange", 33.4, 5.2, Vector3(37, 1, 5.6))
	t.put("coral", 38.4, 5.2, Vector3(35, 1, 5.6))
	await t.wait(0.3)
	t.pose("orange", "cast", 0.4)
	t.pose("coral", "wave", 0.65)
	t.only_labels()
	t.look(Vector3(35.8, 7.8, 11.2), Vector3(35.8, 1.5, 1.0), 39)
	Talk.glance(t, "orange", 0.5)
	Talk.glance(t, "coral", 0.5)
	for c: Array in [[0, 3], [1, 3], [4, 5]]:
		t.tick(_at(c[0], c[1], 2.1), 0.0, 46)


## At the end the light has to run into the lamp house.
func s2_4(t: HowTool) -> void:
	_field(t, 3, [Vector2i(2, 3), Vector2i(2, 5)], [Vector2i(0, 3), Vector2i(1, 3), Vector2i(4, 5)], Vector2i(6, 5), [1, 1], [])
	t.put("orange", 41.5, 5.0, Vector3(42, 1, 10))
	t.put("coral", 45.8, 5.0, Vector3(43, 1, 10))
	await t.wait(0.3)
	t.pose("orange", "hang", 0.2)
	t.pose("coral", "shoot", 0.44)
	t.only_labels()
	t.look(Vector3(43.3, 5.0, 11.8), Vector3(43.3, 2.1, 1.6), 37)
	t.arrow([_at(4, 5, 1.0) + Vector3(0.7, 0, 0), _at(6, 5, 1.0) - Vector3(1.0, 0, 0)], t.GOLD, 0.0, 14)
	t.tick(_at(6, 5, 3.0), 0.0, 66)


# --- 3: light code ---------------------------------------------------------------------------

## The wall flashes these symbols, and the answer reads like this so far.
func _code(t: HowTool, flash: Array, answer: Array) -> Machines.CipherWall:
	Talk.calm(t)
	var m: Machines.CipherWall = t.lv.parts.cipher
	m.rounds[0].cfg.flash = flash
	m.rounds[0].cfg.answer = answer
	m.state.s = answer + [0]
	m.apply({}, true)
	for id: String in ["b2", "b2c", "b2o", "cipher_c0", "cipher_c1"]:
		t.hide(id)
	return m


## Coral sees only question marks.
func s3_1(t: HowTool) -> void:
	_code(t, [1, 4, 0], [2, 3, 1])._flash.position.x = 1.9 # all three beside him
	t.put("orange", 67.2, -0.6, Vector3(68.6, 1, -4))
	t.put("coral", 72.2, 0.4, Vector3(71.2, 1, 6))
	await t.wait(1.2)
	t.pose("orange", "cast", 0.4)
	t.pose("coral", "wave", 0.78) # a hand before her eyes
	t.only_labels()
	t.look(Vector3(69.8, 3.8, 6.8), Vector3(69.8, 2.8, -3.0), 38)
	t.icon("look", "orange", 2.1, 60)
	Talk.says(t, "coral", ["question", "question", "question"], Vector2(-26, -66), 38)


## Orange tells what he sees, Coral says what it means.
func s3_2(t: HowTool) -> void:
	_code(t, [1, 4, 0], [2, 3, 1])._flash.position.x = 1.9
	_show(t, "b2c")
	t.move("b2c", 72.6, 1.0)
	t.put("orange", 67.4, 2.2, Vector3(71, 1, 3.6))
	t.put("coral", 70.8, 2.2, Vector3(67, 1, 3.6))
	await t.wait(1.2)
	t.pose("orange", "cast", 0.4)
	t.pose("coral", "wave", 0.65)
	t.only_labels(["b2c"])
	t.look(Vector3(69.6, 3.0, 9.8), Vector3(69.6, 2.4, 1.4), 34)
	Talk.glance(t, "orange", 0.5)
	Talk.glance(t, "coral", 0.5)
	Talk.says(t, "orange", [1], Vector2(0, -72))
	Talk.says(t, "coral", [1, "right", 3], Vector2(-10, -72))


## What it means goes into the windows. The teal button checks it.
func s3_3(t: HowTool) -> void:
	var m := _code(t, [1, 4, 0], [3, 2, 1])
	_show(t, "cipher_c1")
	t.move("cipher_c1", 63.7, -1.3)
	t.put("orange", 66.15, -1.8, "cipher_0")
	t.put("coral", 68.05, -1.8, "cipher_1")
	await t.wait(1.2)
	t.pose("orange", "hold", 0.6)
	t.pose("coral", "hold", 0.6)
	t.only_labels()
	t.look(Vector3(66.7, 6.2, 4.6), Vector3(66.7, 2.45, -3.8), 36)
	Talk.glance(t, "orange", 1.15)
	Talk.glance(t, "coral", 0.8)
	for i in 3:
		t.arrow([Vector3(65.35 + i * 1.75, 2.85, -5.7), Vector3(65.2 + i * 1.9, 2.6, -3.0)], t.GOLD, 0.0, 12)
	t.tick("cipher_c1", 1.65, 48)


## The sign with the rule: from the last to the first, or two steps in the table.
func s3_4(t: HowTool) -> void:
	var m := _code(t, [1, 4, 0], [0, 4, 1])
	_show(t, "b2")
	t.move("b2", 69.0, 0.8)
	t.put("orange", 67.2, 1.8, Vector3(69, 1, 2.4))
	t.put("coral", 70.8, 1.8, Vector3(69, 1, 2.4))
	await t.wait(1.2)
	m._flash.visible = false
	t.pose("orange", "cast", 0.4)
	t.pose("coral", "wave", 0.65)
	t.only_labels()
	t.look(Vector3(69.0, 3.4, 9.0), Vector3(69.0, 2.9, 0.4), 36)
	Talk.glance(t, "orange", 0.5)
	Talk.glance(t, "coral", 0.5)
	var rule := ["1g", "2g", "3g", "right", "3g", "2g", "1g", "/", 1, "right", 3, "right", 0]
	t._marks.append(func(): Talk.bubble(t, t.seen("b2", 2.2), t.seen("b2", 2.2) + Vector2(0, -76), rule, t.GOLD, 40.0))


# --- 4: Lanterna -----------------------------------------------------------------------------

## Both posts nearer to each other, so the explorers are not that small. Nobody needs the buckets now.
func _posts(t: HowTool, x := 66.6) -> void:
	Talk.calm(t)
	for q: Array in [["orange", x], ["coral", Lanterna.HOME.x * 2.0 - x]]:
		t.move("light_" + q[0], q[1], 2.5)
		t.put(q[0], q[1], 3.42)
		t.lv.parts["rag_" + q[0]].visible = false


## Orange's light is there already, Coral still has to lift hers off the octopus.
func s4_1(t: HowTool) -> void:
	await t.fight("half")
	_posts(t, 66.2)
	var p: LightPost = t.lv.parts.light_coral
	p.angle = Lanterna.right("coral", Lanterna.HOME.x) + 14.0 # it lies on her arm
	p.state.angle = p.angle
	await t.wait(0.8)
	t.freeze()
	t.only_labels()
	t.look(Vector3(69.0, 6.0, 10.8), Vector3(69.0, 2.9, 0.0), 39)
	t.tick(Vector3(72.4, 5.3, 1.3), 0.0, 60)
	t.hand("light_coral", 0.9, 58, Vector2(61, 4))
	t.arrow([t.lv.parts.boss._ends.coral + Vector3(1.0, 0.75, 0), Vector3(66.7, 4.1, 1.3)], t.CORAL, 0.0, 14)


## The ring of light is closed, and her lamp gets fuller and fuller.
func s4_2(t: HowTool) -> void:
	await t.fight("photo", {"light": 1.0, "part": 2})
	_posts(t)
	await t.wait(2.2)
	t.freeze()
	t.only_labels()
	t.look(Vector3(69.0, 5.6, 10.8), Vector3(69.0, 3.2, 0.0), 39)
	t.tick(Vector3(72.0, 5.9, -1.0), 0.0, 60)


## Her ink comes down where the red ring is.
func s4_3(t: HowTool) -> void:
	await t.fight("aim")
	Talk.calm(t)
	await t.wait(1.1)
	t.put("orange", 66.1, 4.3, Vector3(69, 1, 5.4))
	t.pose("orange", "run", 0.1)
	t.only_labels()
	t.look(Vector3(67.0, 6.8, 11.8), Vector3(67.0, 2.3, 0.6), 40)
	t.arrow([Vector3(67.0, 1.8, 4.5), Vector3(69.6, 1.8, 5.0)], t.ORANGE, 0.0, 14)
	t.icon("warning", Vector3(64.2, 1.2, 3.5), 0.0, 58, Vector2.ZERO, false)


## Ink has made Orange's mirror blind. Coral rubs it clean, he can't.
func s4_4(t: HowTool) -> void:
	await t.fight("black")
	Talk.calm(t)
	t.put("orange", 63.7, 4.2, Vector3(66, 1, 5.2))
	await t.wait(0.5)
	t.freeze()
	t.c.global_position = Vector3(67.1, 1.03, 2.95) # beside the bucket, so one sees her
	t.turn("coral", Vector3(65.4, 1, 2.6))
	t.only_labels()
	t.look(Vector3(66.0, 5.3, 10.0), Vector3(65.5, 2.55, 1.6), 35)
	Talk.glance(t, "coral", 1.1)
	Talk.glance(t, "orange", 0.6)
	t.cross("orange", 2.0, 52)
	t.arrow([t.spot("coral", 1.9), Vector3(65.6, 3.7, 1.7)], t.CORAL, 0.0, 13, 10)
	t.tick("coral", 1.9, 52, Vector2(46, 0))
