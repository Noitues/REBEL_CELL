"""NF30 talent wheel kit: the 58 remaining talents (73 on the wheel). Run from art-pass:
    python tools/art_pipeline/port_export/export_nf30.py merge [--kit D:/rc_tmp/critic/nf30/kit]   add picto/ + names/ of the 58 and their json entries to refs/perks/talent_wheel/ (the 15's files are not touched), add golden "nine_new"
    python tools/art_pipeline/port_export/export_nf30.py compose --layout all_filled|half_empty|nine_new --out wheel.png
    python tools/art_pipeline/port_export/export_nf30.py check        recompose all three golden wheels; the kit must hold 73 talents x (family, rank, picto, 6 names)
Imports export_nf22 (compose_wheel22 is unchanged: the port reads more entries, nothing else).
The kit candidates come from fw1 tools/art_pipeline/fourwedge/nf30_run.py (nf30_additions.json)."""
import json, os, sys, zlib, argparse, shutil
sys.dont_write_bytecode = True
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from export_nf19 import TW, load, diff_stats
from export_nf22 import compose_wheel22, slots_svg

KIT30 = r"D:/rc_tmp/critic/nf30/kit"
THIN = ["r1_0", "r1_1", "r1_2", "r2_0", "r2_1", "r2_2"]
FAMS = ["ATTACK", "DEFEND", "HEAL", "STATUS"]
NINE = {"core": "W_TRIGGER", "r0_0": "W_EDGE", "r0_1": "W_PATCH", "r0_2": "W_TRACER", "r1_0": "CT_CQB", "r1_1": "CT_W_FOREMAN", "r1_2": "BANK",
        "r2_0": "CT_RANGEFINDER", "r2_1": "MENDER", "r2_2": "DEEP"}
CHANGES = [
    "talents: +58 entries (46 own + 12 cross-trained 'CT_<signature id>'); families as proposed in NF25 (designer 2026-12-11 '3A'); each has name, family, why, rule, kind; "
    "'unsure' (judgement-call note) on 17; cross-trained ones also 'cross_of' (the signature id)",
    "pictos: +58 entries (picto/<ID>.png); W_TRIGGER, W_TRACER, W_EDGE, W_PATCH are the NF30 redraws; the 12 CT_ pictos are the signature's picto with a half-disc badge",
    "names: +348 entries (names/<ID>_<slot>.png, 6 thin slots each). Cross-trained names are the signature name, no 'XT': the first line starts with the half-disc badge "
    "(ring with the right half filled, same mark as on the picto); names[CT_*][slot].lines holds the text only, without the badge",
    "drips_rule.clash.rank: +58 talents (crc32(slot + talent) % 997)",
    "layouts / layouts_clash: + golden_nine_new (9 of the new talents, four families, 3 cross-trained); golden/golden.json: + nine_new (reproduction check, no NF21 reference)",
    "unchanged: every file of the 15 NF22 talents, fills, flecks, ink, drips atlas, slots, golden all_filled / half_empty, compose_wheel22",
]


def rank_of(slot, pid):
    return zlib.crc32((slot + pid).encode()) % 997


def merge(kit):
    add = json.load(open(os.path.join(kit, "nf30_additions.json")))
    look = load(TW)
    new = sorted(add["talents"])
    assert len(new) == 58 and not (set(new) & set(look["talents"])), "already merged or id clash"
    for sub in ("picto", "names"):
        for f in sorted(os.listdir(os.path.join(kit, sub))):
            dst = os.path.join(TW, sub, f)
            assert not os.path.exists(dst), "would overwrite " + dst
            shutil.copy(os.path.join(kit, sub, f), dst)
    for p in new:
        look["talents"][p] = add["talents"][p]
        look["pictos"][p] = add["pictos"][p]
        look["names"][p] = add["names"][p]
        look["drips_rule"]["clash"]["rank"][p] = {s["id"]: rank_of(s["id"], p) for s in look["slots"]}
    look["layouts"]["golden_nine_new"] = NINE
    look["version"] = "nf30"
    look["nf30_changes"] = CHANGES
    json.dump(look, open(os.path.join(TW, "talent_wheel_look.json"), "w"), indent=1)
    write_nine(look)


def write_nine(look):
    comp = compose_wheel22(TW, NINE)
    Image.fromarray(comp).save(os.path.join(TW, "golden", "composite_nine_new.png"), optimize=True)
    gp = os.path.join(TW, "golden", "golden.json")
    g = json.load(open(gp))
    g["layouts"]["nine_new"] = {"assign": NINE, "note": "NF30: 9 new talents + DEEP; no NF21 reference (the wheel is only reproduced from the kit files)",
                                "composite_sha": int(zlib.crc32(comp.tobytes()))}
    json.dump(g, open(gp, "w"), indent=1)


def check():
    look, golden = load(TW), json.load(open(os.path.join(TW, "golden", "golden.json")))
    bad = 0
    n = len(look["talents"])
    miss = [p for p in look["talents"] if p not in look["pictos"] or p not in look["names"] or p not in look["drips_rule"]["clash"]["rank"]
            or look["talents"][p]["family"] not in FAMS or not os.path.exists(os.path.join(TW, look["pictos"][p]["png"]))
            or any(s not in look["names"][p] or not os.path.exists(os.path.join(TW, look["names"][p][s]["png"])) for s in THIN)]
    xt = [p for p in look["talents"] if "XT" in look["talents"][p]["name"].split() or any("XT" in " ".join(look["names"][p][s]["lines"]).split() for s in THIN)]
    print("talents", n, "incomplete", miss, "XT in player text", xt)
    bad += 0 if n in (15, 73) and not miss and not xt else 1
    for nm, e in golden["layouts"].items():
        comp = compose_wheel22(TW, look["layouts"]["golden_" + nm])
        st = np.array(Image.open(os.path.join(TW, "golden", "composite_%s.png" % nm)).convert("RGB"))
        same = int(np.abs(comp.astype(int) - st.astype(int)).max()) <= 1
        ok = same
        d = ""
        if "band" in e:
            ref = np.array(Image.open(os.path.join(TW, "golden", "nf21_render_%s.png" % nm)).convert("RGB"))
            d = diff_stats(comp, ref)
            ok = ok and all(d[k] <= e["band"][k + "_max"] for k in ("mean", "p99", "blur_mean", "blur_p99"))
        print(nm, "OK" if ok else "FAIL", d, "composite reproduces:", same)
        bad += 0 if ok else 1
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["merge", "compose", "check"])
    ap.add_argument("--kit", default=KIT30)
    ap.add_argument("--layout", default="nine_new")
    ap.add_argument("--out", default="wheel.png")
    a = ap.parse_args()
    if a.cmd == "merge":
        merge(a.kit)
    elif a.cmd == "compose":
        look = load(TW)
        Image.fromarray(compose_wheel22(TW, look["layouts"]["golden_" + a.layout])).save(a.out)
    else:
        check()
