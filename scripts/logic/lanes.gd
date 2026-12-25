class_name Lanes
extends Logic
## The field in front of Ticktock: 4 columns and 3 lanes with a brass weight for each explorer. A
## weight slides until something stops it. Orange pulls his towards himself, Coral knocks hers away
## from her. Won when a weight stands in every lane the beetle is going to take. It waits in the
## west, so nothing can be pulled there; but Coral can squeeze in between it and the first column,
## and so no place is a dead end.
## A state is [column and lane of Orange's weight, the same of Coral's].

const W := 4
const H := 3
const N := 0
const S := 1
const E := 2
const O := [N, S, E] ## Orange's moves 0 to 2
const C := [N, S, E, 3] ## Coral's moves 3 to 6, the last one is west
const DIR := [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]
## Starts that need both explorers: which lanes, and [lane order free, slides needed, starts].
## Counted by trying all 132 places of the two weights; tools/boss_rules/clockwork.gd checks them.
const START := {
	"0+2": ["0111", "0121", "0131", "1101", "1121", "1131", "2101", "2111", "2131", "3101", "3111", "3121"], # two slides, one each
	"1": ["1032", "2032", "1230", "2230"], # two slides: his weight is the stop for hers, or the other way round
	"0+1": ["1030", "1022", "2030", "2012", "0200", "0212", "0222", "0232", "1210", "1232", "2220", "2232", "3230", "3212", "3222"], # three slides
	"2+1": ["0010", "0020", "0030", "0002", "1030", "1012", "2030", "2022", "3010", "3020", "3032", "1220", "1232", "2210", "2232"],
	"0+1 easy": ["1032", "2032", "3231"], # two slides
	"2+1 easy": ["3031", "1230", "2230"],
}


static func pick(kind: String, r: RandomNumberGenerator) -> Array:
	var s: String = START[kind][r.randi_range(0, START[kind].size() - 1)]
	return [int(s[0]), int(s[1]), int(s[2]), int(s[3])]


func lanes() -> Array: return cfg.lanes
func start() -> Array: return cfg.start
func moves() -> int: return 7
func who(m: int) -> String: return "orange" if m < 3 else "coral"


static func way(m: int) -> Vector2i: return DIR[O[m] if m < 3 else C[m - 3]]
static func inside(p: Vector2i) -> bool: return p.x >= 0 and p.x < W and p.y >= 0 and p.y < H


## Where a weight comes to rest.
static func end(from: Vector2i, d: Vector2i, other: Vector2i) -> Vector2i:
	while inside(from + d) and from + d != other:
		from += d
	return from


func step(s: Array, m: int) -> Array:
	var o := Vector2i(s[0], s[1])
	var c := Vector2i(s[2], s[3])
	var d := way(m)
	if m < 3: # he stands outside, and nothing may lie between
		var q := o + d
		while inside(q):
			if q == c:
				return []
			q += d
		var to := end(o, d, c)
		return [] if to == o else [to.x, to.y, c.x, c.y]
	var stand := c - d
	if stand == o:
		return []
	var to := end(c, d, o)
	return [] if to == c else [o.x, o.y, to.x, to.y]


func won(s: Array) -> bool:
	return lanes().all(func(l): return s[1] == l or s[3] == l)
