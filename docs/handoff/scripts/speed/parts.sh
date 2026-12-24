#!/bin/sh
# parts.sh <build> <scenes> <part>...: the same scenes, each time without something
cd /tmp/claude-1000/s/765598874429/scratchpad/speed || exit 1
build=$1; scenes=$2; shift 2
for p in "$@"; do
	echo "without $p"
	sh run.sh $build --sec=4 --args=without=$p --scenes=$scenes 2>&1 | grep "^$build .*fps\|rror" | cut -c1-190
done
