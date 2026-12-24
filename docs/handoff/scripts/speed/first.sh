#!/bin/sh
# the one approved run of speed2 at the normal frame limit: after 18:22, and when the PC is calm
while [ "$(date +%H%M)" -lt 1822 ]; do sleep 5; done
until [ "$(cut -d. -f1 /proc/loadavg)" -lt 10 ]; do sleep 5; done
flock /tmp/border-heavy.lock python3 -I /tmp/claude-1000/s/765598874429/scratchpad/speed/run2.py t11 --capped --sec=3 --scenes=entry,tx_line,tx_fence,tx_near,ca_fence,fl_fence,tx_night,tools
echo finished
