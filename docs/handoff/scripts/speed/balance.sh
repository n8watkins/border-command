#!/bin/sh
# whole careers, seeds 1 to 6, on today's main and on speed2: the rules must give the same
cd /home/natkins/worktrees/border-command-speedbase || exit 1
.tools/Godot_v4.8-stable_linux.x86_64 --headless --path walk -s res://balance.gd -- balanced 1 6 > /tmp/claude-1000/s/765598874429/scratchpad/speed/balance_main.txt 2>&1
cd /home/natkins/worktrees/border-command-speed || exit 1
.tools/Godot_v4.8-stable_linux.x86_64 --headless --path walk -s res://balance.gd -- balanced 1 6 > /tmp/claude-1000/s/765598874429/scratchpad/speed/balance_speed2.txt 2>&1
cmp /tmp/claude-1000/s/765598874429/scratchpad/speed/balance_main.txt /tmp/claude-1000/s/765598874429/scratchpad/speed/balance_speed2.txt && echo "balance the same"
echo finished
