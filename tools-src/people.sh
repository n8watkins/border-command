#!/bin/sh
# Rebuilds the people: bodies, and the moves in three files at once. Usage: people.sh [bodies|moves]
cd "$(dirname "$0")/.." || exit 1
b() {
	nice .tools/blender-4.2.23-linux-x64/blender -b --factory-startup -P tools-src/build_people.py -- walk "$@" 2>&1 | grep -E "MADE|MOVE|Error|rror:|File|missing"
}
if [ "$1" != moves ]; then
	b you ortiz bell mother child &
	b worker youth elder reporter camera &
	b cole mother2 mother3 child2 child3 youth2 &
	b youth3 elder2 elder3 worker2 worker3 &
fi
if [ "$1" != bodies ]; then
	b moves:idle,idle_f,look,nervous,nervous_f,walk,walk_f,jog,jog_f &
	b moves:talk,talk_f,plead,plead_m,sad,angry,listen,listen_f &
	b moves:nod,check,radio,point,wave,crouch_in,crouch,crouch_out,report &
fi
wait
