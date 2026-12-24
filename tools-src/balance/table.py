#!/usr/bin/env python3
"""Tables from the weeks run.py played.

  python3 tools-src/balance/table.py weeks.jsonl [more.jsonl]                how each style ends
  python3 tools-src/balance/table.py weeks.jsonl --trust public balanced      where a style's trust comes from, points a day
  python3 tools-src/balance/table.py weeks.jsonl --days balanced              evening by evening
  python3 tools-src/balance/table.py weeks.jsonl --csv results.csv            one line a week
"""
import argparse, collections, csv, json

FIRED = {"Washington removed you": "Washington", "The public gave up on you": "public", "The towns could not carry it": "towns"}
# what each line of the rules is, by file, function and a word on the line it moved trust from
NAMES = {
    ("border", "_agent"): "water handed out by agents", ("newsroom", "promise"): "news: promised a change", ("newsroom", "_break"): "news: broke a promise",
    ("border", "answer"): "news: stood by it, or no answer", ("stakes", "choose"): "reports answered", ("waves", "_close"): "waves that went well",
    ("stakes", "day_end"): "Washington's orders", ("stakes", "sea"): "people at sea", ("jail", "_review"): "jail", ("jail", "let_go"): "jail", ("papers", "tell"): "papers you checked",
}


def source(key, text={}):
    if ":" not in key:
        return key
    file, func, line = key.split(":")
    if file == "trouble":
        return "trouble at the line"
    if (file, func) in NAMES:
        return NAMES[file, func]
    if func in ("_group", "_settle"):
        if not text:
            from pathlib import Path
            text["border"] = (Path(__file__).resolve().parents[2] / "walk/border.gd").read_text().splitlines()
        # the numbers may be changed, the place is not: go by the lines around it
        near = " ".join(text["border"][int(line) - 6:int(line)])
        if func == "_group":
            return "collapses" if "a.count.down" in near else "people past the fence"
        here = text["border"][int(line) - 1]
        i = int(line) - 1
        while '"in":' not in text["border"][i] and '"process":' not in text["border"][i] and '"back":' not in text["border"][i]:
            i -= 1
        branch = text["border"][i].strip()[1:-2]
        if branch == "in":
            return "forged papers let through" if "_feel(0," in here else "good people let in"
        if branch == "process":
            return "tent over capacity" if "tent_room" in text["border"][int(line) - 2] else "sent to processing"
        return "false claims turned back" if "_feel(0," in here else "honest people or families turned back"
    return key


def mean(l):
    l = list(l)
    return sum(l) / len(l) if l else float("nan")


def ending(q):
    if not q["good"]:
        return FIRED[q["end"]]
    return "well" if q["end"] == "You served your term well" else "lasted"


def main():
    p = argparse.ArgumentParser()
    p.add_argument("files", nargs="+")
    p.add_argument("--trust", nargs=2, metavar=("WHOSE", "STYLES"))
    p.add_argument("--days", metavar="STYLES")
    p.add_argument("--csv")
    p.add_argument("--seeds", help="only these, as in 1-12")
    o = p.parse_args()
    weeks = [json.loads(l) for f in o.files for l in open(f)]
    if o.seeds:
        a, b = map(int, o.seeds.split("-"))
        weeks = [q for q in weeks if a <= q["seed"] <= b]
    by = collections.OrderedDict()
    for q in sorted(weeks, key=lambda q: (q["change"], q["mode"] != "normal")):
        by.setdefault((q["change"], q["mode"], q["style"]), []).append(q)
    if o.csv:
        with open(o.csv, "w", newline="") as f:
            out = csv.writer(f, lineterminator="\n")
            out.writerow("change mode style seed days ending public washington low_public low_washington worst_town orders_kept money fund built slipped down helped crowded_seconds broke_seconds".split())
            for q in sorted(weeks, key=lambda q: (q["change"], q["mode"], q["style"], q["seed"])):
                out.writerow([q["change"], q["mode"], q["style"], q["seed"], q["days"], ending(q), q["public"], q["washington"], q["low_public"], q["low_washington"], max(q["towns"]),
                              q["orders"].count("kept"), q["money"], q["fund"], q["built"], q["count"]["slipped"], q["count"]["down"], q["count"]["helped"], q["crowd"], q["broke"]])
    elif o.trust:
        i = 0 if o.trust[0] == "public" else 2
        for (c, m, st), l in by.items():
            if st not in o.trust[1].split(","):
                continue
            sums = collections.Counter()
            for q in l:
                for k, v in q["ledger"].items():
                    sums[source(k)] += v[i + 1]
            days = sum(q["days"] for q in l)
            print(f"\n{c or 'as it is'}, {m}, {st}: {o.trust[0]}, points a day over {days} days")
            for k, v in sorted(sums.items(), key=lambda x: -abs(x[1])):
                if abs(v / days) >= 0.1:
                    print(f"  {v / days:+6.1f}  {k}")
    elif o.days:
        for (c, m, st), l in by.items():
            if st in o.days.split(","):
                print(f"\n{c or 'as it is'}, {m}, {st}: evening, weeks still going, public, Washington, worst town, money the next morning")
                for d in range(7):
                    on = [q for q in l if len(q["days_public"]) > d]
                    if on:
                        print(f"  {d + 1}  {len(on):2}  {mean(q['days_public'][d] for q in on):5.0f} {mean(q['days_washington'][d] for q in on):5.0f} {mean(q['days_towns'][d] for q in on):5.0f} {mean(q['days_money'][d] for q in on):6.0f}")
    else:
        print(f"{'change':12} {'mode':6} {'style':13} weeks well lasted fired  by                      day  public (low)  wash. (low)  town  kept  money  past  down water crowd broke")
        for (c, m, st), l in by.items():
            ends = collections.Counter(map(ending, l))
            fired = {k: ends[k] for k in ("public", "Washington", "towns") if ends[k]}
            print(f"{c or '-':12} {m:6} {st:13} {len(l):5} {ends['well']:4} {ends['lasted']:6} {sum(fired.values()):5}  {' '.join(f'{k} {v}' for k, v in fired.items()):22} {mean(q['days'] for q in l):4.1f} "
                  f"{mean(q['public'] for q in l):6.0f} ({min(q['low_public'] for q in l):3.0f}) {mean(q['washington'] for q in l):6.0f} ({min(q['low_washington'] for q in l):3.0f}) {mean(max(q['towns']) for q in l):5.0f} "
                  f"{mean(q['orders'].count('kept') for q in l):5.1f} {mean(q['money'] for q in l):6.0f} {mean(q['count']['slipped'] / q['days'] for q in l):5.1f} {mean(q['count']['down'] / q['days'] for q in l):5.1f} {mean(q['count']['helped'] / q['days'] for q in l):5.0f} {mean(q['crowd'] / q['days'] for q in l):5.0f} {mean(q['broke'] / q['days'] for q in l):5.0f}")


if __name__ == "__main__":
    main()
