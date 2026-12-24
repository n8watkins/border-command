#!/bin/sh
# the self test of the people part only
cd /home/natkins/worktrees/border-command-talk || exit 1
timeout 560 .tools/Godot_v4.8-stable_linux.x86_64 --headless --path walk -- --selftest="${1:-people}" 2>&1 | grep -E "PASS|FAIL|SCRIPT|rror|SELF|   at|  \[" | grep -v "has the line\|resource.cpp" | head -${2:-90}
