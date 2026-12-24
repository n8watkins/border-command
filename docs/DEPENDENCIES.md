# What the project depends on

"Setup" means that `tools-src/setup.sh` gets it.

## Part of the game

| What | License | Where it comes from |
|---|---|---|
| Godot 4.8 | MIT, with other licenses for libraries inside it | Setup, from Godot's releases on GitHub |
| Microsoft Rocketbox people and movements | MIT | In git, `walk/models/people`; `tools-src/get_people.py` fetches the originals |
| "Generic passenger car pack" by Comrade1280, changed | CC BY 4.0: name the author and link the source | In git, `walk/models`; details in `walk/models/CARS-LICENSE.md` and the README |
| Poly Haven scans and skies | CC0 | In git, reduced |
| Freesound recordings | CC0 | In git; authors in the two `CREDITS.md` files under `walk/audio` |
| B612 Mono, Big Shoulders Display | SIL Open Font License | In git, `walk/fonts` |
| Voices made with Kokoro 82M | Apache 2.0 | In git, as recordings |

## Tools for building and testing

| What | Needed for | Cloud session |
|---|---|---|
| Godot 4.8 and its export parts | everything | Setup |
| rsync, unzip, curl, Python 3.12 or newer | the browser build | Setup |
| Node 22 or newer, playwright-core 1.65.2 | the key test | Setup |
| Chrome or Chromium | the key test | Part of the machine; `CHROME_PATH` elsewhere |
| wrangler 4.171.0 | updating the public site | Setup installs it, but only the owner's PC updates the site |

## Tools for making assets again

The finished assets are in git, so building and testing need none of these.

| What | Needed for | Cloud session |
|---|---|---|
| numpy, scipy, soundfile, Pillow | sounds, music, pictures, ground | `uv run --with-requirements tools-src/requirements.txt` |
| Kokoro through kokoro-onnx 0.6.1, with `kokoro-v1.0.onnx` and `voices-v1.0.bin` | spoken lines | The two files are on the [kokoro-onnx releases page](https://github.com/thewh1teagle/kokoro-onnx/releases) |
| ffmpeg | sounds, the start screen's film | Setup |
| Blender 4.2.23 | models | `sh tools-src/setup.sh assets`; allow `download.blender.org` in the environment's network settings |
| Original scans and recordings | redoing an asset from its source | Allow the site it comes from, such as `polyhaven.com` or `freesound.org` |

## Only on the owner's Windows PC

| What | Why |
|---|---|
| Unreal Engine 5.9 with the MetaHuman Character plugin, MetaHuman Creator Core Data, and Unreal's Python and editor scripting plugins | Makes the lifelike faces for development. It needs Windows, a graphics card and an Epic account. The game itself does not use Unreal. The face files are not in git, because their license is not settled; without them the game shows the Rocketbox people. |
| The Windows graphics card (`card_run.sh`, `card_shot.sh`, `film.sh`, `speed.mjs`) | True frame rates, final pictures and the film. `speed.mjs` needs a browser helper that is not in this repository (`BROWSER_HELPER`). |

## The old version in `preview/`

It loads three.js r128 from cdnjs and the Barlow fonts from Google Fonts.
