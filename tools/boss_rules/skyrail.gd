extends RefCounted
## Captain Puff: the rules for tools/boss_test.gd and the moments for tools/boss_look.gd.

const READY := "play"
const MODES := ["still", "enter", "play", "laugh", "hit", "home", "asleep"]
const LONG := 200
const ROUND := 45
const CHECK := true ## `wrong` has to be content in every step of a fight
const NEAR := 9.5 ## metres from his home to the places at the sides, and he is thrown back when he is hit
const UNDER := ["home", "asleep"] ## then he lies on a cloud beside the island
const SLEEPS := Vector3(111.5, 2.645, -8.315) ## where he hangs before the fight
const O := Vector3(108.7, 1, 4.05)
const C := Vector3(114.3, 1, 3.95)
## The picture for the challenge book.
const PHOTO := {"scene": "photo", "eye": Vector3(109.5, 2.9, 11.2), "at": Vector3(111.8, 4.0, -6.0), "orange": Vector3(108.9, 1, 4.4), "coral": Vector3(113.7, 1, 4.9)}
## name: [state of the boss, Orange, Coral, who holds what, seconds, who is you]
const SCENES := {
	"photo": [{"mode": "play", "hp": 2, "at": 1, "to": 1}, O, C, {}, 1.0, "orange"],
	"still": [{"mode": "still"}, Vector3(104.4, 1, 3), Vector3(104.0, 1, 1.4), {}, 0.6, "orange"],
	"enter": [{"mode": "enter"}, Vector3(107, 1, 3), Vector3(105.4, 1, 1.4), {}, 3.1, "orange"],
	"throw": [{"mode": "play", "at": 0, "to": 0}, Vector3(106.4, 1, 3.4), C, {}, 1.0, "orange"],
	"fetch": [{"mode": "play", "at": 0, "to": 0}, Vector3(107.2, 1, 3.2), C, {}, 0.5, "orange"],
	"wrong": [{"mode": "play", "at": 0, "to": 0}, O, C, {"pf_wheel": "coral"}, 0.8, "coral"],
	"ready": [{"mode": "play", "at": 0, "to": 0}, O, C, {"pf_wheel": "coral"}, 0.8, "orange"],
	"roll": [{"mode": "play", "at": 2, "to": 2}, O, C, {}, 2.3, "orange"],
	"flies": [{"mode": "play", "at": 2, "to": 2}, O, C, {}, 2.90, "orange"],
	"laugh": [{"mode": "play", "at": 0, "to": 0}, O, C, {}, 3.95, "orange"],
	"big": [{"mode": "play", "hp": 2, "at": 1, "to": 1}, O, C, {"pf_wheel": "coral"}, 1.1, "coral"],
	"small": [{"mode": "play", "hp": 2, "at": 2, "to": 2}, O, C, {"pf_wheel": "coral"}, 1.0, "orange"],
	"belly": [{"mode": "play", "hp": 2, "at": 1, "to": 1}, O, C, {"pf_wheel": "coral"}, 0.55, "orange"],
	"slip": [{"mode": "play", "hp": 1, "at": 1, "to": 1}, O, C, {"pf_wheel": "coral"}, 0.42, "coral"],
	"points": [{"mode": "laugh", "why": "points", "at": 0, "to": 0}, O, C, {"pf_wheel": "coral"}, 0.35, "coral"],
	"hit": [{"mode": "play", "at": 2, "to": 2}, O, C, {}, 3.51, "orange"],
	"home": [{"mode": "home", "hp": 0, "at": 1, "to": 1}, O, C, {}, 2.4, "orange"],
	"asleep": [{"mode": "asleep", "hp": 0}, Vector3(115.4, 1, 2.4), Vector3(116.6, 1, 1.6), {}, 2.2, "orange"],
}


## What the rails, the parcel and the breath are like in a picture.
static func prepare(lv: Level, n: String) -> void:
	var now := lv.clock
	var wheel := func(i: int):
		lv.set_state("pf_wheel", {"angle": MailRail.ANGLE[i]})
		lv.parts.pf_wheel.goal = MailRail.ANGLE[i]
	var load_ := func(): lv.set_state("pf_parcel", {"at": "scale", "on": "pf_rail"})
	if n in ["throw"]:
		wheel.call(1)
		lv.set_state("boss", {"ring": [106.0, 2.6, now, now + 1.3, true, "orange"]})
	elif n == "fetch":
		wheel.call(1)
		lv.set_state("pf_parcel", {"at": "ground", "pos": Vector3(106.0, 1, 2.6)})
	elif n in ["wrong", "ready"]:
		wheel.call(2 if n == "wrong" else 0)
		load_.call()
	elif n in ["roll", "flies", "laugh", "hit"]:
		wheel.call(2)
		load_.call()
		lv.parts.pf_rail.send(1.5)
	elif n == "big":
		wheel.call(1)
		load_.call()
		lv.set_state("boss", {"breath": [now, now + 3.4, now + 6.6], "to": 2, "lamp": 1, "lit": now, "go": [now + 1.5, now + 2.05]})
	elif n == "photo":
		wheel.call(1)
		load_.call()
		lv.set_state("boss", {"breath": [now, now + 60.0, now + 64.0]})
	elif n == "small":
		wheel.call(2)
		load_.call()
		lv.set_state("boss", {"breath": [now - 3.6, now - 0.2, now + 3.0]})
	elif n == "belly":
		wheel.call(1)
		lv.set_state("boss", {"breath": [now - 0.6, now + 2.8, now + 6.0]})
		lv.set_state("pf_parcel", {"at": "shot", "track": 1, "t0": now})
	elif n == "points":
		load_.call()
		wheel.call(0)
		lv.set_state("pf_rail", {"run": 2, "from": now, "far": 3.3, "track": 0})
	elif n == "slip":
		wheel.call(1)
		load_.call()
		lv.set_state("boss", {"breath": [now - 0.6, now + 2.8, now + 6.0]})
		lv.parts.pf_rail.send(1.9)


## What must never be, in any step of any fight.
static func wrong(b: CaptainPuff) -> String:
	var lv := b.level
	var p := b.parcel()
	var r := b.rail()
	if p.lies() and lv.clock - float(p.state.since) > 0.1 and (MailRail.beside(p.global_position, 1.0) or not CaptainPuff.FIELD.grow(0.4).has_point(Vector2(p.global_position.x, p.global_position.z))):
		return "the parcel lies where it is in the way: %s" % p.global_position.snappedf(0.1)
	if p.state.at == "scale" and r.state.run == 1 and lv.clock - float(r.state.from) - float(r.state.held) > 6.0 and r.state.stop < 0.0:
		return "the cart rolls for ever"
	if b.fighting():
		for q: Player in lv.players.values():
			var at := q.global_position
			if at.z < MailRail.FENCE + 0.2 or at.z > 5.7 or at.x < 101.6 or at.x > 121.6 or at.y < 0.9:
				return "%s is outside of the pier at %s" % [q.who, at.snappedf(0.1)]
			var c := r._cart.global_transform.affine_inverse() * at
			if absf(c.x) < 0.55 + 0.22 and absf(c.z) < 0.68 + 0.22 and r.state.run != 0:
				return "the cart runs into %s: %s" % [q.who, c.snappedf(0.01)]
	if p.state.at == "shot" and b.big() and b.settled() == int(p.state.track) and b.in_flight(p.state.track, lv.clock - float(p.state.t0)).distance_to(b.puff_rig().middle()) < 1.45 * (1.0 + b.rig.a.puff) * CaptainPuff.SIZE:
		return "the parcel flies into him"
	if b.state.mode == "play" and b.state.lamp != 0 and int(b.state.to) == r.set_() and lv.clock - float(b.state.lit) < 0.02:
		return "he goes where the rails point"
	for who: String in lv.players:
		if b.task(who).length() > 36:
			return "too long for the card: " + b.task(who)
	return ""


static func rules(t: Node) -> void:
	var lv: Level = t.lv
	var b: CaptainPuff = t.b
	var r := b.rail()
	var w: CaptainPuff.Wheel = lv.parts.pf_wheel
	var g := b.parcel()
	var o: Player = t.p("orange")
	var c: Player = t.p("coral")
	var use := func(who: String, id: String, down := true): lv._use(who, id, down, lv.players[who].global_position)
	var at := func(p: Vector3) -> Vector3: return Vector3(p.x, 1.05, p.z)
	var load_ := func(): # the parcel is in the cart, wherever it was
		for who: String in ["orange", "coral"]:
			lv.players[who].carrying = ""
		lv.set_state("pf_parcel", {"at": "scale", "on": "pf_rail", "by": ""})
	var set_wheel := func(i: int):
		if c.holding == "pf_wheel":
			use.call("coral", "pf_wheel", false)
		lv.set_state("pf_wheel", {"angle": MailRail.ANGLE[i]})
	var calm := func(): b._cool = 99.0 # no ring for a while
	# --- the ends of the pier ---
	var out := []
	for x: float in [102.5, 120.8]:
		for z: float in [-0.4, 5.2]:
			var v := lv.camera_for(o, Vector3(x, 1, z))
			for y: float in [1.0, 2.6]:
				var see := Transform3D(Basis(), v[0]).looking_at(v[1]).affine_inverse() * Vector3(x, y, z)
				var scr := Vector2(640, 360) + Vector2(see.x, -see.y) / -see.z * 360.0 / tan(deg_to_rad(22.5))
				if not Rect2(40, 60, 1200, 650).has_point(scr):
					out.append([x, z, scr.round()])
	t.check("nobody can walk out of the picture", out.is_empty(), str(out))
	# --- round one: where things come down ---
	t.check("he wakes up and leaves the place the rails point at", b.state.to != r.set_(), "%d, rails %d" % [b.state.to, r.set_()])
	o.teleport(Vector3(106.0, 1.05, 2.6))
	c.teleport(Vector3(117.5, 1.05, 2.0))
	await t.until(func(): return b.state.mode == "play", 9.0)
	t.check("round one: the bell hangs low", b.round_() == 0 and not b.big() and b.settled() != r.set_())
	t.check("without a parcel nobody can send", lv.parts.pf_send.prompt("orange") == "" and lv.parts.pf_send.prompt("coral") == "")
	await t.until(func(): return not b.state.ring.is_empty(), 4.0)
	await t.wait(0.1)
	t.check("a red ring where Orange stands, and a parcel is to come", b._circle.visible and b._circle.has(o.global_position) and b.state.ring[4] and not g.visible, str(b.state.ring))
	await t.until(func(): return b.state.ring.is_empty(), 4.0)
	await t.wait(0.05)
	t.check("whoever stays in it loses a heart", lv.hearts.orange == 2 and lv.hearts.coral == 3, str(lv.hearts))
	t.check("the parcel lies in the ring", g.state.at == "ground" and g.visible and g.global_position.distance_to(b._circle.position) < 0.2, "%s %s" % [g.state.at, g.global_position.snappedf(0.1)])
	t.check("not on the rails and not at the controls", not MailRail.beside(g.global_position, 1.0))
	await t.until(func(): return not b.state.ring.is_empty(), 7.0)
	t.check("now he only blows air, so there is never a second parcel", not b.state.ring[4] and b.state.ring[5] == "coral", str(b.state.ring))
	c.teleport(Vector3(113.6, 1.05, 4.6))
	await t.until(func(): return b.state.ring.is_empty(), 4.0)
	await t.wait(0.05)
	t.check("one step out of the ring is enough", lv.hearts.coral == 3, str(lv.hearts))
	# --- hopping, and joining while a ring is there ---
	var now := lv.clock
	c.hurt_left = 0.0
	c.teleport(Vector3(117.0, 1.05, 2.0))
	lv.set_state("boss", {"ring": [117.0, 2.0, now, now + 1.2, false, "coral"]})
	await t.wait(0.3)
	b._circle.put(Vector3.ZERO)
	b.apply({}, true) # somebody joins right now
	await t.wait(0.1)
	t.check("who joins sees the ring where it is", b._circle.visible and b._circle.has(c.global_position))
	await t.until(func(): return lv.clock > now + 1.2 - 0.34, 2.0)
	c.jump_held = true
	c.press_jump()
	await t.until(func(): return b.state.ring.is_empty(), 1.0)
	t.check("hopping at the right moment does not help: it comes from above", lv.hearts.coral == 2, "%.1f m up, %s" % [c.global_position.y - 1.0, lv.hearts])
	c.jump_held = false
	lv.heal_all()
	await t.wait(1.8)
	# --- the parcel ---
	calm.call()
	c.teleport(at.call(g.global_position + Vector3(1.0, 0, 0.3)))
	await t.wait(0.05)
	t.check("the button says GRAB for both", g.prompt("coral") == "GRAB" and g.prompt("orange") == "GRAB" and lv.use_label("coral") == "GRAB", lv.use_label("coral"))
	use.call("coral", "pf_parcel")
	await t.wait(0.1)
	t.check("Coral carries it", c.carrying == "pf_parcel" and g.state.at == "held")
	lv.hurt("coral", c.global_position + Vector3(0, 0, -1))
	await t.wait(0.1)
	t.check("a hit makes her drop it where she is", c.carrying == "" and g.state.at == "ground" and lv.hearts.coral == 2)
	lv.heal_all()
	await t.wait(1.8)
	c.teleport(at.call(g.global_position + Vector3(0, 0, 0.9)))
	await t.wait(0.05)
	use.call("coral", "pf_parcel")
	await t.wait(0.05)
	c.teleport(Vector3(112.6, 1.05, 1.0))
	c.facing = -PI * 0.5
	use.call("coral", "pf_parcel")
	await t.wait(0.1)
	t.check("it can't be put down on the rails", g.state.at == "ground" and not MailRail.beside(g.state.pos, 1.0), str(g.state.pos))
	c.teleport(at.call(g.global_position + Vector3(0, 0, 0.9)))
	await t.wait(0.05)
	use.call("coral", "pf_parcel")
	await t.wait(0.05)
	c.teleport(Vector3(111.6, 1.05, 2.4))
	c.hurt_left = 0.0
	lv.hurt("coral", c.global_position + Vector3(0, 0, 1))
	await t.wait(0.1)
	t.check("nor does it stay there when she drops it in fright", g.state.at == "ground" and c.carrying == "" and not MailRail.beside(g.state.pos, 1.0), str(g.state.pos))
	lv.heal_all()
	await t.wait(1.8)
	c.teleport(at.call(g.global_position + Vector3(0, 0, 0.9)))
	await t.wait(0.05)
	use.call("coral", "pf_parcel")
	await t.wait(0.05)
	lv._sync_part("pf_parcel", {"at": "pad", "by": ""}) # what the level does when a friend drops out
	await t.wait(0.05)
	t.check("when a friend drops out with it, it lies on the ground for the other", g.lies() and g.visible and c.carrying == "" and g.prompt("orange") == "GRAB" and not MailRail.beside(g.global_position, 1.0))
	c.teleport(at.call(g.global_position + Vector3(0, 0, 0.9)))
	await t.wait(0.05)
	use.call("coral", "pf_parcel")
	await t.wait(0.05)
	c.teleport(Vector3(112.9, 1.05, 4.1))
	await t.wait(0.05)
	t.check("beside the cart the button says PLACE", lv.use_label("coral") == "PLACE", lv.use_label("coral"))
	use.call("coral", "pf_parcel")
	await t.wait(0.1)
	t.check("then it is in the cart, and nobody takes it out again", r.loaded() and g.prompt("coral") == "" and g.global_position.distance_to(MailRail.STOP + Vector3(0, MailRail.SEAT, 0)) < 0.1, str(g.global_position))
	# --- the wheel ---
	o.teleport(Vector3(114.3, 1.05, 4.05))
	c.teleport(Vector3(108.7, 1.05, 4.05))
	await t.wait(0.05)
	t.check("Orange can't take the wheel, Coral can't send", w.prompt("orange") == "" and lv.parts.pf_send.prompt("coral") == "" and lv.use_label("orange") == "" and lv.use_label("coral") == "")
	o.teleport(Vector3(108.7, 1.05, 4.05))
	c.teleport(Vector3(114.3, 1.05, 4.05))
	await t.wait(0.05)
	t.check("their own buttons say STEER and SEND", lv.use_label("coral") == "STEER" and lv.use_label("orange") == "SEND", "%s %s" % [lv.use_label("coral"), lv.use_label("orange")])
	use.call("coral", "pf_wheel")
	await t.wait(0.1)
	c.move = Vector2(1, 0)
	await t.wait(0.12)
	c.move = Vector2.ZERO
	await t.wait(0.5)
	t.check("one push of the stick to the right: one track to the right", r.set_() == 2 and is_equal_approx(w.state.angle, 40.0) and absf(w.angle - 40.0) < 1.0, "%s %.1f" % [w.state.angle, w.angle])
	c.move = Vector2(1, 0)
	await t.wait(0.12)
	c.move = Vector2.ZERO
	await t.wait(0.1)
	t.check("there it ends", r.set_() == 2 and c.holding == "pf_wheel")
	c.move = Vector2(-1, 0)
	await t.wait(0.3)
	t.check("a push to the left: the middle", r.set_() == 1)
	await t.wait(0.5)
	t.check("held on, it goes further after a moment", r.set_() == 0)
	c.move = Vector2.ZERO
	use.call("coral", "pf_wheel", false)
	await t.wait(0.05)
	t.check("let go, the rails stay as they are", r.set_() == 0 and c.holding == "")
	# --- wrong rails ---
	set_wheel.call(2 if b.state.at == 0 else 0)
	calm.call()
	var was: int = b.state.at
	var hearts := str(lv.hearts)
	t.check("he does not run away from the rails in round one", b.state.to == b.state.at)
	use.call("orange", "pf_send")
	await t.wait(0.1)
	t.check("SEND: the cart rolls, and there is no second SEND", r.rolling() and lv.parts.pf_send.prompt("orange") == "")
	var sent := lv.clock
	await t.until(func(): return b.state.mode == "laugh", 5.0)
	t.check("wrong rails: it flies past into the open air and he laughs", b.state.mode == "laugh" and b.state.why == "rails" and b.state.hp == 3 and g.state.at == "shot", "after %.2f s" % [lv.clock - sent])
	t.check("a wrong try costs no heart", str(lv.hearts) == hearts)
	await t.until(func(): return g.state.at == "ground", 5.0)
	t.check("the parcel bounces back and lies beside the cart", g.state.at == "ground" and g.global_position.distance_to(MailRail.STOP) < 2.6 and not MailRail.beside(g.global_position, 1.2), str(g.global_position.snappedf(0.1)))
	await t.until(func(): return b.state.mode == "play" and b.state.at != was, 6.0)
	t.check("then he moves one place on, not to where the rails point", b.state.at != was and absi(b.state.at - was) == 1 and b.state.at != r.set_() and r.state.run == 0, "from %d to %d, rails %d" % [was, b.state.at, r.set_()])
	# --- turning the wheel to and fro all the time ---
	var bumps := 0
	var rung := 0
	var last_ := ""
	for i in 60 * 40:
		calm.call()
		o.hurt_left = 1.0
		c.hurt_left = 1.0
		if i % 11 == 0: # five times a second
			lv.set_state("pf_wheel", {"angle": MailRail.ANGLE[(i / 11) % 3]})
		if b.state.mode == "play" and r.state.run == 0:
			if g.state.at != "scale":
				load_.call()
			use.call("orange", "pf_send")
		if b.state.mode == "hit":
			rung += 1
			break
		if b.state.mode == "laugh" and last_ != "laugh":
			bumps += int(b.state.why == "points")
			t.check("the cart bumps against points that are still turning and brings the parcel back", b.state.why == "points" and g.state.at == "scale" and r.state.run == 2, "%s %s" % [b.state.why, g.state.at]) if bumps < 2 else null
		last_ = b.state.mode
		await t.get_tree().physics_frame
	t.check("so whoever turns the wheel to and fro all the time never gets a parcel through", bumps >= 4 and rung == 0, "%d times back, %d hits" % [bumps, rung])
	await t.until(func(): return b.state.mode == "play" and b.state.to == b.state.at and r.state.run == 0, 8.0)
	set_wheel.call((int(b.state.at) + 1) % 3)
	await t.wait(0.5)
	calm.call()
	load_.call()
	use.call("orange", "pf_send")
	await t.until(func(): return r.rolled() > float(r.state.up) - 0.03, 3.0)
	set_wheel.call(b.state.at)
	await t.until(func(): return r.state.track >= 0 or r.state.run != 1, 1.0)
	t.check("one turn in the last moment still counts", r.state.run == 1 and r.state.track == b.state.at, "run %d, track %d, he is at %d" % [r.state.run, r.state.track, b.state.at])
	lv.set_state("pf_rail", r.get_meta("first").duplicate(true)) # so this one does not ring the bell
	await t.wait(0.1)
	# --- somebody in the way ---
	await t.until(func(): return b.state.ring.is_empty(), 4.0)
	calm.call()
	lv.heal_all()
	o.hurt_left = 0.0
	c.hurt_left = 0.0
	hearts = str(lv.hearts)
	load_.call()
	set_wheel.call(b.state.at)
	c.teleport(Vector3(MailRail.MID, 1.05, 1.4))
	await t.wait(0.1)
	use.call("orange", "pf_send")
	await t.wait(0.1)
	t.check("somebody stands on the rails: SEND refuses", not r.rolling() and t.said == "Somebody stands on the rails", t.said)
	t.check("and the cards say who has to go", b.task("coral") == "Step off the rails" and b.task("orange") == "Somebody stands on the rails", "%s / %s" % [b.task("coral"), b.task("orange")])
	c.teleport(Vector3(114.0, 1.05, 1.6))
	await t.wait(0.1)
	use.call("orange", "pf_send")
	await t.wait(0.4)
	c.teleport(Vector3(MailRail.MID, 1.05, 1.3))
	var place := c.global_position
	await t.wait(1.6)
	t.check("somebody steps onto them later: the cart stops in front of them", r.state.stop > 0.0 and c.global_position.distance_to(place) < 0.1 and r._cart.global_position.z > c.global_position.z + 0.9, "cart %.1f, Coral %.1f" % [r._cart.global_position.z, c.global_position.z])
	t.check("nobody is hurt or pushed", str(lv.hearts) == hearts)
	t.check("the cards say why it stands still", b.task("coral") == "Step out of the cart's way!" and b.task("orange") == "Somebody stands in the cart's way", "%s / %s" % [b.task("coral"), b.task("orange")])
	c.teleport(Vector3(114.3, 1.05, 4.05))
	await t.until(func(): return b.state.mode != "play", 6.0)
	t.check("and rolls on when the way is free. The bell rings: round one is won", b.state.mode == "hit" and b.state.hp == 2 and g.state.at == "none" and r.state.stop < 0.0, "%s %d" % [b.state.mode, b.state.hp])
	c.teleport(Vector3(MailRail.MID, 1.05, 2.6))
	await t.wait(2.2)
	t.check("on its way back it waits for people too", r.state.run == 2 and r.state.stop > 0.0 and c.global_position.distance_to(Vector3(MailRail.MID, 1.0, 2.6)) < 0.15, "%s %s" % [r.state.run, c.global_position.snappedf(0.1)])
	c.teleport(Vector3(114.3, 1.05, 4.05))
	await t.until(func(): return r.state.run == 0, 4.0)
	t.check("then it is at the station again", r.state.run == 0 and r._cart.global_position.distance_to(MailRail.STOP) < 0.05)
	# --- round two: he breathes ---
	await t.until(func(): return b.state.mode == "play", 6.0)
	t.check("round two: he has left the place where he was hit", b.state.at != r.set_(), "at %d, rails %d" % [b.state.at, r.set_()])
	var away := func(): # nobody in a red ring
		for p: Player in [o, c]:
			p.hurt_left = 1.0
	await t.until(func(): return b.big(), 4.0)
	t.check("he swells, and his lamp blinks on the side to which he will go", b.state.lamp == signi(int(b.state.to) - int(b.state.at)) and b.state.to != r.set_(), "lamp %d, %d to %d, rails %d" % [b.state.lamp, b.state.at, b.state.to, r.set_()])
	await t.wait(1.0)
	t.check("big: the bell is up under his chin", b.rig.gold_at().y > 3.6, "%.1f" % b.rig.gold_at().y)
	load_.call()
	await t.until(func(): return not b.big() and b.state.mode == "play", 5.0)
	away.call()
	await t.wait(1.0)
	t.check("small: it hangs low again, in the way of the parcels", b.settled() >= 0 and b.rig.gold_at().distance_to(MailRail.aim(b.settled())) < 1.0, "%s off" % (b.rig.gold_at() - MailRail.aim(maxi(b.settled(), 0))).snappedf(0.01))
	set_wheel.call(b.state.at)
	use.call("orange", "pf_send")
	for i in 60 * 6: # Coral follows his lamp, but Orange was too late
		away.call()
		if b.state.mode != "play":
			break
		if r.set_() != b.state.to:
			set_wheel.call(b.state.to)
		await t.get_tree().physics_frame
	t.check("sent while he is small: he is big when it arrives, and it bounces off his belly", b.state.mode == "laugh" and b.state.why == "belly" and b.state.hp == 2, "%s %s" % [b.state.mode, b.state.why])
	await t.until(func(): return b.state.mode == "play" and g.state.at == "ground" and r.state.run == 0, 6.0)
	load_.call()
	for i in 60 * 12:
		away.call()
		if b.state.mode != "play":
			break
		if b.big() and lv.clock > float(b.state.breath[0]) + 0.5 and r.state.run == 0:
			use.call("orange", "pf_send")
		if r.set_() != b.state.to and b.state.lamp != 0:
			set_wheel.call(b.state.to)
		await t.get_tree().physics_frame
	t.check("sent while he is big, and the rails follow his lamp: round two is won", b.state.mode == "hit" and b.state.hp == 1, "%s %s %d" % [b.state.mode, b.state.why, b.state.hp])
	# --- round three: he watches the rails ---
	await t.until(func(): return b.state.mode == "play" and r.state.run == 0 and b.settled() >= 0, 8.0)
	load_.call()
	set_wheel.call(b.state.at)
	await t.wait(0.4)
	var first_at: int = b.state.at
	use.call("orange", "pf_send")
	await t.wait(0.2)
	c.teleport(Vector3(MailRail.MID, 1.05, 2.2)) # she stops the cart to win time
	for i in 60 * 3:
		away.call()
		await t.get_tree().physics_frame
	var second_at: int = b.state.at
	t.check("the cart rolls at him: he slips aside", second_at != first_at and r.state.stop > 0.0, "from %d to %d" % [first_at, second_at])
	set_wheel.call(second_at)
	await t.wait(0.5)
	c.teleport(Vector3(114.3, 1.05, 4.05))
	await t.wait(0.3)
	t.check("whoever stops the cart to win time wins nothing: he slips aside again", b.state.to != second_at and b.state.lamp != 0, "from %d to %d" % [second_at, b.state.to])
	for i in 60 * 6:
		away.call()
		if b.state.mode != "play":
			break
		await t.get_tree().physics_frame
	t.check("and the parcel misses him", b.state.mode == "laugh" and b.state.hp == 1, "%s %s" % [b.state.mode, b.state.why])
	await t.until(func(): return g.state.at in ["ground", "scale"], 5.0)
	for go: Array in [["nobody follows", false, "slip"], ["the rails never point at him", true, "rails"]]:
		await t.until(func(): return b.state.mode == "play" and r.state.run == 0, 8.0)
		load_.call()
		var here: int = b.state.at
		set_wheel.call(here if not go[1] else (0 if here != 0 else 1))
		for i in 60 * 14:
			away.call()
			if b.state.mode != "play":
				break
			if b.big() and lv.clock > float(b.state.breath[0]) + 0.5 and r.state.run == 0:
				use.call("orange", "pf_send")
			await t.get_tree().physics_frame
		t.check("round three, %s: it flies past" % go[0], b.state.mode == "laugh" and b.state.why == go[2] and b.state.hp == 1 and (b.state.at != here) == (not go[1]), "%s, he went from %d to %d" % [b.state.why, here, b.state.at])
		await t.until(func(): return g.state.at == "ground", 5.0)
	await t.until(func(): return b.state.mode == "play" and r.state.run == 0, 8.0)
	load_.call()
	set_wheel.call(b.state.at)
	await t.wait(0.5)
	var from: int = b.state.at
	t.check("as long as nothing rolls he stays", b.state.to == from)
	var told := -1.0
	for i in 60 * 14:
		away.call()
		if b.state.mode != "play":
			break
		if b.big() and lv.clock > float(b.state.breath[0]) + 0.5 and r.state.run == 0:
			use.call("orange", "pf_send")
		if b.state.lamp != 0 and told < 0.0:
			told = lv.clock
		if told > 0.0 and lv.clock > told + 0.8 and r.set_() != b.state.to: # that is quick enough
			set_wheel.call(b.state.to)
		await t.get_tree().physics_frame
	t.check("Coral follows his lamp 0.8 s later: round three is won", b.state.mode == "hit" and b.state.hp == 0, "%s %s, he went from %d to %d" % [b.state.mode, b.state.why, from, b.state.at])
	await t.until(func(): return b.state.mode == "asleep", 12.0)
	t.check("the bell hangs in its frame beside the gate, and has rung three times", is_instance_valid(b._prize) and b._prize.global_position.distance_to(CaptainPuff.BELFRY) < 0.05 and b._bells == 4, "%d" % (b._bells - 1))
	t.check("he sleeps on a cloud, and the parcels are back", b.spot.distance_to(CaptainPuff.BED) < 0.1 and b._gifts.size() == 5)
	b._enter("home") # once more, and somebody joins in the middle of it
	await t.wait(3.0)
	b.apply({}, true)
	await t.wait(0.1)
	t.check("who joins while the air goes out of him sees the bell in its frame and no parcels on him", b._prize.global_position.distance_to(CaptainPuff.BELFRY) < 0.05 and b.rig.gold_off and b.puff_rig().parcels_off and b.puff_rig().cap_off and b._gifts.size() == 5 and b._bells == 2, "%d" % b._bells)
	await t.until(func(): return b.state.mode == "asleep", 5.0)
	await t.wait(0.1)
	t.check("and at the end the same as everybody", b._bells == 4 and b._gifts.size() == 5 and not b.puff_rig().cap_off and b.spot.distance_to(CaptainPuff.BED) < 0.1, "%d" % b._bells)
	await _idle_wheel(t)
	await _downs(t)
	await _swaps(t)
	await _over_the_fence(t)
	await _reviewed(t)



## Orange plays as fast as nobody can, Coral never turns the wheel: he must never be hit.
static func _idle_wheel(t: Node) -> void:
	var lv: Level = t.lv
	var b: CaptainPuff = t.b
	var o: Player = t.p("orange")
	var tries := 0
	var won := 0
	var frights := 0
	var lied := 0
	var out: Array = []
	for i in 3:
		for hp in [3, 2, 1]:
			_anew(t)
			lv.set_state("pf_wheel", {"by": "", "angle": MailRail.ANGLE[i]})
			b.wake()
			lv.set_state("boss", {"hp": hp})
			var seen := 0.0
			var time := 0.0
			var last := 0
			while time < 27.0:
				time += 1.0 / 60.0
				o.hurt_left = 1.0
				t.p("coral").hurt_left = 1.0
				var g := b.parcel()
				if g.lies() or g.state.at == "held":
					lv.set_state("pf_parcel", {"at": "scale", "on": "pf_rail", "by": ""})
				if b.rail().state.run == 0 and b.state.mode == "play" and g.state.at == "scale" and (hp == 3 or b._good_time()):
					o.teleport(Vector3(108.7, 1.05, 4.05))
					lv._use("orange", "pf_send", true, o.global_position)
				if b.state.lit != seen and b.state.lamp != 0: # a lamp that tells the truth
					seen = b.state.lit
					frights += 1
					lied += int(int(b.state.to) == i or signi(int(b.state.to) - int(b.state.at)) != int(b.state.lamp))
				if b.state.mode == "hit":
					won += 1
					out.append([i, hp])
					break
				if int(b.state.fails) > last:
					tries += int(b.state.fails) - last
					last = b.state.fails
				await t.get_tree().physics_frame
	t.check("with a wheel nobody turns he is never hit, wherever it points", won == 0 and tries > 18, "%d parcels sent in vain, %d hits %s" % [tries, won, out])
	t.check("his lamp never lies, and he never goes to where the rails point", lied == 0 and frights > 18, "%d of %d" % [lied, frights])


## Everything as at the beginning, and he wakes up.
static func _anew(t: Node) -> void:
	var lv: Level = t.lv
	lv.set_state("boss", t.b.get_meta("first").duplicate(true))
	for id: String in t.k.props:
		lv.set_state(id, lv.parts[id].get_meta("first").duplicate(true))
	lv.set_state("pack_boss", {"done": false, "on": true})
	t.b.wake()


## Both go down in the middle of something. Afterwards nobody holds or carries anything, and all is
## as at the beginning.
static func _downs(t: Node) -> void:
	var lv: Level = t.lv
	var b: CaptainPuff = t.b
	var o: Player = lv.players.orange
	var c: Player = lv.players.coral
	var g := b.parcel()
	var r := b.rail()
	var there := []
	var bad := []
	for n: String in ["rolls", "carries", "flies", "falls"]:
		_anew(t)
		lv.heal_all()
		o.teleport(Vector3(108.7, 1.05, 4.05))
		c.teleport(Vector3(114.3, 1.05, 4.05))
		await t.until(func(): return b.state.mode == "play", 9.0)
		if n == "falls":
			await t.until(func(): return g.state.at == "fall", 9.0)
			there.append(g.state.at == "fall" and not b.state.ring.is_empty())
		else:
			b._cool = 99.0
			lv.set_state("boss", {"ring": []})
			if n == "carries":
				lv.set_state("pf_parcel", {"at": "ground", "by": "", "pos": Vector3(114.3, 1, 4.9), "since": lv.clock})
				await t.wait(0.1)
				lv._use("coral", "pf_parcel", true, c.global_position)
				await t.wait(0.1)
				there.append(c.carrying == "pf_parcel")
			else:
				lv.set_state("pf_parcel", {"at": "scale", "on": "pf_rail", "by": ""})
				lv._use("coral", "pf_wheel", true, c.global_position)
				lv._use("orange", "pf_send", true, o.global_position)
				await t.until(func(): return g.state.at == "shot" if n == "flies" else r.state.run == 1 and r.rolled() > 0.8, 5.0)
				there.append(c.holding == "pf_wheel" and (g.state.at == "shot" if n == "flies" else r.state.run == 1))
		for who: String in ["orange", "coral"]:
			lv.players[who].hurt_left = 0.0
			lv.hearts[who] = 1
			lv.hurt(who, lv.players[who].global_position + Vector3(1, 0, 0))
		there[-1] = there[-1] and o.down and c.down
		await t.until(func(): return not o.down and not c.down, 6.0)
		await t.wait(0.3)
		var now := [c.holding, c.carrying, o.carrying, lv.parts.pf_wheel.state.by, r.state.run, g.state.at, b.state.ring.size(), b.state.hp]
		if now != ["", "", "", "", 0, "none", 0, 3] or g.visible or not b.state.mode in ["still", "enter"]:
			bad.append([n, now, b.state.mode])
	t.check("both go down while the cart rolls, a parcel is carried, flies or falls: all is as at the beginning", there == [true, true, true, true] and bad.is_empty(), "%s %s" % [there, bad])


## Every few seconds a friend goes away and the AI takes over Coral, or gives her back, whatever
## she is doing right then. The fight has to go on and end.
static func _swaps(t: Node) -> void:
	var lv: Level = t.lv
	var b: CaptainPuff = t.b
	await _anew(t)
	lv.heal_all()
	lv.active = "orange"
	for who: String in ["orange", "coral"]:
		lv.players[who].teleport(t.inside(who))
	var o := BossPlay.new(b, "orange", t.use_for("orange"))
	var c := BossPlay.new(b, "coral", t.use_for("coral"))
	o.slow = 0.35
	c.slow = 0.35
	var time := 0.0
	var next := 2.0
	var swaps := 0
	var while_ := {} # what she was doing
	while b.state.mode != "asleep" and time < 240.0:
		time += 1.0 / 60.0
		next -= 1.0 / 60.0
		var p: Player = lv.players.coral
		if next < 0.0 or p.carrying != "" and not while_.has("play carries"):
			next = 2.3 + 0.7 * (swaps % 5)
			swaps += 1
			while_["%s%s" % [b.state.mode, " carries" if p.carrying != "" else (" holds" if p.holding != "" else "")]] = true
			if lv.companion:
				lv.set_ai("")
				p.local = true
			else:
				c.stop()
				lv.friend_gone()
				lv.set_ai("coral")
		o.step(1.0 / 60.0)
		if lv.companion == null:
			c.step(1.0 / 60.0)
		await t.get_tree().physics_frame
	t.check("the AI comes and goes %d times in the middle of everything, and they still win" % swaps, b.state.mode == "asleep" and swaps > 8, "%.0f s, during %s" % [time, ", ".join(while_.keys())])
	if lv.companion:
		lv.set_ai("")
	lv.players.coral.local = true
	o.stop()
	c.stop()


## Explorers run and jump against the fence and the bars from everywhere.
static func _over_the_fence(t: Node) -> void:
	var lv: Level = t.lv
	lv.set_state("boss", t.b.get_meta("first").duplicate(true))
	lv.set_state("pack_boss", {"done": false, "on": false})
	lv.stage = 1 # nothing happens meanwhile
	var p: Player = t.p("orange")
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var north := 9.0
	var top := 0.0
	var south := -9.0
	for i in 36:
		var from := Vector3(102.9 + 0.48 * i, 1.05, r.randf_range(0.2, 1.4))
		if i % 3 == 0: # from on top of something
			from = [Vector3(108.7, 2.3, 3.0), Vector3(114.3, 2.4, 3.0), Vector3(118.6, 2.3, 0.1)][i / 3 % 3]
		p.teleport(from)
		var to := Vector2(r.randf_range(-0.7, 0.7), -1).normalized() if i % 4 else Vector2(r.randf_range(-0.7, 0.7), 1).normalized()
		for k in 80:
			p.move = to
			p.jump_held = true
			if p.is_on_floor():
				p.press_jump()
			await t.get_tree().physics_frame
			north = minf(north, p.global_position.z)
			south = maxf(south, p.global_position.z)
			top = maxf(top, p.global_position.y)
	p.move = Vector2.ZERO
	p.jump_held = false
	t.check("nobody gets over the fence, onto the ramps or off the island", north > MailRail.FENCE and south < 5.6 and top < 6.0, "z %.2f to %.2f, at most %.1f m up" % [north, south, top - 1.0])
	lv.stage = 2
	lv.set_state("pack_boss", {"on": true})
	t.b.wake()
	await t.wait(0.1)


## What reviewers found.
static func _reviewed(t: Node) -> void:
	var lv: Level = t.lv
	var b: CaptainPuff = t.b
	var r := b.rail()
	var w: CaptainPuff.Wheel = lv.parts.pf_wheel
	var o: Player = t.p("orange")
	var c: Player = t.p("coral")
	lv.heal_all()
	for q: Player in [o, c]:
		if q.holding != "":
			lv._use(q.who, q.holding, false, q.global_position)
		q.carrying = ""
		q.move = Vector2.ZERO
	# somebody leans against the back of the station
	lv.set_state("boss", {"mode": "play", "hp": 3, "ring": [], "breath": [0.0, 0.0, 0.0], "to": 0, "at": 0, "lamp": 0, "why": ""})
	b._cool = 99.0
	o.teleport(Vector3(108.7, 1.05, 4.0))
	c.teleport(Vector3(MailRail.MID, 1.05, 4.90))
	lv.set_state("pf_parcel", {"at": "none"})
	lv.set_state("pf_rail", {"run": 2, "from": lv.clock, "held": 0.0, "stop": -1.0, "track": 1, "far": MailRail.FULL})
	await t.until(func(): return r.state.run == 0, 6.0)
	t.check("whoever leans against the back of the station does not stop the cart", r.state.run == 0, "run %s, stop %s" % [r.state.run, r.state.stop])
	# the cart follows somebody who walks slowly ahead of it
	c.teleport(Vector3(MailRail.MID, 1.05, 0.6))
	lv.set_state("pf_rail", {"run": 2, "from": lv.clock, "held": 0.0, "stop": -1.0, "track": 1, "far": MailRail.FULL})
	var stops := 0
	var was := -1.0
	var s := 0.0
	while s < 3.0:
		c.global_position.z = minf(0.6 + s * 1.2, 4.0)
		await t.get_tree().physics_frame
		s += 1.0 / 60.0
		stops += int(r.state.stop >= 0.0 and was < 0.0)
		was = r.state.stop
	t.check("behind somebody who walks slowly it does not rattle", stops <= 5, "%d stops in 3 s" % stops)
	c.teleport(Vector3(117.5, 1.05, 4.4))
	await t.until(func(): return r.state.run == 0, 6.0)
	# the cart comes back from an outer ramp, past somebody who stands beside the points
	for side: int in [0, 2]:
		c.teleport(Vector3(MailRail.MID + (1.5 if side == 0 else -1.5), 1.05, 2.3))
		await t.wait(0.1)
		lv.set_state("pf_rail", {"run": 2, "from": lv.clock, "held": 0.0, "stop": -1.0, "track": side, "far": MailRail.FULL})
		var held_up := 0
		var s2 := 0.0
		while s2 < 5.0 and r.state.run != 0:
			await t.get_tree().physics_frame
			s2 += 1.0 / 60.0
			held_up += int(r.state.stop >= 0.0)
		t.check("the cart from ramp %d does not stop for somebody who is not on the rails" % side, r.state.run == 0 and held_up == 0 and not MailRail.blocks(c.global_position), "stopped for %.1f s" % (held_up / 60.0))
	# a friend leans on the side of the cart
	lv.set_state("pf_parcel", {"at": "scale", "on": "pf_rail", "by": ""})
	c.teleport(Vector3(MailRail.MID + 0.87, 1.05, 3.0))
	await t.wait(0.1)
	t.check("whoever leans on the side of the cart in the station is not in its way", b.why_not() == "", b.why_not())
	r.send(1.9)
	await t.wait(0.4)
	t.check("so it leaves, and touches nobody", r.state.run == 1 and r.state.stop < 0.0 and absf(c.global_position.x - MailRail.MID - 0.87) < 0.03, "run %s, stop %s, %.2f m beside" % [r.state.run, r.state.stop, c.global_position.x - MailRail.MID])
	lv.set_state("pf_rail", {"run": 0, "stop": -1.0, "held": 0.0, "track": -1})
	lv.set_state("pf_parcel", {"at": "scale", "on": "pf_rail", "by": ""})
	c.teleport(Vector3(MailRail.MID + 0.90, 1.05, 1.6))
	await t.wait(0.1)
	t.check("near the points it swings out: there SEND is refused, and it says why", b.why_not() != "" and b.task("coral") == "Step off the rails", "%s / %s" % [b.why_not(), b.task("coral")])
	# the wheel
	lv.set_state("pf_wheel", {"angle": MailRail.ANGLE[1], "by": ""})
	lv.set_state("boss", {"mode": "play"})
	c.teleport(w.global_position + Vector3(0, 0.05, 1.0))
	lv.active = "coral"
	c.move = Vector2(1, 0)
	lv.press_use(true)
	await t.wait(0.35) # the level itself turns it, with his stick
	t.check("whoever comes running to the wheel does not turn it at once", w.track() == 1, str(w.track()))
	w.turn(0.0, 1.0 / 60.0)
	w.turn(1.0, 1.0 / 60.0)
	t.check("a new push does", w.track() == 2, str(w.track()))
	lv.press_use(false)
	await t.wait(0.1)
	c.move = Vector2.ZERO
	lv.press_use(true)
	c.move = Vector2(-1, 0) # as on the phone of a guest, where the answer of the host comes a little later
	w.apply({"by": ""}, false)
	await t.wait(0.06)
	t.check("a quick push after the button counts at once", w.track() == 1, str(w.track()))
	c.move = Vector2.ZERO
	await t.wait(0.1)
	c.move = Vector2(1, 0)
	await t.wait(0.1)
	t.check("the angle that a guest sends when letting go is that of the track", w.left_at() == MailRail.ANGLE[2], "%s, picture at %.0f" % [w.left_at(), w.angle])
	lv._use("coral", "pf_wheel", false, c.global_position)
	c.move = Vector2.ZERO
	lv.active = "orange"
	# both are on the floor, but the parcel that beats him is on its way already
	lv.set_state("boss", {"mode": "hit", "hp": 0})
	for q: Player in [o, c]:
		q.hurt_left = 0.0
		lv.hearts[q.who] = 1
		lv.hurt(q.who, q.global_position + Vector3(0, 0, -1))
	await t.wait(0.3)
	var down: bool = o.down and c.down
	await t.wait(2.4)
	t.check("both down while he is beaten: they get up, and the fight stays won", down and not o.down and not c.down and int(b.state.hp) == 0 and lv.parts.pack_boss.state.on, "down %s, hp %s, mode %s" % [down, b.state.hp, b.state.mode])
	lv.set_state("boss", {"hp": 3})
	lv.heal_all()
	# the card for whoever has let go of the wheel
	lv.set_state("boss", {"mode": "play", "hp": 1, "ring": [], "breath": [0.0, 0.0, 0.0], "at": 1, "to": 1, "lamp": 0, "why": ""})
	lv.set_state("pf_wheel", {"angle": MailRail.ANGLE[1], "by": ""})
	lv.set_state("pf_rail", {"run": 0, "stop": -1.0, "held": 0.0, "track": -1})
	lv.set_state("pf_parcel", {"at": "scale", "on": "pf_rail", "by": ""})
	o.teleport(Vector3(108.7, 1.05, 4.0))
	c.teleport(Vector3(117.5, 1.05, 4.4))
	await t.wait(0.1)
	t.check("round three: the card tells Coral to hold her wheel first", b.task("coral") == "Hold your wheel, then it rolls", b.task("coral"))
	lv.set_state("boss", {"hp": 3})
	# he is still about to move when the parcel misses
	lv.set_state("boss", {"mode": "play", "at": 0, "to": 1, "lamp": 1, "lit": lv.clock, "go": [lv.clock + 1.2, lv.clock + 1.9]})
	b._miss("belly")
	t.check("after a miss his lamp still shows where he goes", b.state.lamp == 1 and b.state.to == 1)
	# the handles of the last gate
	for id: String in ["h1", "h2"]:
		lv.set_state(id, {"locked": false, "by": ""})
		var p := (lv.parts[id] as Node3D).global_position
		for side: float in [-1.0, 1.0]:
			o.teleport(Vector3(p.x, 1.05, p.z + 0.75 * side))
			await t.wait(0.1)
			lv._use("orange", id, true, o.global_position)
			await t.wait(0.1)
			lv._use("orange", id, false, o.global_position)
			var x := o.global_position.x
			o.move = Vector2(-1, 0)
			await t.wait(0.5)
			o.move = Vector2.ZERO
			t.check("%s from the %s: afterwards you can walk on" % [id, "back" if side < 0.0 else "front"], x - o.global_position.x > 1.2, "%.1f m" % (x - o.global_position.x))
		lv.set_state(id, {"locked": true, "by": ""})
	lv.set_state("boss", {"mode": "play", "at": 0, "to": 0, "lamp": 0, "hp": 3, "fails": 0})
	lv.set_state("pf_parcel", {"at": "none"})
