# Lane: shift

The director of one shift: the clock, the briefing, radio calls that expire, the big moment and the end.
Nothing in the game uses it yet, and no existing file was changed.

## What was built

| File | What it is |
|---|---|
| `walk/shift.gd` | `class_name Shift`: the director, without any drawing |
| `walk/data/shifts.json` | "The new guy" as data: opening, briefing and 12 situations |
| `walk/shift_test.gd` | The test, with a thousand shifts |

A shift goes `opening`, `briefing`, `work`, `big`, `after`, `over`.
The talking takes about 55 seconds and can be skipped.
The work takes at most twelve minutes, while the clock on the wall goes from 6:00 to 14:00.

What the director does:

- **Too quiet** (busy under 0.35 and tense under 0.3, for 20 to 70 seconds): it brings something in. The wait stretches so that what is left covers the time that is left.
- **Too much** (busy over 0.8 or tense over 0.7): nothing new comes until both have been lower for 12 seconds.
- **In between:** a radio call comes 80 seconds after the last start.
- **Sometimes a second call** comes while you are dealing with the first, so that you have to choose. There are never more than two at once.
- **Some things come anyway:** the vest, the mangoes, at least one more, and the big moment, which is always alone.
- A situation nobody takes ends with its "do nothing" answer, and so does one you walk away from.

## The shape of a situation

It has exactly these eight keys, and `Shift.faults(situation)` lists what is wrong with one.

| Key | What is in it |
|---|---|
| `id` | A short name |
| `where` | `station`, `crossing`, `road`, `beach`, `hills` or `tacos` |
| `when` | `radio` (a call, or something in front of you), `waits` (seconds until it goes on without you), `lasts` (seconds once you are there), `busy` and `tense` (what it adds, up to 0.9); if needed `hours` `[from, to]`, and `if` and `not` (lists of things that have happened) |
| `who` | A list of `{"id", "what"}`, with `"child": true` for a child |
| `see` | `first`: what the radio says or you see from afar. `closer`: a list of `{"say"}`, with `"if"` when it is only there for one truth |
| `truth` | A list of `{"id", "is"}`, with `"odds"` if they are not equally likely. One is drawn each time |
| `answers` | A list of `{"id", "say", "then"}`; `fair` is the reason it can be defended, `sets` what is remembered, `deeds` what goes to `record`, `by` what is different for one truth. Exactly one has `"nothing": true` |
| `later` | A list of `{"at", "text"}`: `at` is seconds, `"home"` or the id of a shift; `after` limits it to some answers, `if` to one truth, and `brings` names a situation that follows |

A deed is `{"deed", "to", "seen"}`, with `"filmed": true` when somebody filmed it.
A shift's row has `fixed` (what has to come), `pool` (what may come), `least` and `most` (how many from the pool), and `big`.
`at` and `latest` are seconds of work.
`Shift.faults_of_shift(book, id)` finds a row that could run too long or come out empty.
A briefing line with `really` is one where Vega is wrong; it is for the writers and is never sent to the player.

## Connecting it

```gdscript
var shift := Shift.new(Shift.book(), "new_guy", 0, carry)  # carry: {} on the first day

func _process(delta: float) -> void:
	for e in shift.step(delta, {"busy": busy, "tense": tense}):  # both 0 to 1, from the people around
		match e.type:
			"say": pass  # e.who, e.say, e.secs
			"call": pass  # e.id, e.where, e.who, e.first, e.radio, e.waits, e.big
			"gone": pass  # e.id, e.then, e.deeds: it went on without you; e.there: you had been there
			"later": pass  # e.from, e.text
			"stage": pass  # e.stage
			"end": pass  # e.summary, for the report, home and the next shift

shift.take(id)                   # "on my way"
shift.look(id)                   # {"see", "answers", ...}; never says what is really going on
shift.answer(id, "eat")          # {"then", "deeds", ...}; the deeds go to record
shift.clock(); shift.mood(); shift.open(); shift.skip_talk()
```

- `summary()` has `log` (every situation with its truth, your answer and the deeds), `home`, and `carry` for the next `Shift.new`.
- `busy` and `tense` should be the world without the open situations, because the director adds those itself.
- In `tools-src/border_test.sh`, add `echo "shift shift_test.gd"` to the list, and change both 22 to 23.

## Checked

`sh tools-src/border_test.sh part shift shift_test.gd` passes.
It plays a thousand shifts with random answers, a random world and random steps:

- All come to an end, the longest after 11.9 minutes with the talking.
- None is empty: 4 situations at least, 6.3 on average, 10 at most.
- None is overloaded: at most two at once, together never over 0.9, and at least 12 seconds apart.
- In a quiet world there are at most 71 seconds with nothing to do.
- In 190 of them two situations are open at once.
- Every situation, truth and answer comes up.

The test was also run against four broken directors: one that ignores "too much", one without limits, one that never gets bored, and one where nothing runs out.
The first three fail it, and the last one never finishes, which `border_test.sh` counts as failed.

The existing rule tests (`sh tools-src/border_test.sh`) still pass.

## Not checked

- Whether it is fun, and whether the times for reading and driving are right.
  Nobody has played it.
  All times are guesses, at the top of `shift.gd` and in `shifts.json`.
- The self-test, the browser build and real keys: nothing in the game loads these files yet.
- How any line sounds. Nothing is recorded.

## Assumptions

- The plan says "one situation from the director" for the first shift. Here it is one to six, because with only one a quick player has minutes with nothing to do. Set `most` to 1 to get exactly one.
- Time does not stop while you deal with something, and going away and coming back does not reset it.
- The opening here is a short stand-in. The lane `situations` writes the real one and it can replace `opening`, with the same keys.
- The names of the deeds are made up here. `record` has to know them or map them.
- The big moment is written so that it can be played by itself. When `protest` is connected, its true answer should decide which `truth` is used; there is no way to pass that in yet.
