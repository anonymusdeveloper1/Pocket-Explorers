class_name How
## "How it works": for every stage and every boss a strip of three or four pictures with a few words under each. The
## pictures are assets/ui/how/<world>_<stage>_<n>.webp, taken by tools/how.sh from real moments of the puzzle. Stage 4 is
## the boss, stage 5 are the animals that come before the second stage of Eagle Cliff. As long as the pictures of a strip are missing, the card shows the old text of the sign.
## Keep the words short: at most about 45 letters, simple English, what one does and why. The picture says the rest.

const DATA := {
	"creek": [
		["One holds the lever, the other crosses", "Bring the weight with the same sign", "The dots add up: 3 + 2 = 5", "Both scales must show their number exactly"],
		["Hold the lever: the lift goes up", "Each of you knows half of the clues. Talk!", "Only one order is right", "After each crate you change jobs"],
		["One turns the wheel, the other rides", "Free the far wheel, then bring your friend", "The raft slides until a rock stops it", "Each steers two ways. Stop on green!"],
		["Load the scale: exactly his number", "One holds the brake, the other lures him", "Red floor: jump off, he comes!", "He lies on his side. Both pull the gold!"],
	],
	"switchworks": [
		["Each of you knows half of the clues. Talk!", "Put one crate on every numbered plate", "The clues say which one goes where", "All five right? The gate opens"],
		["Coral's sign shows the order for the exit", "Orange sends the first crate: A, B or EXIT", "Coral moves crates on from A and B", "The last one in comes out first"],
		["Turn every hand to its green mark", "Every dial also turns others", "You know the links of your friend's dials", "All six green? The door opens"],
		["The lamps show the way of the current", "Hold on until your friend has the next lever", "Too long, and the spark hits you", "The last one: the golden switch on his back"],
	],
	"lighthouse": [
		["Each of you knows half of the clues. Talk!", "Orange turns 1, 3 and 5, Coral 2 and 4", "The clues say which symbol goes where", "You both agree? Then press CHECK"],
		["Your button turns the mirror with its number", "A flat mirror lets the light pass", "Light up all three crystals", "And end in the red lamp house"],
		["Only Orange sees the flashes", "Only Coral knows what they mean", "Set the answer together, then press CHECK", "Mind the rule: backwards, or twice"],
		["Turn your light to your friend's mirror", "Both lights together are too bright for her", "Red ring: step out of it", "Ink! Only your friend can wipe it off"],
	],
	"floodworks": [
		["Orange and Coral open different pipes", "Water runs until one tank is empty", "or until the other one is full", "Fill every tank exactly to its green line"],
		["High water: the raft carries you", "Low water: the stone path is open", "A wheel changes every basin written on it", "First one turns, then the other walks"],
		["Put all six weights on the two scales", "The water counts too: 5 + 3 + 2 + 2 = 12", "Orange sends water left, Coral right", "Both scales must show their number"],
		["Red floor: step back, he bites!", "Arches of light: both pull at once!", "Then pump in turns: you, your friend, you", "Turn the golden wheel, in turns too"],
	],
	"skyrail": [
		["Stand on a tile in your colour and turn it", "The rails glow as far as they are joined", "Wrong: this track misses the lamps", "Right: from START past both lamps to END"],
		["Each of you knows half of the clues. Talk!", "Coral's button turns several switches", "Then Orange sends the cart to its stop", "Five stops, and only one order is right"],
		["Coral's buttons move both carts the same way", "Orange's buttons move them opposite ways", "A block stops only one of them", "Stop on green, both at the same time"],
		["Red ring: step out! Then load the parcel", "Coral aims, then Orange sends", "Later he breathes: send while he is big", "He slips away: follow his lamp"],
	],
	"grove": [
		["Touch a cap: it glows, and those beside it", "But what glowed before goes dark", "Orange tiles for Orange, coral for Coral", "All caps must glow"],
		["Some stones are loose. Splash!", "The number: so many loose ones around it", "You only read your own colour. Talk!", "All loose ones found? The rest is safe"],
		["Orange turns the left ring, Coral the right", "Where they cross, a blossom goes with both", "Make it look like the picture"],
		["Turn the blossoms under her head and tail", "She stares at who hops: the other can turn", "Jump over the wave in the floor", "She tips over: both bop the gold"],
	],
	"mine": [
		["Give the golem arrows, each in your colour", "GO! It walks the list two or three times", "A crystal stops it. Change the list", "It has to end on the green field"],
		["3 means: three glow side by side", "1 2 means: one, a gap, then two", "Orange knows the rows, Coral the columns", "Touch once: it glows. Twice: nothing here"],
		["Stand on an arrow and push that way", "Orange: left and right. Coral: up and down", "Something in the way? Move that first", "Get the gold slab to the green exit"],
		["You only see your friend's lamp. Say it!", "Both lights on him: now he is blind", "Missed? Off the red floor!", "One keeps the light, one puts out his lamp"],
	],
	"observatory": [
		["Press on a star in your colour: a line!", "Draw every link, all in one line", "Never along the same link twice", "Begin where an odd number of links meet"],
		["Your button moves the top disc", "Never a large disc on a small one", "Each of you has other buttons", "Bring all discs to stand C"],
		["Press on your tile: the sign changes", "Every sign once in each row and column", "And once in each gold square", "Only your friend sees the sign at a ?. Ask!"],
		["Begin on a star with 1 or 3 points", "One line each: every link, only once", "A red line: get off it, she comes!", "Then both touch the golden moon"],
	],
	"cliff": [
		["One climbs, one helps. Then you change", "Rough rock holds. Leap over a smooth block", "Coral hits a ring: her only rope hangs there", "Orange hits a bolt: planks swing out, or in"],
		["Press ROLL: the planks lead the ball", "After a ball the plank tips the other way", "Few strikes! Turn planks in your colour", "Each ball into the basket with its sign"],
		["A lever opens the shutters in its colour", "Wait on rough rock while the rope moves", "On the last cliff two ropes can hang", "An eagle! Hit it, or leap aside"],
		["In the air only arrows reach it", "A rope on each leg pulls it down", "Then Orange hits the golden crown", "Red ring: step out of it"],
		["Red mark: now it jumps. Step aside!", "Or hit it first, with hammer and bow", "The ram is too hard: stop it with the hammer", "Now it is dizzy: Coral hits the crystal"],
	],
	"falls": [
		["Coral freezes water in line with her", "Only two stay frozen. Number 1 melts first", "Falling ice! Coral can't climb there", "Shield up: she is safe, he can't move"],
		["Coral freezes a whole row or column", "Orange shatters a whole row or column", "The last one over a tile wins", "Ice on gold corners, water elsewhere"],
		["The first wall keeps 3 blocks frozen, then 2", "Orange is on number 1: Coral can't freeze", "First onto the rock, then it may melt", "Both on the ledge? On to the next wall"],
		["Hoof marks: freeze so many in one row", "The raised shield calls him. Coral, off the red!", "He falls: ring the bell! Later freeze his feet first", "Snow storm: both behind the shield"],
	],
	"clockwork": [
		["The hook pulls Orange to a gold ring", "or it pulls Coral to Orange", "The hammer turns the wheel a quarter", "Whoever hangs on it turns along"],
		["Orange pulls a weight toward him", "Coral knocks it away from her", "It slides until something stops it", "Put a weight there: gold stops on green"],
		["Green knobs are the only grips on a wheel", "Count: where is the knob after each hit?", "You can't turn the wheel you hang on", "No grip beside Orange: she can't come"],
		["He runs along the lit lanes. Block each one", "Red lane: jump out, he comes!", "Stuck! Orange hooks the key and walks back", "Now Coral hammers on the golden key"],
	],
	"tree": [
		["Orange shoots a flower", "All leaves with its sign open or fold", "Only open leaves carry you", "Coral bats Orange over the gap"],
		["Orange shoots the top nut loose", "It lands on Coral's shield", "She bats it to its kind or an empty trunk", "One kind of nut in every trunk"],
		["A flower turns all leaves of its kind", "A leaf that carries someone can't fold", "Shoot when your friend stands safely"],
		["Coral catches round nuts in the blue square", "Red ring: step out of it", "Orange shoots his giant nut", "He is dizzy: Coral bats her nut at the crown"],
	],
	"giant": [
		["Orange holds his blade into the sunlight", "The light wakes stones with the same sign", "Coral climbs them while the light stays", "Her hook: to a gold ring, or it pulls Orange up"],
		["Orange turns the top two or three over", "Coral puts the lowest one or two on top", "Make it look like the small totem"],
		["One crystal wakes the yellow stones", "The other one wakes the purple stones", "Pulling Orange puts out the light", "So stand on real rock first, then pull"],
		["Light on a crystal: its stones rise", "Coral hops up. Then light the other sign", "Red floor: step aside!", "Coral pulls the sun while the light stays"],
	],
}


## The words under the pictures of a strip, [] where there is none yet. stage: 1 to 3, 4 is the boss
static func words(world: String, stage: int) -> Array:
	var all: Array = DATA.get(world, [])
	return all[stage - 1] if stage >= 1 and stage <= all.size() else []


static func picture(world: String, stage: int, n: int) -> Texture2D:
	var p := "res://assets/ui/how/%s_%d_%d.webp" % [world, stage, n]
	if _kept.has(p):
		if _kept[p] == null:
			_kept[p] = ResourceLoader.load_threaded_get(p)
		return _kept[p]
	return load(p) if ResourceLoader.exists(p) else null


static var _kept := {} ## path -> picture, null while it is still being loaded


## Loads the strip of a stage in the background, so nothing stutters when you come to its sign. Only one is kept.
static func warm(world: String, stage: int) -> void:
	for p: String in _kept:
		if _kept[p] == null: # asked for, but nobody has looked at it
			ResourceLoader.load_threaded_get(p)
	_kept = {}
	if has(world, stage) and DisplayServer.get_name() != "headless": # without a window two threads can't make pictures at once
		for i in words(world, stage).size():
			var p := "res://assets/ui/how/%s_%d_%d.webp" % [world, stage, i + 1]
			if ResourceLoader.load_threaded_request(p) == OK:
				_kept[p] = null


## Is this strip finished: words, and a picture for each of them?
static func has(world: String, stage: int) -> bool:
	var key := "%s_%d" % [world, stage]
	if not _there.has(key):
		var n := words(world, stage).size()
		_there[key] = n > 0 and range(n).all(func(i): return ResourceLoader.exists("res://assets/ui/how/%s_%d.webp" % [key, i + 1]))
	return _there[key]


static var _there := {}


## The name of a level in DATA.
static func world_of(l: Level) -> String:
	return (l.get_script() as GDScript).get_global_name().to_lower().replace("eldertree", "tree").replace("penguinpass", "penguins").replace("seasonshore", "seasons") if l else ""
