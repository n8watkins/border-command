#!/bin/sh
# Builds the browser version into build/web from a slimmed copy of the game, so the PC version keeps its full-size pictures.
# Then: python3 tools-src/web_serve.py   and open the address it prints.
cd "$(dirname "$0")/.." || exit 1
mkdir -p build/webproj build/web
rsync -a --delete --exclude .godot walk/ build/webproj/
python3 -I tools-src/web_slim.py build/webproj || exit 1
# what people say in person comes in the background while you play, see walk/voices.gd
rm -rf build/web/voices
mv build/webproj/data/voices build/web/voices
python3 -I tools-src/menu/build.py build/webproj/start.html || exit 1
godot=.tools/Godot_v4.8-stable_linux.x86_64
nice $godot --headless --path build/webproj --import 2>&1 | grep -E "ERROR|rror:"
nice $godot --headless --path build/webproj --export-release Web ../web/index.html 2>&1 | grep -E "ERROR|rror:|at:"
# the start screen shows and plays these by itself, while the game downloads
mkdir -p build/web/menu
cp tools-src/menu/film.mp4 tools-src/menu/still.jpg walk/audio/bed.ogg build/web/menu/
nice $godot --headless --path build/webproj -s res://licenses.gd -- "$PWD/build/web/menu/licenses.txt" 2>&1 | grep -E "ERROR|rror:"
[ -s build/web/menu/licenses.txt ] || { echo "The licenses are missing"; exit 1; }
echo "build/web/voices $(($(cat build/web/voices/*.bin | wc -c) / 1000000)) MB, in the background"
# what a visitor downloads, once the server compresses it
for f in build/web/index.pck build/web/index.wasm; do
	echo "$f $(($(wc -c <"$f") / 1000000)) MB, compressed $(($(gzip -5 -c "$f" | wc -c) / 1000000)) MB"
done
