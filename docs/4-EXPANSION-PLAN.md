# Expansion plan: online, and more than two players

Written on 30 December 2026, for the owner of the game. This is a plan. Nothing in it is built yet.

## Branches

| Branch | What it is for |
|---|---|
| `dev` | The main game. Expansion work never goes there |
| `expansion` | Collects everything that makes the game bigger |
| `testing` | Where new things are tried that are not in the real game yet |
| `exp/...` | One branch for each piece of work. Starts from `expansion`, goes to `testing` to be tried, and into `expansion` when the owner likes it |

- `expansion` starts from version 0.9.0 (`54dc305`). New work in `dev` is merged into `expansion` from time to time, so the two
  don't drift apart. 0.9.1 changes `net.gd`, so it has to be committed and merged **before** step 1 starts.
- Nothing of this goes into `dev` or `production` unless the owner says so.
- The work branches are called `exp/...` and not `expansion/...`, because Git can't have a branch and a folder of branches
  with the same name.

## Online

**Today** the code contains the address of the owner's phone in the Wi-Fi. That works only in the same Wi-Fi.

**The idea:** a small server on the internet passes the messages from one phone to the other. The owner's phone still decides
everything, as now. The server knows nothing about puzzles, it is only a postman.

- Same six digits, no new button: the friend's phone looks in the Wi-Fi first and then on the internet.
- Wi-Fi play stays as it is, without internet and without a server.
- Only with a friend who has the code. No strangers, no chat, no account. That keeps it safe for children and the privacy text short.
- A lost friend is waited for as now.

**In the code:** all 52 remote calls of the game run through Godot's multiplayer interface. With a line of our own
(`MultiplayerPeerExtension`) underneath, they stay as they are. What has to change is `scripts/net/net.gd`, where about ten lines use ENet,
the present kind of line, directly, and where the friend is found by address.

### Which server

| | Cloudflare (recommended to begin with) | A small server of our own |
|---|---|---|
| Price | 0 at first, then from 5 dollars a month | from 3.81 euros a month plus VAT (OVH) |
| When a limit is reached | Free plan: online pauses until the next day. No bill | Doesn't matter at this size |
| Upkeep | None | Somebody has to keep it updated and running |
| Lag | Can hitch for a moment on a bad mobile connection (it uses WebSocket) | Smoother there (it can use UDP) |

Step 1 measures the lag. If it is not good enough, we take the small server. The game's side stays almost the same.

### Costs

| What | Cost | When |
|---|---|---|
| Building and testing on this PC | 0 | steps 1 and 2 |
| Online, a few friends | 0 | up to about 7 to 14 hours of play by one pair per day, all pairs together |
| Online, more people | about 8 dollars a month | for 1,000 hours of play by pairs per month |
| Google Play | 25 dollars, once | only to publish there |
| Apple | 99 dollars a year, and a Mac | only for iPhones |
| Two new explorers | Meshy credits | only for step 5 |

The hours are calculated, not measured: 40 to 80 messages a second for each pair, because each phone sends its position 20 times a second and
animals, rafts and bosses come on top. Cloudflare counts 20 messages as one request. Free are 100,000 requests a day. The paid plan
includes 1 million requests a month, then takes 0.15 dollars per million, and 12.50 dollars per million GB-seconds after the first 400,000.

Google also asks new personal accounts for a test with 12 people over 14 days before a game may be published.

Prices were read on 30 December 2026:
[Cloudflare](https://developers.cloudflare.com/durable-objects/platform/pricing/),
[OVH](https://www.ovhcloud.com/en-ie/vps/),
[Google fee](https://support.google.com/googleplay/android-developer/answer/6112435),
[Google test rule](https://support.google.com/googleplay/android-developer/answer/14151465),
[Apple](https://developer.apple.com/programs/).
Hetzner, often the cheapest, showed all the small servers that were checked as unavailable on that day.

## More than two players

All 32 puzzle types, 2,541 layouts and 13 bosses are made for exactly two. About 270 places in 46 files count on Rusty and Coral.
So there are three ways:

| Way | Players | Work | Opinion |
|---|---|---|---|
| **Two teams** | 4 | Medium | **First.** Two pairs play the same challenge at the same time, each in its own copy. Each pair sees how far the other is, and who gets there first. All 13 challenges work at once, and every puzzle still needs two |
| **One new challenge for 3 or 4** | 3 to 4 | Large | **After that, as a trial.** New puzzles, two new explorers, a new camera and new test bots |
| Rebuild all 13 for 3 or 4 | 3 to 4 | Very large | Not recommended |

With two teams nobody hurts or hinders the other pair. An empty place is taken by the AI, as now.

## New explorers

The owner chose to begin with two new characters, like in the Mario games: everybody picks whom they like. In the 13 challenges for two they
are only another look, because a higher jump would open shortcuts. In challenges for more players each can do one thing the others can't.

Four designs to choose two from, two strong and two small. [All of them beside Rusty (then called Orange) and Coral](concepts/lineup.jpg), and from all sides:
[Sky](concepts/sheet_sky.jpg), [Cobalt](concepts/sheet_cobalt.jpg), [Violet](concepts/sheet_violet.jpg), [Lime](concepts/sheet_lime.jpg).
`tools/concepts/explorers.py` makes the figures and pictures. `concepts/clean` has the pictures without words, for Meshy, which estimates
30 credits for a model with its colours. Making it move comes on top.

**The owner picked Cobalt and Violet.** Both are made, move, and can be picked in the camp (30 December 2026, 100 Meshy credits). The
owner also gave Orange a new name: **Rusty**. The first test version for phones is 0.10.0-test1, an app of its own beside the real game.
After trying it the owner asked for a clearer camp: everybody has a place of their own and picks from all four (`exp/camp-places`).
For four phones, two more places come beside them.

**The first challenge for four is there: Rainbow Ruins** (31 December 2026, branch `exp/four-explorers`). Always all four explorers, each with
one thing that only they can do, and the AI plays whoever is missing. So it can be tried with one or two people before the room holds four.

![The floor of lamps: each switches them in their own way](images/ruins_lamps.jpg)

**Up to four phones in one room** (31 December 2026, branch `exp/lobby-four`), the way the owner wanted it: a room begins with two places,
2/2. When the third one comes in, the camera moves back and two more places come up. With three or four people the book shows only the
challenges for four. An AI can be the third one too, so Rainbow Ruins can still be played alone.

![The camp with four places](images/camp_four.jpg)

**Lily Lagoon, the second challenge for four** (31 December 2026, branch `exp/lily-lagoon`). The owner asked for more puzzles for four, a new
mechanic and new animals. New: **sitting down and riding together**. Four steer one giant frog, a leaf has to be level with everybody's
weight on it, and a pike moves after every move. Frog and pike were made in Meshy (87 credits with all tries).

![All four on the giant frog](images/lagoon.jpg)

**Midnight Meadow, the third challenge for four** (31 December 2026, branch `exp/night-puzzles`). The owner asked for more puzzles, and at night
too, only for four. New: lanterns that light the floor in four different ways, a wall for shadows, **climbing onto a friend's shoulders**, and
bridges of light that carry everybody but the one who makes them. Everything in it is built in code, so it cost no Meshy credits.

![Everybody's lantern lights the garden in its own way](images/meadow.jpg)

The owner likes it and asked for a new puzzle.

**Penguin Pass, the fourth challenge for four** (31 December 2026, branch `exp/penguin-pass`). One new idea in three stages: a baby penguin is
**thrown from friend to friend** until it is home. Everybody throws as far as they always count, 1 to 4. Built in code, no Meshy credits.

![Rusty has thrown the baby penguin, Violet waits for it](images/penguins.jpg)

On 31 December 2026 Lily Lagoon, Midnight Meadow and Penguin Pass went into the test version 0.10.0-test5. The owner asked for another one.

**Season Shore, the fifth challenge for four** (31 December 2026, branch `exp/season-shore`). Each of the four brings **one season** with a bell, and the whole
land changes with it. Every path over the lake is there in one season only, so it matters who rings, who goes ahead and who stays
behind. Built in code, no Meshy credits.

![Cobalt has rung the bell, and winter runs over the lake](images/seasons.jpg)

On 31 December 2026 Season Shore went into the test version 0.10.0-test6.

Next: the owner tries all five. If they are fun: a boss for four, perhaps ridden on the frog.

For somebody who can't tell red from green, Lime has the colour of Rusty, and Cobalt that of Violet. The shapes stay different. So a puzzle
for more players must never go by colour alone.

## The steps

This order is from before the owner chose the characters. They come first now, then the first challenge for more than two, on the same Wi-Fi.

| | Branch | Result | Needs from the owner |
|---|---|---|---|
| 1 | `exp/online-line` | Two games on this PC play through the postman, also with a bad connection. Messages and lag are measured | 0.9.1 finished in `dev` |
| 2 | `exp/online-menu` | One code for Wi-Fi and internet, pictures, what happens when it breaks, a switch in the settings, a privacy text | A look at the pictures |
| 3 | `exp/online-live` | The server is on the internet. Two real phones, one of them on mobile data | A Cloudflare account, made by the owner |
| 4 | `exp/two-teams` | Four players in two pairs | Race, or only seeing each other? |
| 5 | `exp/four-explorers` | One new challenge for 3 or 4 | Drawings or names for the new explorers, Meshy credits |

Each step is tested, shown, and merged into `expansion` before the next one starts.

## Rules of the game that would change

Both need a yes from the owner:

1. "No server, no internet" becomes: **Wi-Fi play needs no internet. Online is an extra.**
2. "Always two explorers" stays for steps 1 to 4. Only step 5 makes an exception: in its challenge there are always four, never fewer. **The
   owner asked for this on 31 December 2026.**

## Not known yet

- How it feels over mobile data. Only two real phones can show that.
- How many messages a pair really sends.
- Whether playing without hearing each other is fun. In one room you talk; online, two friends need a phone call beside it. Voice in
  the game would be a step of its own.
