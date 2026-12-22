#!/bin/sh
# Screenshots on the processor, off the desktop. Usage: shots.sh <out dir/> <size> "<name,ahead,side,yaw,pitch[,spot]>" ...
# Each view runs as its own process, up to 3 at once.
out=$1; size=$2; shift 2
cd "$(dirname "$0")/.." || exit 1
export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json LP_NUM_THREADS=4
printf '%s\n' "$@" | xargs -P 3 -I{} xvfb-run -a -s "-screen 0 ${size}x24" .tools/Godot_v4.8-stable_linux.x86_64 --path walk --audio-driver Dummy --resolution "$size" -- "--shot={}" --warm=8 "--out=$out" 2>&1 | grep -E "SHOT|ERROR|error|at:"
