# Handoff: start here

**The direction changed on 2026-12-23: read `docs/DESIGN.md` and `docs/PLAN.md` first.**
The order of work and the wish list below belong to the earlier idea; how to work, what was decided about people, and what works only on the owner's PC still hold.

Written 2026-12-23 for someone, person or agent, who knows nothing about the earlier work.
Update this file when a branch lands or a plan changes.

## Read, in this order

1. This file.
2. `AGENTS.md`: how to set up and check, and the rules of the project.
3. `README.md`: the game, every source file and every script.
4. The report of the lane you work on: `docs/handoff/voices.md`, `docs/handoff/cars.md` or `docs/handoff/speed.md`.
5. `docs/DEPENDENCIES.md`: what the project uses, and what only works on the owner's PC.

## Check first

1. `gh pr list`: is pull request 25 still open, and what has landed on main since the voices (pull request 28)?
2. Are the branches `cars` and `speed2` at the commits named in their reports, or further?
3. The helpers that wrote the reports are gone; nobody else works on these branches.

## Where things stand

| What | State |
|---|---|
| Main | The start screen with credits, Normal and Hard, groups that arrive in waves, talking to each person with voices and stories that may not add up, handcuffs, pepper spray, taser, sounds that follow the ground and the place |
| <https://bordercommand.n8builds.dev> | The same without voices, stories and credits: it still has main of `d540d99` |
| Cars in Texas, pull request 25 (draft), `cars` | Not ready: public trust falls too far |
| Browser speed, `speed2`, no pull request yet | Written, not proven: no valid times before and after |

## The work, in order

1. **Cars in Texas.**
   Merge main in (voices and credits both touch the same files), add the car pack to `walk/data/credits.json`, settle public trust, then finish the list in `docs/handoff/cars.md`.
   Done when the self-test passes ten times in a row, the real-key runs with cars pass, new pictures look right, and it is merged.
2. **Browser speed**, on the owner's PC only.
   Follow `docs/handoff/speed.md`.
   Done when the times show a gain on foot and no loss from above, against main of that day at the normal frame limit.
3. **Cars in San Diego**, after Texas; the plan is at the end of `docs/handoff/cars.md`.

The first two both change `walk/main.gd`: merge one at a time and bring main into the other after it.

The voices landed on 2026-12-23 after 735 rule checks, the self-test, real keys through every control, and one lie and one honest mistake played to the end.
Still open from them: nobody has listened to all the voices, and balance on Hard was not measured.

## Wanted after that, in the planned order

1. Feelings for visitors and agents, in the style of The Sims.
2. Cities as progression: Texas, San Diego and Miami first, then New York, Canada, Alaska and Hawaii one at a time, while the earlier ones keep running.
3. A tech tree in three branches, Eyes, People and Care, of five steps each, costing 4, 6, 8, 10 and 12 points, with an either-or at steps 3 and 5.
   Points come from safe waves, nobody collapsing, right decisions, and orders kept or openly refused.
4. More buildings: guide post $20k, agent post $35k, shade $15k, care tent $45k, rescue post $50k.
5. Presidents, seven days each: Bush, Obama, Trump, Biden, Trump, whose policies change prices, waves and what is open.
   Drawn caricatures only, never realistic, with invented voices, and everybody teased equally.
   Drawings and voice samples exist outside this repository; ask the owner's PC session for them.
6. Saving every evening, and jobs on the ground: man a tower, repair, fly a drone.

## Decided by the owner

- Browser first, constant 60 frames per second, in Godot, with free assets only.
- An easy start, with a hard mode.
- Most people drive up in Texas and San Diego; families on foot come through the desert or along the coast.
- The player, agents and visitors can all drive.
- Any adult can be tased; children can only be talked to.
- People stop when they are talked to, and parents and children can be spoken to one by one.
- Make the taste calls yourself and keep a list of them.
  Ask only about what cannot be undone, costs money, or goes against something on this list.

## Known weak spots

- Normal forgives calling every paper fine, cameras alone do as well as a sensible mix, and spending everything is barely punished.
- Nobody has played seven days by hand.
- The sounds of steps and places were measured, not listened to.
- Tried only in Chrome on Windows, not in Safari or Firefox.

## On the owner's PC

- Heavy jobs run one at a time, at low priority: `nice -n 19 taskset -c 8-13 flock /tmp/border-heavy.lock <command>`.
- Browser runs on the graphics card go through `gpu-run`, one at a time, with the same lock in front.
- The playable copy is `python3 tools-src/web_serve.py` in the main checkout, at `http://localhost:8060/`; copy a tested `build/web` there.
- The public site: `python3 -I tools-src/online.py`, a key test on `build/online`, `wrangler deploy`, and a key test on the site itself.
- The scripts in `docs/handoff/scripts/` were made there and have paths of that PC in them; read them as recipes.
- Notes that are not public are in `~/ops/handoffs/border-command/`.
