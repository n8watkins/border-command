"""table.py <since HH:MM> <before> <after>: medians per scene from runs with no other job on the card; pools frames' shares"""
import json, sys, re, statistics as st
from datetime import datetime as D
S = "/tmp/claude-1000/s/765598874429/scratchpad/speed/"
jobs = [json.loads(l) for l in open("/home/natkins/.local/state/gpu/jobs.jsonl").read().splitlines()[-600:] if l.startswith("{")]
for j in jobs: j["a"], j["b"] = D.fromisoformat(j["start"]), D.fromisoformat(j["end"])
res = {}
for b in sys.argv[2:]:
    lines = [json.loads(l) for l in open(S + b + ".jsonl")]
    for j in reversed([j for j in jobs if j["label"] == "border-speed" and f"/{b} " in j["cmd"] and "--scenes=" in j["cmd"]]):
        if j["start"][11:16] < sys.argv[1]: break
        want = re.search(r"--scenes=(\S+)", j["cmd"]).group(1).split(",")
        got = []
        while lines and lines[-1]["scene"] in want and lines[-1]["scene"] not in [g["scene"] for g in got]: got.append(lines.pop())
        clean = not any(o is not j and o["a"] < j["b"] and o["b"] > j["a"] for o in jobs)
        for d in got: res.setdefault(d["scene"], {}).setdefault(b, []).append((d, clean))
print("scene            before: mean 99% over | after: mean 99% over  (clean runs b/a, load range)")
for sc, r in res.items():
    row = f"{sc:16}"
    info = []
    for b in sys.argv[2:]:
        rs = r.get(b, [])
        ok = [d for d, c in rs if c]
        use = ok or [d for d, c in rs]
        if use: row += f" | {st.median(d['gap'][0] for d in use):5.1f} {st.median(d['gap'][2] for d in use):5.1f} {st.median(d['over'] for d in use):6.2f}% best99 {min(d['gap'][2] for d in use):5.1f} un {st.median(d['uneven'] for d in use):4.1f}"
        info.append(f"{len(ok)}/{len(rs)} load {min((d.get('load') or 0 for d in use), default=0)}-{max((d.get('load') or 0 for d in use), default=0)}")
    print(row, info)
