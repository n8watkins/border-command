# Cars in Texas: report of the lane, 2026-12-23 18:32

**This is the older report: `docs/lanes/cars.md` says where the lane stands now.**

Not ready to merge.
Two things block it: public trust falls too far, and handcuffs and the taser on people in cars have not been tried with real keys.
San Diego is not started.

- PR 25 (draft), <https://github.com/n8watkins/border-command/pull/25>, branch `cars`, commit `465e01db66bb01eb89f4d5b274fa9107ee1cf7b9`, contains main `5cb4fcd`.
- Worktree `~/worktrees/border-command-cars`; its untracked `walk/zz_*` files are debugging scripts: leave them out, commit with `git add -u`.
- `~/worktrees/border-command-carsbase` is main `d540d99` for comparisons, with a local change in `walk/main.gd` that must never be committed.

## The freeze is solved, and players never had it

The self-test ran thousands of game steps without a real frame, and the next frame had to catch up (85 s).
Main does the same: after 2,400 steps the next frame takes about 550 ms on both.
What piles up inside the engine is not known.
The self-test now lets real frames through and takes about 45 s.
`dbg14.py` shows it again.

## Checks

| Check | Result |
|---|---|
| Self-test | OK 3 of 3 on `a458223`; `465e01d` changes one line in `cars_test.gd` |
| `border_test.sh` | 22 of 23 parts on `a458223`; the failing check was corrected and passes alone; the full script has not run on `465e01d` |
| Real keys | Talking to driver and child, "step out" worked. Not tried since: choosing the father beside the driver, people standing clear of you after stepping out |
| Rules cost | 0.41 ms a step, 0.26 on main |
| Download | 54 MB compressed, 52 on main |

Done: paint and glass in shade, lane signs ("3 CLOSED" was made smaller and not looked at since), hands on the wheel, door seams at night.
The jagged post is the bodycam's own glitch effect, also on main.

## Open: public trust

24 weeks a row, seeds 1-8 and 101-104, styles `judge` and `balanced`:

| Version | Trust | Weeks ending at 0 | Water per week | Seconds a week with over 8 waiting |
|---|---|---|---|---|
| main | 84.5 | 0 | 610 | 195 |
| cars as pushed | 68.8 | 1 | 506 | 332 |
| water to cars from thirst 0.3 | 76.2 | 1 | 559 | 404 |
| water to cars from thirst 0.2 | 76.3 | 2 | 588 | 395 |

- Biggest cause: people in cars get thirsty more slowly, so agents hand out less water, and each handout gives 0.8 trust.
- Water sooner wins back about half but makes the line longer (not committed); making people in cars thirstier did not help.
- Next to look at: the longer line in Texas, and the weeks that end at 0.
- The rule is in `_assign` in `walk/border.gd` (`g.thirst > 0.42`); `dry.py 0.42 0.3 0.2` makes the table.

## Left for Texas, in order

1. Settle trust and the line, then a few balance seeds (`balance3.py`).
2. Build, then `browserall.sh`: the father, handcuffs for a driver, the taser on someone who stepped out, the older window and driving run.
3. Frame times against main with `benchall.sh`; put `flock /tmp/border-heavy.lock` in front of its `timeout` lines first.
4. New pictures with `finalpics.sh`, look at each, and the clip with `clip.sh`.
5. The full `border_test.sh` and self-test, the how-to page, and the text of PR 25.

## San Diego

- Branch `cars-sd` from `cars`; settle trust first, or it inherits the problem.
- Its own `Cars.AT["ca"]` in `walk/cars.gd`: lanes, booths, gates, secondary, exit, join road.
- Paint in `world.gd`, booths and canopy in `traffic.gd`, a place for the patrol car in `patrol.gd`, paved steps in `steps.gd`.
- About 8 in 10 by car, headlights in sea fog, families on foot only along the beach or the hills.

## Choices made

| Choice | How to change it |
|---|---|
| Spray, taser and grab need the person out of the car first | `walk/force.gd`, "Ask them to step out first" |
| Handcuffs make a driver step out first | the "out" stage in `walk/force.gd` |
| People get back in when you stop talking to them | `_queue` in `walk/cars.gd` |
| A child is spoken to aside only after everyone is out | choices 7 and 8 in `walk/chat.gd` |
| Thirst in a car runs at 0.3 of standing in the sun | `COOL` in `walk/cars.gd` |

The scripts in `scripts/cars/` expect `/tmp/claude-1000/s/765598874429/scratchpad/cars/`.
