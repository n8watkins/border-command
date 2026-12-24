"""Per voice: sentences and guessed seconds in a list, and how many are already spoken. left.py <say.json>; also the longest groups that differ in one word."""
import collections, hashlib, json, os, re, sys
S = "/tmp/claude-1000/s/765598874429/scratchpad/talk/"
src = open(S + "new/voices_people.py").read()
ns = {}
exec(src[src.index("CAST = {"):src.index("TOP =")], ns)
say = json.load(open(sys.argv[1]))
names = set(re.findall(r'"([A-Z][a-z]+)"', open("/home/natkins/worktrees/border-command-talk/walk/papers.gd").read())) | {"Lina", "Nina", "Salma", "Maya", "Sara", "Mina", "Leo", "Oscar", "Theo", "Max", "Gabriel", "Adam"}
A = B = 0
G = collections.Counter()
for v in say:
    n = done = sec = left = 0
    for t, r in say[v].items():
        s = (0.35 + len(t) * 0.06) * 0.86
        f = S + "spoken/%s/%s" % (v, hashlib.sha1(repr((ns["CAST"][v], ns["READ"][r], ns["LEVEL"], t)).encode()).hexdigest()[:16])
        n += 1; sec += s
        if os.path.exists(f + ".npy"): done += 1
        else: left += s
        k = re.sub(r"\d+(st|nd|rd|th)?", "9", t)
        k = " ".join("N" if w.strip(".,!?'s") in names or w.strip(".,!?") in names else w for w in k.split())
        k = re.sub(r"(January|February|March|April|May|June|July|August|September|October|November|December)", "M", k)
        G[k] += s
    A += sec; B += left
    print("%-7s %4d sentences %4.0f s, %4d done, %4.0f s left" % (v, n, sec, done, left))
print("all %.0f s, %.1f MB at 3.45 kB/s, left %.0f s" % (A, A * 3450 / 1e6, B))
for k, s in G.most_common(25): print("%5.0f s  %s" % (s, k))
