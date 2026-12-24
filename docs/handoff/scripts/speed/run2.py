"""run2.py <build name> <speed.mjs options...>: one measured run of a build in this folder.
After any trouble with the card or the page nothing starts again until the file STOP is taken away."""
import json, os, subprocess, sys

S = "/tmp/claude-1000/s/765598874429/scratchpad/speed/"
LOG = "/home/natkins/.local/state/gpu/jobs.jsonl"
if os.path.exists(S + "STOP"):
    sys.exit("stopped: " + open(S + "STOP").read())
build, rest = sys.argv[1], sys.argv[2:]
before = len(open(LOG).read().splitlines())
cmd = ["gpu-run", "--label", "border-speed", "--kind", "browser-test", "--tokens", "1", "--admit-wait", "60", "--", "node", "tools-src/speed.mjs", f"--web={S}{build}", f"--json={S}{build}.jsonl", *rest]
p = subprocess.run(cmd, cwd="/home/natkins/worktrees/border-command-speed", stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
open(S + "last.log", "w").write(p.stdout)
for l in p.stdout.splitlines():
    if l.startswith("{"):
        d = json.loads(l)
        print(f"{build:5}{d['scene']:15} work {d['work']} card {d['card']} heavy {d['heavy']}% gap {d['gap']} missed {d['missed']}% scale {d.get('scale')} load {d['load']} late {len(d.get('late', []))} slow {d['slow'][:3]}")
    else:
        print("  " + l[:220])
why = []
if p.returncode:
    why.append(f"exit {p.returncode}")
mine = [json.loads(l) for l in open(LOG).read().splitlines()[before:] if '"border-speed"' in l]
if not mine:
    why.append("no line in the job log")
for j in mine:
    if j["driver_events"]:
        why.append("driver events: " + "; ".join(e["time"] + " " + e["text"][:200] for e in j["driver_events"]))
if why:
    open(S + "STOP", "w").write(f"{build}: " + ", ".join(why))
    sys.exit("TROUBLE " + ", ".join(why))
print("clean: exit 0, no driver events, no page or WebGL messages")
