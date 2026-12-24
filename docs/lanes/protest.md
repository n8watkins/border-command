# Lane: protest

Written 2026-12-24.
Nothing in the game uses it yet: `walk/crowd.gd` works by itself and is tested by `walk/crowd_test.gd`.

## What it is

Two groups across a road, 10 to 40 people: "Open the Gate" and "Guard the Gate".
They chant, tire, rest, film, pace, move closer, get angry, calm down and go home.
Anger comes from the people beside them, the noise across the road, the heat, and what happens in front of them; left alone it wears off.
One in ten on each side, and at least one, can lose their temper; the others never do anything wrong, however angry they get.
Someone who has had enough starts a fight when the other side is close, and else throws a bottle.
They pace for a while first, as many harmless people do too, so there is time to step in.

Every bottle and every fight has one true answer: who did it, who saw it, who only stood there, and whose video starts before or after it.
At least two people who are no friends of theirs saw it, and they stay for 90 seconds to tell.

| You can | What it does |
|---|---|
| `ask` | They say who it was, guess, only heard it, cover for a friend, or are too upset. The one who did it blames somebody else |
| `look` | A bottle cap without a bottle, or a piece of somebody else's sign, gives it away. A wet sleeve alone does not |
| `friend_of` | Someone on the same side tells you who that person listens to |
| `talk` | Helps a little with anyone. With the one they listen to, or the one who threw the bottle, it ends it |
| `water` | Helps once per person, and they remember it |
| `grab`, `let_go` | The wrong one makes it worse; letting them go again wins back only part of it |
| stand in between | Ends a fight after three seconds, and prevents most of them |
| nothing | Their own friends pull them apart in the end |

## What I checked

`sh tools-src/border_test.sh part crowd crowd_test.gd`, all passed, in just under two minutes.
One section alone: put its name behind it, such as `part crowd crowd_test.gd quiet`.

| Check | Result |
|---|---|
| Left alone, whole protests | 71 of 80 stay peaceful; in a separate run 655 of 800, with 84 deeds by one side and 77 by the other |
| People who ever do something wrong, left alone | 9 of 1,901 |
| Insulted every 20 seconds, up to 400 seconds | 184 of 200 go wrong: 153 begin with a bottle, 31 with a fight |
| Finding who did it only by asking and looking | 184 of 184; asking one bystander alone gives it 63 times |
| More trouble in the 100 seconds after, same 42 protests | 27 after grabbing the wrong one, 6 after the right one, 4 after talking, 6 after doing nothing |
| Three agents on the road | 1 fight instead of 12 |
| Children (90) | never held, hit, asked as a witness or left alone; families leave when it gets rough |
| Looks, signs and things they carry | say nothing about who has a temper |

The 22 parts of `border_test.sh` and the self-test also pass; no existing file is changed.

## What I could not check

- Whether it is fun, and whether the pace feels right: nobody has played it, and it has no picture.
- Bodies, chants as sound, and speed on the owner's PC. The rules alone took about 0.2 to 0.4 ms each time 40 people think, four times a second, on the cloud computer.
- That the names fit the lanes `shift`, `people` and `record`, which were not on main.

## What I assumed

- Protesters are adults, and a few families have a child along. A child cannot be grabbed, and neither can the last parent beside one.
- Side 0 is against the agency and side 1 for it. Both have the same number of signs and chants, and share one list of jokes.
- Reaching for the right person is not rewarded: talking works at least as well, and nothing here mentions money.
- "Hot" and "rain" are numbers from 0 to 1, so any weather can be passed in.
- The taser and pepper spray are not in here: after either is used, call `happen("force")`.
- The words are mine and nothing is recorded.

## How to connect it

For the lane `first-shift`. Make it, once:

```gdscript
var crowd := Crowd.new(seed, {"people": 24, "long": 480.0, "mood": 0.2, "guests": [{"name": "Dee", "side": 0, "sign": "MY BROTHER WORKS HERE"}]})
```

Every frame; it thinks four times a second by itself. x runs along the road, y across it, in meters from the middle:

```gdscript
var now := crowd.step(dt, {"you": you, "guards": [ortiz, bell], "hot": 0.4, "rain": 0.0})
# now.tense and now.busy (0 to 1) for the director, now.chant (one text per side, "" for none),
# now.news ([{"what", "text", ...}], what everybody sees), now.over
for p in crowd.view():  # id, side, name, look, mark, sign, child, with, pos, face, doing
	pass  # doing: stand, chant, rest, film, pace, fight, held, leave
```

`mark` is the thing that tells people apart ("the one with the cowbell"), so it has to be visible on the body or in the text when you point at them.
`look` is one of `mother`, `worker`, `elder`, `youth`, `child`, as in `folk.gd`.

When something happens in front of them, with a side when only one side hears it:

```gdscript
crowd.happen("turned_back")  # let_in, turned_back, gate_open, gate_shut, force, kind, horn, speech, camera, insult
```

What the player does; each gives back `ok`, and `says` or `why`:

```gdscript
crowd.look(id); crowd.ask(id); crowd.friend_of(id, about); crowd.talk(id); crowd.water(id); crowd.grab(id); crowd.let_go(id)
```

For the shift, the record and the report; these hold the truth, so never show them:

```gdscript
crowd.situation(deed)  # id, where, when, who, see, truth, answers, later
crowd.deeds            # by, to, saw, stood, film, ended ("talk", "grab", "between", "friends" or "nobody")
crowd.yours            # what, who, right, t, saw, film: every deed of yours with who saw it
crowd.sees_you(0)      # -1 to 1, how that side sees you
crowd.summary()
```

A fight is never certain, and nothing here forces one.
A director who needs it for "The new guy" calls `happen("insult")` about every 20 seconds until `crowd.fight()` is not empty: of 50 protests with 30 people, 29 had a fight within five minutes that way.
Keep `guards` empty until then, because agents on the road prevent it.

To run the test with the others, add this line in `tools-src/border_test.sh` and raise both 22s there to 23:

```sh
	echo "crowd crowd_test.gd"
```
