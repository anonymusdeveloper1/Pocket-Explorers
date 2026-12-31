# How the game works inside

For whoever works on the code: a developer, or a future Claude session. Describes version 0.9.1.
The player side is in [1-HOW-TO-PLAY.md](1-HOW-TO-PLAY.md), the story so far in
[3-WHAT-WAS-BUILT.md](3-WHAT-WAS-BUILT.md).

## Basics

- Godot 4.7.2, GDScript only, Mobile renderer (Vulkan on Android, Metal on iOS), landscape.
- No plugins, no server, no account, no internet. About 75,000 lines including the tools.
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
| `scripts/ui`, `scripts/fx` | screens, everything on the screen while playing, touch controls; particles and sound |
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

`Net.VERSION` must be raised whenever two versions could no longer play together.

**A slow phone is not a lost phone** (`Net.be_patient`). A phone says nothing while it builds a challenge. So in the
lobby and while loading, a phone may be silent for 20 seconds before the other one gives it up. Once both have played
smoothly for 3 seconds, a lost friend is noticed after 3 to 5 seconds, at most 8. A friend whose game was closed and who
joins again from the same address gets in at once, also while the host still waits for the old line (`Net._is_back`). In the camp, where a
third one may come too, the host first asks the old line whether it still answers (`Net._drop_dead`), so nobody stands there twice.

## Playing together

- **Movement:** each phone simulates its own explorer and sends its position 20 times a second. On a
  raft, lift or cart the position is sent relative to that platform, so nobody slides off on the other
  screen.
- **Puzzles:** a press goes to the host with the player's own position (`Level._ask_use`). The host
  believes that position, because its own copy can be late. It then sends the new state of the object to
  both phones (`Level._sync_part`), and `apply` turns the state into visuals.
- **Joining late:** `Level._begin` sends all states, the stage, the clock and safe positions.
- **Same layout on both phones:** the host sends one seed; everything else follows from it.
- **Places in the camp:** everybody has one, `Net.part_at(0)` for the host and `(1)` for the friend or the AI, for four also 2 and 3. Who comes stands there at once
  (`Net._seat`) and may pick another figure (`Net.pick`, the host decides). Nobody chooses a part: `claims` and `looks` follow from the figures.
- **Leaving:** whoever leaves on purpose says goodbye first (`Net._farewell`, `Net._goodbye`; the line stays open 0.3 seconds longer
  for it), and the friend reads "Room closed", or the explorer is free again. Without that word the line is only broken, see below.

## A room that grows

A room has two places (`Net.size()`, `lobby.size`). When somebody third comes, a friend (`Net._hello`) or an AI (`Net.add_robot`), it gets
four, and with two left it has two again: `Net._resize`. Everybody stays who they are. Only in the camp: during a challenge nobody comes in
who has no explorer there (`Net._most`).

| | Two places | Four places |
|---|---|---|
| `claims` | part ("orange", "coral") -> peer | figure -> peer |
| `looks` | part -> figure | empty, everybody is who they are |
| `places` | empty | who stands where: peer, or 0 |
| AIs | one, `Net.AI` | up to three: `AI`, `AI - 1`, `AI - 2` for the places 1 to 3 (`Net.is_ai`) |
| Somebody is lost in a challenge | `Net.AWAY`, all stands still | an AI steps in at once, nobody waits |
| Challenges (`main._worlds`) | those without `"four"` | those with `"four": true` |

`Camp.where(i)` says where a place is right now, also while the first two move together and the new ones come out of the ground;
`Camp.settled` where something will be on the screen when the camera has arrived. The guests talk to each other through the host's phone
(Godot's `server_relay`), so `.rpc()` from a guest reaches everybody.

## When one of them is gone

Nobody is ever sent to the menu because a line broke. There is no time limit. This is for two; for four see "Challenges for four".

| Who is gone | What happens |
|---|---|
| The guest | `friend_lost`: the host's level stands still (`main._on_friend_lost`). The friend's explorer belongs to `Net.AWAY` until they are back, also in the camp |
| The host | `line_lost`: the guest's level stands still too, and `Net._seek` looks for the room with the same code by itself, first at the last address, then everywhere as when joining, until it is there or the player presses LEAVE |
| The app itself, on either phone | `SavedGame` (`user://game.dat`): the host writes the whole level down whenever something in it has changed, and when the phone puts the app away. The guest does the same, but mostly needs only the code. At the next start `main._offer_to_go_on` asks. The host opens the same room again (`Net.reopen`) and puts everything back (`Level.restore`), the guest looks for it (`Net.come_back`) |

As soon as the guest is in again, the host sends `_launch`, the guest builds the level anew, and `Level._begin` puts everything in its
place. Until then the host shows "Your friend is back!" and stands still (`main._wait_window`, `WaitCard`). A kept game is thrown away
when the challenge is won, when somebody goes to the camp or leaves, after a day, and by another version, because that could build
another level. Games with the AI are not kept.

**The guest goes on without the host** (since 0.9.1). GO ON WITH AI in the guest's window (`main._carry_on`): its phone opens a room of
its own with the same code, builds the level anew from its own copy (`main._my_copy`, `Level.restore`), and the AI plays the host's
explorer. From then on it is the host, `Net.heir`. The old host must not wait for ever when it comes back. So while a host waits for its
friend, it asks around by UDP: `PXS|code|version`, first at the friend's last address, then in the whole network (`Net.scout`). Only an
heir answers that. Then the old host leaves its own room and becomes the guest (`Net.join_heir`), and takes over from the AI
like any friend who joins; the phone of the friend is a normal host again (`heir` ends in `_hello`, or it would answer its own question
when the other one is lost once more). When the app was closed, it already asks while "Go on playing?" is on the screen. If both have gone on with
the AI, nobody asks: these are two games. A phone with 0.9.0 can play together with 0.9.1, but it does not ask around.

- Everything a puzzle knows has to stand in the `state` of its part. What only the host remembers in a variable is lost when the app
  is closed. That is fine for clocks and small pauses. A fight begins again (`Pack.again`).
- After coming back everybody stands on firm ground. Rides whose buttons are on board (`Level.RIDES`: raft and carts) go back to where
  they are boarded (`Level._rides_back`), or nobody could reach them. A new ride of that kind belongs into `RIDES`.
- Whatever is sent `unreliable` has to be repeated, also at rest: the last message may be the one that gets lost (`Mover`).
- A phone that was put away may have lost its sockets without a word: when it wakes up, the host opens them anew (`Net.renew`).
- A phone that slept while both played notices it by the gap between two pictures and asks at once whether the friend is still there.

## Picking a challenge together

`ChallengeBook` has a `role`: "owner", "friend", or "" alone and with the AI. The room (`Net.lobby`) says what both have to know, and
`ChallengeBook.sync` shows it; it can be called at any time.

| In `Net.lobby` | |
|---|---|
| `done` | peer -> what this phone has won (`Settings.finished`), sent when joining and whenever something is won. `Net.done_by(who)` |
| `book`, `page` | the owner has the book open, and looks at this challenge and this picture of it |
| `eyes` | peer -> what this friend looks at on its own, "" while it follows the owner. `Net.eyes_of(who)` |
| `wishes` | peer -> what this friend would like to play. `Net.wish_of(who)` |

One friend has a large plate with a bubble at the side, two or three have small ones below each other (`BookSide.small`).

The owner's finger is sent as a place on the big picture or in the row, not on the screen, because every phone is as wide as it is
and has scrolled the row somewhere else (`Net.show_finger`). Only the host can set `world`; a friend's phone has no PLAY.

## A challenge

`Level` holds what every challenge needs: players, object sync, stages, falling and safe spots, pings,
camera, clues. `Trail` adds the usual frame of three rooms with gates. A challenge extends `Trail`:

| Function | Task |
|---|---|
| `_build()` | set `rooms`, choose layouts with `fresh("kind")`, build ground, machines, signs and decoration |
| `puzzle_done(stage)` | is the puzzle of this stage done? Opens the gate. The frame's own `solved` also asks the boss |
| `task(stage, who)` | the short line at the top of the screen |
| `hint(who)` | the longer hint behind the compass |

Creek Crossing is older and extends `Level` directly. To add a challenge, also list it in `WORLDS` and
`_make_level` in `scripts/main.gd`, give it a picture `assets/ui/world_<id>.png`, a line in
`Sfx.WORLDS`, a route in `autoplay.gd`, and add it to the test tools with a world list. It also needs a boss, see
"Boss fights".

`Level.barrier` puts invisible walls behind rooms and around gates, so puzzles can't be climbed or
jumped around. `Terrain` is a map of 1 m columns that becomes meshes plus merged box colliders. `Vox`
builds things of boxes, `Props` is the prop kit, `Glyphs` the seven symbols, `Atmosphere` light and sky.

## How blocks look (since 0.7)

- **Painted once, coloured by the world.** `tools/make_blocks.py` paints 22 materials (grass, slabs, rock, ice, planks, brass...),
  four variants of each, into `assets/blocks/blocks.png`. A tile covers 2 x 2 metres and holds no colours: red says how light a
  little square is, green how much of the second colour it has, blue and alpha which way it leans. So every world keeps its
  own colours, and bevels catch the sun wherever it stands. `--preview <folder>` shows all materials without the game. After
  changing it run `--import` once.
- **The ground.** `Terrain.LOOK` says for each kind: colours, material, how far its soft cover hangs over an edge, and what grows
  over what. The shader lays, turns and mirrors the tiles, and lets grass creep over slabs in little squares. Near the way,
  that is two metres round flat floor, there are real cubes as well: hanging grass, slab ends, stones that stick out, clumps at the
  foot of walls, icicles. Chance for looks comes from `_dice`, never from `level.rng`, or the puzzles would change.
- **Trap:** what sticks out of walls is only for looks, and nothing else knows about it. Its stones once poked through the climbing
  wall of Eagle Cliff, where a light stone means "hold on here". If a thing stands flat in front of a wall, add the place to
  `Terrain.bare` before `build()`. `tools/poke_test.tscn` finds what was forgotten.
- **Things.** A box is `[centre, size, colour]`, and if you like after that: does it glow, what it is made of, how much light its lower
  end gets, which sides nobody sees. Without a material `Vox.stuff_of` guesses from the colour. Say it when it guesses wrong:
  `"plain"` for painted things, `"wood"`, `"stone"`, `"metal"`, `"cloth"`, or any name in `Vox.LAYER`.
- **Glowing colours keep their hue** (`Vox.shine`, and the same in the shader). Twice the light would turn orange into yellow and green
  into white on the screen, but the colours say who may do what. So only the strongest part of a colour goes over the top.
- **Signs in the world are pictures too:** `Glyphs.row(node, ["replay", ["text"]])` puts icons and words side by side, always turned to the
  camera. `Knob.SIGNS` turns the captions of buttons into such rows (A, arrow, B), `Knob.way` makes the cap of a button an arrow.
- **Light for phones.** Glowing boxes are part of the same mesh, so a thing is one draw call. The same list of boxes is only built once.
  Small bevels are drawn by the shader. The ground, and plants where there are many, come in pieces, so only what is seen is drawn.
  Things are drawn first, then the ground, then the water (`render_priority`): nothing hidden is painted.
- **Look at it.** `res://tools/blocks_view.tscn -- <folder> [ground] [plants] [things] [mood]` takes pictures of everything side by side,
  from the distance of the game and from 3 metres. `tools/look.sh` prints draw calls and triangles for any place in any world.

## The tutorial (since 0.8)

`scripts/world/tutorial.gd` is a `Trail` like most challenges, three small rooms with gates, but it is no challenge: it is
not in `WORLDS`, not in the book, and not in `Settings.finished`. It needs no room and no network. `main._tutorial`
leaves whatever room there is and builds it with `level.offline = true`; the person is always Rusty, `level.ai` is Coral.

- **Lessons** are the list `LESSONS`: name, stage, picture, and the button that comes with it. `_over` says when the present
  one is done, `task` what stands on the screen, `goal` where the light is, `gesture` which hand helps right now. Everything
  follows from how things stand, so nothing breaks when somebody runs ahead, falls or lets go.
- **The hand** is `scripts/ui/coach.gd`, a `FirstSteps`: it shows the gesture until you make it, brings in the buttons
  (`TouchControls.later`), puts a tick after every lesson, and holds the SKIP key. Whoever stands still for five seconds sees which way
  to push the stick, along the footsteps, round posts and over the bridge (`Guide.toward`). The hand always means "do this": where one
  has to find out something oneself, it waits before it shows the answer. Its rhythm is one that works: the thumb that jumps comes
  later the farther the water is away. The task is first held up large in the middle (`TaskCard.hold_up`) and then flies to its
  place, so everybody knows where to look later.
- **The tests for that:** whoever copies the hand and thinks of nothing else has to get through all ten lessons (part `hand`), also
  after any nonsense (`silly`), and from every place where one can stand its way has to lead out (`ways`). They found a hand that
  led into the water beside the bridge, against a lantern and nowhere at all. Whoever puts a new thing into the tutorial runs `ways`:
  narrow corners behind things are closed with `_shut_behind`.
- **Coral** plays `Companion._tutorial`. As everywhere she does her own part and waits for yours. A tap only reaches her
  in the lesson with the sign (`Tutorial.point_at`), because there she really can't know. If you are over a water and she is not,
  whatever the reason, `_catch_up` brings her after you, and if somebody has pushed her into a corner, `_free_herself` gets her out.
- **Remembered** is `Settings.tutorial`: empty until somebody has decided, then "skipped" or "done". While it is empty,
  `main._welcome` offers the tutorial at the start. Whoever finishes it doesn't see the first steps again in a game
  (`Settings.taught`). In a game with a friend the settings don't offer it, because it would end the game for the friend.

A new lesson needs a line in `LESSONS`, its place in the functions above, sentences with pictures in `phrases.gd`, Coral's part,
and a function in `tools/tutorial_test.gd`, which plays all of it with fingers on the screen. `ways --fine` looks at twice as many
places.

**Speech bubbles** choose their place when a sentence begins, over the head of who speaks or beside it, and stay there until
it really does not fit any more; then they glide (`Hud._side_of`). Worked out anew for every picture they hopped to and fro.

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

## Challenges for four (branch `exp/four-explorers`)

`scripts/world/team.gd` is a `Trail` with four explorers, `scripts/world/ruins.gd` the first world made with it, `scripts/world/lagoon.gd` the second, `scripts/world/meadow.gd` the third, `scripts/world/penguin_pass.gd` the fourth, `scripts/world/season_shore.gd` the fifth.

- **A part is a figure.** In the challenges for two there are the parts "orange" and "coral", and `Cast` says which figure plays them.
  In a `Team` the four parts are the four figures themselves (the room for four has no `looks`), each with its own colour (`Props.who_color`). `crew()` lists
  who is there, `people()` who of them is played by a person, `robots()` the others.
- **The AIs** are up to three `TeamMate`, a `Companion` that follows the people and not the other AIs. `ai` and `companion` of the level
  stay empty. Together they make at most `MOST` (3) moves while a person has something to do, then they wait. Only the first one talks.
- **Up to four phones.** It begins when every phone has built the level (`Team._came_in`, `_all_in`).
- **A friend who comes or goes**: `set_ai("")` gives the friend their explorer, `set_ai(figure)` puts an AI in the place of one who is lost.
  The others play on all the time. Who comes back says who they were (`Net._was`) and gets that explorer again.
- **The phone with the room is lost**: the friends look for it, as for two. One of them can go on with the AI; then it is the host, and
  the others find it by themselves, because it has the same code.
- A game for four is not kept yet when the app is closed (`_keep_game`).
- **The puzzles** are in `scripts/logic/team.gd` with their layouts in `SEEDS`, made by `tools/make_team.gd`, 303 in all. For each one it is
  proven that all four are needed (`needs_all`), and for the stones that no wrong push leads to where there is no way on (`grade`).
  How they look is in `scripts/puzzle/team_machines.gd`.

**Sitting** (Lily Lagoon). A `Seat` is a `Knob` on which somebody sits: `Player.sit_on` and `get_off` hop there and back, and while they sit
every phone puts them wherever `Seat.place()` is, in every picture. So nothing is sent for it, and a frog in mid-leap never leaves its riders
behind. `SitPose` folds the legs. The hand button goes to the seat (`prompt`, `host_use`), the jump button asks `host_leave`, the stick calls
`pushed`. Who sits is decided by the host and stands in the state: for `Saddle` in its own (`by`), for `Stool` in that of the leaf (`s`).

- **`FrogPond`** shows `LagoonLogic.Frog`. `Saddle` is the stone on the shore as well as the seat up there. From the last move (`m`, `cell`,
  `bit`) every phone works out by itself what frog, tongue, log and pike do; `busy` keeps the next move waiting that long.
- **`LeafFloor`** shows `LagoonLogic.Leaf`. A move is who * seats + seat, so `part_for(move)` says which cushion belongs to it.
- **Nobody gets stuck:** a pike that bites puts the frog back to the first pad. That is part of the rule (`step`), so the solver knows it.
  `grade` also rejects ponds where the log or the pike would not matter.
- **The animals** are made like the bosses: Meshy, `tools/source_models/creatures`, bones from `tools/build_bosses.py` with `tools/bosses/frog.py`
  and `pike.py`, moved by `FrogRig` and `PikeRig`.
- Layouts: `LagoonLogic.SEEDS`, 307, from `tools/make_team.gd`.

**A floor of cells** (`GridField`) is what Midnight Meadow and Penguin Pass share. Every phone works out by itself in which cell everybody is
(`live`). It builds what stands on it anew in every round. Before anything becomes solid, whoever stands in its way is slid onto the
nearest free cell (`shut_in`, `nearest_open`): otherwise two bushes could close somebody in.

**Standing in the right place** (Midnight Meadow). In a `SpotField` nobody presses anything, so light and shadows follow at once. For the rules only the state of the host counts: a cell is taken when somebody
stays there for a third of a second, and a round is solved when everything has been right for 0.8 seconds. Its logic is a
`MeadowLogic.Places`: a move is who * span + where, and where is a cell, somebody's shoulders, or away. `answers()` lists all ways that are
right, and `solve` takes the one for which the fewest have to move, so the AIs go along with where you stand.

- **`Spot`** is a cell as a part without a button: for the AI, the hints and the tests. `asides` are where somebody steps out of the way.
- **`GardenField`** shows `MeadowLogic.Garden`. The light on the floor is one `MultiMesh` with four small plates for each cell, so two
  colours can lie on the same cell. Bushes, flowers and `Sleeper` (a `Pal` that sleeps) become solid when nobody stands in their place any more;
  then every AI measures the ground again.
- **`ShadowField`** shows `MeadowLogic.Shadows`. A shadow is the figure once more, flat and black, moved by the same clip.
- **`Shoulders`** is a `Seat` that goes along with whoever carries. Who sits on whom stands in the state of the field.
- **`BeamField`** shows `MeadowLogic.Beams`. Nobody walks over a bridge: `Pier` asks the host, and a `Glider` carries them, a `Seat` on which one
  stands. So two can never slip through on each other's light in the same moment. Who is on another island than the rules say, because their
  phone was away, is put back.
- **The night** is `Dusk` over a sunset: `want` says how dark it is. At the end it goes to 0, that is the sunrise. The water gets dark with it.
  `NightLamp` is the lantern in the hand. A phone draws at most eight lamps on one piece of ground, and four of them are these.
- Layouts: `MeadowLogic.SEEDS`, 310, from `tools/make_team.gd`. In the garden every animal is put where it rules out as many wrong answers as
  possible; the bridges have no way into a dead end.

**Throwing and catching** (Penguin Pass). `TossField` shows `TossLogic`. The state knows where the baby is, who holds it, how often each may still throw
and which fish are eaten. Which way the holder looks stands beside it (`dir`), because it is no move. `fly` is the last throw, from which
every phone lets the baby fly by itself.

- **`Grip`** is a `Seat` on which one stands: so nobody walks with it, the stick turns, and the jump button puts it down. **`Mound`** is where it waits.
- **Who catches** is decided by the host: whoever stands in the ring (`catcher`). `ready_throw` says if a throw is possible, `refusal` why not.
- **`job`** says what somebody has to do next. The AIs and the test bots both ask it. When a person looks another way than the AIs would, one of
  them stands in that ring (`stand_in`), if possible one with whom it can still come home.
- **Nobody gets stuck:** putting it down is a move of the rules (4 to 7), so the solver finds a way from every wrong turn.
- Layouts: `TossLogic.SEEDS`, 228, from `tools/make_team.gd`. The way home is laid first, the holes and pillars round it. `grade` counts in how many
  ways one can go wrong.

**Paths that come and go** (Season Shore). `YearField` shows `YearLogic`. The state knows on which island everybody is, the season, how far the
beanstalk is, and which cracked paths are used up. A season has the number of whoever brings it.

- **Everybody walks by themselves**, there is no button for it. The host sees who gets to which island (`place_of`) and writes it into the state.
  Whoever is over the water still counts as where they were.
- **All shores are shut** by unseen walls, but for the gates of the paths (`YearLogic.GATES`). `there` says if a gate is open. There is always a
  floor over the water, and `Terrain.decks` tells the AIs that one can walk there.
- **A new season runs like a wave** from the bell (`season_at`), and every phone works that out from when it heard of the bell. A path opens and
  closes when the wave gets there. Whoever is still on it swims (`swim`), and every phone does that for the explorers it moves.
- **A cracked path** lets through whoever is on it, by a collision exception, and nobody else. The host notes it as used when they arrive.
- **Nobody gets stuck:** swimming back is a move of the rules, but it counts as much as three steps, so the AIs walk if they can. In no layout anybody has
  to swim.
- **`solve`** writes a state as one number and not as a list, or a phone would think for seconds. The longest took 67 milliseconds on a PC.
- Layouts: `YearLogic.SEEDS`, 265, from `tools/make_team.gd`. `grade` counts how often a bell has to ring, and rejects a layout that would work without
  the beanstalk, or whose cracks change nothing.
- **How the land changes:** `Year` (`scripts/world/year.gd`) gives the ground and all plants a shader that knows the seasons
  (`shaders/year.gdshaderinc`, switched on with `YEAR`), and changes light, water and what is in the air. The other worlds keep the old shaders.

| Test | What it proves |
|---|---|
| `tools/toss_test.tscn` | all layouts of Penguin Pass; taking, turning, every reason why a throw is not possible, catching, fish, wind, putting it down, starting again, AIs that wait and that stand in your ring |
| `tools/toss_view.tscn` | takes pictures of every throw and of the end |
| `tools/year_test.tscn` | all layouts of Season Shore (`layouts year4` only some); closed paths, bells, the wave, falling in, cracks, the beanstalk, the lifebuoy, a new round (`lake`); AIs that wait (`alone`) |
| `tools/year_view.tscn` | takes pictures of every bell and of the end |
| `tools/stage_film.tscn` | a real game for four that begins at a later stage, to film it with `--write-movie` |
| `tools/meadow_test.tscn` | all layouts of Midnight Meadow; animals that wake up, one place for one, shadows, climbing on shoulders and down, carrying, gliding, the wrong island, starting again, AIs that wait |
| `tools/meadow_view.tscn` | takes pictures of every round, of the bridges and of the sunrise |
| `tools/lagoon_test.tscn` | all layouts of Lily Lagoon; getting on and off, riding, the pike, changing seats, starting again, an AI that takes over a rider, AIs that wait |
| `tools/lagoon_view.tscn` | takes pictures of every move and of every round |
| `tools/team_test.tscn` | all layouts can be solved and need all four, and the AIs wait |
| `PEOPLE=4 tools/playtest.sh ruins:9` | four real game processes join, meet in the camp and finish it. With 2 or 3 the AI plays the rest |
| `ARGS="--figures violet" tools/ai_test.sh ruins:orange:7` | one person as Violet with three AIs |
| `tools/team_lost_test.sh` | three phones: one is lost and comes back while the others play on, then the phone with the room is lost |
| `tools/four_test.tscn` | the camp that grows, with real taps: places, AIs, swapping, which challenges the book shows |
| `tools/grow_test.tscn` | the same with real friends: one crashes in the camp and is back at once, a third and a fourth come, two are lost |

`tools/four_film.tscn` films how the camp grows. `tools/screens.sh` has the screens for two; with `--world ruins` the game saves those for four.

## The climbing challenges

Eagle Cliff, Frozen Falls, Clockwork Tower, Elder Tree and Sleeping Giant extend `Ascent`
(`scripts/world/ascent.gd`), which extends `Trail`. `Ascent` builds the shape they share: floor at height 1,
a wall of two pitches up to 16, a puzzle room at that height, a wall of three pitches up to 46, and the summit.
A challenge sets `rule`, `tools` and `look` in `_init`, and fills in `_puzzle`, the signs and the decoration.

| Class | Task |
|---|---|
| `Climb` (`scripts/logic/climb.gd`) | the rules of one pitch, 7 blocks wide. State: Rusty's block, Coral's block, and one number that packs what the tools changed. Five rules in one class |
| `Crag` (`scripts/puzzle/crag.gd`) | the visible wall: a `Machine` whose rounds are pitches. While `Player.mount` is set, the wall decides where that explorer is and which clip plays |
| `Gear` (`scripts/player/gear.gd`) | the six tools: model, place in the hand and on the back, button picture, effects |
| `GearStand`, `GearPad` | the stand at the start; a floor plate that works with the gear button |
| `Gearplay` and `Machines3` | rules and visuals of the five ground puzzles |

- **Moves on a wall:** 0 to 3 are Rusty's steps (right, left, up, down), 4 to 7 Coral's, 8 to 15 their tools in
  the same directions, 16 and 17 letting go. The phone asks (`Level.ask_move`) with the block it moves from, the
  host checks the move with `Climb`, and both phones play the same animation from the new state.
- **Nobody hangs inside of something:** `Crag._juts` says how far the thing on a block comes out of the wall, and `spot` puts the climber
  in front of it. Until 0.6.2 Coral disappeared in the light stones of Sleeping Giant. `tools/cling_test.tscn` measures every block.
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

## Only for fun (since 0.8.1)

| Class | Task |
|---|---|
| `HighFive` (`scripts/puzzle/high_five.gd`) | one part, `five`, that always stands in the middle between the two. State: whose hand is up, and how many claps there were. `fits` says whether both have their hands free on the same floor, without water between them |
| `Pal` (`scripts/puzzle/pal.gd`) | an animal, `pal_0` to `pal_2`, one for each stage. `LIVES` says which kind lives in which world, `COATS` its colours, and one function for each kind builds it from boxes. State: where it stands, how often it was petted, how often by both |
| `ArmReach` (`scripts/player/arm_reach.gd`) | points the right arm at something, on top of the running clip. `Player.reach_for`, `step_to` and `hop_to` use it |

- **They come last.** `Level.usable` does not know them. Only when it finds nothing and there is no sign to read, the hand button
  asks `Level.toy`. So nothing that is only for fun can take the button away from a lever.
- **Where an animal stands** the host decides once the bushes are settled (`Level._place_pals`), and tells the guest: on the floor
  where the stage begins, away from everything that is used, from tiles and from fights, not behind a sign, and never where it
  would narrow a way. Floodworks 2 and Star Observatory 3 have no such place and no animal.
- **The AI** claps in `Companion._clap`, which can interrupt anything it is doing, offers its hand after a solved stage
  (`_celebrate`) and pets along (`_pet_too`).
- **Grass** gets the feet of both explorers as `tread_a` and `tread_b`, see `shaders/foliage.gdshaderinc`.
- `Level.playful` switches all of it off, as in the tutorial.

`tools/toy_test.tscn` tries everything, `tools/toy_view.tscn` takes pictures of every animal, and `ARGS=--toys tools/playtest.sh creek:3`
lets two phones clap and pet together.

## Nothing goes through anything

`Level._solidify` makes every decoration solid from the boxes it is built of, so a new prop needs no collision
shape of its own. Layers: `SOLID` is what you see and bump into, `UNSEEN` are invisible walls, `THIN` posts and walls that are
higher than what you see of them. All three stop explorers.

`Props.scatter` knows two special kinds. Grass and flowers are `soft`: you walk through them. Bushes and stones are
`optional`: `_settle_plants` keeps each one only where it blocks no way and stands clear of gates, levers, buttons
and starting places. A world can refuse them for a stretch with `plant_fits`.

Small things that lean over, like crystals, get an upright box (`_solid_from`): under the edge of a leaning one explorers got wedged.
And exactly at the edge of a pillar the physics sometimes hold somebody fast; then `Player._let_loose` steps two centimetres
aside. `tools/corner_test.tscn` watches over that.

**Trap:** without a window Godot forgets the places inside a `MultiMesh`. `scatter` therefore also writes them to the
meta `places`. Until 0.6.1 that was missing, and all tests without a window ran in a world without solid plants.

**Nobody stands on signs, buttons, levers, machines, posts and animals** (`Level._slippery`, since 0.8.1). Their bodies carry the
meta `slip`; whoever lands on one slides off (`Player._slips`), back to where
they came from, and can't jump before they are at the bottom. If somebody can't get off within half a second, nothing is slippery for
a moment. Bosses are left out: they are all slopes. Before that one could
jump from a button on top of a whole puzzle: in Glow Grove 338 places on the flower rings. What carries somebody has the meta
`platform` and stays as it is. `tools/slip_test.tscn` drops an explorer on every such thing, and `edge_test` with `--high` lists what
one can still stand on. A new thing that is built as a `Knob`, `Lever`, `Board` or `Machine` is slippery by itself.

**No plant grows through a thing.** `_note_things` remembers the boxes of everything before anything has moved, and
`_settle_plants` leaves out every bush and stone that would stand in one of them.

**No two faces in the same plane.** They flicker. Inside of one mesh `Vox.EVEN` makes every box a hair larger than the one before
it; between two things it has to be looked after by hand. `tools/overlap_test.tscn -- creek` finds things that stick in each other,
flicker, hover or are sunk, with `--shots <folder>` it takes a picture of each, and `tools/walk_view.tscn` walks through a world and
takes a picture every few metres.

## The edge of the map (since 0.7)

Until 0.6.2 one could walk up the hills beside the first room of Creek Crossing, wander about behind the scenery and not find
back: every hill began with a step low enough to jump. Now:

- **The way** (`Level.on_way`) is all flat ground that hangs together with a starting place or with something to use.
  `_find_way` works it out from `walk_height`. Ground at another height has to be added with `way(x0, z0, x1, z1)`: ledges, the
  upper bank of Creek Crossing, the islands of the canals.
- **`_fence_in`** shuts the air over all other land near the way with unseen walls. Water stays open: who falls in comes back.
  Hills at the edge begin with a step you can see is too high.
- **The safe place** for coming back (`Player.safe_point`) is only ever on the way, and only where the explorer has also walked away
  from again: that proves that nobody is stuck there. Behind a raft, a lift or a climbed wall it moves over at once.
- **`_stray`** brings back whoever stands somewhere else for more than a second after all, and whoever is `wedged`: stuck in
  a gap that is just as wide as an explorer, where neither the stick nor a jump helps. In a normal game it never has to;
  `STRAY` in the log of a bot game means that ground is missing in `way`.
- **`bring_back`** is the button in the pause menu: to the last safe place, pressed again to where the stage or the fight begins
  (`_begin_at`). Once the gate of a stage is open or the boss is beaten, that would be a trap, because no wall, raft or door
  takes anybody over a second time. Then it leads to the friend. A raft or cart that was left goes back to where it is boarded.

**Trap:** layouts differ. The first version shut an island of the canals in one layout out of three. `tools/edge_test.tscn` takes
`--seeds`, use several.

## The camera (since 0.7)

`scripts/world/eye.gd`. In every moment it has one wish (`_wish`): behind the explorer, a machine as a whole, a climbing wall, a
fight, over the shoulder while aiming, a glance at something. The wish may jump, the camera never does: place, side, height and
distance each follow like something with weight (`glide`), slowly right after a change, closely afterwards. A jump of the
explorer does not move it.

Nothing pushes it close to the explorer any more. Instead `scripts/world/see_through.gd` opens a soft round **window** in whatever
stands between, and in what is right in front of the camera. It knows all things by the boxes they are built of. Shaders that can have a window
come twice: `x.gdshader` and `x_open.gdshader` with `SEE_THROUGH` defined, both include `x.gdshaderinc`. `Vox.twin` finds the second
one. It is only put on where a window is open, because `discard` costs phones time.

- **Whole stay** the things in your own hands (`carrying`, `holding`) and what hovers right over you. Over the shoulder and in the pictures
  of bosses there are no windows either.
- **Letters** and pictures fade by half, and only those that hang in the window themselves. The pieces of a puzzle open one by one, small
  things as a whole (`_kin`).
- **A new round** of a puzzle builds new pieces. They are noticed by themselves (`node_added`) and get windows as well.

**You are always in the picture.** A puzzle is shown as a whole, and the picture moves over as far as it takes to keep you in it
(`_with_you`), also out from behind the stick and the buttons (`thumbs`). Where a high wall is in the way, the camera looks more steeply from above, at the same distance (`_steep`).

**The finger** (since 0.8.1): while it turns the camera, and a moment after, nothing glides, the camera sticks to it (`by_hand`).
Every part of a swipe turns it equally far, up to `Level.TURN` to each side. In a fight the camera belongs to the animal.

A level can say: `camera_back` (where it stands), `camera_for` (a view of its own), `_lift`. A finger turns and tilts it with
`turn_camera`. `eye.glance(at)` looks over at something and comes back.

In a deep corner between hills the camera also swings a little to the side (`_step_aside`). Where a window opens into a hill, one
looks into a dark room with a floor at the explorer's feet, not through the ground into the sky. There is one floor for every height
of the way, made while the picture is still dark, and only the one at your feet shows (`_show_cellar`).

**Trap:** something new that hides explorers and is not built with `Vox` gets no window.

### When a phone is too slow

`scripts/world/pace.gd` measures how long the pictures take. If they are too slow for two seconds, the world is drawn a step coarser
(`scaling_3d_scale` 1.0, 0.85, 0.72, 0.6), menus and buttons stay sharp. It never gets finer again by itself, or it would swing to
and fro; the next start of the game begins with the finest step. Only on phones; `tools/pace_test.tscn` tries it with invented times.

## How the menus are built

The rule: a child who can't read finds the way by the pictures. Every button has one, words are short, whole sentences are
the exception. `scripts/main.gd` holds the screens, `scripts/ui` the pieces they are made of.

- **Pictures by name:** `Icons.rect("camp", 48)`, or `Icons.draw(self, "camp", place, 48)` in a `_draw`. `tools/make_icons.py`
  draws all symbols (`assets/ui/icons/*.svg`), so that outline, colours and light stay the same everywhere. Change them
  there and look at them with `tools/icon_sheet.gd`, on light and dark ground and at 36 pixels.
- **Painted pieces:** buttons, boards, tags, switches and the walkie-talkie lie in one picture, `assets/ui/kit.svg`, painted by
  `tools/make_kit.py`, which also writes `kit_map.gd`. `KitBox` stretches them: as a style box, or `KitBox.stamp(...)` in a
  `_draw`. One picture for everything keeps a menu at 30 to 120 draw calls.
- **Ready-made parts:** `UI.button`, `UI.tile` (big picture, word below), `UI.board`, `UI.plate`, `UI.chip`, `UI.steps` (first this,
  then that), `UI.toggle`, `UI.check_tile`, `UI.photo`; `UI.wink` for the one to tap next, `UI.shake` for no. `tools/kit_view.tscn`
  shows them all on one screen.
- **With the AI** nobody says that they are ready: robot, explorer, challenge, and the game begins (`_play_ai`, `_begin`).
- **Sliding in** (`_enter`) only adds a way to the offsets and takes it off again. Never animate `position` to a number: when a
  phone turns to landscape in that moment, the place itself changes.

`tools/screens.sh <folder>` saves every screen and window at the size of a small and of a long phone and puts them on one sheet.
`tools/menu_test.tscn` walks through all of them with a finger, `tools/menu_tour.tscn` does it slowly for a film.

## The challenge menu

`scripts/ui/challenge_book.gd`. Its pictures are `assets/ui/photos/<world>_1` to `_3.webp`, one for each stage, and `_4`
for the boss. Take them again with `tools/photos.sh [world ...]` after changing how a stage looks. `PHOTO` in
`tools/boss_rules/<world>.gd` says from where the boss is seen. The row below and the round pictures use the copies in
`photos/small`: a big one takes 3 MB of memory, so only the one that shows and the next one are loaded. `pics` in `WORLDS`
says what a challenge is about; `"bridge|hold"` means the photographed thing if there is one, else the symbol.
`Settings.finished` remembers what was won. How two look at it together: "Picking a challenge together" above.

## What is on the screen while playing (since 0.7)

The rule: pictures first, a few words below them, and the thing itself lights up in the world. `scripts/ui/hud.gd` puts it all together:

| Piece | File |
|---|---|
| The task, the stages, the compass | `task_card.gd` |
| Help: how it works, hint, clues; also every sign | `hint_card.gd`, `clue_text.gd` |
| Messages | `toast.gd` |
| The round buttons | `touch_controls.gd`, `round_key.gd` (all layers lie in `assets/ui/keys.svg`: one draw call for a button) |
| The AI's menu | `toggle_ask` in `hud.gd`, `pic_tile.gd` |
| The see-through hand of the first game | `first_steps.gd`, remembered in `Settings.lessons` |
| The hand of the tutorial, SKIP, the tick after a lesson | `coach.gd`, see "The tutorial" |

`zones()` says in every moment what a finger can close or open, and `touch_controls.gd` asks it first. Only a short tap
closes; a drag that starts on a message still steers or looks around. Anything new that shows something gets an entry there,
a cross, and a line in `tools/close_test.tscn`, which closes and reopens everything with a finger. What the player chose is kept
in `Settings`; tests set `Settings.keep = false`, so they don't change it.

`tools/hud_look.sh 1280x720 [moment ...]` takes pictures of all moments, `tools/hud_look.sh 1280x720 strips` of the help card in every stage.

### Every sentence has pictures

`scripts/ui/phrases.gd` is the phrase book: a rule is the sentence (with `*` for names and numbers), its pictures, the places it is about,
and a short form for long hints. `PicRow` draws such a row. **A new sentence in a world, a boss or the companion needs a rule there**;
`tools/phrase_test.tscn` reads all sentences out of the scripts and names those without one. `tools/phrase_view.tscn` shows all rows.

The pictures are symbols (`assets/ui/icons`) or photographs of the real things (`assets/ui/things`). While a game runs, `Icons.draw`
never waits for a file: a picture that is needed for the first time comes one or two frames later, and whoever wanted it draws again. `tools/things.sh [world or name ...]`
takes the photographs again from the code that builds the things, about a minute for all: do that when their look has changed.

### How it works: the strips

For every stage and boss `assets/ui/how/<world>_<stage>_<n>.webp`, with the words in `scripts/ui/how.gd`. `tools/how/<world>.gd` sets up
each moment in the real level, chooses the camera and adds the marks. `tools/how.sh <world> [1_2 ...]` takes them and shows them on
one sheet, `tools/how.sh all` takes all of them.

### What lights up

`scripts/world/guide.gd`, on one phone only. `show(names, seconds)` marks parts by their name, or `mate`, `gate`, `gold`, `boss`, `idea` and others
(see its head). `idea` is the next good move: from `Logic.solve` on another thread, at a boss from `boss.plan`, for loose crates from the
companion's `_loads`. It works without a companion, and says one step only. Footsteps on the floor appear only when a free way leads
there from where you stand. A new task is only marked by its place, never by its
solution. While a card covers the upper half of the screen, the picture moves down (`eye.lower`), so nobody plays behind it. `tools/guide_test.tscn` does nothing but what lights up and must solve every puzzle that way.

## Touch controls

`scripts/ui/touch_controls.gd`. A short touch (under 0.45 seconds, hardly moved) is a tap and points at things,
**on both halves of the screen**. On the left half a touch only becomes the stick once it is dragged, and then the
stick comes to the thumb. Only the drawn stick itself reacts at once. Before 0.5.1 every touch on the left became
the stick, so nothing there could be tapped.

Since 0.8.1:

- **The stick goes along** with the thumb (`REACH`). Before, whoever had pushed far out had to come all the way back to turn round.
- **A thumb that slides off** the jump or the hand button turns the camera, without letting go of the button.
- **Aiming** (`Level.aim_finger`): slow movements count about a quarter, quick ones fully. Over a target the look gets a little
  heavier, and a gentle help keeps it there, but only when the thumb goes there anyway or rests. The first version of that help held
  the look on the wrong target against the thumb: it must never be stronger than the finger.
- **On a climbing wall** the direction stays the same while a thumb trembles between two (`Player.stick_dir`).
- `Settings.look` is the slider "Camera" for turning and aiming.

`tools/feel_test.tscn` measures all of it with a finger that is late and trembles like a real one; `--old` aims as before 0.8.1.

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
In a challenge for four there are up to three of them, see above.

## Characters

Rusty and Coral were generated with Meshy from the concept art and rigged there. `tools/build_character.py`
(Blender 5.3) turns the raw files in `tools/source_models` into the game models: it mirrors the limb
joints, makes head and backpack rigid, adds bones for ponytail, scarf and backpack, which swing in the game
with `SpringBoneSimulator3D`, and puts the same 28 animations on both: idle, walk, run, jump, fall, land,
hold, carry (standing and walking), wave and cheer, five for climbing, and six tool moves, each for the ground
and for hanging on a wall. New poses are written as directions of the limbs (`reach` in that file).
`tools/poses.tscn` shows them on one sheet.

**Cobalt and Violet** were first built from blocks (`tools/concepts/explorers.py`), then made in Meshy from four pictures each (Multi-Image to
3D, texture N1, 30 credits; with only one picture it invents the back). That gives more than a million triangles. `tools/light_character.py` makes
14,000 of them with a new texture, Meshy adds the bones (5 credits), and `build_character.py` puts every joint where the drawing has it. The
heavy files are not in the project.

**Parts and figures** (`scripts/player/cast.gd`). "orange" and "coral" are the two *parts* in every puzzle, and stay so everywhere in the
code. Who plays a part is a *figure*: `Net.lobby.looks`, part -> figure. Players only pick the figure. Rusty always gets the part "orange" and Coral
"coral", so their clothes fit; between Cobalt and Violet the host is orange. A kept game remembers it, and `Settings.figure` is what this phone played last. Only looks differ, never the body.
- *Names:* sentences in the code always say "Orange" and "Coral", because they are the key to their pictures. `Cast.tell` puts the right name
  in, and "she" for "he", just before the words are shown (`UI.label`, `UI.write`, toast, task, signs, speech). So a figure is renamed in one
  place: `Cast.FIGURES`. That is how the boy with the orange cap, once called Orange, became **Rusty**. His part and its colour are still "orange". A new sentence with "he" or "she" for an explorer has to be added to `Cast.HIS` or `Cast.HERS`.
- *Pictures:* `Icons` asks `Cast.picture`. "=orange_face" is Rusty's head, whoever plays.
- *Colour:* `<figure>_accent.png` says where the colour of the part goes, `Avatar._paint` puts it there. `<figure>_skin.png`
  (`tools/skin_light.py`) gives the faces a little light, because brim and hood shade them.

## Sound

`tools/make_audio.py` creates nearly every sound with NumPy. Steps on stone, sand and snow, animals and some hits are
free recordings (CC0), fitted by `tools/pack_audio.py` and listed in `assets/audio/CREDITS.txt`. The sounds of the storm eagle
come from `tools/storm_audio.py`, those of the other bosses from `tools/boss_audio.py`, the clap and the small animals from
`tools/play_audio.py`. **`make_audio.py` first deletes all sounds, so run the four others again after it**, or the old sounds are
back and all bosses are silent. All but the last need the unpacked recordings from the pages in that list. There are 456 files for 246 sounds (ffmpeg packs the long ones). `x_1`, `x_2` are variations of `x`; `Sfx.play` picks one, never the same twice in a
row. `Sfx.place(world)` sets ambience, music and echo. `Sfx.jingle` lowers the music for a moment. Debug
builds print `NO SOUND name` when a sound is missing.

- **Things that move for a while** carry a `Hum` (`scripts/fx/hum.gd`): `Hum.on(node, "loop_slab")`. It watches the
  node, plays the loop only while the node moves, follows its speed, and can end with a knock.
- **Footsteps** follow the animation: `Avatar.FEET` holds the moments a foot lands in each clip. The sound depends
  on the ground (`Player.ground_kind`): grass, stone, wood, sand, snow, ice or metal.

## Tests

`tools/check.sh` runs all tests that need no window, a few at a time, one line for each (`PICK="edge|gate"` only some).
The games between bots come on top of that.

Run them in Git Bash from the project folder. Set `BASE=<port>` to run several at once, and `TEMP=<folder>` when another copy of
the project runs the same tests, or both write into the same logs. Windows blocks some ports, 50000 to 61000 worked well. Long runs belong in a copy of the project without `build` and `.git`: every
game reads the scripts when it starts, so an edit in between spoils the run. When many run at once, a game needs so long
to start that the test gives up; then fewer at a time tell the truth.

| Command | What it proves |
|---|---|
| `tools/playtest.sh creek:1 mine:4` | for each world and seed, two real game processes join by code and finish it |
| `tools/ai_test.sh grove:orange:7` | a bot plays you and does only its own part; the companion must do the rest unasked |
| `tools/rejoin_test.sh` | a friend drops out mid-game and comes back with the same code |
| `py tools/freeze_test.py` | one phone freezes or dies, in the lobby, while loading and in play: who stays linked? |
| `py tools/away_test.py [mine:host:closed:s1 ...]` | a phone is put away, or its app is closed and opened again, in the middle of a challenge or of a boss fight: the other one waits, and both win from where they were. `alone`: the friend goes on with the AI. `heir`: then the owner comes back into it. `twice`: and once more |
| `tools/together_test.sh` | two phones in the camp, with real taps: the friend sees what the owner looks at, wishes but can't pick, both see who has won what, and a broken line heals by itself |
| `tools/takeover_test.sh` | a friend replaces the AI during a game, leaves, and the AI steps in |
| `tools/camp_test.sh [world]` | back to camp and into another game |
| `tools/replay_test.sh [world] [port] [times]` | AGAIN many times in a row: everybody starts at the beginning |
| `tools/late_friend_test.sh [port]` | a friend who joins when the result is already shown sees it too, and both have their buttons |
| `tools/rejoin_boss_test.sh grove` | a friend drops out in the middle of a boss fight, comes back, and both win it |
| `tools/rejoin_wall_test.sh falls` | a friend drops out while both hang on a wall and finds the same wall again |
| `tools/takeover_wall_test.sh giant 54100` | the same with the AI: a friend takes over on the wall, leaves, and the AI finishes the game. Give each one its own port |

`ai_test.sh` has four more ways to play, set with `ARGS`:

| `ARGS=` | The bot... |
|---|---|
| `--clumsy` | often makes a random move of its own, like a person who tries things |
| `--figures cobalt,violet` | the host plays as Cobalt, the friend as Violet, also for `playtest.sh` |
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
"$G" --headless --fixed-fps 60 --path . res://tools/feel_test.tscn              # how the controls feel, in numbers: camera, stick, climbing, aiming
"$G" --headless --fixed-fps 60 --path . res://tools/slip_test.tscn -- creek     # nobody can stand on signs, buttons, levers, machines, posts and animals
"$G" --headless --fixed-fps 60 --path . res://tools/monkey_test.tscn -- creek 3  # random fingers for minutes: never stuck, never where nobody may be, nothing sticks to the hand
"$G" --headless --path . res://tools/overlap_test.tscn -- creek 7               # things that stick in each other, flicker, hover or are sunk
"$G" --headless --path . res://tools/close_test.tscn                             # every text can be closed and brought back
"$G" --headless --path . res://tools/leave_test.tscn                             # back button, a friend who drops out, the end of a game
"$G" --headless --path . res://tools/keep_test.tscn                              # the app was closed in the middle: what is kept, offered and put back
"$G" --headless --path . res://tools/cast_test.tscn                              # the camp: a place for everybody, all pairs of the four figures, picked with real taps, for me and the AI; names, pictures and colours follow
"$G" --headless --path . res://tools/menu_test.tscn                              # every way through the menus, with real taps on the screen
"$G" --headless --fixed-fps 60 --path . res://tools/tutorial_test.tscn           # the tutorial with nothing but fingers: well, badly, only copying the hand, skipped in every lesson, and again from the settings
"$G" --headless --path . res://tools/compile_test.tscn                           # do all scripts compile? 3 seconds, run it first
"$G" --headless --fixed-fps 60 --path . res://tools/rock_test.tscn -- swap4 0/2    # climbs every stored section for real, here the first half; with --alone it looks for ways up without help
"$G" --headless --fixed-fps 60 --path . res://tools/fight_test.tscn              # hearts, helping up, starting over, ram and eagle
"$G" --headless --fixed-fps 60 --path . res://tools/balloon_test.tscn            # the balloon takes the right one along
"$G" --headless --fixed-fps 60 --path . res://tools/mate_test.tscn               # the AI waits at gates, gives ideas, and Pause fires no arrow
"$G" --headless --path . res://tools/cost_test.tscn -- grove giant --why         # how long the scripts take in a fight, and which ones
"$G" --headless --path . res://tools/edge_test.tscn -- creek --seeds 3,7 --list  # nobody can leave the map, tried step by step and jump by jump; --open is the control run
"$G" --headless --fixed-fps 60 --path . res://tools/edge_test.tscn -- --walk 100 # the same with a real explorer who runs and jumps at the edge
"$G" --headless --fixed-fps 60 --path . res://tools/back_test.tscn               # who is lost or stuck is brought back, in every situation, and never to where no way leads on
"$G" --headless --fixed-fps 60 --path . res://tools/glide_test.tscn -- grove     # how the camera feels: no jolts, never close, while running and at every change
"$G" --headless --fixed-fps 60 --path . res://tools/gate_test.tscn               # the camera at every gate, from three sides; --blind is the control run
"$G" --headless --path . res://tools/camera_test.tscn -- creek                   # the camera on every place: what hides you has a window, you are in the picture and behind no button, and it stands in no wall; --long for a long phone
"$G" --headless --fixed-fps 60 --path . res://tools/window_test.tscn             # what you hold stays whole, letters stay readable, new rounds have windows too
"$G" --headless --fixed-fps 60 --path . res://tools/corner_test.tscn             # nobody sticks to the edge of a gate pillar; --fast is the control run
"$G" --headless --fixed-fps 60 --path . res://tools/ride_test.tscn               # raft and carts: nobody is left behind, a hop does no harm, no maze is a trap
"$G" --headless --path . res://tools/victory_view.tscn -- <folder>               # both explorers can be seen in the final picture; with a window it saves the pictures
"$G" --headless --fixed-fps 60 --path . res://tools/room_test.tscn               # the third puzzle makes room for its boss, and is back after a restart
"$G" --headless --path . res://tools/through_test.tscn -- cliff --list           # what explorers or the camera could go through
"$G" --headless --path . res://tools/poke_test.tscn                              # does the ground poke through things that stand at a wall, or through a waterfall?
"$G" --headless --path . res://tools/cling_test.tscn                             # climbers hang in front of holds, ice, leaves and stones, never inside them
"$G" --headless --path . res://tools/pace_test.tscn                              # a slow phone gets a coarser picture
"$G" --headless --fixed-fps 60 --path . res://tools/guide_test.tscn -- grove    # doing only what SHOW ME lights up solves every puzzle
"$G" --headless --fixed-fps 60 --path . res://tools/toy_test.tscn               # high five and animals: they work, take both, come last, and stand in nobody's way
"$G" --headless --path . res://tools/phrase_test.tscn                            # every sentence has its pictures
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

**A virtual phone and this PC in one room.** Its own Wi-Fi leads nowhere, so switch that off and open two ports; then the phone can be
the host and the PC the guest:

```bash
adb -s emulator-5580 shell svc wifi disable
adb -s emulator-5580 emu redir add udp:47719:47719 && adb -s emulator-5580 emu redir add udp:47720:47720
"$G" --headless --path . -- --auto-guest <code> --host-ip 127.0.0.1 --stay --patient --watch PC
```

## Building

- **Android:** preset "Android" writes `build/PocketExplorers.apk` (64-bit ARM, debug-signed, for testing).
- **Test version:** preset "Android Test" writes `build/PocketExplorers-Test.apk` from the branch `testing`, with `--export-debug`. It is an app of its own,
  "Pocket Explorers Test", so it sits beside the real game on a phone and has its own settings. On GitHub it is a pre-release:
  `gh release create v0.10.0-test1 build/PocketExplorers-Test.apk build/LICENSES.txt --target testing --prerelease --latest=false`.
  So the link in the README still leads to the real game.
- **iOS:** preset "iOS" writes an Xcode project to `build/ios`. Put the Apple Team ID in the preset
  (`XXXXXXXXXX` is a placeholder), then sign and install it on a Mac with Xcode. The text for the local
  network question is already in the preset.
- **Virtual phone:** the emulator of Android Studio runs the real app, also on a PC, if its image knows `arm64-v8a`:
  `emulator -avd <name> -read-only -no-snapshot -no-window -gpu host`, then `adb install`, `adb shell input tap` and
  `adb exec-out screencap -p`. It takes about 3 GB of memory and is slow, so it says nothing about the speed on a real phone.
- **Download:** the Android app is offered under Releases on GitHub, only when the owner asks for it:
  `gh release create v0.8.0 build/PocketExplorers.apk build/LICENSES.txt --target dev`. The link in the README always leads to
  the newest release, so the file has to keep its name. `tools/licences.gd` writes the licence texts that belong to it.
- Raise `config/version` in `project.godot`, both version fields of each preset, and `Net.VERSION` if needed.
