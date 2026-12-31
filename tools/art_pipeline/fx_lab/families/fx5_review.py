"""FX5 review list (ART-FX1 round 1): D:/rc_tmp/critic/fx/review/r1_<slice>.json for one slice, from the slice's capture
manifests (<caps>/manifest_*.tsv and fx1b.tsv: family, event, tier, ms, gif, real|lab, description) and the answer to
each of the designer's notes it owns (NOTES below: note ids, what changed, or why nothing did). Same fields as
index.json plus note_ids and change; a removed event is listed with "removed": true; a note answered without a clip
carries "answered". Exits 1 when a listed clip is missing.

    python tools/art_pipeline/fx_lab/families/fx5_review.py [--caps D:/rc_tmp/critic/fx/fx5_1] [--slice 1]
"""
import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from review_index import area_of  # noqa: E402

REVIEW = Path("D:/rc_tmp/critic/fx/review")
# (family, event) -> (note ids, change); change None = the event is removed
NOTES = {
    ("fx_kit", "attack"): ([1], "the attacking wedge is picked up, swings round the hub along the wheel and rams its target, then springs home"),
    ("fx_kit", "shield"): ([3], "blue / clear bits rise up the wedge from the hub, crystallize into clear glass, one slight sheen, then the SHIELD sticker drops on"),
    ("fx_kit", "hit"): ([82], "the die-cut burst and the spray sit on the wedge's number"),
    ("impact_punch", "attack"): ([1, 81], "the wedge swings round the wheel and rams; die-cut explosion and ink burst on the target wedge's number"),
    ("impact_punch", "hit"): ([82], "die-cut burst and ink spray on the wedge's number"),
    ("sticker_slap", "default"): ([7], "no line behind the sticker: speed and a hard stop"),
    ("sticker_slap", "block"): ([8], "BLOCK comes with the shield crystal: bits rise, clear glass, a sheen, then the BLOCK sticker drops on"),
    ("sticker_slap", "shield"): ([3], "new: the corp's seal as the same crystal, the SHIELD sticker dropping on"),
    ("sticker_slap", "retaken"): ([9], None),
    ("pen_draw_on", "retaken"): ([9], "RETAKEN is a green grease-pen oval round the wedge we took back"),
    ("sticker_slap", "bought"): ([10], "no lines"),
    ("sticker_slap", "sold"): ([11], "no lines"),
    ("sticker_slap", "crew"): ([12], "no lines"),
    ("sticker_slap", "brief_sticker"): ([13], "no lines"),
    ("sticker_slap", "outcome_sticker"): ([14], "no lines"),
    ("sticker_slap", "crew_result"): ([15], "no lines"),
    ("sticker_slap", "go_stay"): ([16], "no lines"),
    ("sticker_slap", "heat_tag"): ([17], "a pink +1 on the HUD's HEAT bar (the gauge shown for the take; FX5-2 owns the HUD placement helper)"),
    ("stamp_thunk", "default"): ([18], "the faint block is gone: the print lands at the contact"),
    ("stamp_thunk", "taken"): ([19], None),
    ("stamp_thunk", "target_acquired"): ([22, 131], "the corp's voice: TARGET CAPTURED in its holo stamp (corp colour, chromatic split, scanlines)"),
    ("stamp_thunk", "held"): ([130], "the corp's voice: STILL AT LARGE in its holo stamp"),
    ("stamp_thunk", "saved"): ([27], None),
    ("stamp_thunk", "turn"): ([29], "stamped over the wheel core"),
    ("refuse", "card"): ([39], "the X runs corner to corner over the whole sticker"),
    ("refuse", "wedge"): ([40], "the X is centred on the wedge"),
    ("refuse", "nothing_picked"): ([43], None),
    ("pen_draw_on", "route"): ([46], "on the wheel the route runs radially, hub side to rim along the spoke"),
    ("pen_draw_on", "ring"): ([48], "an oval that holds most of the wedge (no longer the wedge outline)"),
    ("pen_draw_on", "frame_select"): ([55], "the frame now sits round the card (placed in the view's own space); a hand card stands in for the crew card on the map"),
    ("press_in", "send_it"): ([71], "peels from its top-right corner, flies to the wheel core, slaps with a hard stop and dissolves into code bits (FX5-2's dissolve); the SEND IT sequence runs after"),
    ("press_in", "deploy"): ([72], "speed and a hard stop, nothing thrown"),
    ("press_in", "verb"): ([73], "no paper reaction, sparks or outline: speed and a hard stop"),
    ("press_in", "chip"): ([74], "same as verb: speed and a hard stop"),
    ("press_in", "continue"): ([75], "speed and a hard stop"),
    ("press_in", "menu_chip"): ([76], "speed and a hard stop"),
    ("wheel_ratchet", "double_activation"): ([98], "our wedge fires visibly twice (two pulses), x2 stamped with the second"),
    ("moment_outcome", "raid_held"): ([130], "the corp's voice: STILL AT LARGE, its holo stamp in the corp colour"),
    ("moment_outcome", "raid_lost"): ([131, 22], "the corp's voice: TARGET CAPTURED, its holo stamp in the corp colour"),
}
# notes answered with no clip of their own
ANSWERED = [
    {"family": "refuse", "event": "disabled_reason", "note_ids": [44],
     "answered": "kept per the default: a pencil note scribbles the reason beside a greyed-out control, only on that click; unchanged"},
    {"family": "pen_draw_on", "event": "threat_route", "note_ids": [47],
     "answered": "a raid effect filmed on the wheel as a stand-in: paused with the raid work (#113); the radial rule applies to wheel routes now (route)"},
    {"family": "pen_draw_on", "event": "reach_hatch", "note_ids": [53],
     "answered": "a raid effect (the range of a placed unit's reach): paused with the raid work"},
    {"family": "pen_draw_on", "event": "legal_cells", "note_ids": [54],
     "answered": "a raid effect (where a unit may be placed): paused with the raid work"},
]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--caps", default="D:/rc_tmp/critic/fx/fx5_1")
    ap.add_argument("--slice", default="1")
    args = ap.parse_args()
    caps = Path(args.caps)
    rows, missing, seen = [], [], set()
    for m in sorted(caps.rglob("*.tsv"), key=lambda q: q.stat().st_mtime, reverse=True):  # the newest take wins
        for line in m.read_text(encoding="utf-8").splitlines():
            c = line.split("\t")
            if len(c) < 7 or (c[0], c[1]) not in NOTES or (c[0], c[1]) in seen:
                continue
            fam, ev, tier, ms, _gif, kind, desc = c[:7]
            seen.add((fam, ev))
            ids, change = NOTES[(fam, ev)]
            webp, png = REVIEW / fam / ("%s.webp" % ev), REVIEW / fam / ("%s.png" % ev)
            for f in (webp, png):
                if not f.exists():
                    missing.append(str(f))
            rows.append({"family": fam, "event": ev, "area": area_of(fam, ev), "tier": tier, "ms": int(float(ms)),
                         "real_or_lab": kind, "one_line": desc, "webp": webp.as_posix(), "png": png.as_posix(),
                         "note_ids": ids, "change": change})
    for (fam, ev), (ids, change) in NOTES.items():
        if change is None:
            rows.append({"family": fam, "event": ev, "removed": True, "note_ids": ids, "change": "removed"})
        elif (fam, ev) not in seen:
            missing.append("%s/%s (no capture)" % (fam, ev))
    rows += ANSWERED
    out = REVIEW / ("r1_%s.json" % args.slice)
    out.write_text(json.dumps(rows, indent=1), encoding="utf-8")
    print("fx5_review: %d entries -> %s, %d missing" % (len(rows), out, len(missing)))
    for m in missing:
        print("  missing", m)
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
