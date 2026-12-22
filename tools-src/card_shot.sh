#!/bin/sh
# Builds the game and runs it a few times on the Windows graphics card: off-screen, silent, and each run ends itself.
# Usage: card_shot.sh <out dir> "<arguments>"...     PNGs the runs write to the current folder land in <out dir>.
# Set NOBUILD=1 to reuse the last build.
cd "$(dirname "$0")/.." || exit 1
repo=$PWD
win=/mnt/c/Users/natha/AppData/Local/agent-scratch/border-command-walk
out=$1
shift
mkdir -p "$out" "$win"
if [ -z "$NOBUILD" ]; then
	nice .tools/Godot_v4.8-stable_linux.x86_64 --headless --path walk --export-release Windows ../build/win/BorderCommandWalk.exe 2>&1 | grep -E "ERROR|rror:|at:" | head
	ok=
	for i in 1 2 3; do
		rsync --inplace --whole-file build/win/BorderCommandWalk.pck "$win/" && cmp build/win/BorderCommandWalk.pck "$win/BorderCommandWalk.pck" && ok=1 && break
	done
	[ "$ok" ] || { echo "copy failed"; exit 1; }
fi
touch "$out/.start"
cd "$win" || exit 1
for a in "$@"; do
	# shellcheck disable=SC2086
	gpu-run --label walk-shot --kind other --tokens 1 --max-temp 85 --admit-wait 120 -- \
		./Godot_v4.8-stable_win64_console.exe --main-pack BorderCommandWalk.pck --audio-driver Dummy --position -6000,-6000 --resolution 1600x900 --quit-after 4000 $a 2>&1 |
		grep -E "SHOT|PASS|FAIL|SELFTEST|BENCH|PROFILE|SCRIPT|ERROR|  at:|not started|driver events: [^n]" | grep -v "still in use"
done
find . -maxdepth 1 -name "*.png" -newer "$repo/$out/.start" -exec cp {} "$repo/$out/" \;
rm "$repo/$out/.start"
