# Pocket Explorers: guide for AI agents

Read this first. It tells you what the game is, what its owner wants, and how to work on it safely.

## What the game is about

Pocket Explorers is a co-op puzzle adventure for **two players on two phones**. Two small voxel
explorers, **Rusty** and **Coral**, travel through miniature worlds. Every puzzle needs both of them:
one sees what the other can't, one holds what the other needs open. The fun is in talking to each
other and working it out together.

- Android and iOS, landscape, over the same Wi-Fi. No account, no server, no internet.
- Without a friend, a local AI companion plays the second explorer.
- One challenge is one world with three stages. Sessions are short and stand alone: no story, no
  levels to grind, no currency.
- The look is chunky voxel: bright, friendly, readable.

## Rules from the owner

These come from the person who owns the game. Don't bend them without asking.

1. **Always two explorers.** No one-player mode. No puzzle may be solvable by one explorer alone.
2. **The AI plays its own part by itself.** It knows the way, makes the moves in its colour without being
   told, and waits when it is the player's turn. It never makes the player's moves and never presses a
   start button (ROLL, RUN, CHECK).
3. **Real logic.** The rule is visible, a wrong try shows what is wrong, and nobody has to guess.
4. **From easy to hard inside each challenge**, stage by stage. Never label a whole challenge easy or hard.
5. **No shortcuts.** Jumping or climbing around a puzzle must not work.
6. **Voxel style everywhere.** Props are built in code. AI models only for things like characters.
7. **No launcher files.** To let the owner test, open two game windows side by side, the second one muted.
8. **Unicast only.** Never use UDP broadcast or multicast: iPhones would need a special permission from Apple.
9. **Weapons are for helping and for wild animals.** Explorers use them on the world, to help each other and to
   drive animals and bosses away, never to hurt each other. New fights go into the challenges there are.
10. **Nothing goes through anything**, neither explorers nor the camera. Check with `tools/through_test.tscn`.

The owner is not deep into the code. Answer briefly and in simple words, show pictures, and say openly
what is untested.

## Where to look

| You want to | Read |
|---|---|
| know the game from the player's side | `docs/1-HOW-TO-PLAY.md` |
| change code | `docs/2-HOW-IT-WORKS.md` |
| know why things are as they are, and what is open | `docs/3-WHAT-WAS-BUILT.md` |
| make the game bigger: online, more than two players | `docs/4-EXPANSION-PLAN.md` |
| add a challenge | `scripts/world/trail.gd`, then `scripts/world/grove.gd` as an example |
| change free climbing, aiming or fights | `scripts/world/cliff.gd`, `scripts/puzzle/free_wall.gd`, `scripts/logic/cling.gd`, `scripts/world/creature.gd` |
| let explorers sit or ride | `scripts/puzzle/seat.gd`, `scripts/puzzle/saddle.gd`, `scripts/puzzle/frog_pond.gd` |
| add a puzzle or a challenge for four | `scripts/world/team.gd`, `scripts/world/ruins.gd`, `scripts/logic/team.gd`, `scripts/puzzle/team_machines.gd`, `scripts/world/team_mate.gd`; `scripts/puzzle/grid_field.gd` for a floor of cells, `scripts/puzzle/spot_field.gd` where one only has to stand, `scripts/puzzle/toss_field.gd` where one throws, `scripts/puzzle/year_field.gd` for islands and paths that come and go, `scripts/puzzle/seat.gd` where one sits or is carried |
| add a climbing challenge or a tool | `scripts/world/ascent.gd`, `scripts/world/cliff.gd`, `scripts/puzzle/crag.gd`, `scripts/player/gear.gd` |
| add a puzzle type | `scripts/logic/logic.gd`, `scripts/puzzle/machine.gd`, `scripts/puzzle/machines2.gd` |
| change the AI companion | `scripts/world/companion.gd` |
| change what is only for fun (high five, animals to pet) | `scripts/puzzle/high_five.gd`, `scripts/puzzle/pal.gd`, `toy` in `scripts/world/level.gd` |
| change networking | `scripts/net/net.gd`, `scripts/net/room_code.gd` |
| change what happens when a friend is lost, or the app is closed | `scripts/net/saved_game.gd`, `restore` in `scripts/world/level.gd`, `_wait_window` in `scripts/main.gd` |
| change how two pick a challenge | `scripts/ui/challenge_book.gd`, `scripts/ui/book_side.gd` |
| change sounds | `tools/make_audio.py`, `scripts/fx/sfx.gd` |

## Working on it

Godot 4.7.2, GDScript only. The commands are for Git Bash, started in the project folder:

```bash
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
"$G" --headless --path . --import          # once after adding a script with a new class_name
tools/playtest.sh creek:1 mine:4           # two game processes join by code and finish these worlds
tools/ai_test.sh grove:orange:7            # the same with the AI companion; you are Rusty
```

All tests and both exports are described in `docs/2-HOW-IT-WORKS.md`.

**A new puzzle or challenge is finished when**

- its rules are a `Logic` class with a solver, and its layouts come from `scripts/logic/bank.gd` or `walls.gd`;
- the test bot (`autoplay.gd`) and the companion can both play it, as Rusty and as Coral;
- the play, AI, skip and reach tests pass on several layouts;
- you have looked at screenshots of every stage yourself;
- it has a picture in the challenge book and a line in `Sfx.WORLDS`;
- the documents are up to date.

## Traps

- **Not everything has two explorers.** In a challenge for four (`Team`) there are four parts, named like the figures, and `level.ai` is empty.
  Use `crew()`, `others(who)`, `part_of(peer)` and `robots()` and never the pair "orange" and "coral" in code that all worlds share.
- **A room has two places or four** (`Net.size()`), and up to three friends. Ask `Net.is_ai(peer)` instead of comparing with `Net.AI`.
- **Seeds go stale.** After changing how a `Logic` class makes its layout, build its part of the bank again.
- **Climbing rules exist twice**, in `tools/make_walls.js` and in `scripts/logic`. Change both, then run
  `tools/solve_test.gd`.
- **Every move needs an owner.** `Logic.who` returns "" only for start buttons. The companion makes every move
  that is its own, so a move without an owner is one it will never make.
- **Both phones must build the same level.** Use the level's own `rng`, never global random numbers, for
  anything that matters to the puzzle.
- **What a puzzle has to remember belongs into the `state` of its part.** Only that comes back when a phone has closed the app.
- **Part and name.** In the code the two parts are "orange" and "coral", also in every sentence. Players read "Rusty" for the first: `Cast`
  (`scripts/player/cast.gd`) puts the names in. So write "Orange" in a new sentence, and never show a name without `Cast.tell` or `Cast.name_of`.
- **Raise `Net.VERSION`** when old and new versions could no longer play together.
- **The host's copy of the guest is late.** Decide with the position sent along with the action.
- **A test needs proof that it can fail.** The reach test once reported "0 out of reach" because it walked
  through closed gates.
- **Ports:** give parallel tests their own with `BASE=<port>`. Windows blocks some around 62600 to 63400.
- **Bots know the answers.** They prove a level can be finished, not that it is fun or how long it takes.
- **Git:** work goes to the branch `dev`, finished versions to `production`. The repo on GitHub is public: never add
  keys, passwords or private data. Push only when the owner asks.
- **Expansion work never goes to `dev` or `production`.** Each piece gets its own branch `exp/...` from `expansion`. To be tried out it
  goes into `testing`, where new things live that are not in the real game yet. What the owner likes goes into `expansion`. Nothing of
  this goes into `dev` or `production` unless the owner says so.
- **Other work may be running.** Only close game windows and Godot processes you started yourself.
- **Ask first** before installing on the owner's phone, spending Meshy credits, downloading assets or
  publishing anything.
