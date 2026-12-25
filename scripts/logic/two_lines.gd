class_name TwoLines
extends Logic
## The star pictures of Ursa. Two explorers draw one picture at the same time, each with a line of
## its own: from star to star, and every link exactly once, by one of them. Every picture is a box
## round her with a wing on each side. A wing always leaves two stars with an odd number of links, so
## there are four of them: one line can never draw the picture, two lines can, and each line has to
## begin at such a star and ends at another one.
## State: Orange's star, Coral's star (-1: not begun), the links drawn so far as bits, and who has
## drawn a link already (bit 0 Orange, bit 1 Coral). Moves: 0 to 7 Orange goes to that star, 8 to 15
## Coral does. As long as somebody has drawn nothing, another star is simply another beginning.

const N := 8
## The stars A to H, clockwise from the left at the back: metres to the right and toward the camera.
const AT := [Vector2(-7.2, -3.3), Vector2(-3.7, -5.1), Vector2(3.5, -4.9), Vector2(7.3, -3.6), Vector2(6.9, 2.4), Vector2(3.5, 4.7), Vector2(-3.5, 4.9), Vector2(-7.3, 2.3)]
const BOX := ["BC", "CF", "FG", "BG"]
## What can hang on the box on the left, for a wing of one, two or three links.
const WINGS := [
	["AB", "GH", "AG", "BH"],
	["AB AH", "GH AH", "AG AH", "BH AH", "AB AG", "GH BH", "AB BH", "GH AG"],
	["AB AH GH", "AB AG GH", "AB BH GH"]]
const MIRROR := {"A": "D", "B": "C", "G": "F", "H": "E"} ## the same on the right

var wing := 1


## k: how many links each wing has, 1 to 3
static func sized(k: int) -> TwoLines:
	var l := TwoLines.new()
	l.wing = k
	return l


## A picture out of its wings.
static func of(left: String, right: String) -> TwoLines:
	var l := TwoLines.new()
	l._fill(left, right)
	return l


func _make() -> void:
	var w: Array = WINGS[wing - 1]
	_fill(w[rng.randi_range(0, w.size() - 1)], w[rng.randi_range(0, w.size() - 1)])


func _fill(left: String, right: String) -> void:
	var all := BOX + Array(left.split(" ")) + Array(right.split(" ")).map(func(q): return MIRROR[q[0]] + MIRROR[q[1]])
	cfg = {"links": all.map(func(q): return [q.unicode_at(0) - 65, q.unicode_at(1) - 65])}


func start() -> Array: return [-1, -1, 0, 0]
func moves() -> int: return N * 2
func who(m: int) -> String: return "orange" if m < N else "coral"
func full() -> int: return (1 << cfg.links.size()) - 1
func won(s: Array) -> bool: return s[2] == full()
static func side(w: String) -> int: return 0 if w == "orange" else 1


## The link between two stars that is still open, or -1.
func link(bits: int, a: int, b: int) -> int:
	for i in cfg.links.size():
		var e: Array = cfg.links[i]
		if not bits >> i & 1 and (e[0] == a and e[1] == b or e[0] == b and e[1] == a):
			return i
	return -1


## How many links are still open at a star.
func open(bits: int, star: int) -> int:
	var n := 0
	for i in cfg.links.size():
		if not bits >> i & 1 and star in cfg.links[i]:
			n += 1
	return n


func step(s: Array, m: int) -> Array:
	var k := m / N
	var to := m % N
	if s[k] == to:
		return []
	var n := s.duplicate()
	n[k] = to
	var i := link(s[2], s[k], to) if s[k] >= 0 else -1
	if i >= 0:
		n[2] |= 1 << i
		n[3] |= 1 << k
		return n
	return n if not s[3] >> k & 1 and open(s[2], to) > 0 else []


## This line has drawn something, and no open link leads on from its last star.
func ended(s: Array, w: String) -> bool:
	var k := side(w)
	return s[3] >> k & 1 and open(s[2], s[k]) == 0


## Neither line can go on, and links are left: the picture can't be finished any more.
func stuck(s: Array) -> bool:
	return not won(s) and ended(s, "orange") and ended(s, "coral")


## Can the open links still be drawn, by lines that go on from these stars? -1: that line may begin
## anywhere, -2: there is no such line. No trying out: a connected piece can be drawn by lines that begin at certain stars if
## few enough of its stars have an odd number of links (Euler).
func doable(bits: int, a: int, b: int) -> bool:
	var odd := 0
	var group := range(N)
	for i in cfg.links.size():
		if bits >> i & 1:
			continue
		var e: Array = cfg.links[i]
		odd ^= 1 << e[0] ^ 1 << e[1]
		var from: int = group[e[1]]
		var to: int = group[e[0]]
		for v in N:
			if group[v] == from:
				group[v] = to
	var need := 0 # lines that have to begin somewhere of their own
	for g in N:
		var links := 0
		for i in cfg.links.size():
			links += 1 if not bits >> i & 1 and group[cfg.links[i][0]] == g else 0
		if links == 0:
			continue
		var ends := 0
		var mine := 0
		for v in N:
			mine |= 1 << v if group[v] == g else 0
		var left := odd & mine
		for v: int in [a, b]:
			if v >= 0 and group[v] == g:
				ends += 1
				left ^= 1 << v
		var n := 0
		for v in N:
			n += left >> v & 1
		need += maxi(ceili((n - ends) * 0.5), 1 if ends == 0 else 0)
	return need <= int(a == -1) + int(b == -1)


func can_win(s: Array) -> bool:
	return doable(s[2], s[0] if s[3] & 1 else -1, s[1] if s[3] & 2 else -1)


## Every move of this explorer after which the picture can still be finished. The friend stays with
## the star it has begun at; with `anew` it may begin somewhere else, if it has drawn nothing yet.
func good(s: Array, w: String, anew := false) -> Array:
	var k := side(w)
	var out := []
	for v in N:
		var n := step(s, k * N + v)
		if n.is_empty():
			continue
		var at := [n[0], n[1]]
		if anew and not n[3] >> (1 - k) & 1:
			at[1 - k] = -1
		if doable(n[2], at[0], at[1]):
			out.append(k * N + v)
	return out


## Every star at which this explorer can begin, next to what the friend has begun or drawn.
func beginnings(s: Array, w: String) -> Array:
	var k := side(w)
	var o: int = s[1 - k]
	return range(N).filter(func(v): return open(s[2], v) > 0 and (doable(s[2], v, o) if k == 0 else doable(s[2], o, v)))


## Straight to the goal, because `good` never leads into a dead end. Both take turns where they can.
func solve(from: Array, cap := 60000, banned: Array = []) -> Array:
	if not banned.is_empty(): # one of them does nothing: try everything
		return super(from, cap, banned)
	var s := from.duplicate()
	var way := []
	var k := 0
	while not won(s):
		var fine := doable(s[2], s[0], s[1]) # from the stars where they are now
		var m := -1
		for turn in 4: # first with the friend's beginning as it is, then with another one
			var w: String = ["orange", "coral"][(k + turn) % 2]
			var all := good(s, w, turn > 1)
			var draw := all.filter(func(q): return step(s, q)[2] != s[2])
			if fine and not draw.is_empty():
				m = draw[0]
			elif (not fine or s[side(w)] < 0) and not all.is_empty():
				m = all[0]
			if m >= 0:
				k = side(w) + 1
				break
		if m < 0 or way.size() > 40:
			return [-1]
		way.append(m)
		s = step(s, m)
	return way


## The open links, shared out as evenly as possible: [the stars Orange goes to, the stars Coral goes
## to], or [] if it can't work out from where they are now. ahead: how many links more Orange has
## drawn already.
func share(s: Array, ahead := 0) -> Array:
	var left := 0
	for i in cfg.links.size():
		left += 1 - (int(s[2]) >> i & 1)
	if not doable(s[2], s[0], s[1]):
		return []
	var want := clampi((left - ahead + 1) / 2, 0, left)
	for d in left + 1:
		for n: int in ([want] if d == 0 else [want - d, want + d]):
			var way: Array = []
			if n >= 0 and n <= left and _split(s[2], s[0], s[1], n, way):
				return [way.slice(0, n), way.slice(n)]
	return []


## Orange draws n links more, and Coral all the others: looks for such a way and puts it into `way`.
func _split(bits: int, a: int, b: int, n: int, way: Array) -> bool:
	if n == 0:
		if not doable(bits, -2, b):
			return false
		while bits != full():
			for v in N:
				var i := link(bits, b, v)
				if i >= 0 and doable(bits | 1 << i, -2, v):
					bits |= 1 << i
					b = v
					way.append(v)
					break
		return true
	for v in N:
		var i := link(bits, a, v)
		if i >= 0 and doable(bits | 1 << i, v, b):
			way.append(v)
			if _split(bits | 1 << i, v, b, n - 1, way):
				return true
			way.pop_back()
	return false


static func letter(v: int) -> String: return "ABCDEFGH"[v] if v >= 0 else "-"
