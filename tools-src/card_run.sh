#!/bin/sh
# Frame rate and demo clip on the Windows graphics card, only once the owner has been away 15 minutes.
# The window sits off-screen, silent and unfocusable, and every run ends itself (--quit-after).
# Results land in shots/card/. Usage: card_run.sh [how many times to check, one a minute]
cd "$(dirname "$0")/.." || exit 1
win=/mnt/c/Users/natha/AppData/Local/agent-scratch/border-command-walk
mkdir -p "$win" shots/card
cp build/win/BorderCommandWalk.exe build/win/BorderCommandWalk.pck "$win/"
cp .tools/Godot_v4.8-stable_win64.exe .tools/Godot_v4.8-stable_win64_console.exe "$win/"
cd "$win" || exit 1
repo=$OLDPWD
n=${1:-180}
step() { # label, command...: retries while the owner is at the PC
	label=$1
	shift
	while [ "$n" -gt 0 ]; do
		gpu-run --label "$label" --kind other --tokens 3 --only-when-idle 15 --max-temp 85 -- "$@" >"$repo/shots/card/$label.log" 2>&1
		code=$?
		[ "$code" -ne 4 ] && return "$code"
		n=$((n - 1))
		sleep 60
	done
	echo "gave up waiting for the PC to be free"
	exit 4
}
godot=./Godot_v4.8-stable_win64_console.exe
off="--main-pack BorderCommandWalk.pck --audio-driver Dummy --position -6000,-6000"
step walk-bench $godot $off --resolution 1920x1080 --quit-after 6000 -- --bench || { tail -20 "$repo/shots/card/walk-bench.log"; exit 1; }
grep BENCH "$repo/shots/card/walk-bench.log"
for part in road wash; do
	step "walk-clip-$part" $godot $off --resolution 1280x720 --write-movie "$part.avi" --fixed-fps 30 --quit-after 1500 -- "--demo=$part" || { tail -20 "$repo/shots/card/walk-clip-$part.log"; exit 1; }
	mv "$part.avi" "$repo/shots/card/"
done
ls -la "$repo/shots/card"
