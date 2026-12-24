#!/bin/sh
# Gets everything a clean Linux computer needs to build and test the game. Safe to run again: it skips what is there.
# sh tools-src/setup.sh          Godot, the export parts, Node packages, and the project's first import
# sh tools-src/setup.sh assets   the same, and Blender, for making models again (1.3 GB)
# Only for making sounds, voices and pictures again: uv run --with-requirements tools-src/requirements.txt python tools-src/<script>
cd "$(dirname "$0")/.." || exit 1
ver=4.8
godot=.tools/Godot_v$ver-stable_linux.x86_64
sum=3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b
mkdir -p .tools

need=
for p in rsync unzip curl python3 ffmpeg; do
	command -v $p >/dev/null || need="$need $p"
done
if [ "$need" ]; then
	[ "$(id -u)" = 0 ] || { echo "Install these first:$need"; exit 1; }
	# shellcheck disable=SC2086
	apt-get update -qq && apt-get install -y -qq $need >/dev/null || exit 1
fi

if [ ! -x $godot ]; then
	curl -fsSL -o $godot.zip https://github.com/godotengine/godot/releases/download/$ver-stable/Godot_v$ver-stable_linux.x86_64.zip || exit 1
	echo "$sum  $godot.zip" | sha512sum -c --quiet || exit 1
	unzip -q -o $godot.zip -d .tools && rm $godot.zip && chmod +x $godot || exit 1
fi
if [ ! -s .tools/templates/web_nothreads_release.zip ]; then
	python3 -I tools-src/get_template.py $ver .tools/templates || exit 1
fi
if command -v npm >/dev/null; then
	[ -d node_modules/playwright-core ] || npm ci --no-audit --no-fund || exit 1
else
	echo "No Node here: the browser tests and wrangler will not run"
fi
if [ "$1" = assets ] && [ ! -x .tools/blender-4.2.23-linux-x64/blender ]; then
	curl -fsSL https://download.blender.org/release/Blender4.2/blender-4.2.23-linux-x64.tar.xz | tar -xJ -C .tools || exit 1
fi
# new classes and pictures are only known after an import
$godot --headless --path walk --import >.tools/import.log 2>&1 || { tail -20 .tools/import.log; exit 1; }
$godot --version
echo "Ready"
