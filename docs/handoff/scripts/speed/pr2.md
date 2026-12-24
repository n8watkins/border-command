Second part of the speed work: the browser version on foot at 2560x1440, first visits, and a picture that adapts on "auto".

**Correction to #24:** it said the graphics card's pixels were the limit on foot.
They are not, on a fast card: drawing a quarter of the pixels gained nothing at the fence.
What takes the time is the number of calls to the card, which the page's one thread has to make.

## What changed

- **One call per draw instead of about six** (`web_calls.html`): every model together with a list of places gets a vertex array of its own. At the fence in Texas, calls a frame: `vertexAttribPointer` 2719 -> 86, `bindBuffer` 1157 -> 89, `uniformMatrix4fv` 1119 -> 150.
- **Fewer and lighter models**: plain materials share one draw (`flat.gdshader`), far plants keep a share of their twigs, near plants throw their shadow with the lighter shape, Miami's containers are joined.
- **The panels above an area** set every color again seven times a second, changed or not, which laid out and drew all of them anew. Now only changes are passed on.
- **All three areas load before the first day.** Opening one for the first time stopped the game for up to a second.
- **Tools**: the first handcuffs stopped the game for 282 ms; they are prepared while loading now. The belt is one picture, drawn again only when it changes.
- **Auto** (`pace.gd`): while frames come late the 3D picture is drawn smaller, and larger again later; words and menus stay sharp. Where that brings nothing, shadows on foot end sooner instead.
- **`speed.mjs`** fails on a lost graphics card, a crashed page and every WebGL warning, and knows two new numbers: `heavy` (frames whose work takes longer than 16.7 ms) and `missed` (frames shown late, with `--capped`).
- **An older bug, also on the PC**: the areas share plant models, so the second and third area gave every part of a bush the material of the first part.

NUMBERS

## Choices of taste

| Choice | Why | How to change it |
|---|---|---|
| Far plants keep 60%, 30% and 10% of their twigs from 45, 95 and 250 m, each twig larger | a bush at 100 m is ten pixels high and had 850 triangles | `THIN` in `world.gd` |
| By the sea bushes are green, not straw | with the material bug fixed they would have turned yellow; this keeps today's look | the `area != "tx"` lines in `_material()` |
| Auto goes down to half the width and height in four steps, looking every 2 s | small steps are hard to see, and one decision every 2 s cannot flicker | `STEPS`, `LOOK` in `pace.gd` |
| Auto tries a step up after 20 s without trouble, and waits twice as long after each failure | a picture that keeps changing is worse than a slightly soft one | `CALM`, `LONGEST` in `pace.gd` |
| If fewer pixels bring nothing, shadows on foot reach 68 m instead of 170 m | far shadows are the least noticed third of the work | `LEAN` in `pace.gd` |
| All areas load at the start | a longer start is easier to accept than a stop in the middle of the game | the loop over `Border.AREAS` in `main.gd` |

LOADING

## Tests

TESTS

🤖 Generated with [Claude Code](https://claude.com/claude-code)
