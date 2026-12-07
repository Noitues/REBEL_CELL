"""PK2 parity metric v2. Per region of a mask: (1) mean and p99 of |blur4(ref) - blur4(test)|, RGB mean, 0-255 scale, Gaussian sigma 4 px at 1x;
(2) edge-structure score: SSIM (Gaussian window sigma 2) between the Sobel magnitudes of the two images (grey, after a sigma 1.5 blur), mean over the region.
Verdict per region: in band when blur_mean <= band.mean, blur_p99 <= band.p99, edge_ssim >= band.edge_ssim_min.
numpy + Pillow only. Usage:
  python parity_v2.py --ref REF.png --test TEST.png --mask MASK.png --bands refs/bands.json --key wheel/idle [--region-names wedge_01:1,hub:20] [--bg 128]
  --key picks bands["sets"][key]["regions"][name] (see bands.json); without --bands the metrics are printed without verdicts.
RGBA inputs are composited over grey --bg (default 128) first. Prints JSON, exit code 0 always (the caller reads in_band)."""
import argparse, json, sys
import numpy as np
from PIL import Image

SIGMA_BLUR, SIGMA_PRE, SIGMA_WIN = 4.0, 1.5, 2.0


def load(p, bg=128):
    im = Image.open(p)
    if im.mode in ("RGBA", "LA", "P"):
        im = im.convert("RGBA")
        g = Image.new("RGBA", im.size, (bg, bg, bg, 255))
        a = np.asarray(im)[..., 3]
        return np.asarray(Image.alpha_composite(g, im).convert("RGB")).astype(np.float32), a
    return np.asarray(im.convert("RGB")).astype(np.float32), None


def gblur(a, sigma):
    r = int(3 * sigma) + 1
    k = np.exp(-(np.arange(-r, r + 1) ** 2) / (2 * sigma ** 2)).astype(np.float32)
    k /= k.sum()
    out = a.astype(np.float32)
    for ax in (0, 1):
        pad = [(0, 0)] * out.ndim
        pad[ax] = (r, r)
        p = np.pad(out, pad, mode="edge")
        acc = np.zeros_like(out)
        n = out.shape[ax]
        for i, w in enumerate(k):
            sl = [slice(None)] * out.ndim
            sl[ax] = slice(i, i + n)
            acc += w * p[tuple(sl)]
        out = acc
    return out


def sobel_mag(rgb):
    g = gblur(rgb @ np.array([.299, .587, .114], np.float32), SIGMA_PRE)
    p = np.pad(g, 1, mode="edge")
    gx = (p[:-2, 2:] + 2 * p[1:-1, 2:] + p[2:, 2:]) - (p[:-2, :-2] + 2 * p[1:-1, :-2] + p[2:, :-2])
    gy = (p[2:, :-2] + 2 * p[2:, 1:-1] + p[2:, 2:]) - (p[:-2, :-2] + 2 * p[:-2, 1:-1] + p[:-2, 2:])
    return np.clip(np.hypot(gx, gy) / 4.0, 0, 255)


def ssim_map(x, y, L=255.0):
    c1, c2 = (0.01 * L) ** 2, (0.03 * L) ** 2
    mx, my = gblur(x, SIGMA_WIN), gblur(y, SIGMA_WIN)
    sxx, syy, sxy = gblur(x * x, SIGMA_WIN) - mx * mx, gblur(y * y, SIGMA_WIN) - my * my, gblur(x * y, SIGMA_WIN) - mx * my
    return ((2 * mx * my + c1) * (2 * sxy + c2)) / ((mx * mx + my * my + c1) * (sxx + syy + c2))


def maps(ref, test):
    """per-pixel blur difference (RGB mean) and edge SSIM map"""
    d = np.abs(np.stack([gblur(ref[..., c], SIGMA_BLUR) - gblur(test[..., c], SIGMA_BLUR) for c in range(3)], -1)).mean(-1)
    return d, ssim_map(sobel_mag(ref), sobel_mag(test))


def region_stats(d, s, sel):
    if int(sel.sum()) < 30:
        return None
    return {"pixels": int(sel.sum()), "blur_mean": round(float(d[sel].mean()), 3), "blur_p99": round(float(np.percentile(d[sel], 99)), 3), "edge_ssim": round(float(s[sel].mean()), 4)}


def evaluate(ref, test, mask, names, extra_all=None):
    d, s = maps(ref, test)
    out = {}
    for nm, rid in names.items():
        r = region_stats(d, s, mask == rid)
        if r:
            out[nm] = r
    if extra_all is not None:
        r = region_stats(d, s, extra_all)
        if r:
            out["all"] = r
    return out


def verdict(stats, bands):
    res, ok = {}, 0
    for nm, st in stats.items():
        b = (bands or {}).get(nm)
        if not b:
            res[nm] = dict(st, in_band=None)
            continue
        v = {"blur_mean": st["blur_mean"] <= b["blur_mean"], "blur_p99": st["blur_p99"] <= b["blur_p99"], "edge_ssim": st["edge_ssim"] >= b["edge_ssim_min"]}
        res[nm] = dict(st, in_band=all(v.values()), pass_each=v, band=b)
        ok += all(v.values())
    return res, ok


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref", required=True)
    ap.add_argument("--test", required=True)
    ap.add_argument("--mask", required=True)
    ap.add_argument("--bands")
    ap.add_argument("--key")
    ap.add_argument("--region-names", help="name:id,name:id (default: the names in the bands set)")
    ap.add_argument("--bg", type=int, default=128)
    a = ap.parse_args()
    ref, ra = load(a.ref, a.bg)
    test, ta = load(a.test, a.bg)
    if ref.shape != test.shape:
        sys.exit("size mismatch %s vs %s" % (ref.shape, test.shape))
    mask = np.asarray(Image.open(a.mask).convert("L"))
    bset = None
    if a.bands:
        bj = json.load(open(a.bands))
        bset = bj["sets"][a.key]
        names = {k: v["id"] for k, v in bset["regions"].items() if k != "all"}
    else:
        names = {}
    if a.region_names:
        names = {kv.split(":")[0]: int(kv.split(":")[1]) for kv in a.region_names.split(",")}
    allsel = ((ra > 0) | (ta > 0)) if ra is not None and ta is not None else (mask > 0)
    st = evaluate(ref, test, mask, names, allsel)
    res, ok = verdict(st, {k: v for k, v in bset["regions"].items()} if bset else None)
    print(json.dumps({"in_band": ok, "total": len([1 for v in res.values() if v.get("in_band") is not None]), "regions": res}, indent=1))
