# What was built

The story of Pocket Explorers up to version 0.6.1 (24 December 2026): what exists, why it is the way it
is, how well it is tested, and what is still open.

## At a glance

| | |
|---|---|
| Challenges | 13, each with 3 stages |
| Puzzle types with checked layouts | 32, with 2,422 layouts |
| Tools | 6: hammer, bow, shield, frost staff, grapple hook, sun blade |
| Explorers | 2, with 28 animations each |
| Sounds | 129 sounds in 251 files, most made in code, some free recordings |
| Players | 2 phones over Wi-Fi, or 1 player with the AI companion |
| Builds | Android test build; Xcode project for iOS |

## How it grew

1. **0.1: first playable.** From your two concept PDFs: home screen, room code, 3D camp lobby, settings,
   pause, results, and Creek Crossing. Orange and Coral made in Meshy from your art. You finished it on
   the Galaxy S24 and the PC in 4 minutes 29.
2. **0.2: harder, and five worlds.** You asked for real logic and 10 to 15 minutes per challenge. Creek
   Crossing was reworked, and Switchworks, Lighthouse Cove, Floodworks and Skyrail were added, with signs
   only one explorer can read, the notebook and hints.
3. **0.3: the AI companion.** You didn't want a one-player mode or a launcher, but a local AI for when no
   friend is around. A friend can take over from it at any time.
4. **0.4: three more worlds and new sound.** Glow Grove, Crystal Mine and Star Observatory each go from
   easy to hard. All sounds were made new, with a different background for every world.
5. **0.5: tools, climbing and better sounds.** You asked for better walking and machine sounds, and for about five
   puzzles in which both explorers get a weapon and help each other climb. Eagle Cliff, Frozen Falls, Clockwork
   Tower, Elder Tree and Sleeping Giant came in, each with two different tools. Steps now follow the feet and
   the ground, and moving parts sound for as long as they move.
6. **0.5.1: an AI that plays its part, and taps that work.** You didn't want to tell the AI every move. Now it knows
   what to do, does its own part and waits for you. You also found that the stick jumped to your finger, so
   nothing on the left half of the screen could be tapped. A touch there now only becomes the stick when you drag.
7. **0.6: polish, with Eagle Cliff as the first example.** You found that climbing didn't feel natural, that the bow
   needed a close camera and an aiming point, that animals should be more than decoration, that the menu pictures
   were small and cut off, and that things went through each other. Eagle Cliff now has free climbing with the
   friend in a balloon, tools aimed by eye, wolves, a stone ram, eagles and hearts. All 13 challenges got solid
   decorations, a camera that stays out of walls, and new pictures in a new menu. A boss, the storm eagle, waits on
   the summit, and steps, animals and hits got recorded sounds.

## Decisions worth remembering

| Decision | Why |
|---|---|
| Godot | It runs on Android and iOS, and playing over Wi-Fi works in both with the same code |
| The room code contains the host's address | iPhones may not send broadcasts without special permission from Apple |
| The host decides puzzle results | Both phones always show the same state |
| Only the two explorers come from Meshy | Blocks built in code are crisper, lighter for phones, and cost no credits |
| Rules and visuals are separate | A solver can check each layout, and the AI and the bots understand every puzzle |
| The tools never hurt a friend | You asked for weapons with which the two help each other. Animals run away when they are beaten |
| One climbs, one helps from afar, then you swap | You wanted to see each other from another side. The balloon makes that possible at any height |
| Climbing is free, but the rock decides | You didn't like the steps from block to block. Rough and smooth rock keep the puzzle solvable and checkable |
| No climbing alone | Each layout was tried without Orange's tool and without Coral's, and must then be impossible |
| The AI plays its own part and waits | You asked for it. Until 0.5.0 it only followed orders. It still never makes your moves, so a puzzle is never solved without you |

## How well it is tested

**Checked by programs, on this PC:**
- Two separate game processes joined by code and finished all thirteen worlds: the first eight on several layouts,
  the five climbing worlds on one or two. For 0.5.1 this was repeated in five worlds.
- A bot that does only its own part finished all thirteen worlds with the AI, as Orange and as Coral, without giving
  one order. So did a clumsy bot that often makes wrong moves, in at least one role per world.
- With a player who does nothing, the AI opened no gate in any world.
- Taps and drags work on both halves of the screen, right- and left-handed. The same test fails with the old code.
- A cheating bot that runs and jumps everywhere got past no closed gate. With the barriers switched off
  it did get past some, so the test really can catch it. In the climbing worlds it also cheats with the tools
  and climbs alone.
- All 847 new layouts were solved again in the game's own rules, and none works without both tools.
- Moving parts sound while they move and are silent before and after.
- Every button, lever and sign that can be walked to was in reach on all layouts tried.
- Rejoining, taking over from the AI and going back to camp work, also while both hang on a wall.

**Tried by people:** you, on the PC, and version 0.1 on the Galaxy S24 (120 frames per second in the camp;
no levels were measured).

**Bugs these tests caught** include a puzzle that couldn't be finished because buttons stood behind a wall,
respawning higher after every fall, rejoining that never worked while the game was paused, and quick taps
that got lost. In 0.5 they caught ten frost pictures that Coral could solve alone, a gap at the end of the
last room, and an AI that knocked a peg out when it should have climbed onto it. In 0.5.1 they caught the AI and
the player waiting for each other because each had a different solution in mind.

## Still open

| What | Note |
|---|---|
| **Never run on an iPhone** | Needs a Mac with Xcode and an Apple Team ID |
| **Newer versions never run on a phone** | The S24 still has an old one. That includes the gear button, climbing by thumb and the new tapping. Frame rate inside levels, touch controls and the AI on a phone are untested |
| **Memory** | Version 0.1 used about 1 GB on the S24. That may be too much for cheaper phones |
| **Difficulty and length** | The times shown in the game are estimates. Only real players can tell |
| **Sound** | Checked for loudness, gaps and seams, but never listened to by the one who made it |
| **Four climbing worlds still have the old climbing** | Frozen Falls, Clockwork Tower, Elder Tree and Sleeping Giant follow when you like Eagle Cliff |
| **Bosses and animals elsewhere** | Planned for the challenges that exist. The storm eagle is built of voxels in code; you wanted Meshy for the bosses |
| **The climbing worlds** | Only bots have finished them. Nobody knows yet if they are fun, too hard, or too long |
| **The AI's pace** | It pauses about a second before a move and stays at most three moves ahead. Only playing shows if that feels right, and if it leaves you enough to work out |
| **Older worlds** | The first five weren't rebuilt to go from easy to hard |
| **Store release** | Needs your own signing key, store pages, a privacy text and a decision about free and paid challenges. Check the current rules for local network access on new Android versions first |

## Leftovers and accounts

- **Meshy:** 64 of the 125 command-line credits were used, 61 were left. The roughly 800 credits on the
  website weren't touched.
- **Fonts:** Montserrat and Nunito Sans, copied from your Junction Jam project. Both are open fonts, but keep
  their licence texts with the game when you publish it.
- **Your concept art:** the logo, wooden signs and some icons are cut from your menu PDF, and five of the
  challenge pictures come from your design PDF.

## What comes next

Play the new Eagle Cliff, as Orange and as Coral, and tell what feels right and what doesn't. Then the other
climbing worlds, the animals and the bosses follow the same way.
