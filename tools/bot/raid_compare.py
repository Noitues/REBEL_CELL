"""RD1 raid levers: one table of decision-depth metrics across raid sweeps (each run's summary.json from tools/bot/raid_report.py).

    python tools/bot/raid_compare.py --run base=D:/rc_tmp/rd1/base/rep --run ghost_slot=D:/rc_tmp/rd1/l1/rep --md out.md

Columns: search - greedy (paired score gain, want > 0), PLAN best - second (mean gap), PLAN dominant / tied / open shares (search's
records), RESPONSE spread (best - worst, mean) and open share, greedy's HOLD share, Heat sensitivity (search's score delta: the
mean over Site counts of max - min over the Heat levels), clean rate (novice / search), search's HOME lost, Sites lost, TAKEN and
INFECTED, and the preview mismatches. Written as a file on purpose: never run Python from stdin.
"""

from __future__ import annotations

import argparse
import json
from collections import defaultdict
from pathlib import Path


def heat_sens(by_var: dict, profile: str) -> float:
    """Mean over Site counts of (max - min) of the profile's score delta across the Heat levels."""
    by_sites = defaultdict(list)
    for v, ps in by_var.items():
        sites = v.split(" ")[0]
        if profile in ps:
            by_sites[sites].append(float(ps[profile]["score_delta_mean"]))
    spans = [max(xs) - min(xs) for xs in by_sites.values() if len(xs) > 1]
    return sum(spans) / len(spans) if spans else 0.0


def row(name: str, s: dict) -> dict:
    sp = s["spreads"]
    pc = sp["plan"]["classes"]
    rc = sp["response"]["classes"]
    pn = max(1, sp["plan"]["decisions"])
    rn = max(1, sp["response"]["decisions"])
    heads = s["plays"].get("greedy", {}).get("response_heads", {})
    hold = heads.get("HOLD", 0) / max(1, sum(heads.values()))
    bp = s["by_profile"]
    se = bp.get("search", {})
    return {
        "run": name, "raids": s["raids"],
        "s_minus_g": s["plan_matters"]["search_vs_greedy"]["score_gain_mean"],
        "s_better_g": s["plan_matters"]["search_vs_greedy"]["better"],
        "g_minus_n": s["plan_matters"]["greedy_vs_novice"]["score_gain_mean"],
        "plan_gap": sp["plan"]["gap_mean"], "plan_dom": pc.get("dominant", 0) / pn, "plan_tied": pc.get("tied", 0) / pn,
        "plan_open": pc.get("open", 0) / pn, "plan_near": sp["plan"]["near_best_share"],
        "resp_spread": sp["response"]["spread_mean"], "resp_open": rc.get("open", 0) / rn, "resp_near": sp["response"]["near_best_share"],
        "hold_share": hold,
        "heat_sens_search": heat_sens(s["by_variant"], "search"), "heat_sens_novice": heat_sens(s["by_variant"], "novice"),
        "clean_novice": bp.get("novice", {}).get("clean_rate", 0.0), "clean_greedy": bp.get("greedy", {}).get("clean_rate", 0.0),
        "clean_search": se.get("clean_rate", 0.0),
        "home_lost_search": se.get("home_lost_mean", 0.0), "home_lost_novice": bp.get("novice", {}).get("home_lost_mean", 0.0),
        "sites_lost_search": se.get("sites_lost_mean", 0.0), "taken_search": se.get("taken_mean", 0.0),
        "infected_search": se.get("infected_mean", 0.0), "infected_novice": bp.get("novice", {}).get("infected_mean", 0.0),
        "ghost_search": s["plays"].get("search", {}).get("ghost_rate", 0.0),
        "sentries_search": s["plays"].get("search", {}).get("sentries_mean", 0.0),
        "mismatch": s["findings"].get("preview_mismatch", 0), "findings": sum(s["findings"].values()),
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--run", action="append", required=True, help="name=<dir holding summary.json>")
    ap.add_argument("--md", required=True)
    ap.add_argument("--json", default="")
    a = ap.parse_args()
    rows = []
    for spec in a.run:
        name, d = spec.split("=", 1)
        rows.append(row(name, json.loads((Path(d) / "summary.json").read_text(encoding="utf-8"))))
    L = ["| run | raids | search - greedy (better) | greedy - novice | PLAN best - second | PLAN dominant / tied / open | PLAN near best |"
         " RESPONSE spread | RESPONSE open | greedy HOLD | Heat sens. search / novice | clean novice / greedy / search |"
         " search HOME lost / Sites lost / TAKEN / INFECTED | search ghost / sentries | novice INFECTED | preview mismatch / findings |",
         "|---|" + "---|" * 15]
    for r in rows:
        L.append("| %s | %d | %+.2f (%d) | %+.1f | %.1f | %.0f%% / %.0f%% / %.0f%% | %.0f%% | %.2f | %.0f%% | %.0f%% | %.1f / %.1f |"
                 " %.0f%% / %.0f%% / %.0f%% | %.2f / %.2f / %.2f / %.2f | %.0f%% / %.2f | %.2f | %d / %d |" % (
                     r["run"], r["raids"], r["s_minus_g"], r["s_better_g"], r["g_minus_n"], r["plan_gap"], 100 * r["plan_dom"],
                     100 * r["plan_tied"], 100 * r["plan_open"], 100 * r["plan_near"], r["resp_spread"], 100 * r["resp_open"],
                     100 * r["hold_share"], r["heat_sens_search"], r["heat_sens_novice"], 100 * r["clean_novice"], 100 * r["clean_greedy"],
                     100 * r["clean_search"], r["home_lost_search"], r["sites_lost_search"], r["taken_search"], r["infected_search"],
                     100 * r["ghost_search"], r["sentries_search"], r["infected_novice"], r["mismatch"], r["findings"]))
    Path(a.md).write_text("\n".join(L) + "\n", encoding="utf-8")
    if a.json:
        Path(a.json).write_text(json.dumps(rows, indent=1), encoding="utf-8")
    print("\n".join(L))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
