"""Adds up why/*.txt: public trust by cause, main against cars. Line numbers become names by the text of the line."""
import collections, glob, re, statistics
D = "/tmp/claude-1000/s/765598874429/scratchpad/cars/"
src = {w: {f: open(D + "snap-" + w + "/" + f).read().splitlines() for f in ("border.gd", "trouble.gd", "stakes.gd", "newsroom.gd", "jail.gd", "waves.gd")} for w in ("main", "cars")}
ends, tot, n = collections.defaultdict(list), collections.defaultdict(lambda: [0.0, 0.0]), collections.Counter()
for f in glob.glob(D + "why/*.txt"):
    w, st = f.split("/")[-1].split("-")[:2]
    t = open(f).read()
    if "ends" not in t:
        continue
    e = [int(x) for x in re.search(r"ends \[(.*?)\]", t)[1].split(",")]
    ends[w, st] += e
    ov = dict(re.findall(r'"(\w\w) (\d+)"', t))
    n[w] += 1
    for k in ov:
        tot[w, "line over 8, seconds " + k][0] += int(ov[k])
    for a, c, file, line, fn in re.findall(r"WHY\s+(-?[\d.]+) a week,\s+([\d.]+) times\s+(\w+\.gd):(\d+) (\w+)", t):
        text = src[w].get(file, {})
        text = text[int(line) - 1].strip()[:60] if text else line
        q = tot[w, fn + " " + text]
        q[0] += float(a)
        q[1] += float(c)
for st in sorted({k[1] for k in ends}):
    print(st, *("%s %.1f (sd %.0f, n %d)" % (w, statistics.mean(ends[w, st]), statistics.pstdev(ends[w, st]), len(ends[w, st])) for w in ("main", "cars") if ends[w, st]))
keys = {k[1] for k in tot}
rows = [(tot["cars", k][0] / n["cars"] - tot["main", k][0] / n["main"], k) for k in keys]
for d, k in sorted(rows, key=lambda r: -abs(r[0]))[:22]:
    print("%+7.1f  main %7.1f (%5.0f)  cars %7.1f (%5.0f)  %s" % (d, tot["main", k][0] / n["main"], tot["main", k][1] / n["main"], tot["cars", k][0] / n["cars"], tot["cars", k][1] / n["cars"], k))
