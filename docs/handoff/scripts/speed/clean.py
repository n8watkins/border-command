"""clean.py <since HH:MM> <build>...: results per scene, only from runs with no other job on the card meanwhile"""
import json, sys, re
from datetime import datetime as D
S = "/tmp/claude-1000/s/765598874429/scratchpad/speed/"
jobs = [json.loads(l) for l in open("/home/natkins/.local/state/gpu/jobs.jsonl").read().splitlines()[-400:] if l.startswith("{")]
for j in jobs: j["a"], j["b"] = D.fromisoformat(j["start"]), D.fromisoformat(j["end"])
since = sys.argv[1]
for b in sys.argv[2:]:
    mine = [j for j in jobs if j["label"] == "border-speed" and f"/{b} " in j["cmd"]]
    lines = [json.loads(l) for l in open(S + b + ".jsonl")]
    # results are written in order, so walk back from the last run
    out = {}
    for j in reversed(mine):
        if j["start"][11:16] < since: break
        other = [o["label"] for o in jobs if o is not j and o["a"] < j["b"] and o["b"] > j["a"]]
        n = len(re.search(r"--scenes=(\S+)", j["cmd"]).group(1).split(",")) if "--scenes=" in j["cmd"] else 0
        got, lines = lines[-n:], lines[:-n]
        for d in got: out.setdefault(d["scene"], []).append((d, other))
    for sc, rs in out.items():
        for d, other in reversed(rs):
            print(f"{b:5}{sc:12} mean {d['gap'][0]:5} 99% {d['gap'][2]:5} worst {d['gap'][3]:6} over {d['over']:6}% uneven {d['uneven']:5} load {d.get('load')} {'BESIDE ' + ','.join(sorted(set(other))) if other else 'clean'}")
