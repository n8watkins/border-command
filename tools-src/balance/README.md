# Balance study

Plays whole weeks without drawing them, in many styles, and shows how each ends and where the trust came from.
What came of it is in `docs/balance.md`.

It works on a throwaway copy of the scripts in `walk/`, so it never changes the game, and it can try out changes to the rules that are not in the game.
It needs Godot and an imported project (`sh tools-src/setup.sh`) and Python 3, nothing else.

| Command | Does |
|---|---|
| `python3 tools-src/balance/run.py` | A quick look: four styles, one week each, in about half a minute |
| `python3 tools-src/balance/run.py --styles builder,cameras --modes normal,hard --seeds 1-8 --out weeks.jsonl` | More weeks, kept in a file; start it again to go on where it stopped |
| `python3 tools-src/balance/run.py --change water+broke ...` | The same weeks with changes from `changes.py` put in |
| `python3 tools-src/balance/table.py weeks.jsonl` | How each style ends |
| `python3 tools-src/balance/table.py weeks.jsonl --trust washington builder` | Where a style's trust comes from, in points a day |
| `python3 tools-src/balance/table.py weeks.jsonl --days builder` | Evening by evening |

A week takes about 25 seconds of one processor core, and `run.py` plays one on each core, at low priority.
The same style, mode and seed always give the same week.
`results.csv` has one line for every week in the study.

## Files

- `weeks.gd`: plays the weeks; the simple styles come from `walk/balance.gd`, the others are in `act()` there with a line on each.
- `run.py`: makes the copy, puts changes in and shares out the weeks.
- `changes.py`: the changes to try, each as the text it replaces; one that no longer fits stops the run and says so.
- `table.py`: the tables.
