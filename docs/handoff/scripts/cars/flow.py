import subprocess, sys
from concurrent.futures import ThreadPoolExecutor
G = "/home/natkins/projects/apps/border-command/.tools/Godot_v4.8-stable_linux.x86_64"
W = {"cars": "/home/natkins/worktrees/border-command-cars/walk", "main": "/home/natkins/worktrees/border-command-carsbase/walk"}


def one(j):
    r = subprocess.run([G, "--headless", "--path", W[j[0]], "-s", "/tmp/claude-1000/s/765598874429/scratchpad/cars/flow.gd", "--", str(j[1])], capture_output=True, text=True)
    return j[0] + " " + "\n".join(l for l in (r.stdout + r.stderr).splitlines() if "FLOW" in l or "SCRIPT" in l)


names = sys.argv[1].split(",")
with ThreadPoolExecutor(3) as p:
    for l in p.map(one, [(n, s) for s in map(int, sys.argv[2].split(",")) for n in names]):
        print(l, flush=True)
