# Plan: several chats at once

Written 2026-12-23.
Goal: one day in Texas that is really fun, with choices that matter, a twist and an ending.
That day is then the pattern for the other six and for every new city.

Each lane below is one chat, one branch and one pull request.
A cloud chat has its own machine; what the lanes share is the code, so the rules below are about files.

## Rules for every lane

1. Read `AGENTS.md`, `docs/HANDOFF.md`, this file, and then only what your lane names.
2. Only one lane at a time changes the shared files.
   They are `walk/main.gd`, `walk/border.gd`, `walk/world.gd`, `walk/stakes.gd`, `walk/waves.gd`, `walk/scenes.gd`, `walk/chat.gd`, `walk/stories.gd`, `walk/works.gd`, `walk/hud.gd` and `tools-src/border_test.sh`.
   The table says which lane that is.
3. Every other lane only adds new files.
   Build a part that works and is tested by itself, and do not connect it to the game yet.
   Run your test with `sh tools-src/border_test.sh part <name> <script>`.
4. Do not edit `README.md`, `docs/HANDOFF.md` or this file.
   Write `docs/lanes/<lane>.md` instead: what you built, what you checked, what you could not check, the assumptions you made, and the exact lines that connect it to the game.
5. Open a pull request and stop.
   The owner's PC session tests it with real keys on a graphics card and merges it.
6. Never update the public site.
   Never report a frame rate or how something sounds from the cloud: neither can be judged there.

## The order

| Step | Changes the shared files | Beside it, new files only | Owner's PC |
|---|---|---|---|
| 1. Now | `cars` | `balance`, `tech-design`, `stories-draft`, `save`, `week` | `voices`, then `speed` |
| 2. Cars are in | `speed`, then `connect` | `consequences`, `tech`, `first-minutes` | music to choose by ear |
| 3. The test day | `texas-day` | nothing, so that everybody looks at one thing | the owner and friends play it |
| 4. It is fun | `san-diego-cars`, then one city at a time | `feelings`, `presidents` | faces, if their license is settled |

Step 3 is a gate: when the day is not fun, fix it before step 4.

## Step 1: now

### cars (changes the shared files)

Pull request 25, branch `cars`.
Merge main in, find out why public trust falls to about 69 with cars against 84 without, and fix the cause and not just the number.
Add the car pack's maker to `walk/data/credits.json`, and finish the list in `docs/handoff/cars.md`.
Done when every check passes and the self-test passes ten times in a row.

### balance

Play many full weeks on Normal and Hard without drawing them, in different styles, starting from `walk/balance.gd`.
Write `docs/balance.md`: which styles win too easily, which cannot win, why, and the smallest changes that would fix it, with the numbers behind them.
Scripts go in `tools-src/balance/`.
Done when somebody else can run it again after the cars are in and compare.

### tech-design

Write `docs/tech-tree.md`: three branches, Eyes, People and Care, of five steps each, with the costs and either-or choices from the handoff.
Say for each step what it does, why to pick it, what it gives up and which files it touches.
Done when no branch is always the best one.

### stories-draft

Write `docs/new-stories.md`: 15 new odd stories in the shape of `walk/truth.gd`, each honest and untrue with the same first words, and 40 radio lines.
Nerves, looks and where someone comes from never hint at a lie.
Nothing is recorded until the owner has chosen the voices.

### save

New files `walk/save.gd` and `walk/save_test.gd`.
Turn a whole running `Border` into plain data and back: areas, agents, groups, papers, stories, stakes, news, waves, works, weather and every random generator.
Groups and agents point at each other, so keep who is who.
Give it a version number, and refuse an old or broken save with a clear reason instead of crashing.
In a browser it must survive closing the tab.
Done when a career saved on any evening and loaded again plays out exactly like the one that never stopped, over many seeds in both modes, and a save made without cars still loads when fields are added.

### week

New files `walk/week.gd`, `walk/data/week.json` and `walk/week_test.gd`.
Give each of the seven days one twist of its own, written as data: when it starts, what the player is told, what they can do, and what follows from each choice.
Ideas: a storm that closes a road, a reporter who stays all day, an agent who takes money, an order you may not agree with, a bus of children, a day when the computers are down, and the last day when everything you did comes back.
Each twist has at least two answers that a sensible person could defend, and none pays for arrests or for turning people back.
Also write four different endings that depend on how the week was run.
Texas on day one comes first and is the most finished.
Done when a test plays every twist with every answer, and each ending is reached by some way of playing.

## Step 2: when the cars are in

### speed (changes the shared files, owner's PC only)

Follow `docs/handoff/speed.md`, against main with the cars in it.
Done when the measured times show a gain on foot and no loss from above.

### connect (changes the shared files)

Connect `save` and `week` to the game with the lines from their reports, add their tests to `tools-src/border_test.sh`, and make the number changes the balance study recommends.
Run the study again with the cars in, and write down before and after.
Done when no careless style does as well as a careful one, and a closed tab can go on where it was.

### consequences

New files `walk/echoes.gd` and `walk/echoes_test.gd`.
Remember who the player let in, turned back, held or helped, and bring some of them back later: in the news, in a letter, at the gate again.
Good and bad both come back, a wrong call hurts somebody with a name, and it never says that a kind of person was the problem.
`truth.gd` already reports how a story turned out; build on that and do not say the same thing twice.

### tech

New files `walk/tech.gd` and `walk/tech_test.gd`, from `docs/tech-tree.md` once the owner has seen it.
Points come from safe waves, nobody collapsing, right decisions, and orders kept or openly refused.

### first-minutes

New files `walk/first.gd` and `walk/first_test.gd`.
Teach by doing, without a wall of text: one person, one paper, one decision, then the first story that does not add up.
It can be skipped, and it never comes back for someone who has played before.

## Step 3: the test day

### texas-day (changes the shared files)

Connect `consequences`, `tech` and `first-minutes`, and turn day one in Texas into a whole short game: a start, a wave, a twist, a hard choice, and an evening that shows what the choices did.
Done when the checks pass, the owner has played it, and three to five friends have played it without help.
Write down where each of them stopped, got lost or got bored; that list is the next work.

## Step 4: when that day is fun

- `san-diego-cars`: the plan at the end of `docs/handoff/cars.md`.
- `feelings`: for visitors and agents, in the style of The Sims.
- `presidents`: seven days each, drawn caricatures only, with everybody teased equally.
- Cities: New York, Canada, Alaska and Hawaii, one at a time.

## On the owner's PC beside all of this

### voices

The owner's verdict on 2026-12-23: the voices of the people you talk to are bad, and the ones before them were better.
Both were made with Kokoro.
What changed in between, by reading the code and not by ear:

| | Before | Now |
|---|---|---|
| Sound kept | 24 kHz, not compressed on the PC | 16 kHz at 20 kbit/s |
| Read as | a whole line | single sentences with a gap of 0.1 s |
| Speed | one per voice | faster when nervous or upset |
| Pitch | as recorded | shifted a little per person, and a lot for children |
| Accent | English voices | two Spanish voices that also read English |

1. Put the same few lines on one page to listen to: the old recordings, Kokoro again without those five changes, and one or two more expressive free voice makers.
   Chatterbox and Qwen3-TTS are the first to try; check each one's license at its source first.
2. The owner picks by ear, for each kind of person.
3. Only then record everything again, with the new stories in it, and keep the honest and the untrue version equally nervous.

Until then no lane records anything.
Voices are only in the main version and the PC copy, not on the public site.

### Merging

One pull request at a time: bring main in, run every check, play it with real keys, merge, and tell the other lanes that main has moved.
Merge the lanes that only add files whenever they are ready; they wait for nobody.

## To start a lane

Open a new cloud chat on this repository and paste one line:

`Read AGENTS.md and docs/PLAN.md, then do the lane "save". Keep to the rules for every lane.`
