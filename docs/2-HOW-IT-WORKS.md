# How the game works inside

For whoever works on the code: a developer, or a future Claude session. Describes version 0.6.2.
The player side is in [1-HOW-TO-PLAY.md](1-HOW-TO-PLAY.md), the story so far in
[3-WHAT-WAS-BUILT.md](3-WHAT-WAS-BUILT.md).

## Basics

- Godot 4.7.2, GDScript only, Mobile renderer (Vulkan on Android, Metal on iOS), landscape.
- No plugins, no server, no account, no internet. About 57,000 lines including the tools.
- The host's phone decides every puzzle result. Each phone moves its own explorer.
- Start scene: `scenes/main.tscn` with `scripts/main.gd`. Three autoloads: `Settings`, `Net`, `Sfx`.

| Folder | What is in it |
|---|---|
| `scripts/net` | room code, finding the host, lobby, rejoining |
| `scripts/logic` | puzzle rules without visuals, the solver, and the bank of checked layouts |
| `scripts/puzzle` | things you touch: levers, weights, signs, buttons, and the puzzle machines |
| `scripts/world` | terrain, props, camp, the level framework, one file per challenge, companion, test bot |
| `scripts/bosses` | the animals at the end of each challenge, their bodies and what belongs to them |
| `scripts/player` | movement and network smoothing (`player.gd`), looks and animation (`avatar.gd`), the six tools (`gear.gd`) |
| `scripts/ui`, `scripts/fx` | screens, HUD, touch controls, note cards; particles and sound |
| `shaders` | terrain blocks, pixel water, waterfall, swaying leaves, light rays |
| `tools` | tests and generators; not part of the exported game |

## Finding each other: the room code

iOS lets an app send broadcasts on the local network only with an entitlement that Apple grants by
hand. Plain unicast needs just the normal "allow local network" question. **So never use broadcast or
multicast here.**

Instead the six-digit code contains the last byte of the host's address (`scripts/net/room_code.gd`):

1. The host mixes its last address byte with a random number and scrambles the result into six digits.
2. The guest unscrambles the byte, adds the first three bytes of its own address, and sends
   `PXQ|code|version` by UDP to port 47720, again every 0.4 seconds for up to 9 seconds. Later rounds
   also try the hotspot address and wider ranges.
3. The host answers `PXR|code|status|port`. The status is `OK`, `FULL` or `VERSION`.
4. The guest connects with ENet (UDP 47719, or the next free port if another room runs on the same device).

`Net.VERSION` must be raised whenever two versions could no longer play together. The room is kept for
45 seconds for a rejoin.

**A slow phone is not a lost phone** (`Net.be_patient`). A phone says nothing while it builds a challenge. So in the
lobby and while loading, a phone may be silent for 20 seconds before the other one gives it up. Once both have played
smoothly for 3 seconds, a lost friend is noticed after about 3 to 7 seconds. A friend whose game was closed and who
joins again from the same address gets in at once, also while the host still waits for the old line (`Net._is_back`).

## Playing together

- **Movement:** each phone simulates its own explorer and sends its position 20 times a second. On a
  raft, lift or cart the position is sent relative to that platform, so nobody slides off on the other
  screen.
- **Puzzles:** a press goes to the host with the player's own position (`Level._ask_use`). The host
  believes that position, because its own copy can be late. It then sends the new state of the object to
  both phones (`Level._sync_part`), and `apply` turns the state into visuals.
- **Joining late:** `Level._begin` sends all states, the stage, the clock and safe positions.
- **Same layout on both phones:** the host sends one seed; everything else follows from it.

## A challenge

`Level` holds what every challenge needs: players, object sync, stages, falling and safe spots, pings,
camera, notebook. `Trail` adds the usual frame of three rooms with gates. A challenge extends `Trail`:

| Function | Task |
|---|---|
| `_build()` | set `rooms`, choose layouts with `fresh("kind")`, build ground, machines, signs and decoration |
| `puzzle_done(stage)` | is the puzzle of this stage done? Opens the gate. The frame's own `solved` also asks the boss |
| `task(stage, who)` | the short line at the top of the screen |
| `hint(who)` | the longer hint in the notebook |

Creek Crossing is older and extends `Level` directly. To add a challenge, also list it in `WORLDS` and
`_make_level` in `scripts/main.gd`, give it a picture `assets/ui/world_<id>.png`, a line in
`Sfx.WORLDS`, a route in `autoplay.gd`, and add it to the test tools with a world list. It also needs a boss, see
"Boss fights".

`Level.barrier` puts invisible walls behind rooms and around gates, so puzzles can't be climbed or
jumped around. `Terrain` is a map of 1 m columns that becomes one mesh plus merged box colliders. `Vox`
builds bevelled boxes, `Props` is the prop kit, `Glyphs` the seven symbols, `Atmosphere` light and sky.

## Puzzles: rules first, visuals second

A `Logic` class (`scripts/logic`) knows only numbers: `start`, `moves`, `step`, `won` and `who` (which
explorer may make a move). `solve` finds a way to the goal. A `Machine` shows one `Logic` in the world
and can hold several rounds. `Knob` (a button) and `TilePad` (a floor tile) ask the machine to make move
number n. This keeps rules testable, and the AI and the test bots work with every machine at once.

**The bank.** `tools/make_bank.gd` tries thousands of seeds per puzzle type, throws out those that are
impossible, too short, or don't need both explorers, and the good ones go into `scripts/logic/bank.gd`:

| Challenge | Puzzle type (bank name): layouts |
|---|---|
| Creek Crossing | scales (`scales`): 40, delivery order (`clues4`): 40, raft maze (`slide`): 40 |
| Switchworks | crate order (`clues5`): 40, sidings (`stacks`): 40, linked dials (`gears`): 40 |
| Lighthouse Cove | locks (`clues5`): 40, mirrors (`mirrors`): 40, light code (`cipher`): 40 |
| Floodworks | tanks (`jugs`): 40, canals (`canals`): 54, balance (`balance`): 49 |
| Skyrail | tracks (`tiles`): 40, parcels (`switches`, `clues5`): 40 each, twin carts (`carts`): 40 |
| Glow Grove | light caps (`lights1` to `3`): 40 each, stones (`stones1`, `2`): 40 and 19, rings (`rings1` to `3`): 40 each |
| Crystal Mine | golem (`golem1` to `3`): 40 each, picture (`picture1` to `3`): 40 each, slabs (`slabs1` to `3`): 40, 40 and 34 |
| Star Observatory | star lines (`line1` to `3`): 60, 39 and 40, discs (`stumps1`, `2`): 40 each, star grid (`grid1` to `3`): 40 each |

The climbing challenges take theirs from `scripts/logic/walls.gd`. Numbers 1 and 2 of a wall belong to stage 1,
3 to 5 to stage 3:

| Challenge | Puzzle type (name in `walls.gd`): layouts |
|---|---|
| Eagle Cliff | free walls (`swap1` to `5`, in `clings.gd`): 40, 40, 40, 55, 34, snowballs (`run1` to `3`): 24 each. The old walls `cliff1` to `5` are no longer used |
| Frozen Falls | walls (`falls1` to `5`): 24, 12, 24, 15, 22, frost picture (`frost1` to `3`): 18, 24, 24 |
| Clockwork Tower | walls (`clock1` to `5`): 24 each, brass weights (`heavy1` to `3`): 24 each |
| Elder Tree | walls (`tree1` to `5`): 24 each, nuts (`nuts1` to `3`): 8, 24, 24 |
| Sleeping Giant | walls (`giant1` to `5`): 24, 24, 14, 24, 14, totem (`totem1` to `3`): 8, 22, 24 |

The bank file is put together from the printed `BANK` lines of the tool. If you change a rule or the
order of random numbers in `_make`, the old seeds are no longer valid: build that part of the bank again.
The slabs are stored as whole layouts, because `tools/make_slabs.js` searches them with Node.

## The climbing challenges

Eagle Cliff, Frozen Falls, Clockwork Tower, Elder Tree and Sleeping Giant extend `Ascent`
(`scripts/world/ascent.gd`), which extends `Trail`. `Ascent` builds the shape they share: floor at height 1,
a wall of two pitches up to 16, a puzzle room at that height, a wall of three pitches up to 46, and the summit.
A challenge sets `rule`, `tools` and `look` in `_init`, and fills in `_puzzle`, the signs and the decoration.

| Class | Task |
|---|---|
| `Climb` (`scripts/logic/climb.gd`) | the rules of one pitch, 7 blocks wide. State: Orange's block, Coral's block, and one number that packs what the tools changed. Five rules in one class |
| `Crag` (`scripts/puzzle/crag.gd`) | the visible wall: a `Machine` whose rounds are pitches. While `Player.mount` is set, the wall decides where that explorer is and which clip plays |
| `Gear` (`scripts/player/gear.gd`) | the six tools: model, place in the hand and on the back, button picture, effects |
| `GearStand`, `GearPad` | the stand at the start; a floor plate that works with the gear button |
| `Gearplay` and `Machines3` | rules and visuals of the five ground puzzles |

- **Moves on a wall:** 0 to 3 are Orange's steps (right, left, up, down), 4 to 7 Coral's, 8 to 15 their tools in
  the same directions, 16 and 17 letting go. The phone asks (`Level.ask_move`) with the block it moves from, the
  host checks the move with `Climb`, and both phones play the same animation from the new state.
- **Nobody loses hold by accident:** a move after which either explorer would hang on nothing is refused, and
  `Climb.why` says why.
- **Layouts:** `tools/make_walls.js` (Node) searches them, because that is far faster than GDScript. It keeps only
  walls that need both tools, checked by taking one tool away. They are stored whole: 847 layouts of 40 kinds.
  The rules exist twice, in the generator and in the game, so run `tools/solve_test.gd` after changing either.
- **Heights:** `Level.walk_height` tells the companion which floor counts where. Other worlds use height 1.

## Free climbing, aiming and fights (Eagle Cliff, since 0.6.0)

A world that returns true from `Level.free_aim()` uses the new way. So far that is Eagle Cliff; the other four
climbing worlds are to follow.

| Class | Task |
|---|---|
| `Cling` (`scripts/logic/cling.gd`) | rules of one section: rough and smooth cells, ropes, planks, levers and shutters. Moves: hit a mark (helper), pull a lever, climb to a patch and wait there, go over the top (climber). The generator uses this same class, so the rules exist once |
| `FreeWall` | the visible section. `Player.cling` and `Player.grip` (metres on the wall) say where the climber is; `now()` gives the rules the real position |
| `Balloon` | the helper's platform with stops dock, view, dock, view... It leaves when the helper stands in it and the climber is well away (`near`), comes when the climber is on the ledge, and turns back if the wrong one is on board. Its upper part fades while it hangs in front of the camera |
| `RockWalk` | climbs to a cell with the normal stick and jump button; used by the companion and the test bot |
| `Creature`, `Pack` | animals the host moves (prowl, warn, leap, rest, stun, flee), and a fight in waves |
| `Swooper`, `Rescue` | the diving eagle; helping a friend up |
| `StormEagle` | the boss, a `Creature` with its own steps (arrive, circle, ring, dive, rest, fall, dizzy, flee), where it flies, and when it flashes and thunders |
| `EagleRig` | moves its body. The model comes from Meshy; `tools/build_boss.py` (Blender) gives it 20 bones. There are no recorded animations: `POSES` says how it holds itself, and every joint is a spring that runs after the pose, light parts later than heavy ones |
| `StormFx`, `StormTrail`, `StormSky`, `Tether` | lightning, shock wave, cracks and feathers; ribbons of air; the weather of the fight; the rope with its peg |

- **Aiming:** `press_gear` raises the tool, `_look_along` finds the target under the middle of the screen,
  `_loose` shows the flight on both phones and the host calls `struck_by` on what was hit. Anything with
  `aim_spots` can be a target. `HeadTurn` bends the body, `Avatar.pull` draws the string. `_first_look` lets the
  look start at the animal you fight, or at the closest target if you stand with your back to it.
- **Camera in a fight:** `_fight_view` keeps you, the animals and, if there is room, your friend in the picture,
  away from the corners with the stick and the buttons. It goes round animals, never through them.
- **Smooth on both phones:** the host moves the boss with the physics and draws it in between. The guest works out the
  known ways (arrival, dive, fall) by itself and is told place and speed for the rest. Anything that is placed anew in
  every picture needs `PHYSICS_INTERPOLATION_MODE_OFF`, or Godot smooths it a second time and it stutters.
- **Animals have a body** on the layer `BEAST`. It stops explorers and nothing else, so it can't disturb the search for ways.
- **Look at the boss alone:** `res://tools/eagle_view.tscn` with a list of poses, best with `--write-movie`. Two phones
  with `--at-boss --trace` write down where each of them draws it.
- **Layouts:** `tools/make_cliffs.gd` searches, `node tools/store_cliffs.js <logs>` stores them in `clings.gd`.

## Boss fights (since 0.6.2)

A boss stands at the end of every challenge, between the last puzzle and the last gate. The eagle of Eagle Cliff came
first and is described above; the other twelve share a base in `scripts/bosses`.

| Class | Task |
|---|---|
| `Boss` | the base, a `Creature`: modes with a clock (`_enter(mode)`, `_t`), three rounds, light on the golden thing, sleep. The head of the file lists what a boss fills in |
| `Pack` | begins the fight when both explorers are in its `area`, puts everything back when both are down (`again`), and says when it is done |
| `BossRig`, with `BipedRig`, `WalkerRig`, `CrawlerRig` | moves the body. No recorded animations: `POSES` says how it holds itself, every joint is a spring that runs after the pose |
| `BossPlay` | plays one explorer for the companion **and** for the test bot. The boss only says the next small step (`plan`) and what is about to hit (`danger`) |
| `GoldGrip`, `TurnPost`, `Fence` | the golden thing with its button; a post that is turned; a rail that keeps explorers away from him |
| `Warn`, `Links`, `FloorWave`, `Stare` | the only red thing on the floor; a chain; a wave through the floor; a look that sticks |

| Challenge | Boss | Files besides `<boss>.gd` and `<boss>_rig.gd` |
|---|---|---|
| Creek Crossing | Mossback | its own place at the end of `creek.gd` |
| Switchworks | Switchclaw | |
| Lighthouse Cove | Lanterna | `light_post.gd` (mirror, crank and bucket), `light_beam.gd`, `tide_pool.gd`, `dusk.gd`, `ink_screen.gd` |
| Floodworks | Valvejaw | `valve_lock.gd`, `shaders/canal.gdshader`, `shaders/surge.gdshader` |
| Skyrail | Captain Puff | `mail_rail.gd`, `parcel.gd` |
| Glow Grove | Shroomshell | `puff_rings.gd`, rules `logic/puffs.gd` |
| Crystal Mine | Digmore | `dig_site.gd` |
| Star Observatory | Ursa | `star_picture.gd`, rules `logic/two_lines.gd` |
| Eagle Cliff | Storm eagle | see above |
| Frozen Falls | Tundro | |
| Clockwork Tower | Ticktock | rules `logic/lanes.gd` |
| Elder Tree | King Nutkin | |
| Sleeping Giant | Grum | rules `logic/stairs.gd` |

**Where it stands.** `Trail.boss_hall` builds a new hall behind the third room, `Trail.boss_room` lets it come to that
room and sinks the puzzle into the floor, `Ascent.boss_summit` uses the summit. A world renames `solved` to
`puzzle_done`, because the frame adds the boss, and has `skip_to_boss` for the tools.

**Rules that keep two phones the same**

- The host decides in `steps`. Everything the phones need stands in `state`, and **every key is in the first state**,
  because `set_state` only merges. What you see is worked out from `state` and `_t` on each phone. Never read on the guest
  what only `steps` writes, like `_time`.
- Somebody can join in every mode: `changed(old, true)` has to build the picture from `state` alone.
- Ask `place_of(who)` where somebody stands. The host's copy of the guest is 0.1 seconds old. `strikes` does this already.
- `Level._time_is` keeps the guest's clock on the host's, so "at 41.5 seconds" means the same moment on both.
- Chance that matters is drawn by the host and put into `state`, or comes from `level.rng` while building.

**What makes a fight good:** round one teaches the trick, two adds one thing, three combines. A wrong try shows its
reason (`state.why` in `task`) and costs no heart. Red comes before every blow. `ease_()` makes it kinder with every failed try.
Never may one explorer win while the friend only stands or holds something: list all such places in `parking()`, the test
tries them.

**Tools.** `tools/boss_lab.sh` does everything; its head lists the commands. `tools/boss_rules/<world>.gd` holds the moments for
pictures (`SCENES`, `PHOTO`) and the rules to prove.

```bash
tools/boss_lab.sh all grove                    # rules, both together, solid body, clumsy players, and a friend who only stands there
tools/boss_lab.sh reach grove                  # everything can be reached, nothing can be skipped
tools/boss_lab.sh games grove                  # whole games: the AI as either one, two phones, a friend who comes back
tools/boss_lab.sh look grove 2                 # pictures of every moment, texts and buttons included
tools/boss_lab.sh film grove orange 21 fight   # the whole fight as a film with sound
tools/clock_test.sh 55000 1500 guest           # one phone stops for 1.5 seconds: do both clocks agree again?
```

The raw models come from Meshy (`tools/source_models/bosses`), `tools/build_bosses.py` (Blender) gives them bones, and
`tools/boss_audio.py` makes their voices and noises.

## Nothing goes through anything

`Level._solidify` makes every decoration solid from the boxes it is built of, so a new prop needs no collision
shape of its own. Layers: `SOLID` stops explorers and the camera, `UNSEEN` are invisible walls and `THIN` posts,
which only stop explorers. `_clear_view` pulls the camera in when something is in the way.

**Trap:** a wall that is higher than what you see of it belongs on `THIN`. Until 0.6.2 the unseen railing of the raft in
Creek Crossing, the walls of the canals and seven more pushed the camera so close that the puzzle could not be seen. Bots
don't notice such things. `tools/camera_test.tscn` finds them.

`Props.scatter` knows two special kinds. Grass and flowers are `soft`: you walk through them. Bushes and stones are
`optional`: `_settle_plants` keeps each one only where it blocks no way and stands clear of gates, levers, buttons
and starting places. A world can refuse them for a stretch with `plant_fits`.

**Trap:** without a window Godot forgets the places inside a `MultiMesh`. `scatter` therefore also writes them to the
meta `places`. Until 0.6.1 that was missing, and all tests without a window ran in a world without solid plants.

## The challenge menu

`scripts/ui/challenge_book.gd`. Its pictures are `assets/ui/photos/<world>_1` to `_3.webp`, one for each stage, and `_4`
for the boss. Take them again with `tools/photos.sh [world ...]` after changing how a stage looks. `PHOTO` in
`tools/boss_rules/<world>.gd` says from where the boss is seen.

## What is written on the screen

`scripts/ui/hud.gd` holds the task card, messages, speech bubbles, signs and the notebook. `zones()` says in every moment
what a finger can close or open, and `touch_controls.gd` asks it first. Only a short tap closes; a drag that starts on a
message still steers or looks around. Anything new that shows text gets an entry there and a `UI.cross`, and a line in
`tools/close_test.tscn`, which closes and reopens everything with a finger. What the player chose is kept in `Settings`;
tests set `Settings.keep = false`, so they don't change it.

## Touch controls

`scripts/ui/touch_controls.gd`. A short touch (under 0.45 seconds, hardly moved) is a tap and points at things,
**on both halves of the screen**. On the left half a touch only becomes the stick once it is dragged, and then the
stick comes to the thumb. Only the drawn stick itself reacts at once. Before 0.5.1 every touch on the left became
the stick, so nothing there could be tapped.

## The AI companion

`scripts/world/companion.gd`, on the host only, offline. It uses the same movement, reach and rules as a
player and only its own colour.

- It maps the floor once per level and finds its way with A*. If it is truly stuck on an open path, it
  hops to the target; closed gates and gaps never count as open.
- `_duty` holds the teamwork: levers, lift, ferry, boarding, handles, reading its signs.
- `_my_part` plays its share of the puzzles unasked, since 0.5.1. `_think` gets the way to the goal from the
  `Logic` solver on another thread, and `Logic.early` finds the first move of its own that can be made right now
  without spoiling the way. After every move of yours it looks again.
- **It waits** when no such move is left, after three different moves in a row while you still have one to make
  (`LEAD`), and at start buttons, which are moves without an owner. If you both wait because you have different
  ways in mind, it looks after 8 seconds for an equally short way that begins with its own move (`_other_way`).
- **Loose things** go in turns: `_my_load` for crates and weights, `_my_stone` for the stepping stones. For
  scales it works out a split that keeps what you have already placed, as far as possible.
- `order` handles taps, which go first; then it leaves things alone for 5 seconds (`REST`). `options` fills the
  menu, `_idea` makes or names one single move, and "Wait here" (`_pause`) stops everything but teamwork.
- `Level.set_ai` swaps the companion and a real friend during a game.

It never makes a move that belongs to the player, so no puzzle solves itself. There is no one-player mode.

## Characters

Orange and Coral were generated with Meshy from the concept art and rigged there. `tools/build_character.py`
(Blender 5.3) turns the raw files in `tools/source_models` into the game models: it mirrors the limb
joints, makes head and backpack rigid, adds bones for ponytail, scarf and backpack, which swing in the game
with `SpringBoneSimulator3D`, and puts the same 28 animations on both: idle, walk, run, jump, fall, land,
hold, carry (standing and walking), wave and cheer, five for climbing, and six tool moves, each for the ground
and for hanging on a wall. New poses are written as directions of the limbs (`reach` in that file).
`tools/poses.tscn` shows them on one sheet.

## Sound

`tools/make_audio.py` creates nearly every sound with NumPy. Steps on stone, sand and snow, animals and some hits are
free recordings (CC0), fitted by `tools/pack_audio.py` and listed in `assets/audio/CREDITS.txt`. The sounds of the storm eagle
come from `tools/storm_audio.py`, those of the other bosses from `tools/boss_audio.py`. **`make_audio.py` first deletes all
sounds, so run the three others again after it**, or the old sounds are back and all bosses are silent. They need the
unpacked recordings from the pages in that list. There are 440 files for 240 sounds (ffmpeg packs the long ones). `x_1`, `x_2` are variations of `x`; `Sfx.play` picks one, never the same twice in a
row. `Sfx.place(world)` sets ambience, music and echo. `Sfx.jingle` lowers the music for a moment. Debug
builds print `NO SOUND name` when a sound is missing.

- **Things that move for a while** carry a `Hum` (`scripts/fx/hum.gd`): `Hum.on(node, "loop_slab")`. It watches the
  node, plays the loop only while the node moves, follows its speed, and can end with a knock.
- **Footsteps** follow the animation: `Avatar.FEET` holds the moments a foot lands in each clip. The sound depends
  on the ground (`Player.ground_kind`): grass, stone, wood, sand, snow, ice or metal.

## Tests

Run them in Git Bash from the project folder. Set `BASE=<port>` to run several at once; Windows blocks
some ports, 50000 to 61000 worked well. Long runs belong in a copy of the project without `build` and `.git`: every
game reads the scripts when it starts, so an edit in between spoils the run. When many run at once, a game needs so long
to start that the test gives up; then fewer at a time tell the truth.

| Command | What it proves |
|---|---|
| `tools/playtest.sh creek:1 mine:4` | for each world and seed, two real game processes join by code and finish it |
| `tools/ai_test.sh grove:orange:7` | a bot plays you and does only its own part; the companion must do the rest unasked |
| `tools/rejoin_test.sh` | a friend drops out mid-game and comes back with the same code |
| `py tools/freeze_test.py` | one phone freezes or dies, in the lobby, while loading and in play: who stays linked? |
| `tools/takeover_test.sh` | a friend replaces the AI during a game, leaves, and the AI steps in |
| `tools/camp_test.sh [world]` | back to camp and into another game |
| `tools/replay_test.sh [world] [port] [times]` | PLAY AGAIN many times in a row: everybody starts at the beginning |
| `tools/late_friend_test.sh [port]` | a friend who joins when the result is already shown sees it too, and both have their buttons |
| `tools/rejoin_boss_test.sh grove` | a friend drops out in the middle of a boss fight, comes back, and both win it |
| `tools/rejoin_wall_test.sh falls` | a friend drops out while both hang on a wall and finds the same wall again |
| `tools/takeover_wall_test.sh giant 54100` | the same with the AI: a friend takes over on the wall, leaves, and the AI finishes the game. Give each one its own port |

`ai_test.sh` has four more ways to play, set with `ARGS`:

| `ARGS=` | The bot... |
|---|---|
| `--clumsy` | often makes a random move of its own, like a person who tries things |
| `--idle` | does nothing; the companion may do its part, but no gate may open |
| `--orders` | says "Wait here" and then taps everything the companion should do |
| `--ideas` | asks "Do you have an idea?" for every move |

`skip_test`, the rejoin and the takeover test know both ways of climbing.

A video of the last fight, with sound. `--at-boss` starts on the summit:

```bash
"$G" --path . --write-movie fight.avi --fixed-fps 60 --resolution 1280x720 -- --world cliff --ai-game orange --ai-test --at-boss
```

These open a tool scene or script. `G` is the console version of Godot:

```bash
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
"$G" --headless --fixed-fps 60 --path . res://tools/skip_test.tscn -- mine 11    # a cheating bot must never pass a closed gate
"$G" --headless --fixed-fps 60 --path . res://tools/reach_test.tscn -- mine 16   # everything can be walked to, on 16 layouts
"$G" --headless --path . -s tools/solve_test.gd -- all                           # every wall and tool puzzle, in the game's own rules
"$G" --headless --path . res://tools/touch_test.tscn                             # taps and drags with one and two fingers
"$G" --headless --path . res://tools/close_test.tscn                             # every text can be closed and brought back
"$G" --headless --path . res://tools/leave_test.tscn                             # back button, a friend who drops out, the end of a game
"$G" --headless --path . res://tools/compile_test.tscn                           # do all scripts compile? 3 seconds, run it first
"$G" --headless --fixed-fps 60 --path . res://tools/rock_test.tscn -- swap4 0/2    # climbs every stored section for real, here the first half; with --alone it looks for ways up without help
"$G" --headless --fixed-fps 60 --path . res://tools/fight_test.tscn              # hearts, helping up, starting over, ram and eagle
"$G" --headless --fixed-fps 60 --path . res://tools/balloon_test.tscn            # the balloon takes the right one along
"$G" --headless --fixed-fps 60 --path . res://tools/mate_test.tscn               # the AI waits at gates, gives ideas, and Pause fires no arrow
"$G" --headless --path . res://tools/cost_test.tscn -- grove giant --why         # how long the scripts take in a fight, and which ones
"$G" --headless --fixed-fps 60 --path . res://tools/gate_test.tscn               # the camera at every gate: nothing in the way, no jumps
"$G" --headless --path . res://tools/camera_test.tscn -- creek                   # the camera on every place: only what you see may pull it in
"$G" --headless --fixed-fps 60 --path . res://tools/ride_test.tscn               # raft and carts: nobody is left behind, a hop does no harm, no maze is a trap
"$G" --headless --path . res://tools/victory_view.tscn -- <folder>               # both explorers can be seen in the final picture; with a window it saves the pictures
"$G" --headless --fixed-fps 60 --path . res://tools/room_test.tscn               # the third puzzle makes room for its boss, and is back after a restart
"$G" --headless --path . res://tools/through_test.tscn -- cliff --list           # what explorers or the camera could go through
"$G" --headless --path . res://tools/think_test.tscn                             # how long the companion thinks after odd moves
"$G" --headless --path . res://tools/hum_test.tscn -- creek cliff                # moving parts sound while they move, and only then
uv run --no-project --with numpy python tools/check_audio.py                     # missing names, seams in loops, silence
```

In the climbing worlds the cheating bot also uses the tools and climbs alone while the friend stands still.
`skip_test` with `--open`, `solve_test` with `--broken`, and `hum_test` and `check_audio.py` with `--control` are
control runs: they break something on purpose, and the test must notice.

`tools/look.sh <folder> "cliff 3 orange wall_a:1:10 puzzle:2:3+hud"` takes pictures of any moment in a climbing
world: wall or puzzle, round, and number of moves already made.

`SHOTS=<folder> tools/playtest.sh mine:1` opens windows and saves pictures. The bots know the solutions, so
they prove that a level can be finished, not that it is fun or how long it takes people.

After adding a script with a new `class_name`, run `"$G" --headless --path . --import` once.

## Building

- **Android:** preset "Android" writes `build/PocketExplorers.apk` (64-bit ARM, debug-signed, for testing).
- **iOS:** preset "iOS" writes an Xcode project to `build/ios`. Put the Apple Team ID in the preset
  (`XXXXXXXXXX` is a placeholder), then sign and install it on a Mac with Xcode. The text for the local
  network question is already in the preset.
- **Download:** the Android app is offered under Releases on GitHub, only when the owner asks for it:
  `gh release create v0.6.2 build/PocketExplorers.apk build/LICENSES.txt --target dev`. The link in the README always leads to
  the newest release, so the file has to keep its name. `tools/licences.gd` writes the licence texts that belong to it.
- Raise `config/version` in `project.godot`, both version fields of each preset, and `Net.VERSION` if needed.
