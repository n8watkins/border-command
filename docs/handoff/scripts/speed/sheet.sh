#!/bin/sh
# sheet.sh <out> <scene> <scene>: before on top, after below, two scenes beside each other
cd /tmp/claude-1000/s/765598874429/scratchpad/speed || exit 1
out=$1; a=$2; b=$3
ffmpeg -y -loglevel error -i q_s2/$a.png -i q_t9/$a.png -i q_s2/$b.png -i q_t9/$b.png -filter_complex "[0]scale=1000:-1[a];[1]scale=1000:-1[b];[2]scale=1000:-1[c];[3]scale=1000:-1[d];[a][c]hstack[x];[b][d]hstack[y];[x][y]vstack" $out.png
