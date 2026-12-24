#!/bin/sh
# refresh the list of classes, then look for parse errors in the scripts named (or the main ones)
cd /home/natkins/worktrees/border-command-talk || exit 1
G=.tools/Godot_v4.8-stable_linux.x86_64
timeout 170 $G --headless --path walk --import 2>&1 | grep -E "rror" | sort -u | head -5
for f in ${*:-border.gd folk.gd person.gd meet.gd chat.gd stories.gd scenes.gd shore.gd main.gd}; do
	timeout 60 $G --headless --path walk --check-only -s "res://$f" 2>&1 | grep -A1 "Parse Error" | grep -v "Could not parse\|Could not resolve\|^--" | head -8
done
