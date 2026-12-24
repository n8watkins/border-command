#!/bin/sh
# the browser runs, one at a time, once the card takes jobs again
D=/tmp/claude-1000/s/765598874429/scratchpad/cars
W=/home/natkins/worktrees/border-command-cars/build/web
until [ "$(date +%H%M)" -ge 1822 ]; do sleep 10; done
echo "== face"
flock /tmp/border-heavy.lock timeout 580 gpu-run --label border-cars --kind browser-test --tokens 1 --admit-wait 120 -- node $D/keysface.mjs $W $D/face 3 2>&1 | cut -c1-420
echo "== cars"
flock /tmp/border-heavy.lock timeout 400 gpu-run --label border-cars --kind browser-test --tokens 1 --admit-wait 120 -- node $D/keyscars.mjs $W $D/keys 2>&1 | cut -c1-300
