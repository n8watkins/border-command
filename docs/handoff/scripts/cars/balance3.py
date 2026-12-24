"""balance.py: seeds 1-8 of four styles on both branches, three at a time, from copies that nobody edits."""
import subprocess
from concurrent.futures import ThreadPoolExecutor
D = "/tmp/claude-1000/s/765598874429/scratchpad/cars/"
G = "/home/natkins/projects/apps/border-command/.tools/Godot_v4.8-stable_linux.x86_64"
for name, src in (("cars", "/home/natkins/worktrees/border-command-cars/walk/"), ("main", "/home/natkins/worktrees/border-command-carsbase/walk/")):
    subprocess.run(["rsync", "-a", "--delete", src, D + "snap-" + name + "/"], check=True)


def one(job):
    name, style, a, b = job
    with open(D + f"bal3-{name}-{style}-{a}.txt", "w") as f:
        subprocess.run(["nice", G, "--headless", "--path", D + "snap-" + name, "-s", "res://balance.gd", "--", style, str(a), str(b)], stdout=f, stderr=subprocess.STDOUT)
    print("done", job, flush=True)


jobs = [(n, s, a, a + 1) for a in (1, 3) for s in ("balanced", "judge") for n in ("cars", "main")]
with ThreadPoolExecutor(3) as pool:
    list(pool.map(one, jobs))
