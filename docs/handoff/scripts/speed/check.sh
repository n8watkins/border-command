#!/bin/sh
# the headless checks of speed2, one after the other
cd /home/natkins/worktrees/border-command-speed || exit 1
timeout 900 .tools/Godot_v4.8-stable_linux.x86_64 --headless --path walk -- --selftest > /tmp/claude-1000/s/765598874429/scratchpad/speed/selftest.log 2>&1
echo "selftest exit $?"
sh tools-src/border_test.sh > /tmp/claude-1000/s/765598874429/scratchpad/speed/border.log 2>&1
echo "border_test exit $?"
echo finished
