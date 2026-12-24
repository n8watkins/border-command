"""Trust when agents bring water to people in cars sooner: dry.py 0.42 0.3 0.2"""
import re, statistics, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
D = "/tmp/claude-1000/s/765598874429/scratchpad/cars/"
G = "/home/natkins/projects/apps/border-command/.tools/Godot_v4.8-stable_linux.x86_64"
subprocess.run(["mkdir", "-p", D + "dry"], check=True)
W = {"main": "/home/natkins/worktrees/border-command-carsbase/walk/"}
for c in sys.argv[1:]:
    W[c] = "/home/natkins/worktrees/border-command-cars/walk/"
for c, src in W.items():
    subprocess.run(["rsync", "-a", "--delete", src, D + "snap-dry" + c + "/"], check=True)
    if c != "main":
        p = D + "snap-dry" + c + "/border.gd"
        s = open(p).read()
        k = "return g.thirst > 0.42)"
        assert s.count(k) == 1
        open(p, "w").write(s.replace(k, "return g.thirst > (%s if g.seated else 0.42))" % c))


def one(j):
    c, st, a = j
    r = subprocess.run([G, "--headless", "--path", D + "snap-dry" + c, "-s", D + "why.gd", "--", st, ",".join(str(a + i) for i in range(4))], capture_output=True, text=True)
    t = "\n".join(l for l in r.stdout.splitlines() if "WHY" in l)
    open(D + "dry/%s-%s-%d.txt" % j, "w").write(t)
    return j, t


jobs = [(c, st, a) for a in (1, 5, 101) for st in ("judge", "balanced") for c in W]
with ThreadPoolExecutor(6) as p:
    res = list(p.map(one, jobs))
for c in W:
    ends, help_, line = [], [], []
    for (d, st, a), t in res:
        if d == c:
            ends += [int(x) for x in re.search(r"ends \[(.*?)\]", t)[1].split(",")]
            line.append(int(re.search(r"tx (\d+)", t)[1]))
            help_ += [float(m) for m, n in re.findall(r"([\d.]+) times\s+border.gd:(\d+) _agent", t)][:1]
    print("%s: trust %.1f (sd %.0f, n %d) %s, water %.0f a week, Texas line over 8 %.0f s" % (c, statistics.mean(ends), statistics.pstdev(ends), len(ends), ends, statistics.mean(help_), statistics.mean(line)), flush=True)
