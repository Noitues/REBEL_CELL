"""FW1 parity: Godot lab captures vs the PK1 reference stills, per region against bands.json, plus one review sheet.

    python tools/fw_lab/fw_parity.py --shots D:/rc_tmp/captures/fw1/shots --out D:/rc_tmp/captures/fw1

Reads the references from the art-pass kit (D:/rc_art/art-pass/docs/handoff/art_fw1/port, read-only; --refs repoints it) and the
region masks / state / bands from tools/fw_lab/kit. Metric (bands.json note): mean and p99 of |ref - port| over the region, RGB mean,
0-255. A region passes when both are under its band. The wheel masks are id images (id value = pixel value 1..30, see bands.json
`regions`); regions are computed here (tags / needles / drips are under tools/dev/parity_sheet.py's 0.2 % floor).
Cards have no proposed bands: the card is compared per element bbox against the wheel-style rule (mean/p99 under the reference's
own sigma-1.5 blur difference x 1.5, computed here the same way), so the card numbers are comparable to the wheel's.
Writes <out>/parity.json and <out>/parity_sheet.png. Run as a file; never `python -`.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

KIT = Path(__file__).resolve().parent / "kit"
DEFAULT_REFS = Path("D:/rc_art/art-pass/docs/handoff/art_fw1/port")
STILLS = ["idle", "idle_clean", "mid_sendit_corp_attack", "mid_sendit_ours_attack", "spin_end"]
BAND_FACTOR = 1.5
CARD_BG = (40, 44, 52)


def load(p: Path, mode: str = "RGB") -> np.ndarray:
    return np.asarray(Image.open(p).convert(mode), dtype=np.float32)


def diff_map(ref: np.ndarray, test: np.ndarray) -> np.ndarray:
    return np.abs(ref - test).mean(axis=2)


def region_stats(d: np.ndarray, m: np.ndarray) -> tuple[float, float]:
    v = d[m]
    return float(v.mean()), float(np.percentile(v, 99))


def heat(d: np.ndarray) -> Image.Image:
    t = np.clip(d / 64.0, 0, 1)
    r = np.clip(t * 2, 0, 1)
    g = np.clip(t * 2 - 1, 0, 1)
    b = np.clip(1 - t * 3, 0, 1) * 0.35
    return Image.fromarray((np.stack([r, g, b], -1) * 255).astype(np.uint8))


def wheel_row(ref_dir: Path, shots: Path, still: str, report: dict) -> list[Image.Image]:
    ref_p = ref_dir / "refs" / "wheel" / f"{still}.png"
    test_p = shots / f"wheel_{still}.png"
    bands = json.loads((KIT / "wheel" / "bands.json").read_text(encoding="utf-8"))
    names = bands["regions"]
    sb = bands["stills"][still]["regions"]
    ref = load(ref_p)
    test = load(test_p)
    ids = load(KIT / "wheel" / f"{still}_id.png", "L")
    d = diff_map(ref, test)
    out = {}
    fails = []
    for rname, b in sb.items():
        m = ids == float(b["id"])
        if m.sum() == 0:
            continue
        mean, p99 = region_stats(d, m)
        ok = mean <= b["band_mean"] and p99 <= b["band_p99"]
        out[rname] = {"id": b["id"], "pixels": int(m.sum()), "mean": round(mean, 2), "p99": round(p99, 2),
                      "band_mean": b["band_mean"], "band_p99": b["band_p99"], "pass": ok,
                      "gap_mean": round(mean - b["band_mean"], 2), "gap_p99": round(p99 - b["band_p99"], 2),
                      "lum_ref": round(float(ref[m].mean()), 1), "lum_test": round(float(test[m].mean()), 1)}
        if not ok:
            fails.append(rname)
    report[still] = {"regions": out, "in_band": sum(1 for v in out.values() if v["pass"]), "total": len(out)}
    box = bands["capture"]["wheel_box_xywh"]
    x, y, w, h = box
    crops = []
    hm = heat(d)
    dr = ImageDraw.Draw(hm)
    for rname in fails:
        mk = ids == float(out[rname]["id"])
        ys, xs = np.nonzero(mk)
        dr.rectangle([int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())], outline=(255, 255, 255), width=2)
    for im in (Image.fromarray(ref.astype(np.uint8)), Image.fromarray(test.astype(np.uint8)), hm):
        crops.append(im.crop((x, y, x + w, y + h)).resize((w // 2, h // 2), Image.LANCZOS))
    return crops


def card_row(ref_dir: Path, shots: Path, report: dict) -> list[Image.Image]:
    ref_p = ref_dir / "refs" / "cards" / "FORTIFY.png"
    test_p = shots / "card_FORTIFY.png"
    layout = json.loads((KIT / "cards_layout.json").read_text(encoding="utf-8"))
    card = next(c for c in layout["cards"] if c["id"] == "FORTIFY")

    def flat(p: Path) -> Image.Image:
        im = Image.open(p).convert("RGBA")
        bg = Image.new("RGBA", im.size, CARD_BG + (255,))
        bg.alpha_composite(im)
        return bg.convert("RGB")

    ref_i, test_i = flat(ref_p), flat(test_p)
    ref = np.asarray(ref_i, dtype=np.float32)
    test = np.asarray(test_i, dtype=np.float32)
    self_blur = np.asarray(ref_i.filter(ImageFilter.GaussianBlur(1.5)), dtype=np.float32)
    d = diff_map(ref, test)
    ds = diff_map(ref, self_blur)
    out = {}
    taken = np.zeros(d.shape, bool)
    for e in card["elements"]:
        bx, by, bw, bh = e["bbox"]
        m = np.zeros(d.shape, bool)
        m[max(int(by) - 2, 0):int(by + bh) + 2, max(int(bx) - 2, 0):int(bx + bw) + 2] = True
        # ordered small-over-large: later elements keep their pixels, `art` keeps what no other element claims
        out[e["kind"]] = m
    names = ["cost", "mark", "title", "leaf", "number"]
    res = {}
    for k in names + ["art"]:
        m = out.get(k)
        if m is None:
            continue
        m = m & ~taken if k == "art" else m
        taken |= m if k != "art" else np.zeros(d.shape, bool)
        mean, p99 = region_stats(d, m)
        sm, sp = region_stats(ds, m)
        bm, bp = round(max(sm * BAND_FACTOR, 4.0), 2), round(max(sp * BAND_FACTOR, 24.0), 2)
        res[k] = {"pixels": int(m.sum()), "mean": round(mean, 2), "p99": round(p99, 2), "band_mean": bm, "band_p99": bp,
                  "pass": mean <= bm and p99 <= bp, "gap_mean": round(mean - bm, 2), "gap_p99": round(p99 - bp, 2)}
    report["card_FORTIFY"] = {"regions": res, "in_band": sum(1 for v in res.values() if v["pass"]), "total": len(res),
                              "note": "no kit bands for cards: band = sigma-1.5 self-blur difference x 1.5 (floors mean 4, p99 24), bbox regions"}
    return [ref_i.resize((w * 2, h * 2), Image.NEAREST) for w, h in [ref_i.size]] + \
           [test_i.resize((test_i.width * 2, test_i.height * 2), Image.NEAREST), heat(d).resize((d.shape[1] * 2, d.shape[0] * 2), Image.NEAREST)]


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--shots", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--refs", default=str(DEFAULT_REFS))
    ap.add_argument("--stills", default=",".join(STILLS))
    a = ap.parse_args()
    shots, out, refs = Path(a.shots), Path(a.out), Path(a.refs)
    out.mkdir(parents=True, exist_ok=True)
    report: dict = {}
    rows: list[tuple[str, list[Image.Image]]] = []
    rows.append(("card FORTIFY (2x): ref | Godot | diff", card_row(refs, shots, report)))
    for s in a.stills.split(","):
        rows.append((f"wheel {s} (wheel box, 1/2): ref | Godot | diff (failing regions boxed)", wheel_row(refs, shots, s, report)))
    total_in = sum(v["in_band"] for v in report.values())
    total = sum(v["total"] for v in report.values())
    report["summary"] = {"in_band": total_in, "out_of_band": total - total_in, "total": total}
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
        print(f"  {k}: {v['in_band']}/{v['total']} in band")
    return 0


if __name__ == "__main__":
    sys.exit(main())
