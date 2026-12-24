class_name Logic
extends RefCounted
## Rules of one puzzle, with no visuals. A state is an Array of ints. The same
## seed gives the same puzzle on both phones. `solve` proves it can be done and
## tells how many moves it takes, which is how layouts are picked for the bank.

var cfg := {}
var rng := RandomNumberGenerator.new()


func make(s: int) -> Logic:
	rng.seed = s
	_make()
	return self


func _make() -> void: pass
func start() -> Array: return []
func moves() -> int: return 0
## Next state, or [] when the move is not possible.
func step(_s: Array, _m: int) -> Array: return []
func won(_s: Array) -> bool: return false
## Which explorer may make this move. "" means either.
func who(_m: int) -> String: return ""


## Shortest list of moves from a state to the goal; [-1] if impossible.
func solve(from: Array, cap := 60000, banned: Array = []) -> Array:
	if won(from):
		return []
	var seen := {from: [null, -1]}
	var queue := [from]
	var i := 0
	while i < queue.size() and i < cap:
		var s: Array = queue[i]
		i += 1
		for m in moves():
			if banned.has(m):
				continue
			var n := step(s, m)
			if n.is_empty() or seen.has(n):
				continue
			seen[n] = [s, m]
			if won(n):
				var path := []
				var at: Variant = n
				while seen[at][1] >= 0:
					path.push_front(seen[at][1])
					at = seen[at][0]
				return path
			queue.append(n)
	return [-1]


## Place in a way to the goal of the first move that `me` can make right now, even
## when the friend's moves before it are still open: the way must end the same with
## that move done first. -1 when `me` has to wait. This is how two work side by side.
func early(from: Array, way: Array, me: String) -> int:
	var goal := walk(from, way)
	for i in way.size():
		if who(way[i]) != me or way.find(way[i]) < i:
			continue
		if i == 0:
			return 0
		var end := walk(from, [way[i]] + way.slice(0, i) + way.slice(i + 1))
		if not end.is_empty() and (end == goal or won(end)):
			return i
	return -1


## State after a list of moves, or [] when one of them is not possible.
func walk(from: Array, way: Array) -> Array:
	var s := from
	for m: int in way:
		s = step(s, m)
		if s.is_empty():
			return []
	return s


## Quality score for the bank: 0 rejects the layout, otherwise its length.
func grade() -> int:
	var p := solve(start())
	return 0 if p == [-1] else p.size()


func shuffled(a: Array) -> Array:
	var b := a.duplicate()
	for i in range(b.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = b[i]
		b[i] = b[j]
		b[j] = t
	return b


func turns(path: Array) -> Vector2i:
	var o := 0
	var c := 0
	for m: int in path:
		if who(m) == "orange": o += 1
		elif who(m) == "coral": c += 1
	return Vector2i(o, c)
