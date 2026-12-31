class_name TossLogic
extends Logic
## Rules of Penguin Pass, the fourth challenge for four: a baby penguin is thrown from one to the next until it is home. Everybody
## throws exactly as far as they always count: Violet one place, Coral two, Rusty three, Cobalt four. Only where somebody stands to
## catch it can it land, and nobody walks while they hold it. Ice pillars are too high to throw over, holes are not. Everybody
## has to throw equally often, all the fish have to be snapped on the way, and the last throw ends in the nest. Wind blows every
## throw one place further to its side.
## State: where the baby is, who holds it (-1 nobody), how often each may still throw, which fish are eaten.
## Moves: lift it (who), let it go, so that it waddles back and all begins again (4 + who), and 8 + who * 16 + direction * 4 + who
## catches it. Into the nest: the thrower themself.

## Seeds that tools/make_team.gd has checked: solvable, few answers, and everybody can get to every place.
const SEEDS := {
	"toss1": [11, 24, 35, 37, 42, 52, 58, 64, 69, 70, 76, 80, 85, 88, 91, 104, 108, 114, 118, 122, 123, 126, 135, 136, 143, 144, 146, 157, 164, 179, 181, 184, 193, 195, 203, 208, 216, 217, 236, 240],
	"toss2": [12, 34, 55, 56, 75, 83, 95, 134, 176, 188, 209, 232, 238, 241, 254, 264, 276, 304, 323, 342, 347, 350, 358, 376, 382, 427, 450, 453, 508, 510, 544, 585, 599, 630, 637, 638, 687, 732, 756, 777],
	"toss3": [3, 5, 8, 10, 12, 13, 22, 33, 35, 36, 39, 41, 42, 47, 69, 70, 74, 75, 78, 80, 83, 86, 87, 98, 99, 101, 105, 108, 111, 112, 115, 116, 120, 124, 126, 128, 132, 134, 142, 143],
	"toss4": [3, 8, 9, 10, 12, 13, 20, 21, 24, 27, 30, 31, 33, 34, 35, 39, 41, 42, 47, 48, 49, 51, 53, 56, 67, 72, 74, 78, 79, 83, 84, 85, 86, 87, 93, 98, 99, 100, 101, 102],
	"toss5": [2, 4, 8, 11, 12, 13, 14, 17, 23, 30, 31, 32, 33, 37, 40, 42, 44, 45, 47, 48, 49, 51, 54, 57, 60, 61, 62, 67, 68, 69, 72, 73, 74, 75, 76, 78, 79, 83, 85, 90],
	"toss6": [3, 615, 966, 1086, 1509, 1979, 2502, 3188, 4107, 5205, 5376, 5716, 6162, 6237, 7367, 7754, 7791, 8167, 8498, 9450, 10481, 10864, 11321, 11617, 12024, 12104, 12622, 14810],
}

const FAR := [3, 2, 4, 1] ## in the order of TeamLogic.FOUR
const WAYS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)] ## east, south, west, north

var w := 7
var h := 5
var times := 1 ## so often everybody throws
var fishes := 0
var pillars := 3
var holes := 7
var windy := false
var most := 2 ## so many answers it may have


static func sized(a: int, b: int, times_: int, fishes_: int, pillars_: int, holes_: int, most_: int, windy_ := false) -> TossLogic:
	var l := TossLogic.new()
	l.w = a
	l.h = b
	l.times = times_
	l.fishes = fishes_
	l.pillars = pillars_
	l.holes = holes_
	l.most = most_
	l.windy = windy_
	return l


func many() -> int: return w * h
func open_(c: int) -> bool: return c >= 0 and c < many() and not c in cfg.shut
func start() -> Array: return [cfg.first, -1, times, times, times, times, 0]
func moves() -> int: return 72
func who(m: int) -> String: return "" if m < 0 or m >= 72 else TeamLogic.FOUR[m if m < 4 else m - 4 if m < 8 else (m - 8) / 16]
func won(s: Array) -> bool: return s[0] == cfg.nest
func throw_(k: int, d: int, j: int) -> int: return 8 + k * 16 + d * 4 + j


## First a way home, then holes and pillars beside it.
func _make() -> void:
	cfg = {"w": w, "h": h, "wind": WAYS[rng.randi_range(0, 3)] if windy else Vector2i.ZERO, "pillar": [], "hole": [], "fish": [], "shut": []}
	for tries in 200:
		var order := []
		for i in times:
			order.append_array(range(4))
		order = shuffled(order)
		if range(order.size() - 1).any(func(i): return order[i] == order[i + 1]):
			continue
		var c := rng.randi_range(0, many() - 1)
		var stand := [c]
		var over := []
		for k: int in order:
			var d := rng.randi_range(0, 3)
			var path := flight(c, k, d)
			if path.is_empty() or path[-1] in stand:
				break
			c = path[-1]
			stand.append(c)
			over.append_array(path.slice(0, -1).filter(func(q): return q >= 0))
		if stand.size() < order.size() + 1:
			continue
		over = shuffled(over.filter(func(q): return not q in stand))
		if over.size() < fishes:
			continue
		cfg.first = stand[0]
		cfg.nest = stand[-1]
		for q: int in over:
			if cfg.fish.size() < fishes and not q in cfg.fish:
				cfg.fish.append(q)
		var rest := shuffled(range(many()).filter(func(q): return not q in stand and not q in cfg.fish))
		cfg.hole = cfg.fish + rest.slice(0, maxi(holes - cfg.fish.size(), 0))
		rest = rest.filter(func(q): return not q in cfg.hole and not q in over)
		cfg.pillar = rest.slice(0, pillars)
		cfg.shut = cfg.hole + cfg.pillar + [cfg.nest]
		return


## The places a throw of k passes, the last one is where it lands. -1 for places outside. Empty: it can't be done, because it
## would land outside or because of a pillar.
func flight(c: int, k: int, d: int) -> Array:
	var out := []
	var x := c % w
	var y := c / w
	for i in FAR[k]:
		x += WAYS[d].x
		y += WAYS[d].y
		out.append(_cell(x, y))
		if out[-1] in cfg.pillar:
			return []
	if cfg.wind != Vector2i.ZERO:
		out.append(_cell(x + cfg.wind.x, y + cfg.wind.y))
	return out if out[-1] >= 0 and not out[-1] in cfg.pillar and out[-1] != c else []


func _cell(x: int, y: int) -> int: return y * w + x if x >= 0 and x < w and y >= 0 and y < h else -1


## Where it would land, for the ring on the ice, even when nobody could catch it there. -1: outside or behind a pillar.
func aim(c: int, k: int, d: int) -> int:
	var path := flight(c, k, d)
	return -1 if path.is_empty() else path[-1]


## The fish that are eaten after this flight.
func fed(fish: int, path: Array) -> int:
	for i in cfg.fish.size():
		if cfg.fish[i] in path:
			fish |= 1 << i
	return fish


func step(s: Array, m: int) -> Array:
	if won(s) or m < 0 or m >= 72:
		return []
	var r := s.duplicate()
	if m < 4:
		r[1] = m
		return r if s[1] < 0 else []
	if m < 8:
		return start() if s[1] == m - 4 else []
	var k := (m - 8) / 16
	var j := (m - 8) % 4
	if s[1] != k or s[2 + k] <= 0:
		return []
	var path := flight(s[0], k, (m - 8) / 4 % 4)
	if path.is_empty():
		return []
	r[2 + k] -= 1
	r[6] = fed(s[6], path)
	r[0] = path[-1]
	if path[-1] == cfg.nest:
		r[1] = -1
		return r if j == k and range(4).all(func(i): return r[2 + i] == 0) and r[6] == (1 << cfg.fish.size()) - 1 else []
	r[1] = j
	return r if j != k and s[2 + j] > 0 and open_(path[-1]) else []


## All throws that are possible now.
func throws(s: Array) -> Array:
	var out := []
	if s[1] >= 0:
		for d in 4:
			for j in 4:
				var m := throw_(s[1], d, j)
				if not step(s, m).is_empty():
					out.append(m)
	return out


## Home from here without letting it go, or [-1]. Remembers what leads nowhere.
func _home(s: Array, dead: Dictionary, banned: Array) -> Array:
	if won(s):
		return []
	if dead.has(s):
		return [-1]
	for m: int in (range(4) if s[1] < 0 else throws(s)):
		if m in banned:
			continue
		var way := _home(step(s, m), dead, banned)
		if way != [-1]:
			return [m] + way
	dead[s] = true
	return [-1]


func solve(from: Array, _cap := 0, banned: Array = []) -> Array:
	var way := _home(from, {}, banned)
	if way == [-1] and from[1] >= 0 and not 4 + int(from[1]) in banned: # wrong: it has to begin again
		var again := _home(start(), {}, banned)
		return [4 + int(from[1])] + again if again != [-1] else again
	return way


## How many ways home there are, and how many ways that end somewhere else: [right, wrong]. Stops counting when it is enough.
func count(s := start()) -> Array:
	var out := [0, 0]
	var on := range(4).map(func(k): return step(s, k)) if s[1] < 0 else throws(s).map(func(m): return step(s, m))
	if on.is_empty():
		return [1, 0] if won(s) else [0, 1]
	for n: Array in on:
		var q := [1, 0] if won(n) else count(n)
		out[0] += q[0]
		out[1] += q[1]
		if out[0] > most or out[1] > 4000:
			break
	return out


## Can everybody get to every place on the ice? All round it there is room.
func joined() -> bool:
	var seen := {}
	var queue := range(many()).filter(func(c): return open_(c) and (c % w in [0, w - 1] or c / w in [0, h - 1]))
	for c: int in queue:
		seen[c] = true
	while not queue.is_empty():
		var c: int = queue.pop_back()
		for d: Vector2i in WAYS:
			var to := _cell(c % w + d.x, c / w + d.y)
			if to >= 0 and open_(to) and not seen.has(to):
				seen[to] = true
				queue.append(to)
	return seen.size() == range(many()).filter(open_).size()


## 0: not good enough. Else in how many ways one can go wrong.
func grade() -> int:
	if not cfg.has("nest") or cfg.fish.size() < fishes or cfg.pillar.size() < pillars or not joined():
		return 0
	var n := count()
	return n[1] if n[0] > 0 and n[0] <= most and n[1] <= 4000 else 0
