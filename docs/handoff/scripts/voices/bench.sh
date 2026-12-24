#!/bin/sh
# main and the branch in turn, twice
S=/tmp/claude-1000/s/765598874429/scratchpad/talk
one() { for i in 1 2 3; do timeout 118 gpu-run --label border-talk --kind browser-test --tokens 1 --admit-wait 60 -- node $S/pics.mjs $2 8162 $S/pic 1600x900 "--bench=tx" "tx,ground,-3.2,0.9,0,-6=bm" 2>&1 | grep -E "BENCH|rror" | sed "s/^/$1 /" | tee $S/b.tmp; grep -q BENCH $S/b.tmp && return; done; }
for n in 1 2; do
	one main $S/main5/build/web
	one talk /home/natkins/worktrees/border-command-talk/build/web
done
uptime
