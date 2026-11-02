"""BOT1/BOT2 report: turns the bot layers' JSON (tools/bot/run_*.gd --out, or the merged file of tools/bot/sweep.py) into markdown.

    python tools/bot/bot_report.py --json D:/rc_tmp/bot1/greedy.json D:/rc_tmp/bot1/novice.json --logs D:/rc_tmp/bot1/greedy.log \
        --out docs/design/_reviews/BOT1_tables.md

One section per policy (the file's `policy`): campaign outcomes, netrun completion, fight win rate by node kind and by tier, HP lost
per fight (mean / p90), turns per fight, where runs die, raids, the Heat curve; then the findings with seed + move index to reproduce
(`--seeds <seed> --policy <policy> --max-moves <move+1>` replays them) and the distinct errors in the Godot logs.
"""
import argparse
import json
import re
import statistics
from collections import Counter, defaultdict
from pathlib import Path


def pct(a, b):
    return "n/a" if b == 0 else "%.0f%% (%d/%d)" % (100.0 * a / b, a, b)


def p90(xs):
    if not xs:
        return 0.0
    s = sorted(xs)
    return float(s[min(len(s) - 1, int(round(0.9 * (len(s) - 1))))])


def mean(xs):
    return statistics.fmean(xs) if xs else 0.0


def table(head, rows):
    out = ["| " + " | ".join(head) + " |", "|" + "|".join(["---"] * len(head)) + "|"]
    for r in rows:
        out.append("| " + " | ".join(str(c) for c in r) + " |")
    return "\n".join(out)


def load(paths):
    by_policy = defaultdict(list)
    for p in paths:
        data = json.loads(Path(p).read_text(encoding="utf-8"))
        by_policy[data["policy"]].extend(data["seeds"])
    return by_policy


def section(policy, seeds):
    L = ["## Policy: %s (%d seeds)" % (policy, len(seeds)), ""]
    ends = Counter(s["end"]["result"] for s in seeds)
    L.append("**Campaign outcomes:** " + ", ".join("%s %d" % (k, v) for k, v in sorted(ends.items())))
    causes = Counter((s["end"]["result"], s["end"]["cause"].split(";")[0][:90]) for s in seeds)
    L.append("")
    L.append(table(["result", "cause", "seeds"], [(k[0], k[1], v) for k, v in causes.most_common()]))
    walls = [s["wall_sec"] for s in seeds]
    moves = [s["moves"] for s in seeds]
    L.append("")
    L.append("Wall-clock per seed: mean %.0f s, max %.0f s; moves per seed: mean %.0f, max %d." % (mean(walls), max(walls or [0]), mean(moves), max(moves or [0])))
    # one line per campaign
    L.append("")
    L.append(table(["seed", "result", "cause", "netruns", "completed", "raids won/lost", "Heat", "moves", "wall s"],
                   [(s["seed"], s["end"]["result"], s["end"]["cause"].split(";")[0][:50], len(s["netruns"]), s["end"].get("runs_completed", ""),
                     "%s/%s" % (s["end"].get("raids_won", ""), s["end"].get("raids_lost", "")), s["end"].get("heat", ""), s["moves"], s["wall_sec"])
                    for s in sorted(seeds, key=lambda x: x["seed"])]))
    # netruns
    nr = [n for s in seeds for n in s["netruns"]]
    done = [n for n in nr if n["outcome"] != "active"]
    L.append("")
    L.append("### Netruns")
    L.append("")
    oc = Counter(n["outcome"] for n in nr)
    L.append("Completion rate (completed / finished netruns): **%s**. Outcomes: %s." % (pct(oc["completed"], len(done)), ", ".join("%s %d" % kv for kv in sorted(oc.items()))))
    per_seed = [len(s["netruns"]) for s in seeds]
    L.append("Netruns per campaign: mean %.1f, max %d. Rooms visited per netrun: mean %.1f." % (mean(per_seed), max(per_seed or [0]), mean([n["rooms"] for n in nr])))
    # by site tier
    by_tier = defaultdict(list)
    for n in done:
        by_tier[n["tier"]].append(n)
    L.append("")
    L.append(table(["site tier", "netruns", "completed", "died", "other"],
                   [(t, len(v), pct(sum(1 for n in v if n["outcome"] == "completed"), len(v)), sum(1 for n in v if n["outcome"] == "died"),
                     sum(1 for n in v if n["outcome"] not in ("completed", "died"))) for t, v in sorted(by_tier.items())]))
    # fights
    fights = [f for s in seeds for f in s["fights"] if f["result"] != "ongoing"]
    L.append("")
    L.append("### Fights")
    L.append("")
    L.append("All fights: win rate **%s**; HP lost mean %.1f / p90 %.0f; turns mean %.1f; cards played mean %.1f." % (
        pct(sum(1 for f in fights if f["result"] == "won"), len(fights)), mean([f["hp_lost"] for f in fights]), p90([f["hp_lost"] for f in fights]),
        mean([f["turns"] for f in fights]), mean([f["plays"] for f in fights])))
    L.append("")
    by_kind = defaultdict(list)
    for f in fights:
        by_kind[f["kind"]].append(f)
    rows = []
    for k, v in sorted(by_kind.items()):
        rows.append((k, len(v), pct(sum(1 for f in v if f["result"] == "won"), len(v)), "%.1f" % mean([f["hp_lost"] for f in v]), "%.0f" % p90([f["hp_lost"] for f in v]),
                     "%.1f" % mean([f["turns"] for f in v]), "%.1f" % mean([f["plays"] for f in v])))
    L.append("By fight kind:")
    L.append("")
    L.append(table(["kind", "fights", "win rate", "HP lost mean", "HP lost p90", "turns", "cards played"], rows))
    by_room = defaultdict(list)
    for f in fights:
        by_room[f.get("room_type", "-")].append(f)
    L.append("")
    L.append("By room type:")
    L.append("")
    L.append(table(["room", "fights", "win rate", "HP lost mean", "HP lost p90"], [
        (k, len(v), pct(sum(1 for f in v if f["result"] == "won"), len(v)), "%.1f" % mean([f["hp_lost"] for f in v]), "%.0f" % p90([f["hp_lost"] for f in v]))
        for k, v in sorted(by_room.items())]))
    by_ft = defaultdict(list)
    for f in fights:
        by_ft[f["tier"]].append(f)
    L.append("")
    L.append("By site tier:")
    L.append("")
    L.append(table(["tier", "fights", "win rate", "HP lost mean", "HP lost p90", "turns"], [
        (k, len(v), pct(sum(1 for f in v if f["result"] == "won"), len(v)), "%.1f" % mean([f["hp_lost"] for f in v]), "%.0f" % p90([f["hp_lost"] for f in v]),
         "%.1f" % mean([f["turns"] for f in v])) for k, v in sorted(by_ft.items())]))
    # deaths
    deaths = [n for n in nr if n["outcome"] == "died"]
    L.append("")
    L.append("### Where runs die")
    L.append("")
    if deaths:
        L.append(table(["room index (rooms entered)", "room type", "deaths"], [
            (k[0], k[1], v) for k, v in sorted(Counter((d.get("death_room_index", d["rooms"]), d.get("death_room_type", d["last_room"])) for d in deaths).items())]))
    else:
        L.append("No netrun died.")
    # raids
    raids = [r for s in seeds for r in s["raids"]]
    L.append("")
    L.append("### Raids")
    L.append("")
    if raids:
        L.append("Raids met: %d in %d of %d campaigns. Outcomes: %s." % (len(raids), sum(1 for s in seeds if s["raids"]), len(seeds), ", ".join("%s %d" % kv for kv in sorted(Counter(r.get("outcome", "?") for r in raids).items()))))
        L.append("")
        L.append(table(["raid #", "campaigns", "after netruns completed (mean)", "Heat at raid (mean)"], [
            (i + 1, sum(1 for s in seeds if len(s["raids"]) > i),
             "%.1f" % mean([s["raids"][i]["runs_completed"] for s in seeds if len(s["raids"]) > i]),
             "%.1f" % mean([s["raids"][i]["heat"] for s in seeds if len(s["raids"]) > i])) for i in range(min(12, max(len(s["raids"]) for s in seeds)))]))
    else:
        L.append("No raid fired in these campaigns.")
    # heat curve
    L.append("")
    L.append("### Heat over time")
    L.append("")
    by_runs = defaultdict(list)
    for s in seeds:
        last = {}
        for mv, heat, runs in s["heat"]:
            last[runs] = heat
        for runs, heat in last.items():
            by_runs[runs].append(heat)
    L.append(table(["netruns completed", "campaigns", "Heat mean", "Heat p90"], [(k, len(v), "%.1f" % mean(v), "%.0f" % p90(v)) for k, v in sorted(by_runs.items())]))
    return "\n".join(L)


def findings(by_policy):
    kinds = defaultdict(list)
    counts = Counter()
    for policy, seeds in by_policy.items():
        for s in seeds:
            for k, v in s["finding_counts"].items():
                counts[(policy, k)] += v
            for f in s["findings"]:
                kinds[f["kind"]].append((policy, f))
    L = ["## Findings", ""]
    if not counts:
        L.append("None.")
        return "\n".join(L)
    L.append(table(["policy", "kind", "count (all seeds)"], [(k[0], k[1], v) for k, v in sorted(counts.items())]))
    for kind, items in sorted(kinds.items()):
        L.append("")
        L.append("### %s" % kind)
        L.append("")
        grouped = defaultdict(list)
        for policy, f in items:
            key = re.sub(r"\d+", "N", f["detail"])[:120]
            grouped[(f["screen"], key)].append((policy, f))
        for (screen, key), v in sorted(grouped.items(), key=lambda kv: -len(kv[1])):
            policy, f = v[0]
            L.append("- %s on `%s` x%d (kept examples): %s. Repro: `--profile %s --seeds %d --max-moves %d` (move %d)" % (kind, screen, len(v), f["detail"], policy, f["seed"], f["move"] + 1, f["move"]))
    return "\n".join(L)


def log_errors(paths):
    seen = Counter()
    first = {}
    for p in paths:
        for line in Path(p).read_text(encoding="utf-8", errors="replace").splitlines():
            if line.startswith(("ERROR:", "SCRIPT ERROR:", "WARNING:")):
                key = re.sub(r"\d+", "N", line)[:200]
                seen[key] += 1
                first.setdefault(key, (p, line))
    L = ["## Errors and warnings in the Godot logs", ""]
    if not seen:
        L.append("None.")
    else:
        L.append(table(["count", "line"], [(n, k.replace("|", "/")) for k, n in seen.most_common(30)]))
    return "\n".join(L)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", nargs="+", required=True)
    ap.add_argument("--logs", nargs="*", default=[])
    ap.add_argument("--out", default="")
    a = ap.parse_args()
    by_policy = load(a.json)
    parts = ["# BOT tables (generated by tools/bot/bot_report.py)", ""]
    for policy in ("novice", "greedy", "lookahead"):
        if policy in by_policy:
            parts.append(section(policy, by_policy[policy]))
            parts.append("")
    parts.append(findings(by_policy))
    parts.append("")
    if a.logs:
        parts.append(log_errors(a.logs))
    text = "\n".join(parts) + "\n"
    if a.out:
        Path(a.out).write_text(text, encoding="utf-8")
    else:
        print(text)


if __name__ == "__main__":
    main()
