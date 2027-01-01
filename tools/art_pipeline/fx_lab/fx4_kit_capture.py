"""FX4 review (ART-FX1): films the FX1b kit set (fx_lab.tscn: attack, hit, shield, shatter, shatter_ours, card_play on
the real fight, played by the view's seams) with docs/handoff/art_fx1/FX_seams.patch applied, so each clip is what
build gets; writes <review>/fx_kit/<event>.webp + .png (review_webp) and <caps>/fx1b.tsv for review_index.py.
Apply the patch before the run (`git apply docs/handoff/art_fx1/FX_seams.patch`) and revert it after.

    python tools/art_pipeline/fx_lab/fx4_kit_capture.py [--caps D:/rc_tmp/critic/fx/fx4] [--skip-run]
"""
import argparse
import sys
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE / "families"))
import fx_capture as fx1  # noqa: E402
import review_webp  # noqa: E402

MODE = "fx4"
FAMILY = "fx_kit"
# event -> (tier, the beat's seconds at x1 as the fight schedules it, real|lab, one line)
EVENTS = {
    "attack": ("fx_punch", 550, "real", "FX5: the attacking wedge is picked up, swings round the wheel and rams its target; burst on the number"),
    "hit": ("fx_beat", 300, "real", "FX5: a hit lands: flash, burst and spray on the wedge's number, the number stamps from before to after"),
    "shield": ("fx_punch", 450, "real", "FX5: a corp seal rises: blue bits up the wedge, clear glass, a sheen, the SHIELD sticker drops on"),
    "shatter": ("fx_punch", 400, "real", "a corp seal breaks: glass_shatter, the halves split and tiny bits clear"),
    "shatter_ours": ("fx_punch", 400, "real", "our seal breaks: glass_shatter on paper and tape, no holo"),
    "card_play": ("fx_beat", 300, "real", "a program sticker slaps on its target wedge and sinks into it as code bits"),
}


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--caps", default="D:/rc_tmp/critic/fx/fx4")
    ap.add_argument("--skip-run", action="store_true")
    ap.add_argument("--events", default="", help="FX5: only these events (comma list; default all)")
    args = ap.parse_args()
    caps = Path(args.caps)
    raw = caps / "raw_kit"
    logs = caps / "logs"
    logs.mkdir(parents=True, exist_ok=True)
    if not args.skip_run and fx1.run_lab(raw, MODE, logs) != 0:
        return 1
    rows = []
    want = [e for e in args.events.split(",") if e]
    for ev, (tier, ms, kind, desc) in EVENTS.items():
        if want and ev not in want:
            continue
        fr = fx1.frames(raw, MODE, ev)
        if not fr:
            print("fx4_kit_capture: no frames for", ev)
            continue
        clip = [Image.open(p).convert("RGB") for p in fr[max(0, fx1.PAD_PRE - 1):]]
        webp, _png = review_webp.emit(clip, FAMILY, ev, fx1.FPS)
        rows.append("\t".join([FAMILY, ev, tier, str(ms), webp, kind, desc]))
    (caps / "fx1b.tsv").write_text("\n".join(rows) + "\n", encoding="utf-8")
    print("fx4_kit_capture: %d events" % len(rows))
    return 0 if len(rows) == (len(want) if want else len(EVENTS)) else 1


if __name__ == "__main__":
    sys.exit(main())
