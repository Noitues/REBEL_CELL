"""FW3 parity: Godot lab captures vs the PK2 reference stills, verdicts from the art-pass parity_v2 metric, plus one review sheet.

    python tools/fw_lab/fw_parity.py --shots D:/rc_tmp/captures/fw2/shots --out D:/rc_tmp/captures/fw2

parity_v2 (art-pass tools/art_pipeline/port_export/parity_v2.py, imported, not copied) is the verdict: Gaussian sigma 4 blur
mean / p99 plus Sobel edge SSIM per region against refs/bands.json (kit copy: assets/fw/kit/bands_v3.json, reseed-calibrated).
Wheel regions come from the *_id.png masks, the card from cards/FORTIFY_id.png (bands set card/FORTIFY). Sheet layout as FW1:
one row per set, ref | Godot | diff (failing regions boxed). Writes <out>/parity.json and <out>/parity_sheet.png.
Run as a file; never `python -`.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

KIT = Path(__file__).resolve().parent.parent.parent / "assets" / "fw" / "kit"
DEFAULT_REFS = Path("D:/rc_art/art-pass/docs/handoff/art_fw1/port")
V2_DIR = Path("D:/rc_art/art-pass/tools/art_pipeline/port_export")
STILLS = ["idle", "idle_clean", "mid_sendit_corp_attack", "mid_sendit_ours_attack", "spin_end"]
CARD_ID = "FORTIFY"
WHEEL_BOX = (530, 40, 860, 860)

sys.path.insert(0, str(V2_DIR))
import parity_v2 as pv  # noqa: E402


def heat(d: np.ndarray) -> Image.Image:
    t = np.clip(d / 48.0, 0, 1)
    r = np.clip(t * 2, 0, 1)
    g = np.clip(t * 2 - 1, 0, 1)
    b = np.clip(1 - t * 3, 0, 1) * 0.35
    return Image.fromarray((np.stack([r, g, b], -1) * 255).astype(np.uint8))


def evaluate_set(ref_p: Path, test_p: Path, mask_p: Path, bset: dict, bg: int = 128) -> tuple[dict, int, np.ndarray, np.ndarray]:
    ref, ra = pv.load(str(ref_p), bg)
    test, ta = pv.load(str(test_p), bg)
    if ref.shape != test.shape:
        raise SystemExit(f"size mismatch {ref_p} {ref.shape} vs {test_p} {test.shape}")
    mask = np.asarray(Image.open(mask_p).convert("L"))
    names = {k: v["id"] for k, v in bset["regions"].items() if k != "all"}
    allsel = ((ra > 0) | (ta > 0)) if ra is not None and ta is not None else (mask > 0)
    stats = pv.evaluate(ref, test, mask, names, allsel)
    res, ok = pv.verdict(stats, bset["regions"])
    d, s = pv.maps(ref, test)
    return res, ok, d, mask


def row_tiles(ref_p: Path, test_p: Path, d: np.ndarray, mask: np.ndarray, res: dict, bset: dict, crop, scale: float, flat_bg: bool) -> list[Image.Image]:
    def img(p: Path) -> Image.Image:
        im = Image.open(p).convert("RGBA")
        if flat_bg:
            g = Image.new("RGBA", im.size, (128, 128, 128, 255))
            g.alpha_composite(im)
            im = g
        return im.convert("RGB")

    hm = heat(d)
    dr = ImageDraw.Draw(hm)
    for nm, r in res.items():
        if r.get("in_band") is False and nm != "all":
            rid = bset["regions"][nm]["id"]
            ys, xs = np.nonzero(mask == rid)
            if len(xs):
                dr.rectangle([int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())], outline=(255, 255, 255), width=2)
    tiles = []
    for im in (img(ref_p), img(test_p), hm):
        if crop:
            im = im.crop(crop)
        tiles.append(im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS))
    return tiles


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--shots", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--refs", default=str(DEFAULT_REFS))
    ap.add_argument("--stills", default=",".join(STILLS))
    ap.add_argument("--cards", default=CARD_ID, help="comma list of card ids (FW7: VIRUS cards too)")
    ap.add_argument("--card-shots", default="", help="folder of card_<ID>.png when not the wheel shots folder")
    a = ap.parse_args()
    shots, out, refs = Path(a.shots), Path(a.out), Path(a.refs)
    out.mkdir(parents=True, exist_ok=True)
    bands = json.loads((KIT / "bands_v3.json").read_text(encoding="utf-8"))["sets"]
    report: dict = {}
    rows: list[tuple[str, list[Image.Image]]] = []

    card_shots = Path(a.card_shots) if a.card_shots else shots
    for cid in [c for c in a.cards.split(",") if c]:
        key = f"card/{cid}"
        ref_p, test_p = refs / "refs" / "cards" / f"{cid}.png", card_shots / f"card_{cid}.png"
        res, ok, d, mask = evaluate_set(ref_p, test_p, KIT / "cards" / f"{cid}_id.png", bands[key])
        report[key] = {"regions": res, "in_band": ok, "total": len([1 for v in res.values() if v.get("in_band") is not None])}
        rows.append((f"card {cid} (2x): ref | Godot | diff (failing regions boxed)", row_tiles(ref_p, test_p, d, mask, res, bands[key], None, 2.0, True)))

    for s in a.stills.split(","):
        key = f"wheel/{s}"
        ref_p, test_p = refs / "refs" / "wheel" / f"{s}.png", shots / f"wheel_{s}.png"
        res, ok, d, mask = evaluate_set(ref_p, test_p, KIT / "wheel" / f"{s}_id.png", bands[key])
        report[key] = {"regions": res, "in_band": ok, "total": len([1 for v in res.values() if v.get("in_band") is not None])}
        x, y, w, h = WHEEL_BOX
        rows.append((f"wheel {s} (wheel box, 1/2): ref | Godot | diff (failing regions boxed)",
                     row_tiles(ref_p, test_p, d, mask, res, bands[key], (x, y, x + w, y + h), 0.5, False)))

    total_in = sum(v["in_band"] for v in report.values())
    total = sum(v["total"] for v in report.values())
    report["summary"] = {"in_band": total_in, "out_of_band": total - total_in, "total": total,
                         "metric": "parity_v2 (blur sigma 4 mean/p99 + Sobel edge SSIM), kit bands v3 (refs/bands.json @ art-pass 9d594493)"}
    (out / "parity.json").write_text(json.dumps(report, indent=1), encoding="utf-8")
    width = max(sum(i.width for i in r[1]) for r in rows)
    height = sum(max(i.height for i in r[1]) + 20 for r in rows)
    sheet = Image.new("RGB", (width, height), (20, 20, 24))
    dr = ImageDraw.Draw(sheet)
    y = 0
    for title, tiles in rows:
        dr.text((6, y + 4), title, fill=(235, 235, 235))
        x = 0
        for t in tiles:
            sheet.paste(t, (x, y + 20))
            x += t.width
        y += 20 + max(t.height for t in tiles)
    sheet.save(out / "parity_sheet.png")
    print(f"fw_parity: in band {total_in}/{total}  -> {out / 'parity.json'}  {out / 'parity_sheet.png'}")
    for k, v in report.items():
        if k == "summary":
            continue
        bad = [n for n, r in v["regions"].items() if r.get("in_band") is False]
        print(f"  {k}: {v['in_band']}/{v['total']} in band; out: {','.join(bad)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
