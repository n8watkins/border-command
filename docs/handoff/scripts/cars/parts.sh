#!/bin/sh
# parts.sh <worktree> <script:arg> ... : single test parts side by side, up to 540 s each
cd "$1" || exit 1
shift
for p in "$@"; do
	f=${p%%:*}; a=${p#*:}
	( s=$(date +%s); timeout 540 .tools/Godot_v4.8-stable_linux.x86_64 --headless --path walk -s "res://$f" -- $a 2>&1 | grep -E "FAIL|BORDER|SCRIPT|rror:|   at.*gd" | cut -c1-260 | sed "s/^/[$f $a] /"; e=$(date +%s); echo "[$f $a] took $((e - s)) s" ) &
done
wait
