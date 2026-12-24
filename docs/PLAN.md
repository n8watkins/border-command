# Plan: several chats at once

Written 2026-12-23, after the change of direction in `docs/DESIGN.md`. Read that first.
Goal: **the first shift in San Diego, played from getting hired to going to bed.**
When that is fun it is the pattern for the other six shifts.

Each lane is one chat, one branch and one pull request.
What the lanes share is the code, so the rules below are about files.

## Rules for every lane

1. Read `AGENTS.md`, `docs/DESIGN.md`, this file, and then only what your lane names.
2. Only one lane at a time changes files that exist already.
   The table says which lane that is.
3. Every other lane only adds new files.
   Build a part that works and is tested by itself, and do not connect it to the game yet.
   Run your test with `sh tools-src/border_test.sh part <name> <script>`.
4. Do not edit `README.md`, `docs/HANDOFF.md`, `docs/DESIGN.md` or this file.
   Write `docs/lanes/<lane>.md`: what you built, what you checked, what you could not check, your assumptions, and the exact lines that connect it to the game.
5. Open a pull request and stop.
   The owner's PC session tests it with real keys on a graphics card and merges it.
6. Never update the public site.
   Never report a frame rate or how something sounds from the cloud: neither can be judged there.
7. Lanes talk to each other through plain data only: a part gets a dictionary and gives one back, with the names used below.

## The order

| Step | Changes existing files | Beside it, new files only | Owner's PC |
|---|---|---|---|
| 1. Now | `cars` | `shift`, `people`, `record`, `protest`, `night`, `situations` | `voices` |
| 2. Cars are in | `one-place` | `home`, `report` | look at the parts, one by one |
| 3. The first shift | `first-shift` | nothing | the owner and friends play it |
| 4. It is fun | `san-diego-cars`, then shifts 2 to 7 | `save`, music, presidents on the news | speed |

Step 3 is a gate: when the shift is not fun, fix it before step 4.

## Step 1: now

### cars (changes existing files)

Pull request 25, branch `cars`.
Stop looking for the reason why public trust falls: that number belongs to the old game and goes away.
Merge main in, make sure that people in cars, handcuffs for a driver and driving the patrol car work, add the car pack's maker to `walk/data/credits.json`, and get every check to pass.
When a check only fails because of the balance of trust, write down which one and why instead of tuning numbers.
Done when it can be merged; new pictures and frame times are made on the owner's PC.

### shift

New files `walk/shift.gd`, `walk/data/shifts.json` and `walk/shift_test.gd`.
The director of one shift: the clock, the briefing, radio calls that expire when nobody takes them, the big moment, and the end.
It looks at how busy and how tense it is, both 0 to 1, brings in a situation when it is too quiet and holds back when it is too much.
A situation is a dictionary: `id`, `where`, `when`, `who`, `see`, `truth`, `answers`, `later`.
Write the first shift, "The new guy", as data.
Done when a thousand shifts with random answers all come to an end, none is empty, and none is overloaded.

### people

New files `walk/minds.gd` and `walk/minds_test.gd`.
What goes on in everybody: thirst, rest, fear, hurry and patience, a reason to be here, who they care about, and what they remember about you.
People affect the ones near them, and what one person saw can reach another.
Each step gives back what they would like to do now: wait, complain, push in, film, help, ask you, walk off.
Where somebody comes from and how they look never changes any of it.
Done when a slow line in the heat gets restless by itself, a calm word and water settle it, and 80 people cost under one millisecond a step on one core.

### record

New files `walk/record.gd` and `walk/record_test.gd`.
The five marks of trouble, money, rest, and how each group sees you, from the design.
Something only counts when it was seen, filmed, reported or admitted; so every deed goes in with who saw it.
It includes the taser rule for children word by word: a moment, held, the trigger that does nothing, again, and a third time.
Done when every row of that table is a test, and no deed ever earns money for an arrest or for turning somebody back.

### protest

New files `walk/crowd.gd` and `walk/crowd_test.gd`.
Two groups of protesters across a road, 10 to 40 people: they chant, tire, move closer, get angry and calm down, by what happens in front of them.
Most never do anything wrong.
Sometimes a bottle flies or two people start a fight, and somebody always knows who it was: give back who did it, who saw it, and who only stood there.
Grabbing the wrong one makes it worse; talking to the right one can end it.
Both sides are drawn with the same fairness and the same jokes.
Done when it stays peaceful most of the time by itself, and every fight has one true answer that can be found out.

### night

New files `walk/night.gd`, `walk/night_scene.gd`, `walk/night.tscn` and `walk/night_test.gd`.
The night game as a scene of its own that starts without the rest: a drone seen from above in night vision, warm shapes, battery, fog and wind, and Biscuit with Ortiz on the ground.
The player looks, decides what a shape is, and sends help, the dog, an agent, or nobody.
The dog tracks, finds, sits down and waits; he never attacks.
Use simple shapes that can be replaced later.
Done when a night can be played from start to end with the keys, and the test plays a hundred of them.

### situations

Write `docs/situations.md`: thirty situations for San Diego, in the shape that `shift` uses, from the list in the design and new ones.
Use the fitting ones of the 15 stories in pull request 32.
Each needs at least two answers that can be defended, a reason for doing nothing, and what comes back later.
Also write the opening, "getting hired", in under two minutes, and the seven briefings by Chief Vega.
Nothing is recorded until the owner has chosen the voices.

## Step 2: when the cars are in

### one-place (changes existing files)

Run one place instead of three, start on the ground in San Diego as an agent, and take the map of the country, the funds, hiring and Washington's money out of the way.
Take the old game out in its own commits, so that it can be found again; the last version of it is main at `c605a44`.
Change `walk/force.gd` and `walk/kit.gd` so that the taser can be pointed at a child and never fires at one.
Done when the checks that still make sense pass, and the others are gone with a line saying why.

### home

New files for the apartment, the phone, the truck in front of it and the bills: a small place to walk around in.

### report

New files for the report at the end of a shift: choose the sentences, compare them with what the camera saw, and give the difference to `record`.

## Step 3: the first shift

### first-shift (changes existing files)

Connect everything into "The new guy": hired, a vest that does not fit, the briefing, the mangoes, one situation from the director, the protest that turns into a fight, the report, and home.
Done when the checks pass, the owner has played it, and three to five friends have played it without help.
Write down where each of them stopped, got lost or got bored; that list is the next work.

## On the owner's PC beside all of this

### voices

The owner listened to five versions of nine people on 2026-12-24.
**Qwen3-TTS (Apache 2.0) is the voice maker of this game**, and Chatterbox (MIT) is the second choice.
Kokoro is only used until everything is recorded again, and Piper never.

| Who | Voices the owner kept |
|---|---|
| Eddie, a mother, an older man, the reporter | 1 |
| A young man, Ortiz | 2 |
| A worker, a child, a protester | 1 and 2, for different people |

They heard two new lines in each of these voices on the same day and kept them, so copying a clip works.

The kept clips are in `tools-src/cast/`, with the line they say and the description they were made from in `cast.json`.
They are made-up voices and copy nobody real.

1. Each voice is made once from its description, and every other line copies that clip, so that a person always sounds like the same person.
   The owner listens to a few copied lines before anything is recorded in bulk.
2. Record whole lines and never glue single sentences together, keep 24 kHz, and do not change pitch or speed.
3. Record the first shift first; the old game's sentences are not recorded again unless the new game says them.
4. The honest and the untrue version of a story are read the same way.

### Merging

One pull request at a time: bring main in, run every check, play it with real keys where there is something to play, merge, and tell the other lanes that main has moved.
Lanes that only add files wait for nobody.

## To start a lane

Open a new cloud chat on this repository and paste one line:

`Read AGENTS.md, docs/DESIGN.md and docs/PLAN.md, then do the lane "shift". Keep to the rules for every lane.`
