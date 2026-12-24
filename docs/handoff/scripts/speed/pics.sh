#!/bin/sh
cd /tmp/claude-1000/s/765598874429/scratchpad/speed || exit 1
for b in s2 t9; do
	sh run.sh $b --pics=/tmp/claude-1000/s/765598874429/scratchpad/speed/q_$b --scenes=pics:tx_line,tx_fence,tx_near,tx_night,tx_night_above,ca_line,ca_fence,ca_near,ca_night,ca_night_above,fl_line,fl_fence,fl_near,fl_far,fl_night,fl_night_above,tx_towers
done
echo finished
