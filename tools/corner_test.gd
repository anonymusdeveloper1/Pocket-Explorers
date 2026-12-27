extends Node
## Exactly at the edge of a gate pillar the physics can hold somebody fast, so that no way leads on or back. An
## explorer runs at both edges, a fifth of a millimetre apart, and must never stay there (Player._let_loose).
## godot --headless --fixed-fps 60 --path . res://tools/corner_test.tscn [-- --fast]
## --fast is the control run: without the small step aside the test must find somebody who is stuck.


func _ready() -> void:
	var control := OS.get_cmdline_user_args().has("--fast")
	var lv := Tutorial.new()
	lv.world_seed = 5
	lv.offline = true
	add_child(lv)
	await get_tree().create_timer(0.3).timeout
	lv.set_state("gate_2", {"open": true})
	await get_tree().create_timer(0.3).timeout
	var p: Player = lv.players.orange
	var edge: float = lv.parts.gate_2.global_position.x - 0.5
	var stuck := 0
	var runs := 0
	for side: float in [1.0, -1.0]:
		for way: float in [0.0, 0.06, -0.06, 0.4]:
			for i in 60:
				p.teleport(Vector3(edge - 0.36, 1.001, (1.1605 + i * 0.0002) * side))
				var longest := 0
				var still := 0
				for f in 16:
					p.move = Vector2.from_angle(way)
					if control:
						p._held_fast = 0
					await get_tree().physics_frame
					still = still + 1 if p.get_position_delta().length() < 0.0005 and Vector2(p.velocity.x, p.velocity.z).length() > 1.0 else 0
					longest = maxi(longest, still)
				runs += 1
				stuck += 1 if longest > 5 else 0
	print("CORNER-TEST %s, %d of %d stuck" % ["ok" if (stuck == 0) != control else "BAD", stuck, runs])
	get_tree().quit(0 if (stuck == 0) != control else 1)
