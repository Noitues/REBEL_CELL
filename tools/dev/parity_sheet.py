"""Reference vs Godot capture: per-region difference numbers, a verdict, and one review sheet.

Port contract item 4 (docs/process/PORT_CONTRACT.md). Replaces "looks close" with numbers per region, so a parity
loop has a stop condition. Merges what look_sheet.py / parity_sheet / post_parity did separately for one image pair.

    python tools/dev/parity_sheet.py --ref plate.png --test godot.png --out D:/rc_tmp/parity/hq1
    python tools/dev/parity_sheet.py --ref plate.png --test godot.png --mask plate_id.png --band mean=8,p99=40 --out ...
    python tools/dev/parity_sheet.py ... --band-file bands.json      # {"<region hex or name>": {"mean": 6, "p99": 30}, "*": {...}}

Regions: with --mask (an id image such as a golden plate's `_id.png`), every distinct mask colour is a region named by
its hex (`#rrggbb`), optionally renamed with --names names.json {"#ff0000": "sky"}. Without a mask: a 3x3 grid.
Numbers per region: mean and p99 of the per-pixel difference (0-255, Rec.709-weighted RGB), mean luminance of ref and
test (exposure drift shows here), and the share of pixels over 32. Default band: mean <= 10 and p99 <= 48.
Writes <out>/parity.json and <out>/sheet.png (ref | test | diff heat-map, failing regions outlined).
If the sizes differ, test is resized to ref (and the JSON says so: a camera / resolution mismatch is itself a finding).
Exit 0 when every region passes, 1 otherwise.
Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

W709 = np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
MAX_MASK_REGIONS = 64


def load_rgb(p: str) -> np.ndarray:
    return np.asarray(Image.open(p).convert("RGB"), dtype=np.float32)


def parse_band(s: str) -> dict:
    out = {}
    for part in s.split(","):
        k, _, v = part.partition("=")
        out[k.strip()] = float(v)
    return out


def heat(d: np.ndarray) -> np.ndarray:
    t = np.clip(d / 64.0, 0, 1)
    r = np.clip(t * 2, 0, 1)
    g = np.clip(t * 2 - 1, 0, 1)
    b = np.clip(1 - t * 3, 0, 1) * 0.35
    return (np.stack([r, g, b], -1) * 255).astype(np.uint8)


def regions_from_mask(mask_p: str, shape: tuple[int, int], names: dict) -> list[tuple[str, np.ndarray]]:
    m = Image.open(mask_p).convert("RGB")
    if m.size != (shape[1], shape[0]):
        m = m.resize((shape[1], shape[0]), Image.NEAREST)
    a = np.asarray(m, dtype=np.uint32)
    key = (a[..., 0] << 16) | (a[..., 1] << 8) | a[..., 2]
    vals, counts = np.unique(key, return_counts=True)
    order = np.argsort(-counts)
    vals, counts = vals[order], counts[order]
    min_px = 0.002 * key.size
    regs = []
    for v, c in zip(vals[:MAX_MASK_REGIONS], counts[:MAX_MASK_REGIONS]):
        if c < min_px:
            continue
        hx = f"#{int(v):06x}"
        regs.append((names.get(hx, hx), key == v))
    return regs


def grid_regions(shape: tuple[int, int]) -> list[tuple[str, np.ndarray]]:
    h, w = shape
    regs = []
    for gy, row in enumerate(("top", "mid", "bottom")):
        for gx, col in enumerate(("left", "centre", "right")):
            m = np.zeros(shape, bool)
            m[gy * h // 3:(gy + 1) * h // 3, gx * w // 3:(gx + 1) * w // 3] = True
            regs.append((f"{row}-{col}", m))
    return regs


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--ref", required=True)
    ap.add_argument("--test", required=True)
    ap.add_argument("--mask")
    ap.add_argument("--names")
    ap.add_argument("--band", default="mean=10,p99=48")
    ap.add_argument("--band-file")
    ap.add_argument("--out", required=True)
    ap.add_argument("--sheet-width", type=int, default=2400)
    a = ap.parse_args(argv)

    ref = load_rgb(a.ref)
    test_img = Image.open(a.test).convert("RGB")
    resized = test_img.size != (ref.shape[1], ref.shape[0])
    if resized:
        test_img = test_img.resize((ref.shape[1], ref.shape[0]), Image.LANCZOS)
    test = np.asarray(test_img, dtype=np.float32)
    diff = np.abs(ref - test) @ W709
    lum_r, lum_t = ref @ W709, test @ W709
    names = json.loads(Path(a.names).read_text(encoding="utf-8")) if a.names else {}
    regs = regions_from_mask(a.mask, diff.shape, names) if a.mask else grid_regions(diff.shape)
    default_band = parse_band(a.band)
    bands = json.loads(Path(a.band_file).read_text(encoding="utf-8")) if a.band_file else {}

    results, ok_all = [], True
    for name, m in regs:
        d = diff[m]
        band = bands.get(name, bands.get("*", default_band))
        r = {"region": name, "px_share": round(float(m.mean()), 4),
             "mean": round(float(d.mean()), 2), "p99": round(float(np.percentile(d, 99)), 2),
             "over32": round(float((d > 32).mean()), 4),
             "lum_ref": round(float(lum_r[m].mean()), 1), "lum_test": round(float(lum_t[m].mean()), 1), "band": band}
        r["pass"] = all(r[k] <= v for k, v in band.items() if k in ("mean", "p99", "over32"))
        ok_all &= r["pass"]
        results.append(r)

    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    summary = {"ref": a.ref, "test": a.test, "mask": a.mask, "size": [ref.shape[1], ref.shape[0]],
               "test_resized": resized, "overall": {"mean": round(float(diff.mean()), 2),
                                                    "p99": round(float(np.percentile(diff, 99)), 2)},
               "verdict": "PASS" if ok_all else "FAIL", "regions": results}
    (out / "parity.json").write_text(json.dumps(summary, indent=1), encoding="utf-8")

    hm = Image.fromarray(heat(diff))
    draw = ImageDraw.Draw(hm)
    for (name, m), r in zip(regs, results):
        if not r["pass"]:
            ys, xs = np.nonzero(m)
            draw.rectangle([int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())], outline=(255, 255, 255), width=3)
            draw.text((int(xs.min()) + 6, int(ys.min()) + 4), f"{name} {r['mean']}/{r['p99']}", fill=(255, 255, 255))
    tiles = [Image.fromarray(ref.astype(np.uint8)), test_img, hm]
    w, h = tiles[0].size
    sheet = Image.new("RGB", (w * 3, h + 28), (20, 20, 24))
    for i, t in enumerate(tiles):
        sheet.paste(t, (i * w, 28))
    ImageDraw.Draw(sheet).text((8, 8), f"REF | TEST | DIFF   verdict {summary['verdict']}   overall mean "
                                        f"{summary['overall']['mean']} p99 {summary['overall']['p99']}", fill=(235, 235, 235))
    if sheet.width > a.sheet_width:
        sheet = sheet.resize((a.sheet_width, int(sheet.height * a.sheet_width / sheet.width)), Image.LANCZOS)
    sheet.save(out / "sheet.png")

    print(f"parity_sheet: {summary['verdict']}  overall mean {summary['overall']['mean']} p99 {summary['overall']['p99']}"
          f"{'  (test resized to ref: camera/resolution mismatch?)' if resized else ''}  -> {out}")
    for r in sorted(results, key=lambda r: (r["pass"], -r["mean"]))[:12]:
        print(f"  {'ok  ' if r['pass'] else 'FAIL'} {r['region']:<14} {r['px_share'] * 100:5.1f}%  mean {r['mean']:6.2f}"
              f"  p99 {r['p99']:6.2f}  lum {r['lum_ref']:.0f}->{r['lum_test']:.0f}")
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(main())
