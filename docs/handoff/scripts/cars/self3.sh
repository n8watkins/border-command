cd /home/natkins/worktrees/border-command-cars
for i in 1 2 3; do timeout 560 stdbuf -oL .tools/Godot_v4.8-stable_linux.x86_64 --headless --path walk -- --selftest > /tmp/claude-1000/s/765598874429/scratchpad/cars/self$i.txt 2>&1; grep "FAIL\|SCRIPT\|SELFTEST\|Parse" /tmp/claude-1000/s/765598874429/scratchpad/cars/self$i.txt | cut -c1-300; done
