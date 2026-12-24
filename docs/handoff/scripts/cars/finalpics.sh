#!/bin/sh
# the pictures for the report, from the same places as before
D=/tmp/claude-1000/s/765598874429/scratchpad/cars
F=$D/final
until [ "$(date +%H%M)" -ge 1822 ]; do sleep 10; done
flock /tmp/border-heavy.lock sh $D/gl.sh 4 11 "$F/queue-day,tx,ground,24,-15.4,90,-3,queue 14,clear;$F/queue-front,tx,ground,8,-15.4,-70,-3,queue 14,clear;$F/above-day,tx,area,14,-18,0,0,queue 14,clear;$F/drive-seat,tx,ground,-9.3,110,0,-3,drive seat;$F/drive-behind,tx,ground,-9.3,110,0,-3,drive behind"
flock /tmp/border-heavy.lock sh $D/gl.sh 4 21.5 "$F/queue-night,tx,ground,8,-15.4,-70,-3,queue 14,clear;$F/queue-night-back,tx,ground,24,-15.4,90,-3,queue 14,clear;$F/drive-night,tx,ground,-9.3,110,0,-3,drive behind,clear"
flock /tmp/border-heavy.lock sh $D/gl.sh 4 14 "$F/dust-storm,tx,ground,22,-15.4,90,-3,queue 14,dust:1+wind:1;$F/dust-storm-front,tx,ground,8,-15.4,-70,-3,queue 14,dust:1+wind:1"
flock /tmp/border-heavy.lock sh $D/gl.sh 75 11 "$F/secondary,tx,ground,-13.5,-12,-215,-4;$F/secondary-above,tx,area,-20,-19,30,-20"
