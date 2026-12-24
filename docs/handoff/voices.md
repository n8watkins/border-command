# Voices, stories and families: report of the lane, 2026-12-23 18:30

PR 28, <https://github.com/n8watkins/border-command/pull/28>, branch `talk-voices`, commit `47c87c31dc9847d583004de44055fdd65da619cd`, contains main `5cb4fcd`, mergeable, not merged.
Update, late on 2026-12-23: reviewed, tested in a browser and merged; `docs/HANDOFF.md` says what is still open.
The coordinator has not reviewed or tested it yet: everything below is the lane's own report.
Worktree: `~/worktrees/border-command-talk`, clean, with a browser build of that commit in `build/web`.

## What is in it

- 17 situations, each honest but nervous, or untrue, that start alike.
  You find out by asking again, asking the other person alone, comparing papers or a kind word, and hear the outcome later.
- 15 voices, 3,113 sentences; an honest and an untrue answer are read the same way.
- Bodies and names in a family match; one family in ten does not, equally often for real and unrelated ones.
- The radio waits 10 s after you use force.
- Fixed: someone you cut off went on talking; the highlight and flashlight burned out light clothes at night; the self-test said OK although a script error had ended a part early.

## Tests

| Check | Commit | Result |
|---|---|---|
| Full self-test | `47c87c3` | OK, 300 checks |
| `border_test` | `91ec684` | 22 of 22 parts, 733 checks |
| Real keys: family, taser, handcuffs (seed 7) | `91ec684` | OK |
| Real keys: one lie and one honest mistake to the end (seed 7) | `91ec684` | OK |
| Draw calls at the line | main `d540d99` against `91ec684` | the same |
| Balance, 16 styles, seeds 1-8 | rules before the sounds merge | identical to main |

After `91ec684` only the highlight shader, the flashlight dimming and self-test code changed.
The check "with a child there is nothing but words to choose" failed once in a full self-test and passed in the next two runs.
The lane's guess is that the menu had not opened; the check now prints the menu when it fails.

Download: about 59 MB at the start (61 on main) and 11 MB of voices in the background once an area is open.

## Not checked

- `47c87c3` in a browser: no key run, and the flashlight dimming has never been seen.
- Voices by ear.
- Balance on Hard, and balance after the sounds merge.
- People in real cars: the cars lane does that.

## What the reviewer must look at

1. At night, facing someone in light clothes from about 1.7 m: is the scarf still burned out, and does the dimming look natural?
2. The wording of the stories in `walk/truth.gd`, above all those about children.
3. That `force.gd` refuses force on a child in every case, because of the check that failed once.
4. Twelve sample clips for the owner's ears are on the owner's PC, in `~/ops/handoffs/border-command/talk/clips/`.

## Choices made

| Choice | How to change it |
|---|---|
| Voices never hint at a lie | the readings in `walk/say_list.gd`, then record again |
| Two voices start in Spanish, none in Haitian Creole (Kokoro has none) | `OWN` in `walk/voices.gd` |
| Children are lighter adult voices, raised in pitch | `CAST` in `tools-src/voices_people.py` |
| One family in ten does not match | `mixed()` and `KIN` in `walk/stories.gd` |
| The Black boy appears on land only in unmatched families, because there is no matching mother yet | add a body, then `KIN` |
| Radio waits 10 s | `CALM` in `walk/kit.gd` |
| Flashlight drops to 28% up close | `torch.light_energy` and `TORCH` in `walk/main.gd` |

`HOWTO.txt` explains the scripts in `scripts/voices/`; some have paths of the old scratchpad in them.
