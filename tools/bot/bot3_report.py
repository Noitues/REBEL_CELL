"""BOT3 report: win rate and the breach's binding constraint from campaign records (sweep.py / run_campaign.gd JSON).

    python tools/bot/bot3_report.py --in strong=D:/rc_tmp/bot3/strong.json greedy=D:/rc_tmp/bot3/greedy.json \
        [--whatif strong_whatif=D:/rc_tmp/bot3/whatif.json] --md OUT.md --json OUT.json

Each record has `timeline` (BotTimeline snapshots at each JACK IN, raid start and the end), `raids`, `netruns`, `heat` and `end`.
"""
import argparse
import json
import statistics as st
import sys
from pathlib import Path


def load(path):
    d = json.loads(Path(path).read_text(encoding="utf-8"))
    return d.get("seeds", [])


def exploits_at(rec):
    tl = rec.get("timeline", [])
    best = 0
    for s in tl:
        best = max(best, len(s.get("exploits", [])))
    return best


def first_exploit_netrun(rec, n):
    """The netrun count at which the Cell first held n Exploits (None if never)."""
    for s in rec.get("timeline", []):
        if len(s.get("exploits", [])) >= n:
            return s.get("netruns")
    return None


def heat_at_exploit(rec, n):
    for s in rec.get("timeline", []):
        if len(s.get("exploits", [])) >= n:
            return s.get("heat")
    return None


def best_rank(rec):
    r = 0
    for s in rec.get("timeline", []):
        for o in s.get("crew", []):
            if o[2]:
                r = max(r, o[1])
    return r


def mean(xs):
    xs = [x for x in xs if x is not None]
    return round(st.mean(xs), 1) if xs else None


def summarize(name, recs):
    out = {"profile": name, "campaigns": len(recs)}
    res = {}
    for r in recs:
        k = r["end"].get("result", "?")
        res[k] = res.get(k, 0) + 1
    out["results"] = res
    out["wins"] = res.get("win", 0)
    out["netruns_mean"] = mean([r["end"].get("runs_started") for r in recs])
    out["completed_mean"] = mean([r["end"].get("runs_completed") for r in recs])
    out["deaths_mean"] = mean([r["end"].get("deaths") for r in recs])
    out["raids_mean"] = mean([len(r.get("raids", [])) for r in recs])
    out["raids_clean"] = sum(r["end"].get("raids_won", 0) for r in recs)
    out["raids_notclean"] = sum(r["end"].get("raids_lost", 0) for r in recs)
    out["exploits_max_mean"] = mean([exploits_at(r) for r in recs])
    out["exploits_final"] = [len(r["timeline"][-1].get("exploits", [])) if r.get("timeline") else None for r in recs]
    out["best_rank_mean"] = mean([best_rank(r) for r in recs])
    out["reached_3_exploits"] = sum(1 for r in recs if exploits_at(r) >= 3)
    out["breach_launched"] = sum(1 for r in recs if any(n.get("kind") == "boss" or n.get("site") == "the_genome_core" for n in r.get("netruns", [])))
    out["wall_min_mean"] = mean([r.get("wall_sec", 0) / 60.0 for r in recs])
    out["heat_end_mean"] = mean([r["end"].get("heat") for r in recs])
    out["first_exploit_netrun_mean"] = [mean([first_exploit_netrun(r, n) for r in recs]) for n in (1, 2, 3)]
    out["heat_at_exploit_mean"] = [mean([heat_at_exploit(r, n) for r in recs]) for n in (1, 2, 3)]
    # fights
    fights = [f for r in recs for f in r.get("fights", [])]
    by_kind = {}
    for f in fights:
        d = by_kind.setdefault(f["kind"], [0, 0])
        d[1] += 1
        d[0] += 1 if f["result"] == "won" else 0
    out["fights_by_kind"] = {k: "%d/%d" % (v[0], v[1]) for k, v in sorted(by_kind.items())}
    nets = [n for r in recs for n in r.get("netruns", [])]
    done = sum(1 for n in nets if n["outcome"] == "completed")
    out["netruns_completed_rate"] = "%d/%d" % (done, len(nets))
    # raids by cadence and tier
    tiers = {}
    for r in recs:
        for x in r.get("raids", []):
            t = x.get("tier", "?")
            tiers[t] = tiers.get(t, 0) + 1
    out["raid_tiers"] = tiers
    # where the Heat came from (per campaign mean): the netruns' own Heat (died / completed) and the raids' net Heat change
    died_heat = [sum(n.get("heat_gained", 0) for n in r.get("netruns", []) if n["outcome"] == "died") for r in recs]
    done_heat = [sum(n.get("heat_gained", 0) for n in r.get("netruns", []) if n["outcome"] != "died") for r in recs]
    raid_heat = [sum((x.get("result") or {}).get("heat_delta", 0) for x in r.get("raids", [])) for r in recs]
    out["death_heat_est_mean"] = mean([sum(10 + n["tier"] for n in r.get("netruns", []) if n["outcome"] == "died") for r in recs])  # GDD 11.4: +10 + tier
    out["heat_from_died_netruns_mean"] = mean(died_heat)
    out["heat_from_other_netruns_mean"] = mean(done_heat)
    out["heat_from_raids_net_mean"] = mean(raid_heat)
    t3 = [n["outcome"] for r in recs for n in r.get("netruns", []) if n["tier"] == 3]
    out["t3_netruns"] = "%d completed / %d" % (sum(1 for o in t3 if o == "completed"), len(t3))
    t2 = [n["outcome"] for r in recs for n in r.get("netruns", []) if n["tier"] == 2]
    out["t2_netruns"] = "%d completed / %d" % (sum(1 for o in t2 if o == "completed"), len(t2))
    t1 = [n["outcome"] for r in recs for n in r.get("netruns", []) if n["tier"] == 1]
    out["t1_netruns"] = "%d completed / %d" % (sum(1 for o in t1 if o == "completed"), len(t1))
    # the Schematics the Cell held when each raid started, and the HOME damage that raid did
    sch = []
    for r in recs:
        for s in r.get("timeline", []):
            if s.get("tag") == "raid_start":
                sch.append(s.get("schematics", 0))
    out["schematics_at_raid_start_mean"] = mean(sch)
    # the first raid that starts at Heat 75+ (HOME hit 44 / 48, GDD 7.3), and the Schematics held at the start of the raid that ended each lost campaign
    first75 = []
    lost_sch = []
    for r in recs:
        starts = [s for s in r.get("timeline", []) if s.get("tag") == "raid_start"]
        hit = [s for s in starts if s.get("heat", 0) >= 75]
        if hit:
            first75.append(hit[0].get("netruns"))
        if r["end"].get("result") == "loss" and starts:
            lost_sch.append(starts[-1].get("schematics"))
    out["first_raid_at_heat75_netrun_mean"] = mean(first75)
    out["campaigns_reaching_heat75_raid"] = len(first75)
    out["schematics_at_start_of_the_losing_raid"] = lost_sch
    home_hits = []
    for r in recs:
        for s in r.get("timeline", []):
            pass
        for x in r.get("raids", []):
            res_ = x.get("result")
            if res_ and res_["home_before"] >= 0:
                home_hits.append(res_["home_before"] - res_["home_after"])
    out["home_damage_per_raid_mean"] = mean(home_hits)
    out["raids_with_home_hit"] = sum(1 for h in home_hits if h > 0)
    out["raids_total"] = len(home_hits)
    ends = []
    for r in recs:
        why = r["end"].get("why", {})
        lr = why.get("last_raid", {})
        last = r["timeline"][-1] if r.get("timeline") else {}
        ends.append({"seed": r["seed"], "result": r["end"].get("result"), "cause": str(r["end"].get("cause", ""))[:120],
                     "netruns": r["end"].get("runs_started"), "heat": r["end"].get("heat"), "exploits": last.get("exploits"),
                     "best_rank": best_rank(r), "home": [last.get("home"), last.get("home_max")], "schematics": last.get("schematics"),
                     "last_raid": lr, "sites_ok": len(last.get("ok", [])), "taken": last.get("taken"), "down": last.get("down")})
    out["ends"] = ends
    return out


def timeline_md(rec):
    lines = ["| move | tag | netruns | heat | schem | HOME | exploits | crew ranks | OK / DOWN / TAKEN | site / raid |", "|---|---|---|---|---|---|---|---|---|---|"]
    for s in rec.get("timeline", []):
        crew = ",".join("R%d%s" % (o[1], "" if o[2] else "x") for o in s.get("crew", []))
        extra = s.get("site", s.get("cadence", ""))
        lines.append("| %s | %s | %s | %s | %s | %s/%s | %s | %s | %d / %d / %d | %s |" % (
            s.get("move"), s.get("tag"), s.get("netruns"), s.get("heat"), s.get("schematics"), s.get("home"), s.get("home_max"),
            ",".join(e[:2] for e in s.get("exploits", [])) or "-", crew, len(s.get("ok", [])), len(s.get("down", [])), len(s.get("taken", [])), extra))
    return "\n".join(lines)


def pick_best(recs):
    def key(r):
        won = 1 if r["end"].get("result") == "win" else 0
        return (won, exploits_at(r), best_rank(r), r["end"].get("runs_completed", 0))
    return max(recs, key=key) if recs else None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--in", dest="ins", nargs="+", required=True)
    ap.add_argument("--md", default="")
    ap.add_argument("--json", default="")
    a = ap.parse_args()
    sums = []
    best = {}
    groups = {}
    for spec in a.ins:  # name=path, repeated names (and "*" globs in path) are merged into one set of campaigns
        name, path = spec.split("=", 1)
        for p in sorted(Path(path).parent.glob(Path(path).name)):
            groups.setdefault(name, []).extend(load(p))
    for name, recs in groups.items():
        if not recs:
            continue
        recs.sort(key=lambda r: r["seed"])
        sums.append(summarize(name, recs))
        best[name] = pick_best(recs)
    md = ["# BOT3 tables (generated by tools/bot/bot3_report.py)", ""]
    md.append("| set | campaigns | wins | lost | capped | netruns started | completed | deaths | raids | clean / not clean | Exploits max | 3 Exploits reached | breach launched | best Rank | wall min |")
    md.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
    for s in sums:
        md.append("| %s | %d | %d | %d | %d | %s | %s | %s | %s | %d / %d | %s | %d | %d | %s | %s |" % (
            s["profile"], s["campaigns"], s["wins"], s["results"].get("loss", 0), s["results"].get("cap", 0), s["netruns_mean"], s["completed_mean"],
            s["deaths_mean"], s["raids_mean"], s["raids_clean"], s["raids_notclean"], s["exploits_max_mean"], s["reached_3_exploits"],
            s["breach_launched"], s["best_rank_mean"], s["wall_min_mean"]))
    for s in sums:
        md += ["", "## %s" % s["profile"], "",
               "- netrun completion %s; fights by kind %s" % (s["netruns_completed_rate"], s["fights_by_kind"]),
               "- netrun count when the Nth Exploit was first held (1, 2, 3): %s; Heat then: %s" % (s["first_exploit_netrun_mean"], s["heat_at_exploit_mean"]),
               "- raid tiers %s; home hit in %d of %d raids, mean HOME damage per raid %s" % (s["raid_tiers"], s["raids_with_home_hit"], s["raids_total"], s["home_damage_per_raid_mean"]),
               "- Heat at the end (mean) %s; Heat per campaign from netruns that died %s, from other netruns %s, raids net %s; death penalty alone (+10 + tier each, GDD 11.4) about %s" % (
                   s["heat_end_mean"], s["heat_from_died_netruns_mean"], s["heat_from_other_netruns_mean"], s["heat_from_raids_net_mean"], s["death_heat_est_mean"]),
               "- netruns completed by tier: T1 %s, T2 %s, T3 %s; Schematics held at a raid's start (mean) %s" % (s["t1_netruns"], s["t2_netruns"], s["t3_netruns"], s["schematics_at_raid_start_mean"]),
               "- first raid starting at Heat 75+ at netrun %s (mean over the %d campaigns that met one); Schematics held at the start of the raid that ended each lost campaign: %s" % (
                   s["first_raid_at_heat75_netrun_mean"], s["campaigns_reaching_heat75_raid"], s["schematics_at_start_of_the_losing_raid"]), "", "| seed | result | netruns | Heat | Exploits | best Rank | HOME | Schematics | OK Sites | last raid (tier, HOME before to after) |", "|---|---|---|---|---|---|---|---|---|---|"]
        for e in s["ends"]:
            lr = e["last_raid"]
            md.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % (
                e["seed"], e["result"], e["netruns"], e["heat"], ",".join(x[:2] for x in e["exploits"] or []) or "-", e["best_rank"], "/".join(str(x) for x in e["home"]),
                e["schematics"], e["sites_ok"], ("%s %s to %s" % (lr.get("tier"), lr.get("home_before"), lr.get("home_after"))) if lr else "-"))
    for name, rec in best.items():
        if rec is None:
            continue
        md += ["", "## Best seed of %s: seed %d (%s)" % (name, rec["seed"], rec["end"].get("result")), "", timeline_md(rec)]
    if a.md:
        Path(a.md).write_text("\n".join(md) + "\n", encoding="utf-8")
    if a.json:
        Path(a.json).write_text(json.dumps({"summaries": sums}, indent=1), encoding="utf-8")
    print("\n".join(md[:12]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
