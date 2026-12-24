#!/bin/sh
# Checks the rules of the border without drawing anything: the parts run side by side.
# Fails when a part fails, and also when one does not get to its end.
cd "$(dirname "$0")/.." || exit 1
G=.tools/Godot_v4.8-stable_linux.x86_64
timeout 20 $G --headless --path walk --check-only -s res://border.gd 2>&1 | grep -E "Parse|rror:" && exit 1
part() {  # name, script, arguments; a part that runs out of time has failed
	{ timeout 300 $G --headless --path walk -s "res://$2" -- $3; [ $? = 124 ] && echo "FAIL cut off after 300 seconds"; } 2>&1 | grep -E "PASS|FAIL|BORDER|rror|   at|     " | sed "s/^/[$1] /"
}
{
	for p in rules stakes ends sea child both trouble weather 1 2 3; do
		part $p border_test.gd $p &
	done
	for p in news orders papers repeats yours; do
		part loop-$p loop_test.gd $p &
	done
	part papers papers_test.gd &
	part waves waves_test.gd &
	part works works_test.gd &
	part cars cars_test.gd &
	part cars-drive cars_test.gd drive &
	part cars-days cars_test.gd days &
	part people people_test.gd &
	wait
} | awk '{ print } /\] BORDER OK$/ { ok++ } END { if (ok != 23) { print "NOT OK: " 23 - ok " of 23 parts failed or did not finish"; exit 1 } }'
