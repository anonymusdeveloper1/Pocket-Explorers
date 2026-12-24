# How the game works inside

For whoever works on the code: a developer, or a future Claude session. Describes version 0.6.1.
The player side is in [1-HOW-TO-PLAY.md](1-HOW-TO-PLAY.md), the story so far in
[3-WHAT-WAS-BUILT.md](3-WHAT-WAS-BUILT.md).

## Basics

- Godot 4.7.2, GDScript only, Mobile renderer (Vulkan on Android, Metal on iOS), landscape.
- No plugins, no server, no account, no internet. About 23,000 lines including the tools.
- The host's phone decides every puzzle result. Each phone moves its own explorer.
- Start scene: `scenes/main.tscn` with `scripts/main.gd`. Three autoloads: `Settings`, `Net`, `Sfx`.

| Folder | What is in it |
|---|---|
| `scripts/net` | room code, finding the host, lobby, rejoining |
| `scripts/logic` | puzzle rules without visuals, the solver, and the bank of checked layouts |
| `scripts/puzzle` | things you touch: levers, weights, signs, buttons, and the puzzle machines |
| `scripts/world` | terrain, props, camp, the level framework, one file per challenge, companion, test bot |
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

`Net.VERSION` must be raised whenever two versions could no longer play together. A lost phone is
noticed within about 3 seconds. The room is kept for 45 seconds for a rejoin.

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
| `solved(stage)` | is this stage done? Opens the gate |
| `task(stage, who)` | the short line at the top of the screen |
| `hint(who)` | the longer hint in the notebook |

Creek Crossing is older and extends `Level` directly. To add a challenge, also list it in `WORLDS` and
`_make_level` in `scripts/main.gd`, give it a picture `assets/ui/world_<id>.png`, a line in
`Sfx.WORLDS`, a route in `autoplay.gd`, and add it to the two test tools with a world list.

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
| `Balloon` | the helper's platform with stops dock, view, dock, view... It leaves when the helper stands in it and comes when the climber is on the ledge |
| `RockWalk` | climbs to a cell with the normal stick and jump button; used by the companion and the test bot |
| `Creature`, `Pack` | animals the host moves (prowl, warn, leap, rest, stun, flee), and a fight in waves |
| `Swooper`, `Rescue` | the diving eagle; helping a friend up |
| `StormEagle` | the boss, a `Creature` with its own steps (circle, ring, fall, rest) and a weak spot for each tool. It is built of voxels in `_build_storm`, so a model could take its place |

- **Aiming:** `press_gear` raises the tool, `_look_along` finds the target under the middle of the screen,
  `_loose` shows the flight on both phones and the host calls `struck_by` on what was hit. Anything with
  `aim_spots` can be a target. `HeadTurn` bends the body, `Avatar.pull` draws the string.
- **Layouts:** `tools/make_cliffs.gd` searches, `node tools/store_cliffs.js <logs>` stores them in `clings.gd`.

## Nothing goes through anything

`Level._solidify` makes every decoration solid from the boxes it is built of, so a new prop needs no collision
shape of its own. Layers: `SOLID` stops explorers and the camera, `UNSEEN` are invisible walls and `THIN` posts,
which only stop explorers. `_clear_view` pulls the camera in when something is in the way.

## The challenge menu

`scripts/ui/challenge_book.gd`. Its pictures are `assets/ui/photos/<world>_1` to `_3.webp`; a fourth one, for a
boss, shows up by itself. Take them again with `tools/photos.sh [world ...]` after changing how a stage looks.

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
free recordings (CC0), fitted by `tools/pack_audio.py` and listed in `assets/audio/CREDITS.txt`. **Run that tool again
after `make_audio.py`**, or it puts the old sounds back. There are 251 files for 129 sounds
(ffmpeg packs the long ones). `x_1`, `x_2` are variations of `x`; `Sfx.play` picks one, never the same twice in a
row. `Sfx.place(world)` sets ambience, music and echo. `Sfx.jingle` lowers the music for a moment. Debug
builds print `NO SOUND name` when a sound is missing.

- **Things that move for a while** carry a `Hum` (`scripts/fx/hum.gd`): `Hum.on(node, "loop_slab")`. It watches the
  node, plays the loop only while the node moves, follows its speed, and can end with a knock.
- **Footsteps** follow the animation: `Avatar.FEET` holds the moments a foot lands in each clip. The sound depends
  on the ground (`Player.ground_kind`): grass, stone, wood, sand, snow, ice or metal.

## Tests

Run them in Git Bash from the project folder. Set `BASE=<port>` to run several at once; Windows blocks
some ports, 50000 to 61000 worked well.

| Command | What it proves |
|---|---|
| `tools/playtest.sh creek:1 mine:4` | for each world and seed, two real game processes join by code and finish it |
| `tools/ai_test.sh grove:orange:7` | a bot plays you and does only its own part; the companion must do the rest unasked |
| `tools/rejoin_test.sh` | a friend drops out mid-game and comes back with the same code |
| `tools/takeover_test.sh` | a friend replaces the AI during a game, leaves, and the AI steps in |
| `tools/camp_test.sh [world]` | back to camp and into another game |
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

These open a tool scene or script. `G` is the console version of Godot:

```bash
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
"$G" --headless --fixed-fps 60 --path . res://tools/skip_test.tscn -- mine 11    # a cheating bot must never pass a closed gate
"$G" --headless --fixed-fps 60 --path . res://tools/reach_test.tscn -- mine 16   # everything can be walked to, on 16 layouts
"$G" --headless --path . -s tools/solve_test.gd -- all                           # every wall and tool puzzle, in the game's own rules
"$G" --headless --path . res://tools/touch_test.tscn                             # taps and drags with one and two fingers
"$G" --headless --fixed-fps 60 --path . res://tools/rock_test.tscn -- swap4 0/2    # climbs every stored section for real, here the first half; with --alone it looks for ways up without help
"$G" --headless --fixed-fps 60 --path . res://tools/fight_test.tscn              # hearts, helping up, starting over, ram and eagle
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
- Raise `config/version` in `project.godot`, both version fields of each preset, and `Net.VERSION` if needed.
