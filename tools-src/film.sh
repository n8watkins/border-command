#!/bin/sh
# Records the camera moves of the start screen on the Windows graphics card: off-screen, silent, and it ends itself.
# Usage: film.sh <out dir> [stills]      stills only saves the first and last picture of each move.
# Then:  film_cut.sh <out dir>           makes the film and its still in tools-src/menu/.
# Set NOBUILD=1 to reuse the last build.
cd "$(dirname "$0")/.." || exit 1
repo=$PWD
win=/mnt/c/Users/natha/AppData/Local/agent-scratch/border-command-menu
out=$1
mkdir -p "$out" "$win" build/win
if [ -z "$NOBUILD" ]; then
	nice .tools/Godot_v4.8-stable_linux.x86_64 --headless --path walk --export-release Windows ../build/win/BorderCommandWalk.exe 2>&1 | grep -E "ERROR|rror:|at:" | head
	rsync --inplace --whole-file build/win/BorderCommandWalk.pck "$win/"
fi
for f in Godot_v4.8-stable_win64.exe Godot_v4.8-stable_win64_console.exe; do
	[ -f "$win/$f" ] || cp ".tools/$f" "$win/"
done
moves=$(grep -v '^#' tools-src/film.txt | paste -sd ';')
cd "$win" || exit 1
if [ "$2" = stills ]; then set -- --quit-after 9000 -- --stills; else set -- --write-movie film.avi --fixed-fps 30 --quit-after 3000 --; fi
gpu-run --label border-film --kind other --tokens 1 --max-temp 85 --admit-wait 120 -- \
	./Godot_v4.8-stable_win64_console.exe --main-pack BorderCommandWalk.pck --audio-driver Dummy --position -6000,-6000 --resolution 1600x900 "$@" "--film=$moves" 2>&1 |
	tee "$repo/$out/film.log" | grep -E "SHOT|FILM|DONE|SCRIPT|ERROR|  at:|not started|driver events: [^n]" | grep -v "still in use"
cd "$repo" || exit 1
find "$win" -maxdepth 1 \( -name "film*.png" -o -name film.avi \) -exec cp {} "$out/" \;
