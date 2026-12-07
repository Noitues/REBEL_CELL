"""PK1 wheel items: refs/wheel/<still>.png + <still>_state.json + <still>_id.png, bands.json, sendit_motion.json, wheel_raw.json (params source).
Run from art-pass: python tools/art_pipeline/port_export/export_wheel.py [--only data,stills,masks]
Reads the wheel generator (D:/rc_art/wv1, art/wv1, read-only) and drives it through its own CDP frame driver."""
import argparse, json, math, os, subprocess, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
sys.path.insert(0, pc.WV_DIR)
import build_wv6 as m6  # sets w1.OWN to the WV6 file chain
from PIL import Image, ImageDraw
import numpy as np

W1 = m6.w1
WORK = os.path.join(pc.OUT, "work")
REFS = os.path.join(pc.OUT, "refs", "wheel")
WHEEL_BOX = (530, 40, 860, 860)  # x, y, w, h: the wheel square at 1x (needles included); build_wv3.WHEEL_BOX
SIZE = (1920, 1080)


def page_path():
    os.makedirs(WORK, exist_ok=True)
    engine = W1.b1.extract_engine(W1.b1.rd(W1.MOCK))
    html = W1.page(engine, "wv3Boot()")
    extra = "<script>" + pc.rd(os.path.join(pc.HERE, "pk_wheel.js")) + "</script>"
    marker = "<script>Promise.all("
    assert marker in html
    html = html.replace(marker, extra + marker, 1)
    p = os.path.join(WORK, "pk_wheel.html")
    with open(p, "w", encoding="utf-8") as f:
        f.write(html)
    return p


def run(tag, job):
    jp = os.path.join(WORK, "job_pk_%s.json" % tag)
    job.update({"page": os.path.join(WORK, "pk_wheel.html"), "w": SIZE[0], "h": SIZE[1]})
    with open(jp, "w", encoding="utf-8") as f:
        json.dump(job, f)
    subprocess.run(["node", os.path.join(pc.WV_DIR, "cdp_frames.mjs"), jp], check=True, timeout=3600)


def jl(name):
    return json.load(open(os.path.join(WORK, name), encoding="utf-8"))


def do_data():
    ev = lambda n, e: {"expr": e, "out": os.path.join(WORK, n)}
    run("data", {"evals": [ev("pk_info.json", "pkInfo()"), ev("pk_params.json", "pkParams()"), ev("pk_motion.json", "pkMotion()")]})
    info = jl("pk_info.json")
    names = list(info["stills"].items())
    evs = [ev("pk_state_%s.json" % n, "wv6Mode('wv6');pkState(%r)" % t) for n, t in names]
    shots = []
    os.makedirs(REFS, exist_ok=True)
    for n, t in names:
        s = "wv6Mode('wv6');wv6Still(0)" if n == "idle_clean" else "wv6Mode('wv6');wv3Set('turn',%s,1)" % t
        shots.append({"set": s, "out": os.path.join(REFS, n + ".png")})
    run("stills", {"evals": evs, "shots": shots})
    for n, t in names:
        st = jl("pk_state_%s.json" % n)
        st["still"] = n
        st["capture"] = {"size_px": list(SIZE), "wheel_box_xywh": list(WHEEL_BOX), "scale": 1, "format": "png"}
        st["generator_state"] = {"mode": "wv6", "CORP_FX": info["CORP_FX"], "DRIP_MODE": info["DRIP_MODE"], "forecast_arches": n != "idle_clean" and n != "spin_end"}
        json.dump(st, open(os.path.join(REFS, n + "_state.json"), "w"), indent=1)
    return info


def sector(cx, cy, r0, r1, a0, a1, n=24):
    pts = []
    for k in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * k / n)
        pts.append((cx + r1 * math.cos(a), cy + r1 * math.sin(a)))
    for k in range(n, -1, -1):
        a = math.radians(a0 + (a1 - a0) * k / n)
        pts.append((cx + r0 * math.cos(a), cy + r0 * math.sin(a)))
    return pts


REG = {"outside_wheel": 0, "wedge_01": 1, "hub": 20, "needles": 21, "tags": 22, "drips": 23}
for i in range(12):
    REG["wedge_%02d" % (i + 1)] = 1 + i  # wedge index i -> id 1+i (names are 1-based for readability)


def make_mask(st):
    g = st["geometry"]
    cx, cy, R0, R1, hubR = g["cx"], g["cy"], g["R0"], g["R1"], g["hubR"]
    im = Image.new("L", SIZE, 0)
    d = ImageDraw.Draw(im)
    x0, y0, w, h = WHEEL_BOX
    # disc of the wheel (rim ring + gaps between wedges count as wedge-ring: id 30)
    d.ellipse((cx - R1 - 6, cy - R1 - 6, cx + R1 + 6, cy + R1 + 6), fill=30)
    for w_ in st["wedges"]:
        a = w_["angle_deg"]
        h_ = w_["half_angle_diecut_deg"]
        d.polygon(sector(cx, cy, R0 - 3, R1 + 6, a - h_, a + h_), fill=1 + w_["index"])
    d.ellipse((cx - hubR - 12, cy - hubR - 12, cx + hubR + 12, cy + hubR + 12), fill=20)
    for n in st["needles"]:
        a = n["angle_deg"]
        r = math.radians(a)
        pa = (cx + (R1 + 36) * math.cos(r), cy + (R1 + 36) * math.sin(r))
        pb = (cx + (R1 + 74) * math.cos(math.radians(a - 4.6)), cy + (R1 + 74) * math.sin(math.radians(a - 4.6)))
        pc_ = (cx + (R1 + 74) * math.cos(math.radians(a + 4.6)), cy + (R1 + 74) * math.sin(math.radians(a + 4.6)))
        d.polygon([pa, pb, pc_], fill=21)
        lx, ly = n["label_xy"]
        d.rectangle((lx - 50, ly - 20, lx + 50, ly + 12), fill=21)
    for t in st["status_tags"]:
        d.ellipse((t["x"] - 30, t["y"] - 26, t["x"] + 30, t["y"] + 26), fill=22)
    for t in st["buff_tags"]:
        d.rectangle((t["x"] - 28, t["y"] - 15, t["x"] + 28, t["y"] + 15), fill=22)
    for dr in st["drips"]:
        sx, sy = dr["root_xy"]
        ex, ey = dr["stop_xy"]
        hw = dr["width"] / 2 + 1.5
        d.rectangle((sx - hw, sy, ex + hw, ey), fill=23)
        if dr["pool"]:
            p = dr["pool"]
            rx, ry = dr["width"] * p["size_k"] + 1.5, dr["width"] * 0.85 + 1.5
            d.ellipse((p["x"] - rx, p["y"] - ry, p["x"] + rx, p["y"] + ry), fill=23)
    return im


def blur_ref(a, sigma):
    """gaussian blur by separable convolution (numpy only)"""
    r = int(3 * sigma) + 1
    k = np.exp(-(np.arange(-r, r + 1) ** 2) / (2 * sigma ** 2))
    k /= k.sum()
    out = a.astype(np.float32)
    for ax in (0, 1):
        out = np.apply_along_axis(lambda v: np.convolve(np.pad(v, (r, r), mode="edge"), k, mode="valid"), ax, out)
    return out


def do_masks(info):
    bands = {"note": "PROPOSED per-region bands, to be tuned after the first Godot parity run. Method: each band is the region's own difference "
                     "between the reference and a copy of itself blurred with sigma 1.5 px (what any shader port of grain / spray / halftone does "
                     "at minimum), times 1.5, floored. Metric: mean and p99 of |ref - port| over the region, RGB mean, 0-255 scale. "
                     "Pass = both under the band. Regions outside the wheel are not compared (UI around the wheel is out of scope).",
             "capture": {"size_px": list(SIZE), "wheel_box_xywh": list(WHEEL_BOX), "scale": 1, "format": "png (sRGB, no alpha)"},
             "regions": {}, "stills": {}}
    names = {1 + i: "wedge_%02d" % (i + 1) for i in range(12)}
    names.update({20: "hub", 21: "needles", 22: "tags", 23: "drips", 30: "wheel_ring_gaps"})
    bands["regions"] = {str(k): v for k, v in sorted(names.items())}
    bands["mask_png"] = "<still>_id.png: 8-bit grey, value = region id (0 outside the wheel disc); wedge id 1+i, i = wedge index in the state json (i=0 at the top needle slot at rot 0)"
    for n in info["stills"]:
        st = json.load(open(os.path.join(REFS, n + "_state.json")))
        m = make_mask(st)
        m.save(os.path.join(REFS, n + "_id.png"))
        ref = np.asarray(Image.open(os.path.join(REFS, n + ".png")).convert("RGB")).astype(np.float32)
        bl = np.stack([blur_ref(ref[..., c], 1.5) for c in range(3)], -1)
        diff = np.abs(ref - bl).mean(-1)
        ma = np.asarray(m)
        per = {}
        for rid, nm in names.items():
            sel = ma == rid
            cnt = int(sel.sum())
            if cnt < 50:
                continue
            v = diff[sel]
            per[nm] = {"id": rid, "pixels": cnt, "ref_self_mean": round(float(v.mean()), 2), "ref_self_p99": round(float(np.percentile(v, 99)), 2),
                       "band_mean": round(max(4.0, 1.5 * float(v.mean())), 1), "band_p99": round(max(24.0, 1.5 * float(np.percentile(v, 99))), 1)}
        bands["stills"][n] = {"time_s": st["anim_time_s"], "regions": per}
    json.dump(bands, open(os.path.join(REFS, "bands.json"), "w"), indent=1)
    print("masks", len(info["stills"]))


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="data,masks")
    a = ap.parse_args()
    only = a.only.split(",")
    page_path()
    if "data" in only:
        info = do_data()
    else:
        info = jl("pk_info.json")
    if "masks" in only:
        do_masks(info)
    print("done")
