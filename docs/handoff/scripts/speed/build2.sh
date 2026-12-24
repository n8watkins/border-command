#!/bin/sh
# builds today's main as b1 and speed2 as t11
cd /home/natkins/worktrees/border-command-speedbase || exit 1
.tools/Godot_v4.8-stable_linux.x86_64 --headless --path walk --import > /tmp/claude-1000/s/765598874429/scratchpad/speed/import_b1.log 2>&1
sh tools-src/web.sh > /tmp/claude-1000/s/765598874429/scratchpad/speed/web_b1.log 2>&1
cp -a build/web /tmp/claude-1000/s/765598874429/scratchpad/speed/b1
cd /home/natkins/worktrees/border-command-speed || exit 1
.tools/Godot_v4.8-stable_linux.x86_64 --headless --path walk --import > /tmp/claude-1000/s/765598874429/scratchpad/speed/import_t11.log 2>&1
sh tools-src/web.sh > /tmp/claude-1000/s/765598874429/scratchpad/speed/web_t11.log 2>&1
cp -a build/web /tmp/claude-1000/s/765598874429/scratchpad/speed/t11
echo finished
