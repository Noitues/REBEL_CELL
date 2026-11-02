"""RB1 raid bots: the raid layer's report, from the sweep's JSON lines (tools/bot/raid_sweep.py).

    python tools/bot/raid_report.py --in D:/rc_tmp/rb1/sweep/raids.jsonl --md docs/design/_reviews/RB1_2026-11-01.md \
        --json docs/design/_reviews/rb1

Markdown: outcome by profile and by variant; does the plan matter (search vs novice and greedy on the same seed and variant, and the
best vs worst option spread of each decision on one yardstick); which decisions have one dominant option (or none that matters);
the findings. JSON: small summaries (summary.json) next to it. Written as a file on purpose: never run Python from stdin.
"""

from __future__ import annotations

import argparse
import json
import statistics
from collections import Counter, defaultdict
from pathlib import Path

PROFILES = ["novice", "greedy", "search"]
TIERS = ["HOLDS", "SITES LOST", "DAMAGED", "BREACHED", "CITY LOST"]
BEATS = ["plan", "response", "hq"]
CLASSES = ["single", "flat", "dominant", "tied", "open", "none"]


def mean(xs):
    xs = list(xs)
    return statistics.fmean(xs) if xs else 0.0


def p90(xs):
    xs = sorted(xs)
    return xs[min(len(xs) - 1, int(0.9 * len(xs)))] if xs else 0


NEAR = 5.0  # an option within this of the best is "near best" (RaidSearch.DOMINANT_GAP)


def near_best(d: dict) -> float:
    """The share of a decision's offered options within NEAR of its best value."""
    vs = [float(v) for _k, v in d.get("offered", [])]
    if not vs:
        return 0.0
    b = max(vs)
    return sum(1 for v in vs if b - v <= NEAR) / len(vs)


def load(path: Path) -> list[dict]:
    return [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line.strip()]


def vkey(r: dict) -> str:
    s = r.get("setup", {})
    return "%s sites / %s Heat" % (s.get("sites", "?"), s.get("heat_level", "?"))


def delta(r: dict) -> float:
    o = r.get("outcome") or {}
    return float(o.get("score_after", 0.0)) - float(o.get("score_before", 0.0))


def outcome_row(rs: list[dict]) -> dict:
    done = [r for r in rs if r.get("ended") == "done"]
    tiers = Counter(r["outcome"].get("tier", "") for r in done)
    lost = [r for r in done if r["outcome"].get("campaign_lost")]
    return {
        "raids": len(rs), "done": len(done),
        "tiers": {t: tiers.get(t, 0) for t in TIERS},
        "home_lost_mean": round(mean(r["outcome"]["home_lost"] for r in done), 2),
        "home_lost_p90": p90([r["outcome"]["home_lost"] for r in done]),
        "sites_lost_mean": round(mean(r["outcome"]["sites_down"] + r["outcome"]["sites_taken"] for r in done), 2),
        "taken_mean": round(mean(r["outcome"]["sites_taken"] for r in done), 2),
        "heat_after_mean": round(mean(r["outcome"]["heat_after"] for r in done), 2),
        "heat_delta_mean": round(mean(r["outcome"]["heat_delta"] for r in done), 2),
        "infected_mean": round(mean(r["outcome"]["infected_after"] for r in done), 2),
        "clean_rate": round(mean(1.0 if r["outcome"].get("won") else 0.0 for r in done), 3),
        "campaign_lost": len(lost),
        "score_delta_mean": round(mean(delta(r) for r in done), 2),
    }


def decisions(rs: list[dict], beat: str) -> list[dict]:
    out = []
    for r in rs:
        for d in r.get("decisions", []):
            if d["data"].get("beat") == beat:
                dd = dict(d["data"])
                dd["_seed"] = r["seed"]
                dd["_variant"] = vkey(r)
                dd["_profile"] = r["profile"]
                out.append(dd)
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--in", dest="inp", required=True)
    ap.add_argument("--md", required=True)
    ap.add_argument("--json", required=True)
    ap.add_argument("--title", default="RB1 raid bots: the Solace tide raid played by novice / greedy / search workers")
    a = ap.parse_args()
    rows = load(Path(a.inp))
    by_p = defaultdict(list)
    by_pv = defaultdict(list)
    variants = []
    for r in rows:
        by_p[r["profile"]].append(r)
        by_pv[(r["profile"], vkey(r))].append(r)
        if vkey(r) not in variants:
            variants.append(vkey(r))
    variants.sort()
    seeds = sorted({r["seed"] for r in rows})
    head = {p: outcome_row(by_p[p]) for p in PROFILES if p in by_p}
    by_var = {v: {p: outcome_row(by_pv[(p, v)]) for p in PROFILES if (p, v) in by_pv} for v in variants}

    # Does the plan matter: paired on (seed, variant).
    pair = defaultdict(dict)
    for r in rows:
        if r.get("ended") == "done":
            pair[(r["seed"], vkey(r))][r["profile"]] = r
    def paired(x: str, y: str) -> dict:
        ds, hl = [], []
        for k, ps in pair.items():
            if x in ps and y in ps:
                ds.append(delta(ps[x]) - delta(ps[y]))
                hl.append(ps[y]["outcome"]["home_lost"] - ps[x]["outcome"]["home_lost"])
        return {"pairs": len(ds), "score_gain_mean": round(mean(ds), 2), "better": sum(1 for d in ds if d > 1e-6),
                "same": sum(1 for d in ds if abs(d) <= 1e-6), "worse": sum(1 for d in ds if d < -1e-6),
                "home_saved_mean": round(mean(hl), 2)}
    matter = {"search_vs_novice": paired("search", "novice"), "search_vs_greedy": paired("search", "greedy"),
              "greedy_vs_novice": paired("greedy", "novice")}
    matter_by_var = {v: {} for v in variants}
    for v in variants:
        for x, y in [("search", "novice"), ("search", "greedy")]:
            ds = [delta(ps[x]) - delta(ps[y]) for (s, vv), ps in pair.items() if vv == v and x in ps and y in ps]
            matter_by_var[v]["%s_vs_%s" % (x, y)] = round(mean(ds), 2)

    # Decision spreads, on one yardstick (shallow values), counted once per (seed, variant): the search profile's records.
    spreads = {}
    for beat in BEATS:
        ds = [d for d in decisions(rows, beat) if d["_profile"] == "search"]
        cls = Counter(d.get("cls", "none") for d in ds)
        spreads[beat] = {"decisions": len(ds), "options_mean": round(mean(d.get("options", 0) for d in ds), 1),
                         "options_max": max([d.get("options", 0) for d in ds], default=0),
                         "spread_mean": round(mean(d.get("spread", 0.0) for d in ds), 2),
                         "spread_p90": round(p90([d.get("spread", 0.0) for d in ds]), 2),
                         "gap_mean": round(mean(d.get("gap", 0.0) for d in ds), 2),
                         "near_best_share": round(mean(near_best(d) for d in ds if d.get("offered")), 3),
                         "classes": {c: cls.get(c, 0) for c in CLASSES}}
    cls_by_var = {}
    for v in variants:
        cls_by_var[v] = {}
        for beat in ["plan", "response"]:
            ds = [d for d in decisions(rows, beat) if d["_profile"] == "search" and d["_variant"] == v]
            cls_by_var[v][beat] = dict(Counter(d.get("cls", "none") for d in ds))
    # Novice regret: how far the random pick fell short of the best option (shallow yardstick).
    regret = {}
    for p in PROFILES:
        regret[p] = {b: round(mean(d.get("best", 0.0) - d.get("chosen_value", 0.0) for d in decisions(by_p[p], b) if d.get("options", 0) > 0), 2)
                     for b in BEATS}
    # What the profiles play.
    plays = {}
    for p in PROFILES:
        pd = decisions(by_p[p], "plan")
        rd = decisions(by_p[p], "response")
        plays[p] = {"ghost_rate": round(mean(1.0 if "+ghost" in d.get("chosen", "") else 0.0 for d in pd), 3),
                    "sentries_mean": round(mean(0 if d.get("chosen", "").startswith("place[]") else d.get("chosen", "").count("=") for d in pd), 2),
                    "response_heads": dict(Counter(d.get("head", "HOLD") for d in rd if d.get("options", 0) > 0))}
    sd = decisions(by_p["search"], "plan")
    search_stats = {"nodes_mean": round(mean(d.get("nodes", 0) for d in sd), 0), "nodes_max": max([d.get("nodes", 0) for d in sd], default=0),
                    "budget_hits": sum(1 for d in sd if d.get("budget_hit")), "searched_mean": round(mean(d.get("searched", 0) for d in sd), 1),
                    "deep_pick_differs_from_shallow_best": sum(1 for d in sd if d.get("chosen") != d.get("best_key")),
                    "deep_spread_mean": round(mean(d.get("deep_spread", 0.0) for d in sd), 2)}
    # Findings.
    fk = Counter()
    examples = defaultdict(list)
    ended = Counter()
    for r in rows:
        ended[r.get("ended", "?")] += 1
        for f in r.get("findings", []):
            fk[f["kind"]] += 1
            if len(examples[f["kind"]]) < 3:
                examples[f["kind"]].append({"seed": r["seed"], "profile": r["profile"], "variant": vkey(r), "move": f.get("move"),
                                            "data": {k: v for k, v in (f.get("data") or {}).items() if k != "tail"}})
    summary = {"raids": len(rows), "seeds": len(seeds), "variants": variants, "ended": dict(ended), "by_profile": head,
               "by_variant": by_var, "plan_matters": matter, "plan_matters_by_variant": matter_by_var, "spreads": spreads,
               "classes_by_variant": cls_by_var, "regret": regret, "plays": plays, "search": search_stats,
               "findings": dict(fk), "finding_examples": examples}
    jd = Path(a.json)
    jd.mkdir(parents=True, exist_ok=True)
    (jd / "summary.json").write_text(json.dumps(summary, indent=1, sort_keys=True), encoding="utf-8")
    (jd / "by_variant.json").write_text(json.dumps({"by_variant": by_var, "plan_matters_by_variant": matter_by_var,
                                                    "classes_by_variant": cls_by_var}, indent=1, sort_keys=True), encoding="utf-8")

    L = ["# " + a.title, ""]
    L.append("%d raids: %d seeds x %d variants x %d profiles. Ended: %s." % (len(rows), len(seeds), len(variants), len(head),
             ", ".join("%s %d" % kv for kv in sorted(ended.items()))))
    L.append("")
    L.append("## Outcome by profile")
    L.append("")
    L.append("| profile | raids | done | HOLDS | SITES LOST | DAMAGED | BREACHED | CITY LOST | clean | HOME lost (mean / p90) | Sites lost | TAKEN | Heat after | INFECTED | score delta |")
    L.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
    for p, h in head.items():
        t = h["tiers"]
        L.append("| %s | %d | %d | %d | %d | %d | %d | %d | %.0f%% | %.2f / %d | %.2f | %.2f | %.2f | %.2f | %+.2f |" % (
            p, h["raids"], h["done"], t["HOLDS"], t["SITES LOST"], t["DAMAGED"], t["BREACHED"], t["CITY LOST"], 100 * h["clean_rate"],
            h["home_lost_mean"], h["home_lost_p90"], h["sites_lost_mean"], h["taken_mean"], h["heat_after_mean"], h["infected_mean"],
            h["score_delta_mean"]))
    L.append("")
    L.append("## Outcome by variant (score delta / HOME lost / clean rate)")
    L.append("")
    L.append("| variant | " + " | ".join(head.keys()) + " | search - novice | search - greedy |")
    L.append("|---|" + "---|" * (len(head) + 2))
    for v in variants:
        cells = []
        for p in head:
            h = by_var[v].get(p)
            cells.append("%+.1f / %.1f / %.0f%%" % (h["score_delta_mean"], h["home_lost_mean"], 100 * h["clean_rate"]) if h else "-")
        mv = matter_by_var[v]
        L.append("| %s | %s | %+.1f | %+.1f |" % (v, " | ".join(cells), mv.get("search_vs_novice", 0), mv.get("search_vs_greedy", 0)))
    L.append("")
    L.append("## Does the plan matter")
    L.append("")
    L.append("Paired on the same seed and variant (the same raid draw), score = RaidSearch.score after the HQ step:")
    L.append("")
    L.append("| pair | pairs | mean score gain | better | same | worse | HOME saved (mean) |")
    L.append("|---|---|---|---|---|---|---|")
    for k, m in matter.items():
        L.append("| %s | %d | %+.2f | %d | %d | %d | %+.2f |" % (k.replace("_", " "), m["pairs"], m["score_gain_mean"], m["better"], m["same"],
                                                              m["worse"], m["home_saved_mean"]))
    L.append("")
    L.append("Option spread per decision (one yardstick for every option: PLAN = the placement's HOLD forecast mean score; RESPONSE ="
             " the row's outcomes under the revealed sealed A; HQ = the step's end state), one record per raid (search profile's):")
    L.append("")
    L.append("| beat | decisions | options (mean / max) | best - worst (mean / p90) | best - second (mean) | options near best | single | flat | dominant | tied | open |")
    L.append("|---|---|---|---|---|---|---|---|---|---|---|")
    for b, s in spreads.items():
        c = s["classes"]
        L.append("| %s | %d | %.1f / %d | %.2f / %.2f | %.2f | %.0f%% | %d | %d | %d | %d | %d |" % (b, s["decisions"], s["options_mean"], s["options_max"],
                 s["spread_mean"], s["spread_p90"], s["gap_mean"], 100 * s["near_best_share"], c["single"], c["flat"], c["dominant"], c["tied"], c["open"]))
    L.append("")
    L.append("Regret (best option value - chosen option value, shallow yardstick, mean): " + "; ".join(
        "%s %s" % (p, ", ".join("%s %.2f" % (b, v) for b, v in regret[p].items())) for p in regret))
    L.append("")
    L.append("What each profile plays: " + "; ".join("%s: ghost %.0f%%, %.2f sentries, responses %s" % (
        p, 100 * plays[p]["ghost_rate"], plays[p]["sentries_mean"], plays[p]["response_heads"]) for p in plays))
    L.append("")
    L.append("Search: %(nodes_mean).0f outcome states per PLAN (max %(nodes_max)d), %(searched_mean).1f placements searched deep, budget hit %(budget_hits)d times; "
             "the deep pick differs from the shallow best in %(deep_pick_differs_from_shallow_best)d raids; deep spread (mean) %(deep_spread_mean).2f." % search_stats)
    L.append("")
    L.append("## Decisions with one dominant option (or none that matters), by variant (search profile's records)")
    L.append("")
    L.append("Classes: single = one option; flat = every option scores the same; dominant = the best beats the second by 5+ points"
             " (about a Site kept); tied = several options share the best value (a choice among equals); open = a real choice.")
    L.append("")
    L.append("| variant | PLAN | RESPONSE |")
    L.append("|---|---|---|")
    for v in variants:
        L.append("| %s | %s | %s |" % (v, ", ".join("%s %d" % kv for kv in sorted(cls_by_var[v].get("plan", {}).items())),
                                       ", ".join("%s %d" % kv for kv in sorted(cls_by_var[v].get("response", {}).items()))))
    L.append("")
    L.append("## Findings")
    L.append("")
    if not fk:
        L.append("None: every raid was played to its end through listed moves, no dead end, refused move, loop, worker deferral or preview mismatch.")
    for k, n in fk.most_common():
        L.append("- **%s**: %d. Examples: %s" % (k, n, json.dumps(examples[k])[:600]))
    L.append("")
    Path(a.md).parent.mkdir(parents=True, exist_ok=True)
    Path(a.md).write_text("\n".join(L) + "\n", encoding="utf-8")
    print("\n".join(L))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
