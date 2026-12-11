"""NF37 talent names = the content names, copy badge after the name. Run from art-pass:
    python tools/art_pipeline/port_export/export_nf37.py merge [--kit D:/rc_tmp/critic/nf37/kit]   replace the 21 changed tags (126 thin-ring names + 21 tray names) and their json rows,
                                                                                                    add content_names.json, rewrite golden composite_nine_new
    python tools/art_pipeline/port_export/export_nf37.py check      NF30 check + NF32 check (imported, unchanged) + every baked name == the content name + copy badge rules
The kit comes from fw1 tools/art_pipeline/fourwedge/nf37_names.py + nf37_run.py. Reads kit files only (no fw1 code, no Godot)."""
import json, os, sys, shutil, argparse
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import export_nf30 as E30
import export_nf32 as E32
from export_nf19 import TW, load

KIT37 = r"D:/rc_tmp/critic/nf37/kit"
UI = TW + "/ui"
THIN = E30.THIN
FLOOR = 20.0
CHANGES = [
    "names: every baked name (thin-ring tags, tray stickers) = the talent's player-facing content name, the string the archive / roster book shows (content_names.json lists the 73 with their source). "
    "Rebaked: W_ACID ACID TIPS, W_EDGE SHARP EDGE, W_FUSE SHORT FUSE, W_GHOST GHOST HAND, W_PATCH PATCH KIT, W_SANDBAG SANDBAGS, W_SPIKE JAM SPIKE, W_TRIGGER HAIR TRIGGER, W_WRECK WRECKING CREW, "
    "and the copies CT_W_GHOST (GHOST HAND), CT_W_WRECK (WRECKING CREW); talents.<ID>.name changed for those 11",
    "copy badge (12 cross-trained, CT_*): moved from before the first letter to AFTER the last line. A small separate die-cut sticker (white rim, dark edge, shadow, dark ring with the right half filled), "
    "1.32 x the cap height wide, overlapping the last letter by 10 % of its diameter. On the thin rings it is baked into names/<ID>_<slot>.png on the same arc as the letters (the png is drawn as before, "
    "nothing else to draw); names.CT_*.<slot>.badge = {x, y (game px, wheel centre origin), rot_deg (reading direction, clockwise, y down), d_game} is its anchor (information, for a runtime path). "
    "The tray png carries it too: tray.names.CT_*.badge_sticker (centre relative to the png anchor, d, png px); the sticker size counts text + badge",
    "thin-ring fit: unchanged machinery (arc raised until no letter is steeper than 80 deg, size shrunk 3 % a step until letters + badge are inside the slot eroded by 8 px, two lines only if >= 1.15 x larger); "
    "new floor font_size_game >= 20 (NF19 names ran 23.1..47.2; the longest, CLOSE QUARTERS + badge on r1_1, is 21.4)",
    "unchanged: every other png, fills, flecks, ink, pictos, slots, drips, golden all_filled / half_empty / drag / highlight frames. golden composite_nine_new recomposed (W_TRIGGER -> HAIR TRIGGER, W_EDGE -> SHARP EDGE, "
    "W_PATCH -> PATCH KIT and three copies with the badge after the name)",
]
UI_NOTE = ("NF37: the baked tray names are the content names; a cross-trained copy carries the badge sticker after its name (in the png). "
           "Text zone = text + badge. Name rule numbers otherwise as NF32.")


def merge(kit):
    add = json.load(open(os.path.join(kit, "nf37_additions.json")))
    look = load(TW)
    ch = add["changed"]
    cn = json.load(open(os.path.join(kit, "content_names.json")))
    for p in ch:
        for s in THIN:
            m = add["names"][p][s]
            assert m["png"] == "names/%s_%s.png" % (p, s)
            shutil.copy(os.path.join(kit, m["png"]), os.path.join(TW, m["png"]))
            look["names"][p][s] = m
        shutil.copy(os.path.join(kit, "ui", "tray", "names", p + ".png"), os.path.join(UI, "tray", "names", p + ".png"))
    for p, n in cn["names"].items():
        look["talents"][p]["name"] = n
    look["version"] = "nf37"
    look["nf37_changes"] = CHANGES
    json.dump(look, open(os.path.join(TW, "talent_wheel_look.json"), "w"), indent=1)
    shutil.copy(os.path.join(kit, "content_names.json"), os.path.join(TW, "content_names.json"))
    ui = json.load(open(UI + "/ui.json"))
    for p in ch:
        ui["tray"]["names"][p] = add["tray_names"][p]
    ui["version"] = "nf37"
    ui["nf37_note"] = UI_NOTE
    json.dump(ui, open(UI + "/ui.json", "w"), indent=1)
    E30.write_nine(look)


def check():
    bad = 0
    for nm, fn in (("NF30 check", E30.check), ("NF32 check", E32.check)):
        try:
            fn()
        except SystemExit as e:
            print(nm, "exit", e.code)
            bad += 1 if e.code else 0
    look = load(TW)
    ui = json.load(open(UI + "/ui.json"))
    cn = json.load(open(TW + "/content_names.json"))["names"]
    off = []
    for p, t in look["talents"].items():
        if t["name"] != cn.get(p):
            off.append((p, "talents.name", t["name"]))
        for s in THIN:
            e = look["names"][p][s]
            if " ".join(e["lines"]) != cn[p]:
                off.append((p, s, e["lines"]))
            if e["font_size_game"] < FLOOR:
                off.append((p, s, "font", e["font_size_game"]))
            if bool(e.get("badge")) != ("cross_of" in t):
                off.append((p, s, "badge anchor"))
        te = ui["tray"]["names"][p]
        if " ".join(te["lines"]) != cn[p]:
            off.append((p, "tray", te["lines"]))
        if bool(te.get("badge")) != ("cross_of" in t) or bool(te.get("badge_sticker")) != ("cross_of" in t) or te["cap_px"] < 30:
            off.append((p, "tray badge / cap"))
    print("names equal the content name on 73 talents x (tag json + 6 thin rings + tray):", "OK" if not off else "FAIL %s" % off[:6])
    bad += 1 if off else 0
    print("NF37 CHECK", "OK" if not bad else "FAIL")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["merge", "check"])
    ap.add_argument("--kit", default=KIT37)
    a = ap.parse_args()
    merge(a.kit) if a.cmd == "merge" else check()
