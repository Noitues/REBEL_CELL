"""FX4 review index (ART-FX1): D:/rc_tmp/critic/fx/review/index.json from the capture manifests (manifest_{a..e}.tsv:
family, event, tier, ms, gif, real|lab, description) and the FX1b kit set (fx1b.tsv, same columns), one entry per
event: {family, event, area, tier, ms, real_or_lab, one_line, webp, png}. An entry whose webp or png is missing is
reported and the script exits 1.

    python tools/art_pipeline/fx_lab/families/review_index.py [--caps D:/rc_tmp/critic/fx/fx4] [--review D:/rc_tmp/critic/fx/review]
"""
import argparse
import json
import sys
from pathlib import Path

RAID_FAMILIES = {"world_kill_burst", "world_spawn_tracer", "place_snap"}
CAMPAIGN_FAMILIES = {"panel_drop", "notebook_open"}
# events of the other families that play on the campaign layer (map, HQ, shop, menus) or in the raid
CAMPAIGN_WORDS = ("bought", "sold", "crew", "heat", "hq_", "map", "menu", "toast", "overlay", "sell", "reward", "level_up",
                  "campaign", "site", "work_order", "rows", "beacon", "sign", "continue", "deploy", "credits", "corp_plate",
                  "screen_", "loading", "price", "go_stay", "brief", "outcome_sticker", "archive", "roster", "slap_stack")
RAID_WORDS = ("raid", "place", "move", "hq_damage", "barricade", "incoming", "closed", "held", "lost", "target_acquired",
              "route", "threat", "reach", "legal_cells")


def area_of(family: str, event: str) -> str:
    if family in RAID_FAMILIES:
        return "raid"
    if family in CAMPAIGN_FAMILIES:
        return "campaign"
    if any(w in event for w in RAID_WORDS):
        return "raid"
    if any(w in event for w in CAMPAIGN_WORDS):
        return "campaign"
    return "combat"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--caps", default="D:/rc_tmp/critic/fx/fx4")
    ap.add_argument("--review", default="D:/rc_tmp/critic/fx/review")
    args = ap.parse_args()
    caps, review = Path(args.caps), Path(args.review)
    rows, missing, seen = [], [], set()
    for name in ["fx1b.tsv"] + ["manifest_%s.tsv" % b for b in "abcde"]:
        p = caps / name
        if not p.exists():
            missing.append(str(p))
            continue
        for line in p.read_text(encoding="utf-8").splitlines():
            c = line.split("\t")
            if len(c) < 7 or c[0] == "family":
                continue
            fam, ev, tier, ms, _gif, kind, desc = c[:7]
            if (fam, ev) in seen:
                continue
            seen.add((fam, ev))
            webp, png = review / fam / ("%s.webp" % ev), review / fam / ("%s.png" % ev)
            for f in (webp, png):
                if not f.exists():
                    missing.append(str(f))
            rows.append({"family": fam, "event": ev, "area": area_of(fam, ev), "tier": tier, "ms": int(float(ms)),
                         "real_or_lab": kind, "one_line": desc, "webp": webp.as_posix(), "png": png.as_posix()})
    review.mkdir(parents=True, exist_ok=True)
    (review / "index.json").write_text(json.dumps(rows, indent=1), encoding="utf-8")
    total = sum(f.stat().st_size for f in review.rglob("*") if f.is_file())
    print("review_index: %d events, %.1f MB, %d missing" % (len(rows), total / 1e6, len(missing)))
    for m in missing[:20]:
        print("  missing", m)
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
