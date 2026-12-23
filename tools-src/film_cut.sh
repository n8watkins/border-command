#!/bin/sh
# Turns the recording of film.sh into tools-src/menu/film.mp4 and still.jpg. Usage: film_cut.sh <out dir of film.sh>
# Four moves of nine seconds with a second of each lying over the next; the last runs into the first, so it loops.
cd "$(dirname "$0")/.." || exit 1
set -- "$1" $(sed -n 's/^FILM film[0-9] from \([0-9]*\).*$/\1/p' "$1/film.log")
[ $# = 5 ] || { echo "expected four moves in $1/film.log"; exit 1; }
part() { echo "[0]trim=start_frame=$1:end_frame=$2,setpts=PTS-STARTPTS,scale=1280:720:flags=lanczos,settb=1/30,fps=30[$3]"; }
a=$(($2 + 2)) b=$(($3 + 2)) c=$(($4 + 2)) d=$(($5 + 2))
f="$(part $((a + 30)) $((a + 265)) a);$(part $b $((b + 265)) b);$(part $c $((c + 265)) c);$(part $d $((d + 265)) d);$(part $a $((a + 31)) e)"
x=xfade=transition=fade:duration=1:offset
s=0.166667  # each move is five frames short of nine seconds, so nothing of the next one shows
f="$f;[a][b]$x=$(echo "7 - $s" | bc)[p];[p][c]$x=$(echo "15 - 2 * $s" | bc)[q];[q][d]$x=$(echo "23 - 3 * $s" | bc)[r];[r][e]$x=$(echo "31 - 4 * $s" | bc),format=yuv420p[v]"
ffmpeg -v error -y -i "$1/film.avi" -filter_complex "$f" -map "[v]" -an -c:v libx264 -preset veryslow -crf "${CRF:-25}" -profile:v high -g 150 \
	-colorspace bt709 -color_primaries bt709 -color_trc bt709 -movflags +faststart tools-src/menu/film.mp4 || exit 1
ffmpeg -v error -y -i tools-src/menu/film.mp4 -frames:v 1 -q:v 5 tools-src/menu/still.jpg
ls -l tools-src/menu/film.mp4 tools-src/menu/still.jpg
ffprobe -v error -show_entries stream=codec_name,width,height,nb_frames,duration -of csv=p=0 tools-src/menu/film.mp4
