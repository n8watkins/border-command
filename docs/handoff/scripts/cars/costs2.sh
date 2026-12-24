D=/tmp/claude-1000/s/765598874429/scratchpad/cars
G=/home/natkins/worktrees/border-command-cars/.tools/Godot_v4.8-stable_linux.x86_64
for n in 1 2 3; do for w in /home/natkins/worktrees/border-command-carsbase/walk /home/natkins/worktrees/border-command-cars/walk; do
echo "== $w"; timeout 60 $G --headless --path $w -s $D/cost3.gd 2>&1 | grep -E "_step|tx|rror"; done; done; uptime
