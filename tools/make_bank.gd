extends SceneTree
## Finds good layouts and writes their seeds to scripts/logic/bank.gd.
## godot --headless -s tools/make_bank.gd -- <kind|all>
const WANT := 40
var KINDS := {
	"clues4": [func(s): return Clues.create(4, s), 4, 9], "clues5": [func(s): return Clues.create(5, s), 5, 12],
	"slide": [func(s): return Puzzles.Slide.new().make(s), 8, 16], "scales": [func(s): return Puzzles.Scales.new().make(s), 1, 99],
	"balance": [func(s): var p := Puzzles.Scales.new(); p.water = 4; return p.make(s), 1, 99], "stacks": [func(s): return Puzzles.Stacks.new().make(s), 13, 22],
	"gears": [func(s): return Puzzles.Gears.new().make(s), 8, 12], "mirrors": [func(s): return Puzzles.Mirrors.new().make(s), 6, 16],
	"jugs": [func(s): return Puzzles.Jugs.new().make(s), 8, 14], "canals": [func(s): return Puzzles.Canals.new().make(s), 10, 26],
	"tiles": [func(s): return Puzzles.Tiles.new().make(s), 12, 40], "carts": [func(s): return Puzzles.Carts.new().make(s), 12, 26],
	"lights1": [func(s): return Puzzles2.Lights.sized(3, 3).make(s), 3, 4], "lights2": [func(s): return Puzzles2.Lights.sized(4, 3).make(s), 5, 6], "lights3": [func(s): return Puzzles2.Lights.sized(4, 4).make(s), 6, 8],
	"stones1": [func(s): return Puzzles2.Stones.sized(6, 4).make(s), 3, 20], "stones2": [func(s): return Puzzles2.Stones.sized(8, 5).make(s), 5, 30],
	"stumps1": [func(s): return Puzzles2.Stumps.sized(3).make(s), 7, 7], "stumps2": [func(s): return Puzzles2.Stumps.sized(4).make(s), 13, 15],
	"golem1": [func(s): return Puzzles2.Golem.sized(4, 2).make(s), 5, 20], "golem2": [func(s): return Puzzles2.Golem.sized(5, 2).make(s), 7, 20], "golem3": [func(s): return Puzzles2.Golem.sized(6, 3).make(s), 10, 30],
	"picture1": [func(s): return Puzzles2.Picture.sized(4, 4).make(s), 2, 9], "picture2": [func(s): return Puzzles2.Picture.sized(5, 5).make(s), 3, 9], "picture3": [func(s): return Puzzles2.Picture.sized(6, 5).make(s), 3, 9],
	"grid1": [func(s): return Puzzles2.Grid.sized(4, true, 7).make(s), 1, 99], "grid2": [func(s): return Puzzles2.Grid.sized(4, true, 5).make(s), 1, 99], "grid3": [func(s): return Puzzles2.Grid.sized(5, false, 8).make(s), 1, 99],
	"line1": [func(s): return Puzzles2.OneLine.sized(8).make(s), 8, 8], "line2": [func(s): return Puzzles2.OneLine.sized(11).make(s), 11, 11], "line3": [func(s): return Puzzles2.OneLine.sized(14).make(s), 14, 14],
	"rings1": [func(s): return Puzzles2.Rings.sized(5, 6).make(s), 5, 6], "rings2": [func(s): return Puzzles2.Rings.sized(8, 9).make(s), 8, 9], "rings3": [func(s): return Puzzles2.Rings.sized(10, 11).make(s), 10, 11],
	"switches": [func(s): return Puzzles.Switches.new().make(s), 1, 9], "cipher": [func(s): return Puzzles.Cipher.new().make(s), 1, 99],
}


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for word: String in (KINDS.keys() if a[0] == "all" else a): # "kind" or "kind:first_seed"
		var kind := word.get_slice(":", 0)
		var t0 := Time.get_ticks_msec()
		var got := []
		var steps := []
		var s := int(word.get_slice(":", 1)) if ":" in word else 0
		var s0 := s
		while got.size() < WANT and Time.get_ticks_msec() - t0 < 22000:
			s += 1
			var g: int = KINDS[kind][0].call(s).grade()
			if g >= KINDS[kind][1] and g <= KINDS[kind][2]:
				got.append(s)
				steps.append(g)
		steps.sort()
		print("BANK %s %s" % [kind, JSON.stringify(got)])
		print("INFO %-9s kept %d of %d tried, moves %s..%s, %.1fs" % [kind, got.size(), s - s0, steps[0] if steps else "-", steps[-1] if steps else "-", (Time.get_ticks_msec() - t0) / 1000.0])
	quit()
