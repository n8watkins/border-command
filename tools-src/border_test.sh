#!/bin/sh
# Checks the rules of the border without drawing anything: the parts run side by side.
cd "$(dirname "$0")/.." || exit 1
G=.tools/Godot_v4.8-stable_linux.x86_64
timeout 20 $G --headless --path walk --check-only -s res://border.gd 2>&1 | grep -E "Parse|rror:" && exit 1
for p in rules stakes ends trouble 1 2 3; do
	timeout 50 $G --headless --path walk -s res://border_test.gd -- $p 2>&1 | grep -E "PASS|FAIL|BORDER|rror|   at|     " | sed "s/^/[$p] /" &
done
timeout 55 $G --headless --path walk -s res://papers_test.gd 2>&1 | grep -E "PASS|FAIL|BORDER|rror|   at" | sed "s/^/[papers] /" &
wait
