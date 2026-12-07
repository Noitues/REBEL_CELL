"""PK3 items 1 (recipes) + 3: per-still paint recipe (refs/wheel/<still>_paint.json), splat / stamp / fleck placement lists (key `placements` in
refs/wheel/<still>_state.json) and the sprite atlas (refs/atlas/). Everything is parsed from the PK2 layer SVGs (refs/vector/wheel/<still>/*.svg, which are
the generators' own output), nothing typed. Run from art-pass: python tools/art_pipeline/port_export/export_paint.py [--only recipe,place,atlas]"""
import argparse, collections, json, math, os, re, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import svgwalk as sw

PORT = pc.OUT
VEC = os.path.join(PORT, "refs", "vector", "wheel")
REFS = os.path.join(PORT, "refs", "wheel")
ATL = os.path.join(PORT, "refs", "atlas")
STILLS = ["idle", "idle_clean", "mid_sendit_corp_attack", "mid_sendit_ours_attack", "spin_end"]
FX_ROLES = ["wedge_under", "wedge_paint", "sendit_fx_under", "sendit_fx_under_add", "sendit_fx_top", "sendit_fx_top_add"]
BLUR = {"wvBlur": 16, "wvBlurS": 5, "wvMist": 9, "wvGlow": 6}


def state(still):
    return json.load(open(os.path.join(REFS, still + "_state.json")))


def wedge_of(st, x, y, cam=None):
    g = st["geometry"]
    a = math.degrees(math.atan2(y - g["cy"], x - g["cx"]))
    best, bd = None, 1e9
    for w in st["wedges"]:
        d = abs(((a - w["angle_deg"]) % 360 + 540) % 360 - 180)
        if d < bd:
            best, bd = w["index"], d
    return best


def num(e, k, default=0.0):
    v = e.get(k)
    return float(v) if v not in (None, "") else default


def torn_k(filters, prefix):
    for f in filters:
        m = re.fullmatch(prefix + r"(\d)", f)
        if m:
            return int(m[1])
    return None


def recipe_for(still, st):
    """paper + paint recipe of every wheel wedge"""
    g = st["geometry"]
    out = []
    for w in st["wedges"]:
        i = w["index"]
        r = {"wedge": i, "region_id": i + 1, "side": w["side"], "type": w["type"], "angle_deg": w["angle_deg"], "k": i % 4,
             "sector_paper": {"half_angle_deg": 15.4, "r_in": g["R0"] - 3, "r_out": g["R1"] + 6, "centre": [g["cx"], g["cy"]]} if w["side"] == "ours" else None,
             "sector_clip": {"half_angle_deg": 14.2, "r_in": g["R0"] + 3, "r_out": g["R1"] - 2, "centre": [g["cx"], g["cy"]]}}
        pp = os.path.join(VEC, still, "wedge_paper_%02d.svg" % i)
        pt = os.path.join(VEC, still, "wedge_paint_%02d.svg" % i)
        if w["side"] != "ours":
            r["note"] = "corp wedge: clinical plate, plain vector (no torn edge, no paint); draw from refs/vector/wheel/%s/wedge_paper_%02d.svg" % (still, i)
            out.append(r)
            continue
        if os.path.exists(pp):
            for l in sw.walk(pp):
                e = l["el"]
                k = torn_k(l["filters"], "wvTorn")
                if l["tag"] == "path" and k is not None and e.get("fill") not in (None, "none") and "wvTornP" not in "".join(l["filters"]):
                    r["paper"] = {"fill": e.get("fill"), "filter": "wvTorn%d" % k, "k": k, "d": e.get("d")}
        blobs, specks, mist = [], [], []
        paint = {}
        if os.path.exists(pt):
            for l in sw.walk(pt):
                e, F = l["el"], l["filters"]
                k = torn_k(F, "wvTornP")
                if "wvMist" in F:
                    mist.append(l)
                    continue
                if k is None:
                    continue
                paint["k"] = k
                if l["tag"] == "rect" and "wvBlot" in F:
                    paint["blot"] = {"opacity": l["op"], "rect": [num(e, "x"), num(e, "y"), num(e, "width"), num(e, "height")]}
                elif l["tag"] == "rect" and "wvGrain" in F:
                    paint["grain"] = {"opacity": l["op"]}
                elif l["tag"] == "rect":
                    paint["base"] = {"fill": e.get("fill"), "rect": [num(e, "x"), num(e, "y"), num(e, "width"), num(e, "height")]}
                elif l["tag"] == "circle" and "wvBlur" in F:
                    blobs.append({"x": num(e, "cx"), "y": num(e, "cy"), "r": num(e, "r"), "fill": e.get("fill"), "opacity": l["op"]})
                elif l["tag"] == "circle":
                    sp = {"x": num(e, "cx"), "y": num(e, "cy"), "r": num(e, "r"), "fill": e.get("fill"), "opacity": l["op"]}
                    if e.get("stroke"):
                        sp.update(stroke=e.get("stroke"), stroke_opacity=num(e, "stroke-opacity", 1), stroke_width=num(e, "stroke-width"))
                        sp["kind"] = "ring"
                    else:
                        sp["kind"] = "ink" if e.get("fill", "").lower() == "#0b0a10" else "white"
                    specks.append(sp)
                else:
                    paint.setdefault("other", []).append({"tag": l["tag"], "d": e.get("d")})
        if mist:
            m0 = mist[0]["m"]
            r["mist_icon"] = {"opacity": mist[0]["op"], "blur_std": 9, "icon_type": w["type"], "matrix_first_leaf": [round(v, 4) for v in m0], "leaves": len(mist),
                              "note": "the category icon in ink, scaled 1.18 x the ink icon, centred on the icon slot, clipped to sector_clip, blurred sigma 9, alpha .42; bake once per category (refs/textures/mist_<TYPE>.png)"}
        paint.update(blobs=blobs, blob_blur_std=16, specks=specks)
        r["paint"] = paint
        out.append(r)
    return out


def path_bbox(d):
    """bounding box from the endpoint / control coordinates of an absolute path (M L H V C S Q T Z; arcs: radii + endpoints), good enough for a pivot"""
    toks = re.findall(r"[MLHVCSQTAZmlhvcsqtaz]|-?\d*\.?\d+(?:e-?\d+)?", d)
    xs, ys = [], []
    cmd, buf = None, []
    cx = cy = 0.0
    for t in toks + ["Z"]:
        if re.fullmatch(r"[A-Za-z]", t):
            cmd, buf = t, []
            continue
        buf.append(float(t))
        n = {"M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "S": 4, "Q": 4, "T": 2, "A": 7}.get(cmd.upper(), 99)
        if len(buf) == n:
            if cmd.upper() == "H":
                xs.append(buf[0])
            elif cmd.upper() == "V":
                ys.append(buf[0])
            elif cmd.upper() == "A":
                xs.append(buf[5]); ys.append(buf[6])
                rx, ry = buf[0], buf[1]
                xs += [buf[5] - rx, buf[5] + rx]; ys += [buf[6] - ry, buf[6] + ry]
            else:
                for j in range(0, n, 2):
                    xs.append(buf[j]); ys.append(buf[j + 1])
            buf = []
    return (min(xs), min(ys), max(xs), max(ys)) if xs and ys else (0, 0, 1, 1)


def norm_d(d):
    return re.sub(r"\s+", " ", d.strip())


class Atlas:
    def __init__(self):
        self.sprites = collections.OrderedDict()

    def get(self, key, make):
        if key not in self.sprites:
            self.sprites[key] = make()
        return self.sprites[key]


def placements_for(still, st, atlas):
    out = []
    zbase = 0
    cam = None
    for role in FX_ROLES:
        p = os.path.join(VEC, still, role + ".svg")
        if not os.path.exists(p):
            continue
        add = role.endswith("_add")
        for l in sw.walk(p):
            e, F, m = l["el"], l["filters"], l["m"]
            z = zbase + l["order"]
            fill, stroke = e.get("fill"), e.get("stroke")
            fo = num(e, "fill-opacity", 1)
            a = l["op"] * (fo if fill not in (None, "none") else 1)
            if role == "wedge_paint":
                if l["tag"] != "circle" or "wvBlur" in F or "wvMist" in F or not F:
                    continue
            rec = {"role": role, "blend": "add" if add else "normal", "z": z, "filters": F, "alpha": round(a, 3)}
            sx, sy, rot, sim = sw.decompose(m)
            if l["tag"] == "circle":
                r = num(e, "r")
                cx, cy = sw.apply(m, num(e, "cx"), num(e, "cy"))
                if "wvBlur" in F or "wvMist" in F or any(f.startswith("wv4Bloom") for f in F):
                    cls = "glow"
                else:
                    cls = "ring" if fill in (None, "none") else "splat_disc"
                spr = atlas.get("ring" if cls == "ring" else "disc", lambda: {"kind": "ring" if cls == "ring" else "disc", "svg_geometry": "unit circle r=1"})
                rec.update(sprite="disc_ring" if cls == "ring" else "disc", x=round(cx, 2), y=round(cy, 2), scale=round(r * sx, 3), rot_deg=0.0,
                           colour=stroke if cls == "ring" else fill, **{"class": cls})
                if cls != "ring" and stroke:
                    rec["outline"] = {"colour": stroke, "alpha": round(num(e, "stroke-opacity", 1) * l["op"], 3), "width_px": round(num(e, "stroke-width") * sx, 2)}
                if cls == "ring":
                    rec["stroke_width_px"] = round(num(e, "stroke-width") * sx, 2)
            elif l["tag"] == "rect":
                x, y, w_, h_ = num(e, "x"), num(e, "y"), num(e, "width"), num(e, "height")
                cx, cy = sw.apply(m, x + w_ / 2, y + h_ / 2)
                rec.update(sprite="rect", x=round(cx, 2), y=round(cy, 2), scale_xy=[round(w_ * sx, 2), round(h_ * sy, 2)], rot_deg=round(rot, 2), colour=fill if fill != "none" else None,
                           **{"class": "rect"})
                if stroke:
                    rec["outline"] = {"colour": stroke, "alpha": round(l["op"], 3), "width_px": round(num(e, "stroke-width") * sx, 2)}
            elif l["tag"] == "text":
                cx, cy = sw.apply(m, num(e, "x"), num(e, "y"))
                rec.update(sprite=None, x=round(cx, 2), y=round(cy, 2), scale=round(sx, 3), rot_deg=round(rot, 2), colour=fill, text=e.text, font_size=num(e, "font-size"),
                           font_family=e.get("font-family"), **{"class": "text"})
            elif l["tag"] == "path":
                d = norm_d(e.get("d") or "")
                pts = re.findall(r"-?\d*\.?\d+", d)
                two_pt = re.fullmatch(r"M(-?[\d.]+)[, ](-?[\d.]+) ?L(-?[\d.]+)[, ](-?[\d.]+)", d)
                if two_pt and stroke:
                    x0, y0, x1, y1 = [float(v) for v in two_pt.groups()]
                    a0, a1 = sw.apply(m, x0, y0), sw.apply(m, x1, y1)
                    ln = math.hypot(a1[0] - a0[0], a1[1] - a0[1])
                    rec.update(sprite="line", x=round((a0[0] + a1[0]) / 2, 2), y=round((a0[1] + a1[1]) / 2, 2), scale=round(ln, 2),
                               rot_deg=round(math.degrees(math.atan2(a1[1] - a0[1], a1[0] - a0[0])), 2), colour=stroke, stroke_width_px=round(num(e, "stroke-width") * sx, 2),
                               **{"class": "spark_line"})
                    atlas.get("line", lambda: {"kind": "line", "svg_geometry": "unit line (-0.5,0) to (0.5,0)"})
                elif max(path_bbox(d)[2] - path_bbox(d)[0], path_bbox(d)[3] - path_bbox(d)[1]) > 400 or (fill in (None, "none") and d.count("L") > 6):
                    rec.update(sprite=None, x=None, y=None, **{"class": "polyline_or_sector"}, d_len=len(d), stroke=stroke, fill=fill, stroke_width=num(e, "stroke-width"))
                    rec["note"] = "long polyline / sector outline: not a sprite; geometry is in the layer SVG, colours in sendit_lighting"
                else:
                    bb = path_bbox(d)
                    cxl, cyl = (bb[0] + bb[2]) / 2, (bb[1] + bb[3]) / 2
                    fillmode = "stroke" if fill in (None, "none") else "fill"
                    key = "path:%s:%s" % (fillmode, d)
                    spr = atlas.get(key, lambda: {"kind": "path", "d": d, "bbox": [round(v, 2) for v in bb], "mode": fillmode, "local_stroke_width": num(e, "stroke-width")})
                    cx, cy = sw.apply(m, cxl, cyl)
                    rec.update(sprite=None, _key=key, x=round(cx, 2), y=round(cy, 2), scale=round(sx, 4), rot_deg=round(rot, 2), colour=fill if fillmode == "fill" else stroke,
                               **{"class": ("stamp" if "A" in d else "blob") if "wvTornP" in "".join(F) and fillmode == "fill" else "shape"})
                    if fillmode == "fill" and stroke:
                        rec["outline"] = {"colour": stroke, "alpha": round(l["op"], 3), "width_px": round(num(e, "stroke-width") * sx, 2)}
                    if fillmode == "stroke":
                        rec["stroke_width_px"] = round(num(e, "stroke-width") * sx, 2)
                    if not sim:
                        rec["matrix"] = [round(v, 4) for v in m]
            else:
                continue
            if "wvTornP3" in F or "wvTornP0" in F:
                rec["filters_note"] = "torn-edge displacement (wvTornP, tornp_disp_k)"
            wi = wedge_of(st, rec["x"], rec["y"]) if rec.get("x") is not None else None
            rec["wedge"] = wi
            out.append(rec)
        zbase += 100000
    return out


def build_atlas(atlas, all_pl):
    """assign sprite ids; write atlas.json + sprites/*.svg"""
    os.makedirs(os.path.join(ATL, "svg"), exist_ok=True)
    ids = {}
    n = 0
    meta = collections.OrderedDict()
    for key, sp in atlas.sprites.items():
        if sp["kind"] == "disc":
            sid = "disc"
            svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="-1 -1 2 2" width="128" height="128"><circle r="1" fill="#fff"/></svg>'
            piv = [0, 0]
        elif sp["kind"] == "ring":
            sid = "disc_ring"
            svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="-1.1 -1.1 2.2 2.2" width="128" height="128"><circle r="1" fill="none" stroke="#fff" stroke-width=".06"/></svg>'
            piv = [0, 0]
        elif sp["kind"] == "line":
            sid = "line"
            svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="-0.6 -0.3 1.2 0.6" width="128" height="64"><path d="M-.5,0 L.5,0" stroke="#fff" stroke-width=".06" stroke-linecap="round"/></svg>'
            piv = [0, 0]
        else:
            n += 1
            sid = "shape_%02d" % n
            bb = sp["bbox"]
            pad = max(2.0, sp["local_stroke_width"])
            vb = [bb[0] - pad, bb[1] - pad, bb[2] - bb[0] + 2 * pad, bb[3] - bb[1] + 2 * pad]
            if sp["mode"] == "fill":
                body = '<path d="%s" fill="#fff"/>' % sp["d"]
            else:
                body = '<path d="%s" fill="none" stroke="#fff" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>' % (sp["d"], sp["local_stroke_width"] or 1)
            k = 128.0 / max(vb[2], vb[3])
            svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s" width="%d" height="%d">%s</svg>' % (" ".join("%.2f" % v for v in vb), round(vb[2] * k), round(vb[3] * k), body)
            piv = [round((bb[0] + bb[2]) / 2, 2), round((bb[1] + bb[3]) / 2, 2)]
        ids[key] = sid
        if sid in meta:
            continue
        open(os.path.join(ATL, "svg", sid + ".svg"), "w", encoding="utf-8").write(svg)
        meta[sid] = {"svg": "refs/atlas/svg/%s.svg" % sid, "png": "refs/atlas/png/%s.png" % sid, "kind": sp["kind"], "pivot_local": piv,
                     "mode": sp.get("mode"), "d": sp.get("d"), "bbox_local": sp.get("bbox"),
                     "tint": "white: multiply by the placement colour; disc / ring are unit circles (scale = radius px)" if sp["kind"] in ("disc", "ring") else "white: multiply by the placement colour; draw at scale (uniform) about pivot_local, rot_deg about the pivot"}
    for p in all_pl:
        if p.get("_key"):
            p["sprite"] = ids[p.pop("_key")]
    return meta


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="recipe,place,atlas")
    only = ap.parse_args().only.split(",")
    atlas = Atlas()
    per = {}
    for s in STILLS:
        st = state(s)
        if "recipe" in only:
            rec = recipe_for(s, st)
            json.dump({"still": s, "note": "paint recipe per wheel wedge, parsed from refs/vector/wheel/%s (generator output); see PAINT_RECIPE.md" % s, "wedges": rec},
                      open(os.path.join(REFS, s + "_paint.json"), "w"), indent=1)
        if "place" in only or "atlas" in only:
            per[s] = (st, placements_for(s, st, atlas))
    if "place" in only or "atlas" in only:
        meta = build_atlas(atlas, [p for _, pl in per.values() for p in pl])
        for s, (st, pl) in per.items():
            for i, p in enumerate(pl):
                p["id"] = "%s_%s_%03d" % (s[:12], p["role"].replace("sendit_fx_", "fx_"), i)
            st["placements"] = {"note": "splats, specks, flecks, stamps, scan / flash shapes of this still (frame px, camera applied); sprites in refs/atlas/atlas.json; rules in PAINT_RECIPE.md",
                                "count": len(pl), "list": [{k: v for k, v in p.items()} for p in pl]}
            json.dump(st, open(os.path.join(REFS, s + "_state.json"), "w"), indent=1)
            print(s, len(pl), collections.Counter(p["class"] for p in pl))
        json.dump({"note": "each unique shape once. disc / disc_ring / line are unit sprites (scale = radius / length px); shape_NN are path shapes (pivot_local = bbox centre). PNG 128 px white on transparent (atlas sheet: atlas.png).",
                   "sprites": meta}, open(os.path.join(ATL, "atlas.json"), "w"), indent=1)
        print("sprites", len(meta))


if __name__ == "__main__":
    main()
