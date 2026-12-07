"""PK2 items 2 + 4 (+ reseeded renders for item 5): wheel layers per still, pen stroke data, SEND IT lighting numbers.
Outputs: refs/vector/wheel/<still>/{full.svg,<role>.svg,wedge_<role>_<ii>.svg,layers.json}, refs/wheel/<still>_pen.json,
         refs/wheel/<still>_state.json (key sendit_lighting added), work/reseed/<k>/<still>.png (k = 1..3, plus k = 0 sanity).
Run from art-pass: python tools/art_pipeline/port_export/export_wheel_layers.py [--only layers,reseed]"""
import argparse, json, os, subprocess, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc
import export_wheel as ew

WORK, REFS = ew.WORK, ew.REFS
VEC = os.path.join(pc.OUT, "refs", "vector", "wheel")
STILLS = ["idle", "idle_clean", "mid_sendit_corp_attack", "mid_sendit_ours_attack", "spin_end"]


def page2():
    engine = ew.W1.b1.extract_engine(ew.W1.b1.rd(ew.W1.MOCK))
    html = ew.W1.page(engine, "wv3Boot()")
    extra = "<script>" + pc.rd(os.path.join(pc.HERE, "pk_wheel.js")) + pc.rd(os.path.join(pc.HERE, "pk2_layers.js")) + pc.rd(os.path.join(pc.HERE, "pk2_wheel.js")) + "</script>"
    marker = "<script>Promise.all("
    html = html.replace(marker, extra + marker, 1)
    p = os.path.join(WORK, "pk2_wheel.html")
    open(p, "w", encoding="utf-8").write(html)
    return p


def run(tag, job):
    jp = os.path.join(WORK, "job_pk2_%s.json" % tag)
    job.update({"page": os.path.join(WORK, "pk2_wheel.html"), "w": ew.SIZE[0], "h": ew.SIZE[1]})
    json.dump(job, open(jp, "w"))
    subprocess.run(["node", os.path.join(pc.WV_DIR, "cdp_frames.mjs"), jp], check=True, timeout=3600)


def setexpr(name, t):
    return "wv6Mode('wv6');wv6Still(0)" if name == "idle_clean" else "wv6Mode('wv6');wv3Set('turn',%s,1)" % t


def do_layers(info):
    evs = []
    for n in STILLS:
        t = info["stills"][n]
        evs.append({"expr": "%s;pk2Extract(%s)" % (setexpr(n, t), 0 if n == "idle_clean" else t), "out": os.path.join(WORK, "pk2_x_%s.json" % n)})
    run("layers", {"evals": evs})
    for n in STILLS:
        x = json.load(open(os.path.join(WORK, "pk2_x_%s.json" % n), encoding="utf-8"))
        d = os.path.join(VEC, n)
        os.makedirs(d, exist_ok=True)
        open(os.path.join(d, "full.svg"), "w", encoding="utf-8").write(x["full"])
        files = []
        for l in x["layers"]:
            fn = l["role"] + ".svg"
            open(os.path.join(d, fn), "w", encoding="utf-8").write(l.pop("svg"))
            l["file"] = "refs/vector/wheel/%s/%s" % (n, fn)
        for l in x["wedge_layers"]:
            fn = "%s_%02d.svg" % (l["role"], l["wedge"])
            open(os.path.join(d, fn), "w", encoding="utf-8").write(l.pop("svg"))
            l["file"] = "refs/vector/wheel/%s/%s" % (n, fn)
        meta = {"still": n, "size_px": list(ew.SIZE), "time_s": x["t"], "full_svg": "refs/vector/wheel/%s/full.svg" % n, "roles_in_paint_order": x["roles"],
                "z_runs": x["z_runs"], "layers": x["layers"], "wedge_layers": x["wedge_layers"],
                "roles_note": {"backdrop": "bg + vignette", "wheel_base": "rim ring + hub disc", "wedge_under": "splats outside the paper", "wedge_paper": "torn paper (ours) / clinical plate (corp)",
                               "wedge_paint": "DV8 spray per wedge (ours)", "drips": "pooled drips (WV6)", "wedge_fx": "-", "wedge_ink": "icon, value, hp number", "wedge_inkPen": "hp loop (grease pen)",
                               "hub": "hub + score", "wedge_st": "status stickers / buff tags", "needles": "needle triangles + THREAT / x2 labels",
                               "sendit_dim": "dim overlay on uninvolved wedges", "sendit_fx_under": "SEND IT effects under the forecast pen (normal blend)", "sendit_fx_under_add": "same, additive (mix-blend screen)",
                               "forecast_pen": "grease pen: arches, TAKE / LOSE captions, struck numbers, hatch (stroke data in <still>_pen.json)", "sendit_fx_top": "SEND IT effects over the pen",
                               "sendit_fx_top_add": "same, additive", "ui": "corp plate, hand, SEND IT button, captions (outside the wheel box)"}}
        json.dump(meta, open(os.path.join(d, "layers.json"), "w"), indent=1)
        pen = x["pen"]
        pen["still"] = n
        pen["time_s"] = x["t"]
        pen["pen_style"] = "see port_params.json (SA.penW 5, PCOL ours #ffb21f, corp #2fd6ff) and grease-pen kit"
        json.dump(pen, open(os.path.join(REFS, n + "_pen.json"), "w"), indent=1)
        sp = os.path.join(REFS, n + "_state.json")
        st = json.load(open(sp))
        st["sendit_lighting"] = x["lighting"]
        json.dump(st, open(sp, "w"), indent=1)
        print(n, "roles", len(x["roles"]), "pen strokes", len(pen["strokes"]), "fx elements", len(x["lighting"]["elements"]), "glows", len(x["lighting"]["glows"]))


def do_check(only=("idle", "mid_sendit_corp_attack", "mid_sendit_ours_attack", "spin_end")):
    """stack the role layers in paint order in one page (_add layers with mix-blend-mode screen), compare with the generator's PNG and with the full svg"""
    import numpy as np
    from PIL import Image
    fams, load = pc.fw_fonts()
    fl = "".join("&family=" + f for f in fams)[1:]
    loads = ",".join("document.fonts.load('900 40px \"%s\"')" % f for f in load)
    res = {}
    for n in only:
        d = os.path.join(VEC, n)
        meta = json.load(open(os.path.join(d, "layers.json")))
        shots = {}
        for kind in ("full", "stack"):
            html = ("<!doctype html><meta charset=utf-8><link rel=stylesheet href=\"https://fonts.googleapis.com/css2?%s&display=swap\">"
                    "<style>html,body{margin:0;background:#000}.l{position:absolute;left:0;top:0;width:1920px;height:1080px}.add{mix-blend-mode:screen}svg{display:block}</style><body><div style='position:absolute;left:0;top:0;isolation:isolate'>" % fl)
            if kind == "full":
                html += "<div class=l>%s</div>" % open(os.path.join(d, "full.svg"), encoding="utf-8").read()
            else:
                for l in meta["layers"]:
                    html += "<div class='l%s'>%s</div>" % (" add" if l["role"].endswith("_add") else "", open(os.path.join(d, l["role"] + ".svg"), encoding="utf-8").read())
            html += "</div><script>Promise.all([%s]).finally(()=>{document.title='ok'});</script>" % loads
            p = os.path.join(WORK, "pk2_chk_%s_%s.html" % (n, kind))
            open(p, "w", encoding="utf-8").write(html)
            png = os.path.join(WORK, "pk2_chk_%s_%s.png" % (n, kind))
            pc.shot(p, png, 1920, 1180, budget=30000)
            shots[kind] = np.asarray(Image.open(png).convert("RGB").crop((0, 0, 1920, 1080))).astype(np.float32)
        ref = np.asarray(Image.open(os.path.join(REFS, n + ".png")).convert("RGB")).astype(np.float32)
        x0, y0, w, h = ew.WHEEL_BOX
        box = lambda a: a[y0:y0 + h, x0:x0 + w]
        m = lambda a, b: {"mean_abs": round(float(np.abs(a - b).mean()), 3), "p99": round(float(np.percentile(np.abs(a - b).mean(-1), 99)), 2),
                          "pixels_over_16": int((np.abs(a - b).mean(-1) > 16).sum())}
        res[n] = {"full_frame": {"stack_vs_full_svg": m(shots["stack"], shots["full"]), "full_svg_vs_ref_png": m(shots["full"], ref), "stack_vs_ref_png": m(shots["stack"], ref)},
                  "wheel_box": {"stack_vs_full_svg": m(box(shots["stack"]), box(shots["full"])), "full_svg_vs_ref_png": m(box(shots["full"]), box(ref)), "stack_vs_ref_png": m(box(shots["stack"]), box(ref))}}
        print(n, json.dumps(res[n]["wheel_box"]))
    json.dump(res, open(os.path.join(pc.OUT, "recompose_check_wheel.json"), "w"), indent=1)


def do_reseed(info, seeds=(0, 1, 2, 3)):
    for k in seeds:
        d = os.path.join(WORK, "reseed", str(k))
        os.makedirs(d, exist_ok=True)
        shots = [{"set": "pk2Seed(%d);%s" % (k, setexpr(n, info["stills"][n])), "out": os.path.join(d, n + ".png")} for n in STILLS]
        run("reseed%d" % k, {"shots": shots})


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="layers,check,reseed")
    a = ap.parse_args()
    only = a.only.split(",")
    info = ew.jl("pk_info.json")
    page2()
    if "layers" in only:
        do_layers(info)
    if "check" in only:
        do_check()
    if "reseed" in only:
        do_reseed(info)
