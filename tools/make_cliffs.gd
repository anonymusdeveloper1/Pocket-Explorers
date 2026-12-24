extends SceneTree
## Searches wall sections for the new way of climbing (scripts/logic/cling.gd) and
## prints the good ones. One process per kind, side by side: tools/make_cliffs.sh
## godot --headless --path . -s tools/make_cliffs.gd -- <kind> <seconds> <how many>

## kind -> [tool of the helper, height, ropes, stepping stones, marks, levers, least and most moves, least turns]
const KINDS := {
	"swap1": ["bow", 6, 1, 2, 2, 0, 4, 7, 3],
	"swap2": ["hammer", 9, 1, 3, 2, 0, 4, 9, 3],
	"swap3": ["bow", 9, 1, 3, 3, 1, 6, 12, 5],
	"swap4": ["hammer", 9, 1, 3, 3, 1, 6, 14, 5],
	"swap5": ["bow", 12, 2, 4, 4, 2, 8, 20, 5],
}
var rng := RandomNumberGenerator.new()


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var k: Array = KINDS[a[0]]
	rng.seed = hash(a[0]) + 5 + (int(a[3]) if a.size() > 3 else 0)
	seed(rng.seed)
	var until := Time.get_ticks_msec() + int(float(a[1]) * 1000)
	var got := 0
	var tries := 0
	var seen := {}
	while Time.get_ticks_msec() < until and got < int(a[2]):
		tries += 1
		var row := _wall(k)
		if row.is_empty() or seen.has(row.r):
			continue
		var c := Cling.from(row, "orange" if k[0] == "bow" else "coral")
		if c.marks.length() < k[4] or c.levers.length() < k[5]:
			continue
		var p := c.solve(c.start(), 3000)
		if p == [-1] or p.size() < k[6] or p.size() > k[7]:
			continue
		var turns := 0 # how often the work changes hands
		for i in range(1, p.size()):
			turns += 1 if c.who(p[i]) != c.who(p[i - 1]) else 0
		if turns < k[8] or range(k[5]).any(func(l): return not p.has(c.marks.length() + l)) or c.grade() == 0:
			continue
		seen[row.r] = true
		row.n = p.size()
		got += 1
		print("ROW %s %s" % [a[0], JSON.stringify(row)])
	print("DONE %s: %d of %d tries" % [a[0], got, tries])
	quit()


## Patches of rough rock from the ground to the top, each linked to the next by a
## ring whose rope touches both, or by planks. Levers sit on patches further off.
func _wall(k: Array) -> Dictionary:
	var W := Cling.W
	var h: int = k[1]
	var bow: bool = k[0] == "bow"
	var g := []
	g.resize(W * h)
	g.fill(".")
	var put := func(x: int, y: int, c: String) -> bool:
		if x < 0 or x >= W or y < 0 or y >= h or g[y * W + x] != ".":
			return false
		g[y * W + x] = c
		return true
	var x := rng.randi_range(1, W - 2)
	var y := 0
	var patches := []
	var used := 0
	for i in 9:
		var wide := rng.randi_range(1, 3)
		var side := 1 if x < W / 2 else -1
		if rng.randf() < 0.3:
			side = -side
		var cells := []
		for dx in wide:
			for dy in rng.randi_range(1, 2):
				if put.call(x + dx * side, y - dy if i > 0 else y + dy, "#"):
					cells.append(Vector2i(x + dx * side, y - dy if i > 0 else y + dy))
		if cells.is_empty():
			return {}
		patches.append(cells)
		var top: int = cells.map(func(c): return c.y).max()
		if top >= h - 1:
			break
		var edge: int = cells.map(func(c): return c.x * side).max() * side
		if bow:
			if used >= k[4]:
				return {}
			var cx := edge + side
			var r := mini(top + rng.randi_range(2, 3 if h < 8 else 4), h - 1)
			if not put.call(cx, r, "ABCD"[used]):
				return {}
			used += 1
			x = cx + side
			y = mini(r + rng.randi_range(-1, 0), h - 1)
		else:
			var cx := edge
			var cy := top
			var sign_ := rng.randi_range(0, k[4] - 1)
			for j in rng.randi_range(2, 4):
				if rng.randf() < 0.55:
					cx += side
				else:
					cy += 1
				put.call(cx, cy, "01234567"[sign_ + (0 if rng.randf() < 0.25 else 4)])
				if rng.randf() < 0.25:
					sign_ = rng.randi_range(0, k[4] - 1)
			x = cx + side
			y = mini(cy + rng.randi_range(0, 1), h - 1)
		if x < 0 or x >= W:
			return {}
	if patches[-1].map(func(c): return c.y).max() < h - 1:
		return {}
	var letters := "ABCD" if bow else "abcd"
	for i in range(used, k[4]): # the bolts, and rings that lead aside
		for t in 12:
			if put.call(rng.randi_range(0, W - 1), rng.randi_range(2, h - 1), letters[i]):
				break
	for i in k[5]: # patches aside with a lever
		var from: Vector2i = patches[rng.randi() % patches.size()].pick_random()
		var lx := clampi(from.x + rng.randi_range(-4, 4), 0, W - 1)
		var ly := clampi(from.y + rng.randi_range(0, 4), 2, h - 2)
		if not put.call(lx, ly, "xy"[i]):
			return {}
		put.call(lx + (1 if rng.randf() < 0.5 else -1), ly, "#")
	var order := range(k[4])
	order.shuffle()
	var shut := {}
	for i in k[5]:
		shut[letters[order[i]]] = "xy"[i]
	var rows := []
	for q in h:
		rows.append("".join(g.slice(q * W, q * W + W)))
	return {"r": "/".join(rows), "kind": k[0], "ropes": k[2], "hang": 3 if h < 8 else 4, "shut": shut}
