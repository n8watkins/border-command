#!/bin/sh
cd /tmp/claude-1000/s/765598874429/scratchpad/cars || exit 1
timeout 290 gpu-run --label border-cars --kind browser-test --tokens 1 --admit-wait 60 -- node clip.mjs /home/natkins/worktrees/border-command-cars/build/web /tmp/claude-1000/s/765598874429/scratchpad/cars/clip 2>&1 | cut -c1-190
ffmpeg -v error -y -i clip/clip.webm -vf "fps=30,scale=1280:720" -c:v libx264 -preset slow -crf 23 -pix_fmt yuv420p -movflags +faststart -an clip/clip.mp4
ffprobe -v error -show_entries format=duration,size -of csv clip/clip.mp4
ffmpeg -v error -y -i clip/clip.mp4 -vf "fps=0.5,scale=640:-1,tile=3x4" -frames:v 1 clip/sheet.png
echo finished
