# Border Command

Two tests of the game described in the Border Command PRD.

- `preview/`: the ten-minute browser version of the command game (plain files, no build step).
- `walk/`: a first-person bodycam walk along the fence, in Godot 4.8.

## The walk

Controls: WASD to walk, Shift to jog, mouse to look, E to inspect, Esc for the menu (sway, camera effects, picture quality), F11 for full screen.

The scene is generated.
The scripts in `tools-src/` write everything under `walk/data`, `walk/models`, `walk/tex` and `walk/audio`:

| Script | Makes |
|---|---|
| `world.py` | Ground heights, plant positions, fence line, boot prints |
| `surfaces.py` | Boot print, tire tread and cactus textures, and all sounds |
| `get_people.py`, `people_tex.py`, `people.sh` | The people in `cast.json`: download, textures, bodies and movements |
| `card_shot.sh` | Pictures and tests on the Windows graphics card |
| `voices.py` | The spoken lines, from `walk/data/lines.json`, with Kokoro |
| `pack_textures.py` | Game-size copies of the scanned textures |
| `plants.py` (Blender) | Near and far versions of the scanned plants and rocks |
| `build_props.py` (Blender) | Fence, watchtower, SUV, cacti, backpack, jugs, helicopter |
| `get_template.py` | The Windows part of Godot's export kit |
| `shots.sh` | Screenshots without a graphics card or a window |

Godot and Blender live in `.tools/` and the downloaded scans in `assets-src/`; neither is in git.

Checks: `godot --headless --path walk -- --selftest` plays the whole walk and checks the rules.
`BorderCommandWalk.exe -- --bench` prints the frame rate at three places.

## Controls of the walk

WASD walks, Shift jogs, the mouse looks, E inspects or talks, Esc pauses.
Hold Q for the order wheel, move the mouse to a slice and let go.
Look at one agent first to order only that one.

## License

The code is under the MIT License (see `LICENSE`).
The concept art is not: `preview/map.jpg`, the portraits `preview/vega.jpg`, `preview/dalton.jpg`, `preview/reyes.jpg` and `preview/hayes.jpg`, and `walk/tex/vega.jpg` are all rights reserved.
The font and the scans keep their own licenses, listed below.

## Credits

Ground, rust, rock and plant scans and the sky are from [Poly Haven](https://polyhaven.com) (CC0, public domain).
The B612 Mono font is under the SIL Open Font License (`walk/fonts/OFL.txt`).
The people and their movements are from the [Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox) library (MIT, `walk/models/people/LICENSE.md`), with the uniforms repainted.
The voices are generated with [Kokoro](https://huggingface.co/hexgrad/Kokoro-82M) (Apache 2.0).
Everything else was made for this project.
