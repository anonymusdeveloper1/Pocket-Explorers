# Pocket Explorers

Two players, two phones, one challenge. Godot 4.7.2, Mobile renderer, GDScript only.

## Download
**Android, test build:** [PocketExplorers.apk](https://github.com/anonymusdeveloper1/Pocket-Explorers/releases/latest/download/PocketExplorers.apk) (all versions: [Releases](https://github.com/anonymusdeveloper1/Pocket-Explorers/releases))

For 64-bit phones with Android 7 or newer. Open the link on the phone. When the download is finished, open the file and allow
your browser to install it. It is best to have the newest version on both phones: 0.9.1 can
still play together with 0.9.0, but not with older ones. So far this version has only been tested on a PC and on a virtual
Android phone, not on a real one.
There is no download for the iPhone yet: that needs a Mac and an Apple account.

Made with the [Godot Engine](https://godotengine.org/license) (MIT licence). Fonts: Montserrat and Nunito Sans (SIL Open Font
License 1.1). Some sounds are free recordings (CC0). The explorers and bosses were made with Meshy. All names and licence
texts: [LICENSES.txt](https://github.com/anonymusdeveloper1/Pocket-Explorers/releases/latest/download/LICENSES.txt).

## Documentation
- [How to play](docs/1-HOW-TO-PLAY.md): controls, all challenges, the AI, and help when something fails
- [How it works inside](docs/2-HOW-IT-WORKS.md): network, puzzles, companion, sound, tests, builds
- [What was built](docs/3-WHAT-WAS-BUILT.md): history, decisions, test status, and what is still open
- [Guide for AI agents](AGENTS.md): what the game is about, the owner's rules, and how to work on it

## The tutorial
The game offers it at the first start, also after an update from a version without it: ten small lessons in about three minutes,
with the AI as the second explorer and without Wi-Fi. SKIP ends it at any time, and it can be played again from the settings. See `scripts/world/tutorial.gd` and
`scripts/ui/coach.gd`; `tools/tutorial_test.tscn` plays it with nothing but fingers on the screen.

## Play it on this PC
Start the game twice: create a room in one window and type the code in the other. Or press PLAY WITH AI
on the first screen. Keys: WASD move and climb, Space jump, E use/hold, F tool (hold to aim), N help, T companion menu,
Q ping, click things to point at them, Esc pause.

## The AI companion
The game always has two explorers. Without a friend, `scripts/world/companion.gd` plays the second
one on the device, offline. It knows the way through every puzzle and makes the moves in its own colour
unasked, then waits when the next step is the player's. It never makes the player's moves and leaves
every start button to them. Tapping a thing is an order that goes first, and "Wait here" stops it. A friend who joins mid-game takes over from it, and it can step in
when a friend leaves.

## How the LAN room works
The six-digit code contains the last byte of the host's address (`scripts/net/room_code.gd`).
The guest is on the same network, so it can work out the full address and contact the host
directly. No broadcast is used, because iOS only allows that with an entitlement Apple must
approve. Discovery is UDP 47720, play is ENet on UDP 47719. The host decides every puzzle result.

## Where things are
| Folder | What |
|---|---|
| `scripts/net` | room code, join, lobby, rejoin |
| `scripts/logic` | puzzle rules without visuals, a solver, and `bank.gd` with checked layouts |
| `scripts/puzzle` | reusable parts (lever, bridge, weight, gate, clue board, button) and the puzzle machines |
| `scripts/world` | voxel builder, terrain, props, camp, `level.gd` framework, one file per challenge |
| `scripts/bosses` | the boss at the end of every challenge, and what all of them share |
| `scripts/player` | movement, animation, network smoothing |
| `scripts/ui`, `scripts/main.gd` | screens, HUD, touch controls |
| `tools` | tests, character build (Blender), sound generator |

A new challenge extends `Trail` (three rooms with gates) and fills in `_build`, `puzzle_done`, `task` and `hint`, and gets a boss.
A climbing challenge extends `Ascent`, see [How it works inside](docs/2-HOW-IT-WORKS.md).

## The puzzles
| Challenge | Stage 1 | Stage 2 | Stage 3 | Boss |
|---|---|---|---|---|
| Creek Crossing | bridge latch, two scales | freight lift with a hidden order | ferry, raft maze between rocks | Mossback, a turtle |
| Switchworks | sort crates from split clues | shunt crates through two sidings | six linked dials | Switchclaw, a crab |
| Lighthouse Cove | two order locks | two mirror fields | four rounds of light code | Lanterna, an octopus |
| Floodworks | pour between tanks, twice | canals that rise and fall together | balance weights and shared water | Valvejaw, a crocodile |
| Skyrail | two broken tracks | parcels, clues and linked switches | twin carts on one set of controls | Captain Puff, a puffer fish |
| Glow Grove | light caps that flip their neighbours | loose stepping stones, worked out from numbers | two flower rings that share blossoms | Shroomshell, a snail |
| Crystal Mine | a golem that follows a command list | a hidden crystal picture from row and column numbers | sliding slabs around a gold one | Digmore, a mole |
| Star Observatory | constellations drawn in one line | planet discs on three stands | a star grid, each explorer seeing half | Ursa, a bear |
| Eagle Cliff | free climb, the friend helps from a balloon | wolves and a stone ram, then snowballs over turning planks | three higher cliffs with eagles | the storm eagle |
| Frozen Falls | climb on ice that melts again, under a shield | freeze and shatter lines into a picture | three higher walls | Tundro, a mammoth |
| Clockwork Tower | climb with a hook and turning wheels | slide brass weights | three higher walls | Ticktock, a beetle |
| Elder Tree | climb over leaves that open and close | sort nuts by arrow and shield | three higher walls | King Nutkin, a squirrel |
| Sleeping Giant | climb stones that light wakes | cut and stack a totem | three higher walls | Grum, a stone giant |

From Glow Grove on, challenges go from easy to hard: stage by stage, and round by round inside each stage.
In the last five, each explorer carries a different tool. Every boss is a trick for two in three rounds: nobody can
beat it alone, and it is never hurt. They live in `scripts/bosses`.

Boards with a letter on top can only be read by the explorer whose name begins with it. Layouts come from `Bank`: every seed in it was
solved and graded by `tools/make_bank.gd` (run it again after changing puzzle rules). The sliding slabs
come from `tools/make_slabs.js`, the climbing walls and tool puzzles from `tools/make_walls.js`, the cliffs of
Eagle Cliff from `tools/make_cliffs.gd`.

## Sound
`tools/make_audio.py` synthesises effects, ambience and tunes, and `tools/boss_audio.py` the voices of the bosses. Some are
free recordings, listed in `assets/audio/CREDITS.txt`. Files
named `x_1`, `x_2` are variations of `x`. `Sfx.place(world)` sets ambience, music and echo. Debug
builds print `NO SOUND name` for a missing one. Moving parts carry a `Hum`, which sounds while they move.

## Tests (Git Bash)
- `tools/playtest.sh creek:1 skyrail:2` : for each world and seed, two real processes join by code and finish it.
- `tools/skip_test.tscn` : a cheating bot runs, climbs and jumps everywhere and must never pass a closed gate.
- `tools/ai_test.sh creek:orange:7` : a bot plays you (as orange or coral) and does only its own part; the
  companion must do the rest unasked.
- `tools/touch_test.tscn` : finger touches. A tap points at things on both halves of the screen, a drag walks.
- `tools/takeover_test.sh` : a friend replaces the companion mid-game and leaves again.
- `tools/reach_test.tscn` : every button, lever, sign and weight can be walked to, on many layouts.
- `tools/camp_test.sh` : return to camp and start again.
- `tools/rejoin_test.sh` : drops the guest mid-level and rejoins with the same code.
- `py tools/away_test.py` : a phone is put away, or its app is closed and opened again; the other one waits, and both win.
- `tools/together_test.sh` : two phones pick a challenge together, with real taps.
- `tools/boss_lab.sh all grove` : everything about one boss fight; without arguments it lists what it can do.
- `tools/rejoin_wall_test.sh`, `tools/takeover_wall_test.sh` : the same while both hang on a climbing wall.
- `tools/solve_test.gd` : solves every climbing wall and tool puzzle, and tries each without one of the tools.
- `tools/hum_test.tscn`, `tools/check_audio.py` : sounds of moving parts, missing sounds, seams in loops.

## Builds
- Android: export preset "Android" to `build/PocketExplorers.apk` (debug signed).
- iOS: preset "iOS" writes an Xcode project to `build/ios`. Put your Apple Team ID in the preset,
  then open it on a Mac with Xcode to sign and install.
