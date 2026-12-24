#!/usr/bin/env python3
"""Plays many weeks in many styles, side by side, on a throwaway copy of the rules.

  python3 tools-src/balance/run.py                          a quick look: 4 styles, 1 seed, about a minute
  python3 tools-src/balance/run.py --styles all --seeds 1-12 --out weeks.jsonl      the study
  python3 tools-src/balance/run.py --change water ...       the same weeks with one of the CHANGES in changes.py

Weeks that are already in --out are not played again, so a run can be stopped and gone on with.
"""
import argparse, json, os, shutil, subprocess, sys, tempfile, threading
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from changes import CHANGES

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
GODOT = os.environ.get("GODOT", str(ROOT / ".tools/Godot_v4.8-stable_linux.x86_64"))
STYLES = ["nothing", "set_once", "let_all_in", "approve", "stamp_only", "stamp", "fine", "turn_all_back", "refuse", "shut", "orders", "change", "press",
          "balanced", "builder", "casual", "cameras", "crew", "spender", "splurge", "lavish", "miser", "careless",
          "judge", "wave", "rough", "papers", "hunch", "random", "no_news", "no_orders", "no_money"]


def copy_rules(to, names):
    """The scripts of walk/ and nothing else, with the changes put in. Every change has to fit exactly once."""
    walk = ROOT / "walk"
    (to / ".godot").mkdir(parents=True)
    for f in walk.glob("*.gd"):
        shutil.copy(f, to)
    shutil.copy(HERE / "weeks.gd", to)  # so that editing it does not disturb a long run
    shutil.copy(walk / "project.godot", to)
    shutil.copy(walk / ".godot/global_script_class_cache.cfg", to / ".godot")
    for name in names:
        for file, old, new in CHANGES[name]["edits"]:
            text = (to / file).read_text()
            if text.count(old) != 1:
                sys.exit(f"{name}: found {text.count(old)} times in {file}: {old}")
            if old.count("\n") != new.count("\n"):
                sys.exit(f"{name}: keep the number of lines, the trust table goes by them")
            (to / file).write_text(text.replace(old, new))


def seeds(text):
    a, _, b = text.partition("-")
    return range(int(a), int(b or a) + 1)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--styles", default="nothing,balanced,cameras,stamp")
    p.add_argument("--modes", default="normal")
    p.add_argument("--seeds", default="1")
    p.add_argument("--change", default="", help="one of changes.py, or several with a plus")
    p.add_argument("--out", default="")
    p.add_argument("--jobs", type=int, default=os.cpu_count())
    o = p.parse_args()
    styles = STYLES if o.styles == "all" else o.styles.split(",")
    done, out = set(), None
    if o.out:
        if Path(o.out).exists():
            done = {(q["change"], q["style"], q["mode"], q["seed"]) for q in map(json.loads, open(o.out))}
        out = open(o.out, "a")
    # seed by seed, so a run that is stopped has every style equally often
    todo = [(st, m, s) for s in seeds(o.seeds) for m in o.modes.split(",") for st in styles if (o.change, st, m, s) not in done]
    lock, bad = threading.Lock(), []
    with tempfile.TemporaryDirectory(prefix="border-balance-") as tmp:
        copy = Path(tmp) / "walk"
        copy_rules(copy, [c for c in o.change.split("+") if c])

        def play(job):
            st, m, s = job
            r = subprocess.run(["nice", GODOT, "--headless", "--path", str(copy), "-s", "res://weeks.gd", "--", st, m, str(s), str(s)],
                               capture_output=True, text=True, timeout=600)
            line = [x[5:] for x in r.stdout.splitlines() if x.startswith("WEEK ")]
            with lock:
                if len(line) != 1 or "SCRIPT ERROR" in r.stderr + r.stdout:
                    bad.append(job)
                    print("FAILED", job, (r.stderr + r.stdout)[-1500:], file=sys.stderr)
                    return
                q = json.loads(line[0])
                q["change"] = o.change
                if out:
                    out.write(json.dumps(q) + "\n")
                    out.flush()
                print(f"{o.change or '-':10} {m:6} {st:13} {s:3}  day {q['days']}  public {q['public']:5} washington {q['washington']:5} towns {q['towns']} money {q['money']}  {q['end']}", flush=True)

        with ThreadPoolExecutor(o.jobs) as pool:
            list(pool.map(play, todo))
    sys.exit(f"{len(bad)} weeks failed" if bad else 0)


if __name__ == "__main__":
    main()
