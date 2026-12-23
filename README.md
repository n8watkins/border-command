# Border Command

You run the border in three places at once: California, Texas and Florida.
People keep arriving, your agents handle them by your rules, and you can step in anywhere.

- `walk/`: the game, in Godot 4.8.
- `preview/`: an earlier ten-minute browser version of the command game (plain files, no build step).

## In the browser

Play it at https://bordercommand.n8builds.dev, on a computer with a keyboard and a mouse.
It is the same project as the PC version.
Build it with `tools-src/web.sh`, start `python3 tools-src/web_serve.py`, and open `http://localhost:8060/`.
It needs WebGL 2 and a desktop graphics card, and has only been tried in Chrome on Windows.

Godot has one renderer for browsers, and it is simpler than the one on the PC.
So the browser version has no lit dust in the air, coarser shadows, smaller pictures and shorter plant distances (`World.simple()` marks each difference).
It opens Texas first and loads the other areas when you go there.

## The game

All three areas run all the time, whether you look at them or not.
One zoom goes from the national map, to an area from above, to your own eyes on the ground.
The people you see are the same in every view.

You set the rules for families, asylum claims, workers and visitors: let in, process, or turn back.
Agents check papers, patrol the fence, chase whoever goes around it and bring water, without being told.
You can give one agent or a whole area an order, talk to anyone in line, and decide for them yourself.
You can also be one of the agents: the others carry on without them, and you can stop someone going around the fence yourself.
When something goes wrong the news shows up and asks you about it, and your answer can change the rules.
Public trust and Washington's trust move with what happens.

| Area | Tab puts you in the boots of the area's chief (Vega, Dalton or Reyes), scroll zooms (all the way in to stand there), WASD or the arrow keys move, middle-drag or right-drag looks around, click an agent to pick them, E to be them, 1-5 give orders, G opens or closes the gate, Space pauses |
| On the ground | WASD or the arrow keys walk, Shift jogs, mouse looks, E talks, throws a line or hands over a blanket, 1-5 choose what to say, hold Q for the order wheel, G gate, F flashlight (at night), Tab or three scrolls out while standing still to go back up |
| Anywhere | M map, Esc menu (sway, camera effects, picture quality), F11 full screen |

`border.gd` is the simulation of the border, `sea.gd` the arrivals by sea, and `stakes.gd` holds the orders, money, towns, reports and endings; none of them knows anything about the screen.
`shore.gd` shows the sea arrivals: boats, lines, how people swim, and the questions you can ask.

| Area | Tab puts you in the boots of the area's chief (Vega, Dalton or Reyes), scroll zooms (all the way in to stand there), WASD or the arrow keys move, middle-drag or right-drag looks around, click an agent to pick them, E to be them, 1-5 give orders, G opens or closes the gate, T goes to the trouble, J shows the jail, Space pauses |
| On the ground | WASD or the arrow keys walk, Shift jogs, mouse looks, E talks or steps in, 1-6 choose what to say or do, hold Q for the order wheel (or, looking at trouble, for what you can do about it), G gate, F flashlight (at night), Tab or three scrolls out while standing still to go back up |
| Anywhere | M map, Esc menu (sway, camera effects, picture quality), F11 full screen |

`border.gd` is the simulation of the border and `stakes.gd` holds the orders, money, towns, reports and endings; neither knows anything about the screen.
`trouble.gd` holds the rules for trouble at the line, and `scenes.gd` its looks and controls.
`jail.gd` and `cells.gd` do the same for the jail; `Trouble.arrest()` is the one way to detain someone.

You can lose.
Each morning Washington pays you, more when it trusts you, and sends one order with a reward for keeping it and a cost for not.
You spend the money on your agents' pay, on shelter and medical help, and on hospitals and towns in each state.
Everyone who comes in adds to a state's rents and hospitals; money and quiet days take that off again, and hard-pressed towns cost you public trust.
Sheriff, police and hospital reports and the President's news come in as things happen, and some need a decision.
Washington, on the map or from the top bar, holds the order, the money and the towns.
The career ends if public trust or Washington's trust reaches zero, or if one state's towns are overwhelmed three evenings in a row.
If you last seven days, your term is over and you get a summary of how it went.

A day lasts twelve minutes at normal speed and starts at seven in the morning.
Around noon the heat makes people in line thirsty faster.
At night fewer people come to the gate, more of them try the fence, and agents see less far.
Each day ends with a report on what happened in every area and what your decisions led to.

| Where | Controls |
|---|---|
| Map | A and D choose an area and W goes in, or click an area or scroll in on it, click Washington DC for orders and money |
| Area | Tab puts you in the boots of the area's chief (Vega, Dalton or Reyes), scroll zooms (all the way in to stand there), WASD or the arrow keys move, middle-drag or right-drag looks around, click an agent to pick them, E to be them, 1-5 give orders, G opens or closes the gate, T goes to the trouble, J shows the jail, Space pauses |
| On the ground | WASD or the arrow keys walk, Shift jogs, mouse looks, E talks, steps in, throws a line or hands over a blanket, 1-6 choose what to say or do, hold Q for the order wheel (or, looking at trouble, for what you can do about it), G gate, F flashlight (at night), Tab or three scrolls out while standing still to go back up |
| Anywhere | M map, Esc menu (sway, camera effects, picture quality), F11 full screen |

`border.gd` is the simulation of the border, `sea.gd` the arrivals by sea, and `stakes.gd` holds the orders, money, towns, reports and endings; none of them knows anything about the screen.
`shore.gd` shows the sea arrivals: boats, lines, how people swim, and the questions you can ask.
`trouble.gd` holds the rules for trouble at the line, and `scenes.gd` its looks and controls.
`jail.gd` and `cells.gd` do the same for the jail; `Trouble.arrest()` is the one way to detain someone.
`folk.gd` puts bodies on it, `desk.gd` is the map and the view from above, `hud.gd` is what you see on the ground, `world.gd` builds one area, and `main.gd` moves between the views.

California is the San Diego coast: the patrol road follows the fence down over the bluff to a beach, and the fence ends in the surf.
There is a second way down farther along the bluff.
You can wade in up to your thighs, and no deeper.
`shore` in `walk/data/ca/world.json` lists points on the waterline as `[u, v, up the beach u, up the beach v]`, and `open` says between which of them nothing stands in the way of a landing.
`World.LIMITS` holds how far you can walk, land and look in each area.

The scene is generated.
The scripts in `tools-src/` write everything under `walk/data`, `walk/models`, `walk/tex` and `walk/audio`:

| Script | Makes |
|---|---|
| `world.py` | Ground heights, plant positions and fence line, once per area (`ca`, `tx`, `fl`) |
| `build_site.py` (Blender) | Gatehouse, gate, tent, water stand, palms, ferry, harbor and the two extra skies |
| `surfaces.py` | Boot print, tire tread and cactus textures, and all sounds |
| `get_people.py`, `people_tex.py`, `people.sh` | The people in `cast.json`: download, textures, bodies and movements |
| `card_shot.sh` | Pictures and tests on the Windows graphics card |
| `voices.py` | The spoken lines, from `walk/data/lines.json`, with Kokoro |
| `pack_textures.py` | Game-size copies of the scanned textures |
| `plants.py` (Blender) | Near and far versions of the scanned plants and rocks |
| `build_props.py` (Blender) | Fence, watchtower, SUV, cacti, backpack, jugs, helicopter |
| `get_template.py` | The Windows and browser parts of Godot's export kit |
| `web.sh` | The browser version: `web_slim.py` makes the pictures and voices smaller, `web_head.html` shortens the first load, `web_serve.py` serves it on this computer |
| `online.py` | The public site from the browser version: big files compressed and in pieces, for `wrangler deploy` (see `wrangler.jsonc`) |
| `shots.sh` | Screenshots without a graphics card or a window |

Godot and Blender live in `.tools/` and the downloaded scans in `assets-src/`; neither is in git.

Checks:

- `tools-src/border_test.sh` tests the rules of the border.
- `godot --headless --path walk -s res://balance.gd -- <style> <first seed> <last seed>` plays whole careers in one style (`let_all_in`, `turn_all_back`, `orders`, `balanced`, `nothing`) to check the balance.
  `judge`, `rough` and `wave` are `balanced` with trouble in Texas handled in person: with care, with the taser, or by calling everything fine.
- `godot --headless --path walk -- --selftest` goes through every view and control.
- `BorderCommandWalk.exe -- --bench` prints the frame rate of every area, from above and on the ground; `--bench=ca` does one area.

## License

The code is under the MIT License (see `LICENSE`).
The concept art is not: `preview/map.jpg`, the portraits `preview/vega.jpg`, `preview/dalton.jpg`, `preview/reyes.jpg` and `preview/hayes.jpg`, and the copies of all five in `walk/tex/` are all rights reserved.
The font and the scans keep their own licenses, listed below.

## Credits

Ground, rust, rock and plant scans and the skies are from [Poly Haven](https://polyhaven.com) (CC0, public domain).
The B612 Mono font is under the SIL Open Font License (`walk/fonts/OFL.txt`).
The people and their movements are from the [Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox) library (MIT, `walk/models/people/LICENSE.md`), with the uniforms repainted.
The voices are generated with [Kokoro](https://huggingface.co/hexgrad/Kokoro-82M) (Apache 2.0).
Everything else was made for this project.
