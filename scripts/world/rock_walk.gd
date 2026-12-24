class_name RockWalk
## Climbs an explorer to a cell of a FreeWall with the same stick and jump button
## a person has. Used by the companion and by the test bot.


## Where to hold on in a cell. In the lowest row high up, because pulling down there
## means to let go.
static func hold(w: FreeWall, i: int) -> Vector2:
	var m := w.middle(i)
	return Vector2(m.x, maxf(m.y, FreeWall.HANDS + 0.02))


## False when it can't get there or `alive` says stop.
static func to_cell(p: Player, w: FreeWall, goal: int, alive: Callable) -> bool:
	var tree := p.get_tree()
	var time := 0.0
	var stuck := 0.0
	var last := Vector2.INF
	while time < 24.0:
		if not alive.call():
			break
		var dt := p.get_physics_process_delta_time()
		time += dt
		if p.cling == null:
			if not await _get_on(p, w, goal, alive):
				break
			continue
		var here := w.cell_at(p.grip)
		var to := hold(w, goal)
		if here == goal and p._leap.is_empty() and p.grip.distance_to(to) < 0.22:
			p.move = Vector2.ZERO
			return true
		var way := w.cl().path(w.state.s, here, goal) if here >= 0 else []
		if way.is_empty(): # not from here: down, and up another way
			p.move = Vector2.ZERO
			p.drop()
			await tree.create_timer(0.7).timeout
			continue
		if way.size() > 1:
			to = hold(w, way[1])
			var d := Cling.at(way[1]) - Cling.at(here)
			if maxi(absi(d.x), absi(d.y)) > 1 and p._leap.is_empty(): # a gap: line up, then leap
				var from := hold(w, here)
				if p.grip.distance_to(from) > 0.3:
					to = from
				else:
					p.move = Vector2(d.x, -d.y).normalized()
					p.press_jump()
					await tree.physics_frame
					await tree.physics_frame
					continue
		var v := to - p.grip
		if way.size() > 1 and absf(v.x) > 0.12 and absf(v.y) > 0.12: # along the cells, not across a corner
			v = Vector2(v.x, 0) if w.ok(p.grip + Vector2(v.x, 0)) else Vector2(0, v.y)
		p.move = Vector2(v.x, -v.y).limit_length(0.36) / 0.36
		stuck = stuck + dt if p.grip.distance_to(last) < 0.002 else 0.0
		last = p.grip
		if stuck > 1.2:
			p.move = Vector2.ZERO
			p.press_jump()
			stuck = 0.0
		await tree.physics_frame
	p.move = Vector2.ZERO
	return false


## Up and over the edge from the top row.
static func over_top(p: Player, w: FreeWall, alive: Callable) -> bool:
	var tree := p.get_tree()
	var t := 0.0
	while p.cling and t < 4.0 and alive.call():
		p.move = Vector2(0, -1)
		t += p.get_physics_process_delta_time()
		await tree.physics_frame
	p.move = Vector2.ZERO
	return p.cling == null and p.global_position.y > w.ledge() - 0.3


## Walks to the foot of the rock below a hold that leads to the goal, and grabs it.
static func _get_on(p: Player, w: FreeWall, goal: int, alive: Callable) -> bool:
	var best := -1
	var least := 999
	for c in FreeWall.W * 2:
		if w.cl().holds(c, w.state.s) and not (c >= FreeWall.W and w.cl().holds(c - FreeWall.W, w.state.s)):
			var way := w.cl().path(w.state.s, c, goal)
			if not way.is_empty() and way.size() < least:
				least = way.size()
				best = c
	if best < 0:
		return false
	var x := w.left() + w.middle(best).x
	var foot := w.global_position.z + 1.15
	var tree := p.get_tree()
	var t := 0.0
	while t < 9.0 and p.cling == null:
		if not alive.call():
			p.move = Vector2.ZERO
			return false
		var d := Vector2(x - p.global_position.x, foot - p.global_position.z)
		if d.length() > 0.3 and (absf(d.x) > 0.2 or p.global_position.z > foot + 0.3):
			p.move = d.limit_length(0.5) / 0.5
		else:
			p.move = Vector2(0, -1)
			if best >= FreeWall.W and p.is_on_floor():
				p.press_jump()
				p.jump_held = true
		t += p.get_physics_process_delta_time()
		await tree.physics_frame
	p.move = Vector2.ZERO
	return p.cling != null
