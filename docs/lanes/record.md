# Lane: record

## What was built

`walk/record.gd` (class `Record`) keeps what Eddie carries with him: trouble, money, rest, and how five groups see him.
It has no drawing and no luck in it: the same deeds always end the same way.
It is not connected to the game.

A day goes in this order:

| When | Call | Gives back |
|---|---|---|
| The shift begins | `morning()` | `shift`, `works`, `late`, `bed`, `locker`, `due`, `tired` |
| Eddie does something | `deed({what, seen, filmed, reported, reason, on, tool, who})` | `ok`, `id`, `counts`, `how`, `marks`, `trouble` |
| The taser is out | `aim({sec, trigger, child, behind, family, group, seen, filmed})` every frame | `fires`, `cues` |
| It goes back | `aim({"away": true})` | |
| He says sorry | `amends({away, knee, sorry, sec})` | true when it helped |
| His camera | `camera(on)` | like `deed` |
| Something comes out | `learn(id, how, seen)` | like `deed` |
| The report | `today()` for the list, then `report({told, lied})` | `owned`, `caught`, `trouble` |
| The shift ends | `evening({extra, bad_day})` | `marks`, `step`, `name`, `say`, `why`, `clean`, `paid`, `ended` |
| At home | `home({pay, owed, favor})` | `paid`, `unpaid`, `money`, `owed`, `bed`, `rest` |
| After being fired | `again()` | the same as `morning()` of that shift |
| Any time | `state()` for the screen, `data()` and `load_data()` for saving | |

- `seen` lists who saw it, as `{who, group}` or only the group: `partners`, `locals`, `line`, `protesters`, `news`.
- `filmed` means somebody's phone. What only his own camera filmed waits until the evening.
- `DEEDS` at the top of the file lists what can be done, the marks for it and what people think of it.
- `cues` say what should be seen and heard: `flicker`, `warned`, `gasps`, `between`, `pushed_down`, `filmed`, `lowers`, `child_behind`.
- `due` is what comes back that day, for now the complaint and meeting the family again.

## What was checked

- `sh tools-src/border_test.sh part record record_test.gd`: passes.
  Every row of the design's tables for the taser, the five marks, and what goes up and down is a check.
  A thousand random careers stay inside the rules.
- No deed changes his money, and fifty arrests or fifty people turned back leave everything as it was.
- Breaking a rule in the code on purpose, five times, made the test fail each time.
- `sh tools-src/border_test.sh` and the self-test still pass.

## What could not be checked

- Whether the amounts feel right: the pay, the bills, the rest and how fast people change their minds are first guesses, all at the top of the file.
- The cues have not been seen or heard, since nothing draws them yet.
- `sh tools-src/web.sh` and `keys.mjs` were not run: nothing in the game uses the new files.

## Assumptions

**The taser and children**

- A moment is under 0.7 seconds. It is a warning, with no mark, and does not count for "again".
- Pressing the trigger always counts, however short it was.
- Two seconds away from every child, or putting it away, ends one time and the next is a new one.
- The child always counts as somebody who saw it, so this is never a secret.
- "Two marks" and "a write-up" are both taken literally: the write-up comes although a write-up otherwise needs three marks.
- The marks come in the evening, as the table says. If other trouble brings him to five marks, he is fired earlier than the third time.
- Saying sorry within six seconds gives back half of what people thought of him. Marks, file and locker stay.
- The complaint comes one shift later and adds no marks, because it is about the same thing. The family is met two shifts later.

**Trouble**

- A look follows at once in the number of marks; what a step brings is given in the evening, and only when the marks went up.
- A clean shift, one without a new mark, takes one mark off. A suspended shift is not a clean one.
- Telling everything in the report takes one mark off, once for each kind of deed, so that it cannot be used every day.
- Admitting something nobody knew counts in full.
- Leaving something out is not a lie. A lie is one more mark, at once when others or his camera know better, or later when it comes out.
- A write-up takes the tool he misused, or the taser when there was none.
- Whether a partner covers for him is decided outside: leave that partner out of `seen`.

**Money and rest**

- 190 dollars a shift, 30 for an extra hour and at most four of them; rent 40, truck 25 and food 20 a day; he starts with 140 and owes 2400.
- Without the rent he sleeps in the truck that night, and it is added to what he owes.

## The lines that connect it

In the game, for example in `walk/main.gd`:

```gdscript
var record := Record.new()
var day := record.morning()
```

Where force is used, after it happened:

```gdscript
record.deed({"what": "force_hard" if how in ["spray", "taser"] else "force", "reason": had_reason, "seen": witnesses, "filmed": phone, "tool": how, "on": "adult"})
```

Every frame while the taser is in his hand, before anything fires:

```gdscript
var got := record.aim({"sec": delta, "trigger": pressed, "child": child_id, "behind": child_behind_id, "family": parent_id, "seen": witnesses})
if got.fires:
	force.use(sim, here, tag, i, "taser")
```

At the end:

```gdscript
record.report({"told": told_ids, "lied": lied_ids})
var night := record.evening({"extra": extra_hours})
var home := record.home({"pay": ["rent", "food", "truck"]})
```

In `tools-src/border_test.sh`, beside the other parts, and 22 becomes 23 in both places of the last line:

```sh
echo "record record_test.gd"
```
