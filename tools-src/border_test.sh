#!/bin/sh
# Checks the rules of the border without drawing anything. A few parts run side by side, at low priority, so the computer stays usable:
# BORDER_JOBS=8 sh tools-src/border_test.sh  runs more of them at once.
# sh tools-src/border_test.sh part <name> <script> [argument]  runs one part.
# Fails when a part fails, and also when one does not get to its end.
cd "$(dirname "$0")/.." || exit 1
G=.tools/Godot_v4.8-stable_linux.x86_64
if [ "$1" = part ]; then  # a part that runs out of time has failed
	{ timeout 300 nice $G --headless --path walk -s "res://$3" -- $4; [ $? = 124 ] && echo "FAIL cut off after 300 seconds"; } 2>&1 | grep -E "PASS|FAIL|BORDER|rror|   at|     " | sed "s/^/[$2] /"
	exit 0
fi
timeout 60 $G --headless --path walk --check-only -s res://border.gd 2>&1 | grep -E "Parse|rror:" && exit 1
{
	for p in trouble both weather rules stakes ends sea child 1 2 3; do  # the longest first
		echo "$p border_test.gd $p"
	done
	for p in news orders papers repeats yours; do
		echo "loop-$p loop_test.gd $p"
	done
	echo "papers papers_test.gd"
	echo "waves waves_test.gd"
	echo "works works_test.gd"
	echo "people people_test.gd"
	echo "truth truth_test.gd"
	echo "voices voices_test.gd"
	echo "record record_test.gd"
	echo "shift shift_test.gd"
	echo "minds minds_test.gd"
	echo "crowd crowd_test.gd"
	for p in rules nights keys; do
		echo "night-$p night_test.gd $p"
	done
} | xargs -P "${BORDER_JOBS:-4}" -L 1 sh tools-src/border_test.sh part |
	awk '{ print } /\] BORDER OK$/ { ok++ } END { if (ok != 29) { print "NOT OK: " 29 - ok " of 29 parts failed or did not finish"; exit 1 } }'
