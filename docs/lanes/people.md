# Lane: people

What goes on in everybody.
New files only: `walk/minds.gd`, `walk/minds_test.gd` and this note.
Nothing in the game uses it yet.

## What it does

`Minds` holds everyone who is around, up to 80 or so.
Each person has needs (thirst, tiredness, fear, hurry, patience), a reason to be here, people they care about, and a memory.
Twice a second it works out what everyone would like to do now: `wait`, `complain`, `push in`, `film`, `help`, `ask you` or `walk off`.
It never makes anybody do anything.
The game lets a person do it, or not, and tells it back; then the others see it, get annoyed, bring up a phone or pass it on.

- **A line sours by itself.** In full heat with nothing moving, nobody minds after a minute, a few ask for water after three, and most are complaining or pushing in after five. In the cool it takes two to three minutes longer, and a line that moves stays quiet.
- **Moods rub off** on the ones within four meters, both ways, and the angriest sets the tone.
- **A calm word helps, and water helps longer.** Words alone wear off while people are thirsty, and the third calm word in a row does next to nothing.
- **What you did is remembered.** It counts in full for the one it happened to, nearly as much for those who care about them, less for whoever saw it, and less again each time it is told on.
- **Your word counts.** A promise is a deed with a number, and `turns_out(number, kept)` settles it for whoever knew of it.
- **They come back.** `pack()` gives a person's character and memory as plain data that can be saved, and `add()` on another day takes it in again.

Where somebody comes from and how they look has no place in it: `add()` ignores every key it does not know, and a test puts such keys in and compares every number.

## How to use it

```gdscript
var minds := Minds.new(shift_seed)  # another seed for every shift

minds.add({"id": "ana", "why": "family", "cares": ["leo"], "at": Vector2(3, 0), "place": 4})
minds.add({"id": "leo", "why": "family", "cares": ["ana"], "child": true, "at": Vector2(3.5, 0), "place": 4})
minds.put("ana", {"at": Vector2(2, 0), "place": 3})  # when they move or the line does
minds.leave("ana")

for w in minds.step(delta, {"heat": 0.8, "wet": 0.0, "dark": 0.0, "you": you_at}):
	pass  # {"id", "want", "to", "why", "about", "much"} and "look", a place, while something is going on there

var r := minds.tell({"what": "water", "by": "you", "to": "ana"})  # {"deed", "saw", "filmed", "refused"}
minds.turns_out(r.deed, true)  # only for a deed "promise"
```

| | |
|---|---|
| `id` | Text. `you` is the player |
| `why` | `family`, `work`, `doctor`, `safety`, `home`, `sell`, `visit`, `passing`, or `duty` for a partner |
| `place` | 0 is next in line, -1 is not in line. A smaller number means that the line has moved for them |
| `at` | Meters on the ground, the same measure for everyone |
| `you` | Where you stand. Leave it out when you are away, and nobody asks you anything |
| `what` | A row of `Minds.DEEDS`, such as `calm`, `water`, `promise`, `shout`, `shove`, `aim` |
| `saw` in `tell()` | Who saw it, when the game knows better than the distance does, for example because of a wall |

`opinion(id)` is what somebody thinks of you, -1 to 1, and `memory(id)` is why.
`mood()` gives `tense` and `busy`, both 0 to 1, for the director in lane `shift`.
`saw` and `filmed` from `tell()` are who saw a deed and whose phone was already up, for lane `record`.

## The lines that connect it

In `tools-src/border_test.sh`, below `echo "voices voices_test.gd"`, and with the two counts of parts there raised by one:

```sh
	echo "minds minds_test.gd"
```

In the scene that runs the one place (lane `one-place` or `first-shift`), with names of its own for the functions on the right:

```gdscript
var minds := Minds.new(shift_seed)
# somebody arrives, moves up or leaves: minds.add(), minds.put(), minds.leave()
# every frame:
for w in minds.step(delta, {"heat": heat, "wet": rain, "dark": dark, "you": your_place}):
	if w.has("look"):
		turn_head(w.id, w.look)
	if w.want != "wait" and may_do(w):  # once, when their body is free
		play(w)
		match w.want:
			"help":  # what they help with
				minds.tell({"what": {"thirst": "water", "rest": "rest", "fear": "calm"}[w.about], "by": w.id, "to": w.to})
			"walk off":
				minds.leave(w.id)  # and whoever is with them
			_:
				minds.tell({"what": w.want, "by": w.id, "to": w.to})
```

`may_do()` matters: a want stays until it is told back, and then lets go of them for a while.
Whoever pushes in also needs a new `place`, and so does the one they passed.

For the README, in the list of files:

> `minds.gd` holds what goes on in everybody: needs, moods, what they remember and what they would like to do now. It never makes anybody do anything.

## Checked

`sh tools-src/border_test.sh part minds minds_test.gd`, about 15 seconds, 40 checks, all pass.

- A slow line in the heat gets restless by itself, tried with 12 different crowds.
- A calm word and water settle it, tried with 8 crowds against the same crowds left alone.
- 80 people cost 0.6 to 0.7 ms a step in the middle, and under 0.9 ms for 19 steps of 20, on one core of a cloud computer (2.1 GHz), with something happening every fifth step.
- With nobody there and people simply doing what they want, some push in, others film it, and others share their water.
- No force lands on a child from anybody: `tell()` refuses it, and nothing changes. Pointing a taser at one (`aim`) is allowed, and counts for more with everyone who sees it.
- The same result at any frame rate, and nothing leaves its range in thousands of random deeds.

The checks of the whole game pass with these files added: all 22 parts of the rules, and the self-test of every view and control.
The pull request says how the browser build and the test with real keys ended.

## Not checked

- What a step costs in a browser, where scripts run slower than on a PC.
- Whether it feels right. The numbers were set by reading them; how fast a line sours needs somebody playing it.
- Anything on the screen, because nothing is connected.

## Assumptions

- All times are seconds of play, made for a shift of about fifteen minutes.
- Children tire faster, and never push in, film or walk off by themselves. Nobody pushes past a child.
- What people pass on is true. They leave nothing out and make nothing up.
- What one agent does changes what people think of that agent, not of you.
- Partners get tired and annoyed like everybody else. Whether they cover for you is for the game to decide from `opinion("ortiz")`.
- Protesters are left to lane `protest`.
- There are no spoken words in here, only the reason for each want.
