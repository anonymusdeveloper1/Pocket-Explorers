class_name PhraseTest
extends Node
## Every sentence that is shown while playing needs its pictures (scripts/ui/phrases.gd), and every picture a file.
## The sentences are read out of the scripts themselves, so a new one without pictures is noticed. Then it plays through
## all stages with the AI's menu and the signs, for sentences that are put together from pieces.
## godot --headless --path . res://tools/phrase_test.tscn [-- --list | --only strings,rules,levels]

const FOLDERS := ["res://scripts/world", "res://scripts/bosses", "res://scripts/puzzle"]
const FILES := ["res://scripts/logic/climb.gd", "res://scripts/logic/cling.gd", "res://scripts/ui/hud.gd", "res://scripts/main.gd"]
const SKIP := ["autoplay.gd", "how.gd"] ## only for tests, or no sentences of the game
## Words in the scripts that are not shown to the player while playing, or only a piece of a sentence.
const NOT := ["title", "about", "_init", "_boxes", "name_", "clip", "lines"]
var bad := 0
var _used := {} ## rules that were needed, by their sentence
var _list := false


func _ready() -> void:
	Settings.keep = false
	var a := OS.get_cmdline_user_args()
	_list = a.has("--list")
	var only: PackedStringArray = a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray(["strings", "rules", "levels"])
	if "rules" in only:
		_rules()
	if "strings" in only:
		_strings()
	if "levels" in only:
		await _levels()
	if only.size() == 3:
		var idle := Phrases.RULES.filter(func(r): return not _used.has(r[0])).map(func(r): return r[0])
		print("  %d rules that nobody needed: %s" % [idle.size(), "\n    ".join([""] + idle) if _list else "see --list"])
	print("PHRASE-TEST %s" % ("ok" if bad == 0 else "%d BAD" % bad))
	get_tree().quit(0 if bad == 0 else 1)


func fail(what: String) -> void:
	bad += 1
	print("  BAD  ", what)


## Every picture of every rule has a file, and no rule hides behind an earlier one.
func _rules() -> void:
	var worlds := _worlds()
	var seen := {}
	for r: Array in Phrases.RULES:
		if r.size() < 3 or r.size() > 4:
			fail("not [sentence, pictures, places, short form]: %s" % str(r))
			continue
		if r.size() == 4 and (r[3] as String).length() > 95:
			fail("the short form is long: %d letters: %s" % [(r[3] as String).length(), r[3]])
		if (r[0] as String).length() > 95 and r.size() == 3 and not "*" in r[0]:
			fail("needs a short form: " + r[0])
		if seen.has(r[0]):
			fail("twice: " + r[0])
		seen[r[0]] = true
		for w: String in worlds:
			for who: String in ["orange", "coral"]:
				for t: String in (r[1] as String).split(" ", false):
					if not t in [">", "+", "{rest}"]:
						_files(Phrases.fill(t, r[0], worlds[w], who), r[0])
	for word: String in Phrases.WORDS:
		_files(Phrases.button(word), "button " + word)
	for w: String in worlds:
		_files(Phrases.GOLD[w], "golden thing of " + w)
		(worlds[w] as Level).free()
	print("  %d rules looked at" % Phrases.RULES.size())


var _known := {}
func _files(t: String, where: String) -> void:
	if _known.has(t):
		return
	_known[t] = true
	for n: String in t.split("/", false):
		if not n.begins_with("#") and not n in ["both_face", "four_face"] and not Icons.has(n):
			fail("no picture '%s' for: %s" % [n, where])


static func make(world: String) -> Level:
	return {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "tutorial": Tutorial, "ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore}[world].new()


static func _worlds() -> Dictionary:
	var out := {}
	for w: String in Phrases.GOLD:
		out[w] = make(w)
	return out


## All sentences that are written in the scripts.
func _strings() -> void:
	var files := FILES.duplicate()
	for d: String in FOLDERS:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd") and not f in SKIP:
				files.append(d + "/" + f)
	var n := 0
	for path: String in files:
		var by := path.get_file().get_basename()
		var function := ""
		var line := 0
		for l in FileAccess.get_file_as_string(path).split("\n"):
			line += 1
			if "print(" in l or l.begins_with("var title") or by == "main" and not "hud.say(" in l:
				continue
			var s := l.strip_edges()
			if s.begins_with("func ") or s.begins_with("static func "):
				function = s.get_slice("func ", 1).get_slice("(", 0)
			if function in NOT:
				continue
			var words := _literals(l)
			if "add_board(" in l or "_sign(" in l: # its name and its title; a board for only one of the two has clues
				if words.size() > 2 and words[2] in ["orange", "coral"]:
					continue
				words = words.slice(2)
			for t in words:
				if not _is_sentence(t):
					continue
				n += 1
				var said := _filled(t)
				var r := Phrases.rule(said, _world_by(by))
				if r.is_empty():
					fail("no pictures: %s:%d %s: %s" % [path.get_file(), line, function, said])
					continue
				_used[r[0]] = true
				if _list:
					print("  ", said, "  ->  ", r[1])
	print("  %d sentences in %d scripts" % [n, files.size()])


static func _world_by(script: String) -> String:
	return {"elder_tree": "tree", "storm_eagle": "cliff", "penguin_pass": "penguins", "season_shore": "seasons"}.get(script, script)


## The challenges for four: as each of them.
func _four(seen: Dictionary) -> void:
	for w: String in ["ruins", "lagoon", "meadow", "penguins", "seasons"]:
		await _four_in(w, {"ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore}[w].new(), seen)


func _four_in(world: String, lv: Team, seen: Dictionary) -> void:
	lv.world_seed = 7
	lv.offline = true
	add_child(lv)
	await get_tree().create_timer(0.3).timeout
	for stage in 3:
		lv.stage = stage
		for who: String in lv.crew():
			for t: String in [lv.objective(who), lv.tip(who), lv.hint(who)]:
				_shown(t, world, seen, "stage %d, %s" % [stage + 1, who])
	remove_child(lv)
	lv.queue_free()


## The texts between quotation marks in a line of code, without comments.
static func _literals(l: String) -> PackedStringArray:
	var out := PackedStringArray()
	var i := 0
	while i < l.length():
		if l[i] == "#":
			break
		if l[i] == "\"":
			var k := i + 1
			while k < l.length() and l[k] != "\"":
				k += 2 if l[k] == "\\" else 1
			out.append(l.substr(i + 1, k - i - 1).c_unescape())
			i = k
		i += 1
	return out


## A sentence begins with a capital letter or a name, has a space and is no path or format.
static func _is_sentence(t: String) -> bool:
	if not " " in t or t.length() < 8 or t.ends_with(" ") or t.begins_with(" ") or t.begins_with("res://"):
		return false
	var first := t.left(1)
	if first != first.to_upper() or first == first.to_lower() and not t.begins_with("%s "):
		return false
	return t != t.to_upper() and t.to_lower() != t


static func _filled(t: String) -> String:
	for q: String in ["%s", "%d", "%.1f", "%.0f"]:
		var i := t.find(q)
		while i >= 0:
			t = t.left(i) + ("Coral" if q == "%s" else "3") + t.substr(i + q.length())
			i = t.find(q)
	return t.replace("%%", "%")


## Goes through every stage of every world as Orange and as Coral: task, hint, signs, what the AI can be asked for.
func _levels() -> void:
	var seen := {}
	for w: String in Phrases.GOLD:
		var lv := make(w)
		lv.world_seed = 7
		lv.offline = true
		add_child(lv)
		await get_tree().create_timer(0.3).timeout
		lv.active = "orange"
		lv.set_ai("coral")
		for stage in 4:
			if stage == 3:
				lv.skip_to_boss()
			else:
				lv.stage = stage
			await get_tree().create_timer(0.3).timeout
			for who: String in ["orange", "coral"]:
				for t: String in [lv.objective(who), lv.tip(who), lv.hint(who)]:
					_shown(t, w, seen, "stage %d, %s" % [stage + 1, who])
			for o: Array in lv.companion.options():
				_shown(o[0], w, seen, "the AI's menu in stage %d" % (stage + 1))
		for p: Part in lv.parts.values():
			if p is Board:
				for l: Array in (p as Board).lines if not (p as Board).source.is_valid() else (p as Board).source.call():
					if l.size() == 1 and l[0] is String and (p as Board).only == "":
						_shown(l[0], w, seen, "sign " + p.id)
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	await _four(seen)
	await _lessons(seen)
	print("  %d different sentences in the 13 worlds and the tutorial" % seen.size())


## The tutorial has lessons instead of stages.
func _lessons(seen: Dictionary) -> void:
	var lv := Tutorial.new()
	lv.world_seed = 7
	lv.offline = true
	lv.ai = "coral"
	add_child(lv)
	await get_tree().create_timer(0.3).timeout
	for k in Tutorial.LESSONS.size():
		lv.lesson = k
		lv.stage = Tutorial.LESSONS[k][1]
		for x: float in [0.0, 13.0, 25.0, 45.0, 57.0, 70.0, 78.0]:
			lv.players.orange.teleport(Vector3(x, 1.05, 0.0))
			for t: String in [lv.objective("orange"), lv.tip("orange"), lv.hint("orange")]:
				_shown(t, "tutorial", seen, "lesson " + Tutorial.LESSONS[k][0])
	remove_child(lv)
	lv.queue_free()
	await get_tree().process_frame


func _shown(t: String, w: String, seen: Dictionary, where: String) -> void:
	if t == "" or seen.has(w + t):
		return
	seen[w + t] = true
	var r := Phrases.rule(t, w)
	if r.is_empty():
		fail("no pictures: %s, %s: %s" % [w, where, t])
		return
	_used[r[0]] = true
	if _list:
		print("  %s: %s  ->  %s" % [w, t, r[1]])
