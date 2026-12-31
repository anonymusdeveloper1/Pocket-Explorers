class_name Cast
## Who plays whom. "orange" and "coral" are the two PARTS in every puzzle, with their colours: which button is whose. Each
## part is played by a FIGURE: Rusty always plays the orange part and Coral the coral one, Cobalt and Violet play either. A figure is
## only another look: it runs, jumps and climbs like the others, and it carries the colour of its part.
## The room knows who has picked what (Net.lobby.looks), so both phones show the same.
##
## Everything a player reads or sees of an explorer goes through here: name_of, tell and picture. The sentences in the code
## always say "Orange" and "Coral", because they are also the key to their pictures (Phrases). The players read "Rusty": that is
## the name of the boy with the orange cap since 31 December 2026. Orange is still his colour.

## name: what the players read. To rename a figure, change it here. girl: she, her. voice: how much higher or lower
const FIGURES := {
	"orange": {"name": "Rusty", "girl": false, "voice": 1.0},
	"coral": {"name": "Coral", "girl": true, "voice": 1.0},
	"cobalt": {"name": "Cobalt", "girl": false, "voice": 0.84, "sounds": "orange"},
	"violet": {"name": "Violet", "girl": true, "voice": 1.16, "sounds": "coral"},
}

## Where "he, him, his" means the orange explorer and "she, her" the coral one. Everywhere else it is an animal or a boss.
const HIS := ["Then he pulls her", "cannot move while he holds", "and he follows, or to", "to the block next to him", "nearest weight in his line", "a weight toward him", "toward him, Coral", "a flower in line with him", "or beside him, Coral", "bat him on with", "raise his blade", "holds his blade", "and he comes to her", "exactly in his line", "he can't move"]
const HERS := ["Then he pulls her", "Then she pulls Orange", "in line with her", "and she comes to the block", "the wheel beside her", "wheel she hangs", "away from her", "she bats it on", "to a gold ring she", "and he comes to her", "She has only one: a new rope", "her only rope", "she is safe", "she can't come", "She bats it to its kind", "bats her nut", "Her hook", "her stone", "her next stone", "Her stone was", "Pull her only when", "when she stands on one stone"]

static var team := false ## a challenge for four: every figure is a part of its own, with its own colour (Team)
static var _told := {} ## sentences that have been asked for already: many are drawn anew in every frame
static var _names: RegEx
static var _his: RegEx
static var _hers: RegEx


static func other(who: String) -> String: return "coral" if who == "orange" else "orange"


## The figure that plays a part.
static func figure(who: String) -> String: return who if team else picked(who)


## The figure that was picked in the camp for a part, also during a challenge for four.
static func picked(who: String) -> String:
	var f: String = Net.lobby.get("looks", {}).get(who, who)
	return f if FIGURES.has(f) else who


static func name_of(who: String) -> String: return FIGURES[figure(who)].name


## A sound of the voice, with the pitch for whoever plays the part: ["jump_orange", 0.84]
static func voice(sound: String, who: String) -> Array:
	var f := figure(who)
	return [sound + FIGURES[f].get("sounds", f), FIGURES[f].voice]


## A sentence as the player reads it: with the names of those who play, and she instead of he where it has to be.
static func tell(text: String) -> String:
	var o: Dictionary = FIGURES[figure("orange")]
	var c: Dictionary = FIGURES[figure("coral")]
	var key: String = o.name + c.name + "|" + text
	if not _told.has(key):
		if _told.size() > 600: # numbers that count make a new sentence every time
			_told.clear()
		_told[key] = _say(text, o, c)
	return _told[key]


static func _say(text: String, o: Dictionary, c: Dictionary) -> String:
	if _names == null:
		_names = RegEx.create_from_string("\\b(Orange|ORANGE|Coral|CORAL)\\b(?! tiles)")
		_his = RegEx.create_from_string("\\b([Hh])(e|im|is)\\b")
		_hers = RegEx.create_from_string("\\b([Ss]he|[Hh]er)\\b( (?:only|nut|next|stone|hook)\\b)?")
	var out := text
	var his: bool = o.girl and HIS.any(func(s: String): return s in text)
	var hers: bool = not c.girl and HERS.any(func(s: String): return s in text)
	if his: # marked first, so that nothing is turned round twice
		out = _his.sub(out, "\u0001$1$2", true)
	if hers:
		for m: RegExMatch in _reversed(_hers.search_all(out)):
			var w := m.get_string(1)
			var to: String = "he" if w.to_lower() == "she" else ("his" if m.get_string(2) != "" else "him")
			out = out.substr(0, m.get_start(1)) + (to.capitalize() if w[0] == w[0].to_upper() else to) + out.substr(m.get_end(1))
	if his:
		for q: Array in [["he", "she"], ["him", "her"], ["his", "her"], ["He", "She"], ["Him", "Her"], ["His", "Her"]]:
			out = RegEx.create_from_string("\u0001%s\\b" % q[0]).sub(out, q[1], true)
	for m: RegExMatch in _reversed(_names.search_all(out)):
		var w := m.get_string()
		var n: String = (o if w.to_lower() == "orange" else c).name
		out = out.substr(0, m.get_start()) + (n.to_upper() if w == w.to_upper() else n) + out.substr(m.get_end())
	return out


static func _reversed(a: Array) -> Array:
	a.reverse()
	return a


## What the clothes of a figure show: the colour of its part. Where that is its own colour already, something that stands out.
static func accent(who: String) -> Color:
	return {"cobalt": Color(0.98, 0.78, 0.22), "violet": Color(0.84, 0.74, 1.0)}.get(who, Props.who_color(who))


## The picture of whoever plays the part, instead of the one of Rusty or Coral. "=orange_face" is Rusty, whoever plays.
static func picture(n: String) -> String:
	if n.begins_with("="):
		return n.substr(1)
	for who: String in ["orange", "coral"]:
		if n == who + "_head" or n == who + "_face" or n == who + "_whole":
			var f := figure(who)
			if f != who:
				return f + ("_whole" if n.ends_with("_whole") else "_face")
	return n.replace("_head", "_face") if n in ["cobalt_head", "violet_head"] else n # only the first two have a drawn head
