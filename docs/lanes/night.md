# Lane: night

Built 2026-12-24 on branch `claude/vigilant-bell-0ynke6`.
Only new files; nothing in the game calls them yet.

## Try it

On a computer with a window:

```bash
.tools/Godot_v4.8-stable_linux.x86_64 --path walk res://night.tscn
```

The keys are on its first page and under Esc.
A night takes up to seven minutes and ends earlier when everybody is taken care of.
Started by itself, Enter on the last page begins another night, and what you did with the dog carries over.

## What there is

| File | What it does |
|---|---|
| `walk/night.gd` | `Night`: all the rules and all the words, without any drawing |
| `walk/night_scene.gd`, `walk/night.tscn` | `NightScene`: the picture, the shapes, the radio, the map, the keys, the report |
| `walk/shaders/night.gdshader` | Night vision: one color, fog, glow, grain |
| `walk/night_test.gd` | The test, in three thirds: `rules`, `nights`, `keys` |

- Seven to nine parties a night, of seven kinds: a lost family, a hiker in trouble, a smuggler, a teenager with a tent, somebody at work, deer, and a cow.
- Each has five things to notice: how it moves, its outline, two from close up, and what it does when it hears the drone.
  Two from high up always fit at least two kinds; all five fit only one.
- High up is quiet and vague. Low is clear, but they hear you: who needs help waves and stays, a smuggler lies flat, deer run.
- You say what a shape is, and then who goes: the medics, Ortiz and Biscuit, Bell, or nobody. You can change your mind until they arrive.
- Keep a shape in the picture and you lead people to it. Look away and they only go to where you saw it last.
- Biscuit follows a trail nobody sees, also when you send him to an empty place. Wind takes the trail away.
- He finds people, sits down and waits. There is no other order for him.
- Families and hikers get worse with time, watched or not. Too late is remembered, and so is the dog, unless there was no time left.
- Batteries, fog and wind work against you. An empty drone lands by itself, and Vega hears about it.

## What was checked

`sh tools-src/border_test.sh part night night_test.gd` prints `BORDER OK`.

- 300 nights, the same hundred for a careful, a hasty and a sleeping player: all come to an end, and everybody is accounted for.
- The careful one is right about 767 of 771 shapes and reaches 281 of 340 people in time; the hasty one 169, the sleeping one none.
- Every kind with every order, and that no text mentions origin, looks or money.
- One night from the first page to the report, played with key events only.
- A build of the night alone, in Chromium with real keys: start, fly, go lower, send the dog, stop the clock. No errors from the game or the shader.
- Pictures of every kind, with the browser's renderer and no graphics card.

## What was not checked

- Whether it is fun, and whether a person is about as fast as the careful test player.
- How it runs on a graphics card, and how it sounds.
- The night inside the full browser version, since it is not connected.
- The mouse beyond a short try in Chromium: start, wheel, click a place, click who goes.

## Assumptions, easy to change

- The numbers at the top of `night.gd`: `LONG` 420 s, `PACKS` 5 batteries, `FULL` 95 s each.
- People, animals and paths are drawn larger than life, and walk faster, so that a night fits into minutes.
- Each night begins with one party that needs help, one that needs nothing, and one smuggler, in any order; the rest is chance.
- The report says "Somebody" about a smuggler who got past, because nobody can know.
- Nobody dies in the texts. Too late means the hospital.
- The radio is text only; nothing was recorded.
- No new assets: the two fonts, crickets, wind and the radio click are the game's own, so there are no new credits.
- The drone cannot be heard by the player, only by the people below.

## To connect it

Start a night, for example from the third shift, "Green eyes":

```gdscript
var night: NightScene = load("res://night.tscn").instantiate()
night.deal = {"seed": 0, "fog": 0.4, "wind": 0.3, "rest": 0.8, "fear": 0.0}  # all optional, 0 to 1; seed 0 is chance
night.finished.connect(func(r: Dictionary) -> void:
	night.queue_free()
	# give r.deeds to record and r.later to the next shifts, and keep r.fear for the next night
)
add_child(night)
```

It draws on canvas layers 1 and 2, so hide the hud (layer 3) and stop the 3D view while it runs.
It reads W A S D, R and F by itself, so nothing else may listen to them meanwhile.

What comes back:

| Name | What |
|---|---|
| `deeds` | `what`, `to`, `seen_by`; `what` is `helped`, `sent_the_dog`, `found_late`, `not_found`, `sent_the_wrong_help` or `lost_drone` |
| `later` | What comes back, one sentence each |
| `people` | Everybody who was out there: `number`, `was`, `thought`, `sent`, `end`, `felt`, `say`, `later`, `time`, `fair` |
| `needed`, `in_time` | How many needed somebody, and how many you reached in time |
| `lost`, `fear` | Drones lost, and how far word of the dog got around |

`Night.situations()` gives the seven kinds in the shape that `shift` uses.
The names in `deeds` are this lane's own; `record` was not there yet to compare with.

Lines for files this lane may not change:

- `tools-src/border_test.sh`, next to the other parts, and the number of parts (22) goes up by three in all three places of the last line:

```sh
	for p in rules nights keys; do
		echo "night-$p night_test.gd $p"
	done
```

- `README.md`, with the other files: "`night.gd` holds the rules of the night game and `night_scene.gd` shows it."
