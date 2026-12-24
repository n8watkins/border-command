# Lane "cars"

Pull request 25, branch `cars`, contains main `253e74e`.
Most people in Texas arrive by car, and you can drive the patrol car.

## What changed since the last report

- Main is merged in: voices, stories that do not add up, the credits page, the setup script, the design and the plan.
- **People could be stuck in secondary for good.**
  When the yard was full, somebody walking back to their car and a car turning in waited for each other forever, and nobody came through Texas anymore.
  It happened in 1 of 8 whole weeks, and in 5 of 12 runs with a full yard.
  People now find a way between the cars, and cars keep the same distance everywhere (`_unbox`, `way_round` and `squeeze` in `walk/cars.gd`).
- **A lane could stand without an agent.**
  One agent served all lanes until three groups waited, and was called from booth to booth.
  Now each lane with somebody at its front gets an agent, and an agent who is needed at a booth stays there (`_assign` in `walk/border.gd`, `fronts` and `posts` in `walk/cars.gd`).
- **Agents bring water to a car as soon as you could**, from a thirst of 0.25 (`Cars.DRY`).
  This was made while the trust number still counted, and is the only number changed for it.
- What is said in and to a car was never recorded: 51 recordings were missing.
  They are made with Kokoro like the others, so they are replaced when everything is recorded again with Qwen3-TTS.
  `tools-src/voices_people.py ... --add` puts new sentences behind the ones that are there, without the work folder they came from.
- The maker of the car pack is on the credits page, with the license in `walk/models/CARS-LICENSE.md`.
- The self-test stands at the car window instead of on the hood, and picks cars that stand still.
- `tools-src/keys_cars.mjs` plays people in cars and the patrol car with real keys, without a graphics card.

## The lines that connect it to the game

Everything is connected already; for the lane `one-place` these are the places to look at.

| Where | What |
|---|---|
| `walk/cars.gd` | All rules for cars. `Cars.AT` holds the lanes, bays and roads of one place, and `Cars.has(area)` asks whether a place has any |
| `walk/border.gd` | `cars = Cars.new(seed_)`, `cars.step(self, a, dt)` each step, `cars.arrive(self, a, g)` for a new group, `cars.settle(self, g, v)` after a decision |
| `walk/main.gd` | `sim.cars.fill(sim, sim.areas.tx, 14)` puts the first cars on the road at the start |
| `walk/traffic.gd`, `walk/drive.gd` | How cars look, and you at the wheel |
| `walk/patrol.gd` | The patrol car itself |

## Checks

| Check | Result |
|---|---|
| `border_test.sh`, with main `253e74e` | All 25 parts pass |
| Self-test | Passes; before that main came in, 10 of 10 runs in a row |
| `voices_test.gd` and `voices_check.py` | Every sentence is recorded |
| `web.sh` | Builds: `index.pck` 60 MB, 53 MB compressed |
| `keys.mjs` in the browser | Passes; it now turns the mouse back, because its last walk ended at a wall |
| `keys_cars.mjs family` | Passes: talk to the driver, to the child, all step out, back in the car |
| `keys_cars.mjs cuffs` | Passes: out of the car, turn around, handcuffs, hand over to an agent |
| `keys_cars.mjs drive` | Passes: get in, drive, brake, get out |
| `keys_cars.mjs taser` | Passes with seeds 3 and 5: refused through the window, then they step out, go down and get up again. With seed 4 nobody alone in a car came to the window in time |

The browser runs drew without a graphics card, at about one frame per second and 480x270.
They ran on the build before main `253e74e` came in, which only added files that the game does not use yet.

No check fails because of the balance of trust, so there is none to list.

## Not checked

- Anything on a graphics card: frame times against main, and how smooth driving feels.
- New pictures and the clip; `docs/handoff/scripts/finalpics.sh` and `clip.sh` need the owner's PC.
- How the 51 new recordings sound.
- Safari and Firefox.

## Known, and left as it is

- The agent at the booth often stands between you and a driver who stepped out, so a shot can hit the agent.
- When you end the talk, whoever stepped out gets back in at once.
- Two large cars that turn into neighboring bays at the same moment can touch for a moment.
  It showed in 1 of 20 runs with a full yard, and was there before.
- The search for the falling public trust stopped with the change of direction.

## Assumptions

- The taser still refuses a child completely; pointing it at one belongs to the lane `one-place`.
- `README.md` and `docs/HANDOFF.md` are left to the owner's session.
  The README should get a row for `tools-src/keys_cars.mjs`, and one line about `--add`.
