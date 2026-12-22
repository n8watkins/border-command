#!/bin/sh
# Runs on the Windows graphics card, only once the owner has been away 15 minutes.
# The window sits off-screen, silent and unfocusable, and every run ends itself (--quit-after).
# Usage: card_run.sh <minutes to keep trying> <bench|profile|road|wash>...    Results land in shots/card/.
cd "$(dirname "$0")/.." || exit 1
repo=$PWD
win=/mnt/c/Users/natha/AppData/Local/agent-scratch/border-command-walk
mkdir -p "$win" shots/card
cp build/win/BorderCommandWalk.pck "$win/"
for f in Godot_v4.8-stable_win64.exe Godot_v4.8-stable_win64_console.exe; do
	[ -f "$win/$f" ] || cp ".tools/$f" "$win/"
done
cd "$win" || exit 1
n=$1
shift
for step in "$@"; do
	log=$repo/shots/card/$step.log
	case $step in
	road | wash) set -- --resolution 1600x900 --write-movie "$step.avi" --fixed-fps 30 --quit-after 1500 -- "--demo=$step" ;;
	*) set -- --resolution 1920x1080 --quit-after 6000 -- "--$step" ;;
	esac
	while :; do
		gpu-run --label "walk-$step" --kind other --tokens 3 --only-when-idle 15 --max-temp 85 -- \
			./Godot_v4.8-stable_win64_console.exe --main-pack BorderCommandWalk.pck --audio-driver Dummy --position -6000,-6000 "$@" >"$log" 2>&1
		code=$?
		[ "$code" -ne 4 ] && break
		n=$((n - 1))
		[ "$n" -le 0 ] && echo "gave up waiting for the PC to be free" && exit 4
		sleep 60
	done
	[ "$code" -eq 0 ] || { tail -20 "$log"; exit 1; }
	[ -f "$step.avi" ] && mv "$step.avi" "$repo/shots/card/"
	grep -E "BENCH|PROFILE|SCRIPT ERROR|card:|driver events" "$log"
done
