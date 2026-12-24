cd /tmp/claude-1000/s/765598874429/scratchpad/cars
for r in 1 2; do
echo "cars run $r"
timeout 130 gpu-run --label border-cars --kind browser-test --tokens 1 --admit-wait 60 -- node bench.mjs /home/natkins/worktrees/border-command-cars/build/web 8153 2560 1440 2>&1 | grep -E "BENCH|canvas|rror|avg"
echo "main run $r"
timeout 130 gpu-run --label border-cars-main --kind browser-test --tokens 1 --admit-wait 60 -- node bench.mjs /home/natkins/worktrees/border-command-carsbase/build/web 8154 2560 1440 2>&1 | grep -E "BENCH|canvas|rror|avg"
done
