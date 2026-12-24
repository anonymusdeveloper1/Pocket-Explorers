class_name Clues
extends Logic
## Put n symbols in the right order. Each explorer can read only half of the
## clues; together they leave exactly one order, and neither half is enough.

var n := 5


static func create(size: int, s: int) -> Clues:
	var c := Clues.new()
	c.n = size
	c.make(s)
	return c


func holds(c: Array, order: Array) -> bool:
	var a: int = order.find(c[1])
	match c[0]:
		"left": return a < order.find(c[2])
		"just": return a + 1 == order.find(c[2])
		"next": return absi(a - order.find(c[2])) == 1
		"apart": return absi(a - order.find(c[2])) > 1
		"gap": return absi(a - order.find(c[2])) == c[3] + 1
		"not": return a != c[2]
		"end": return a == 0 or a == n - 1
		"mid": return a != 0 and a != n - 1
	return false


func _perms() -> Array:
	var out := [[]]
	for i in n:
		var more := []
		for p: Array in out:
			for v in n:
				if not p.has(v):
					more.append(p + [v])
		out = more
	return out


func count(clues: Array, perms: Array) -> int:
	var k := 0
	for p: Array in perms:
		var ok := true
		for c: Array in clues:
			if not holds(c, p):
				ok = false
				break
		if ok:
			k += 1
	return k


func _make() -> void:
	var answer := shuffled(range(n))
	var perms := _perms()
	var pool := []
	for a in n:
		for b in n:
			if a == b:
				continue
			pool.append(["left", a, b])
			if a < b:
				pool.append(["next", a, b])
				pool.append(["apart", a, b])
				for g in range(1, n - 2):
					pool.append(["gap", a, b, g])
			pool.append(["just", a, b])
		pool.append(["mid", a])
		for i in n:
			pool.append(["not", a, i])
	var picked := []
	var uses := {}
	for c: Array in shuffled(pool):
		if not holds(c, answer) or uses.get(c[0], 0) >= 2:
			continue
		var left := count(picked + [c], perms)
		if left == count(picked, perms):
			continue
		picked.append(c)
		uses[c[0]] = uses.get(c[0], 0) + 1
		if left == 1:
			break
	for c: Array in picked.duplicate(): # drop clues the others already imply
		var rest := picked.duplicate()
		rest.erase(c)
		if count(rest, perms) == 1:
			picked = rest
	var o := []
	var k := []
	for i in picked.size():
		(o if i % 2 == 0 else k).append(picked[i])
	cfg = {"answer": answer, "orange": o, "coral": k, "unique": count(picked, perms) == 1, "o_left": count(o, perms), "c_left": count(k, perms)}


func grade() -> int:
	if not cfg.unique or cfg.orange.size() < 2 or cfg.coral.size() < 2:
		return 0
	return cfg.orange.size() + cfg.coral.size() if cfg.o_left >= n - 1 and cfg.c_left >= n - 1 else 0
