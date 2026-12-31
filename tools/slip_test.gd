extends Node
## Lets an explorer fall on top of every sign, button, lever, machine, lantern and animal. They have to be on the ground again
## soon, on top of a wide machine it may take longer, not stuck, and a jump from up there must not work.
## godot --headless --fixed-fps 60 --path . res://tools/slip_test.tscn -- [world ...] [--list]

var ALL := {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore, "tutorial": Tutorial}
const LONG := 4.0
var bad := 0


func _ready() -> void:
	Settings.keep = false
	var a := OS.get_cmdline_user_args()
	for w: String in ALL:
		if Array(a).any(func(q): return ALL.has(q)) and not w in a:
			continue
		var lv: Level = ALL[w].new()
		lv.world_seed = 7
		lv.offline = true
		add_child(lv)
		while not lv.settled:
			await get_tree().physics_frame
		await get_tree().physics_frame
		var tops := []
		for b: Node in lv.find_children("*", "CollisionObject3D", true, false):
			if not b.has_meta("slip"):
				continue
			for c: Node in b.get_children():
				if c is CollisionShape3D and not c.disabled and c.shape is BoxShape3D or c is CollisionShape3D and c.shape is CylinderShape3D:
					var high: float = (c.shape.size.y if c.shape is BoxShape3D else c.shape.height) * 0.5
					var top: Vector3 = c.global_position + Vector3(0, high, 0)
					var q := PhysicsPointQueryParameters3D.new()
					q.position = top + Vector3(0, 0.3, 0)
					q.collision_mask = Level.BUMP
					if lv.on_way(top) and lv.over_floor(top) and top.y < 60.0 and lv.get_world_3d().direct_space_state.intersect_point(q, 1).is_empty():
						tops.append([top, "%s/%s" % [b.get_parent().name, b.name]])
		var stuck := 0
		var slow := 0.0
		var p: Player = lv.players.orange
		lv.players.coral.teleport(Vector3(0, -80, 0))
		lv.players.coral.process_mode = Node.PROCESS_MODE_DISABLED
		for q: Array in tops:
			for off: Vector2 in [Vector2(0.02, 0.0), Vector2(0.12, -0.1)]:
				p.teleport(q[0] + Vector3(off.x, 0.25, off.y))
				for r: Vector2 in [Vector2(0, 1.3), Vector2(1.3, 0), Vector2(-1.3, 0), Vector2(0, -1.3), Vector2(0, 2.6), Vector2(2.6, 0), Vector2(-2.6, 0)]: # they come from a free place beside it
					var g := Vector3(q[0].x + r.x, 0, q[0].z + r.y)
					g.y = lv.walk_height(g.x, g.z)
					if not is_nan(g.y) and lv._fits_at(Vector2i(floori(g.x * 2.0), floori(g.z * 2.0)), {}):
						p._foot = g
						break
				p._buffer = 0.0 # nothing is left of the last one
				p._coyote = 0.0
				for i in 7: # the moment in which one may still jump after a floor has to be over
					await get_tree().physics_frame
				if p.wedged(): # no room up there at all
					continue
				var t := 0.0
				var high := 0.0
				p.jump_held = true
				var jumped := false
				while t < LONG and not (p.is_on_floor() and p._slip == Vector3.ZERO and p._firm <= 0.0) and p.global_position.y > q[0].y - 6.0: # on the ground, or on something beside it on which one may stand
					p.press_jump() # and jumps all the time
					await get_tree().physics_frame
					t += 1.0 / 60.0
					high = maxf(high, p.global_position.y - q[0].y)
					jumped = jumped or p._slid != Vector3.ZERO and p.velocity.y > 5.0
				p.jump_held = false
				for i in 8:
					await get_tree().physics_frame
				slow = maxf(slow, t)
				if t >= LONG or jumped or p.is_on_floor() and p.wedged():
					stuck += 1
					if a.has("--list"):
						print("       %s at %s: %.1f s, now at %s, highest +%.2f, on %s" % [q[1], (q[0] as Vector3).snappedf(0.1), t, p.global_position.snappedf(0.1), high, p._slip.snappedf(0.1)])
		bad += 1 if stuck else 0
		print("  %s  %-12s %3d tops, %d not left, at most %.2f s" % ["ok " if stuck == 0 else "BAD", w, tops.size(), stuck, slow])
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	print("SLIP-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)
