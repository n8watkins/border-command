#!/bin/sh
# gl.sh <run seconds> <hour or -> <shot spec;shot spec> [more args]: pictures with the renderer the browser uses, on the card
cd /home/natkins/worktrees/border-command-cars || exit 1
run=$1; hour=$2; shot=$3; shift 3
set -- "--shot=$shot" "--run=$run" --warm=20 "$@"
[ "$hour" = "-" ] || set -- "$@" "--hour=$hour"
unset WAYLAND_DISPLAY
export GALLIUM_DRIVER=d3d12 MESA_D3D12_DEFAULT_ADAPTER_NAME="RX 7800"
timeout 170 /home/natkins/.local/bin/gpu-run --label border-cars --kind browser-test --tokens 1 --admit-wait 60 -- xvfb-run -a -s "-screen 0 1600x900x24" .tools/Godot_v4.8-stable_linux.x86_64 --path walk --rendering-method gl_compatibility --audio-driver Dummy --resolution 1600x900 -- "$@" 2>&1 | grep -E "SHOT|ERROR|rror:|at: .*gd|gpu-run|OpenGL" | head -30
