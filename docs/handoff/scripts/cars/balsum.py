import glob, re
D = "/tmp/claude-1000/s/765598874429/scratchpad/cars/"
f = lambda x: "%.1f" % (sum(x) / max(1, len(x)))
for st in ("balanced", "builder", "papers", "judge"):
    for w in ("main", "cars"):
        r = [l for n in sorted(glob.glob(D + "bal2-%s-%s-*.txt" % (w, st))) for l in open(n) if l.startswith("RESULT")]
        g = lambda k: [int(re.search(k + r"=(-?\d+)", l).group(1)) for l in r]
        print(st, w, len(r), "good", sum("good=true" in l for l in r), "days", g("days"), "public", f(g("public")), "wash", f(g("washington")), "slipped", f(g("slipped")), g("slipped"), "money", f(g("money")), [re.search("end='(.*)'", l).group(1) for l in r if "good=true" not in l])
