"""multi.py <edits.py>: E = {file: [(old, new)]}; every old must be there exactly once."""
import runpy, sys
W = "/home/natkins/worktrees/border-command-cars/"
E = runpy.run_path(sys.argv[1])["E"]
done = {}
for f, edits in E.items():
    s = open(W + f).read()
    for a, b in edits:
        assert s.count(a) == 1, (f, s.count(a), a)
        s = s.replace(a, b)
    done[f] = s
for f, s in done.items():
    open(W + f, "w").write(s)
    print("ok", f, len(E[f]))
