# Lane: situations

Written 2026-12-24.
Only new files: `docs/situations.md` and this one.

## What is there

- Thirty situations for San Diego: ten at the crossing, five with protesters, eight on the road, the beach and in the hills, one at the taco truck and six at the station.
- Everything from the list "What can happen to you" in `docs/DESIGN.md` is in it; the rest is new or from pull request 32.
- Four of the 15 stories in pull request 32 carry a situation (`captain`, `tin`, `keys`, `hello`); the document says why the other eleven do not.
- The opening, "getting hired", as a table with times: 1:46 up to the title.
- Seven briefings by Chief Vega, each with what is right and what is wrong in it, and lines that depend on what you did.

## Checked

With a script over the data in the document, which was not committed:

- All of it is valid JSON, there are thirty different `id`s, and each has the eight names from the plan and nothing else.
- Every situation has at least three answers that can be defended, counting `nothing`, and `nothing` always has a reason.
- Every answer comes back at least once in some way or other, and everything that comes back belongs to an answer that exists.
- Every way it can be has an outcome for every answer and something to find out, and the odds add up to 1.
- Morning, evening and night fit the shifts, and shifts 1 to 6 have between 9 and 20 to choose from.
- Money only ever goes up for two bribes (`fans`, `friend`), and both cost trouble.
- The lines spoken in the opening were counted, not timed: about 60 seconds at a normal speaking speed, with all three answers to the first question in it.
- The file made by the script below loads in Godot 4.8.

The rules of the game were checked by reading, not by a script: no force on a child, nobody paid for an arrest, and what gives something away is said or carried.

The game's own checks were not run, because no file of the game changed.

## Not checked

- Whether it is funny, and whether a situation is fun to play.
- How long anything takes with a real voice.
- Whether it fits the parts of the other lanes: none of them was pushed when this was written.
- The real law.
  The mangoes, filming from the sidewalk, the water jugs, "paragraph 9" and the hours in the hall are rules of this game and not legal advice.

## Assumptions

- The plan gives a situation eight names and does not say what is inside them.
  The table at the top of `docs/situations.md` is a proposal; when `shift` has chosen something else, the names are easy to change by a script.
- `trouble` in an answer is what it is worth if it comes out; whether it does is for `record` to decide.
- `nothing` is also what happens when the player never comes.
- Bell is a woman, because her voice is one in `tools-src/voices.py`.
  Vega and Ortiz are written without "he" or "she".
- The rent is $1,140, the first bill is due in nine days, and the landlord is called Kessler.
- All names are invented, also the Congressman's; whether a real person has one of them was not looked up.
- `panel`, `friend` and the van in `captain` need cars in San Diego, which come in step 4 of the plan.
  Until then the driver can stand beside a parked car.

## To decide by the owner

- `song`, when he only believes that he was born here, and `friend`, when his friend has lost his home, are sad and not funny.
- In `boat` everybody lives, whatever you do.
- `shovel` is about a dead dog.
- `hello` is about asylum, and `captain` about a mother under threat.

## To connect it

Nothing reads the document by itself.
These lines make the data files out of it:

```sh
python3 - <<'END'
import json, re
found = [json.loads(b) for b in re.findall(r"```json\n(.*?)\n```", open("docs/situations.md").read(), re.S)]
json.dump([b for b in found if isinstance(b, dict)], open("walk/data/situations.json", "w"), indent="\t")
json.dump(next(b for b in found if isinstance(b, list)), open("walk/data/briefings.json", "w"), indent="\t")
END
```

And these read them in the game, for `walk/shift.gd`:

```gdscript
var situations: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/situations.json"))
var briefings: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/briefings.json"))
```

- JSON makes every number a float: compare shifts with `int()`.
- To draw the way it really is: add up `odds` in `truth.ways` until the dice are reached.
- What an answer does: `answer.then.get(way, answer.then.get("any"))`.
- What comes back: every entry of `later` with the answer in `after`, and with no `if` or with `if` equal to the way.
