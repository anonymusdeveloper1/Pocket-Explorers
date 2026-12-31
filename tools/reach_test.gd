extends Node
## Builds many layouts of a world and checks that every button, lever, weight,
## plate and sign on the ground can be walked to from the start of its stage.
## godot --headless --fixed-fps 60 res://tools/reach_test.tscn -- <world> <layouts>

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var bad := {}
	var checked := 0
	for sd in int(a[1]):
		var lv: Level = {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore, "tutorial": Tutorial}[a[0]].new()
		lv.world_seed = sd * 37 + 1
		lv.offline = true
		add_child(lv)
		if lv.parts.has("boss_fence"): # the last handles lie behind it; it sinks when the boss is beaten
			lv.set_state("boss_fence", {"up": false})
		var c := Companion.new()
		c.level = lv
		c.set_script(preload("res://scripts/world/companion.gd"))
		c.level = lv
		await get_tree().physics_frame
		await get_tree().physics_frame
		lv.players.orange.collision_layer = 0
		add_child(c)
		while not c._ready_to_walk:
			await get_tree().physics_frame
		if lv is Tutorial: # one jumps over the brooks, or walks over a bridge
			for b: Array in Tutorial.BROOKS:
				for cx in range(b[0] * 2, b[1] * 2):
					for cz in range(-2, 2):
						c.nav.set_point_solid(Vector2i(cx, cz), false)
		for id: String in lv.parts:
			var p: Part = lv.parts[id]
			var k: int = p.get_meta("stage", 0)
			var at := p.global_position
			if p is Stool and at.y > -20.0: # one gets onto it from the rim
				at = ((p as Stool).machine as LeafFloor).rim((p as Stool).slot)
			if not (p is Knob or p is GearStand or p is Lever or p is Weight or p is Slot or p is Machines.Scale or p is Board or p is Socket) or is_nan(lv.walk_height(at.x, at.z)) and at.y > 1.6 or p is Knob and (p as Knob).small:
				continue
			var under := lv.terrain.height(at.x, at.z)
			if not (p is Knob and (p.get_parent() as Node3D) != lv) and p.get_parent() == lv and at.y > -20.0 and under < at.y - 0.5 and not p is Stool:
				bad["%s stands on nothing at %s (layout %d)" % [id, at.snappedf(0.1), lv.world_seed]] = true
			if id.begins_with("canal_v") or a[0] == "creek" and (id in ["w_latch", "w_decoy", "k1", "release", "b_raft", "h1", "h2"]):
				continue # reached by raft, ferry or jump; the bots play those
			if p.position.y < -20.0:
				continue # a plate that only later rounds use
			if a[0] == "skyrail" and id == "b3":
				continue # on the bank behind the twin carts
			var from := lv.spawn(k, "orange")
			if lv is Ascent and k != 1 and at.y > lv.high[k] + 2.0: # above the wall: from where the climb ends
				from = Vector3(Ascent.MID[k], lv.high[k + 1], Ascent.PLANE[k] - (4.0 if k == 0 else 6.0))
			if lv is Creek and at.x > Creek.EXIT_X: # the meadow of the turtle, from where the raft lands
				from = Vector3(85.2, 1, 1.6)
			if p is Pier: # from the middle of the same island: the bridges lead from one to the other
				from = (p as Pier).field().global_position + (p as Pier).field().middle((p as Pier).node())
			elif a[0] == "meadow" and k == 2 and at.x > 90.0: # the last handles, from where the last bridges end
				from = (lv.parts.beam2 as BeamField).global_position + (lv.parts.beam2 as BeamField).middle((lv.parts.beam2 as BeamField).b().goal())
			var field: Node = p.machine if p is Knob else null
			if field is YearField: # from the middle of the same island: the paths of the seasons lead from one to the other
				var on: int = p.place if p is SeasonBell or p is Lifebuoy else (field as YearField).place_of(at)
				if on > 0:
					from = field.global_position + YearField.isle(on)
			for q: Part in lv.parts.values(): # behind a pond, from where the frog puts them ashore
				if q is FrogPond and q.get_meta("stage", -1) == k and at.x > (q as FrogPond).dock().x:
					from = (q as FrogPond).ashore(0)
			var door: Part = lv.parts.get("gate_boss")
			if door and k == 2 and at.x > door.global_position.x: # in the hall of the boss
				from = Vector3(door.global_position.x + 3.0, 1, door.global_position.z)
			var side := 1.0 if at.z < from.z + 20 else -1.0
			var ok := false
			var wall := 1e9 # the closed gate of this stage
			for g: Part in lv.parts.values():
				if g is Gate and g.get_meta("stage", -1) == k:
					if door == null or k != 2 or g.global_position.x > from.x:
						wall = g.global_position.x if door == null else minf(wall, g.global_position.x)
			for off: Vector2 in [Vector2(0, 0.95), Vector2(0, -0.95), Vector2(0.95, 0), Vector2(-0.95, 0)]:
				var to := Vector2(at.x + off.x, at.z + off.y * side)
				var path := c.nav.get_point_path(c._cell(from.x, from.z), c._cell(to.x, to.y), false)
				var through := false
				for q in path:
					through = through or q.x > wall - 0.3
				if not through and path.size() > 0 and path[-1].distance_to(Vector2(at.x, at.z)) < (p.reach - 0.2 if p is SeasonBell or p is Lifebuoy else 1.45):
					ok = true
					break
			checked += 1
			if not ok:
				bad["%s at %s (layout %d)" % [id, at.snappedf(0.1), lv.world_seed]] = true
		c.queue_free()
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	print("REACH %-12s %d layouts, %d things checked, %d out of reach" % [a[0], int(a[1]), checked, bad.size()])
	for b: String in bad.keys().slice(0, 6):
		print("   ", b)
	get_tree().quit()
