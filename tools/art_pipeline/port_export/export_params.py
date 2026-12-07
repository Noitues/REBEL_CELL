"""PK1 item 1 + 3: port_params.json and sendit_motion.json, from the raw dumps of export_cards.py / export_wheel.py
(work/pk_card_params.json, work/pk_params.json, work/pk_motion.json) plus source line lookups in the generator files.
Run from art-pass after export_cards.py --only params and export_wheel.py."""
import json, os, re, subprocess, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pk_common as pc

W = os.path.join(pc.OUT, "work")
FWD, WVD = pc.FW_DIR, pc.WV_DIR


def commit(path):
    try:
        return subprocess.run(["git", "-C", path, "log", "-1", "--format=%h"], capture_output=True, text=True).stdout.strip()
    except Exception:
        return "?"


def where(d, rx, files=None):
    """first 'file:line' under dir d whose line matches regex rx (searched in the files given, else all .js / .gd)"""
    names = files or sorted(f for f in os.listdir(d) if f.endswith((".js", ".gd")))
    for f in names:
        p = os.path.join(d, f)
        if not os.path.exists(p):
            continue
        for n, line in enumerate(open(p, encoding="utf-8"), 1):
            if re.search(rx, line):
                return "%s:%d" % (f, n)
    return "NOT FOUND (%s)" % rx


def V(value, src, unit=None, note=None):
    o = {"value": value, "src": src}
    if unit:
        o["unit"] = unit
    if note:
        o["note"] = note
    return o


def load(n):
    return json.load(open(os.path.join(W, n), encoding="utf-8"))


def main():
    cp, wp = load("pk_card_params.json"), load("pk_params.json")
    cards = load_cards()
    fw = lambda rx, files=None: "fw1:" + where(FWD, rx, files)
    wv = lambda rx, files=None: "wv1:" + where(WVD, rx, files)
    c = cp["consts"]
    K13, S1, S2, FR = cp["K13"], cp["S1_9"], cp["S2_13"], cp["FR13"]
    palette = []
    for grp, src in (("C7", fw(r"^const C7=")), ("TC20", fw(r"^const TC20="))):
        for k, hexv in c[grp].items():
            palette.append({"name": "%s.%s" % (grp, k), "hex": hexv, "src": src})
    for k in ("PAPER9", "INK9", "NAVY13", "NAVYL13", "GREY13", "NOWC12", "PCOL12", "CORPC14", "PLAYC14", "FOEC14"):
        palette.append({"name": k, "hex": c[k], "src": fw(r"\b%s\s*=" % k)})
    card = {
        "palette": palette,
        "type_colours": {k: V(v, fw(r"^const C7=")) for k, v in c["C7"].items() if k in ("ATTACK", "DEFEND", "HEAL", "STATUS")},
        "family_title_colours": {
            "rule": V("CLOVER = hub white; UNIQUE = the card's own icon colour (ICO14[id].col, else POWER orange); CHANGE-WEDGE = its wedge colour C7[cw]; POWER = orange; NOW = NOW yellow",
                      fw(r"function titleCol21")),
            "CLOVER": V(c["TC20"]["hub"], fw(r"^const TC20=")), "POWER": V(c["TC20"]["power"], fw(r"^const TC20=")), "NOW": V(c["TC20"]["now"], fw(r"^const TC20=")),
            "CHANGE-WEDGE": V({k: c["C7"][k] for k in ("ATTACK", "DEFEND", "HEAL", "STATUS")}, fw(r"^const C7=")),
            "UNIQUE": V("per card, see cards_layout.json title_colour", fw(r"function titleCol21"))},
        "size": {
            "frame_radius_units": V(FR, fw(r"^const FR13=")), "sticker_scale_K13": V(K13, fw(r"^const K13=")),
            "scale_1x": V(S1, fw(r"^const S1_9="), note="the starter-hand scale; the locked sheets are 2x"), "scale_2x": V(S2, fw(r"^const S2_13=")),
            "card_cell_px_1x": V(288, "port_export/pk_cards_page.js PKC.CELL", "px", "square cell, card centred; refs/cards/<id>.png are this size, transparent"),
            "frame_diameter_px_1x": V(round(2 * FR * S1, 1), "derived 2*FR13*S1_9", "px")},
        "slots": {"SLOT13_frame_units": V(cp["SLOT13"], fw(r"^const SLOT13=")), "LEAF13_frame_units": V(cp["LEAF13"], fw(r"^const LEAF13=")),
                  "note": "NW cost, NE activation mark, SE multiplier, SW duration, N/E/S/W lobe numbers on a clover (leaf positions); px = centre + units * scale_1x"},
        "die_cut": {"paper_border_sticker_units": V(7, fw(r"const cut=7,kl=3\.2"), "sticker units"),
                    "ink_keyline_sticker_units": V(3.2, fw(r"const cut=7,kl=3\.2"), "sticker units"),
                    "paper_border_px_1x": V(round(7 * K13 * S1, 2), "derived 7*K13*S1_9", "px", "the brief said 5 px; the generator gives this at 1x"),
                    "paper_colour": V(c["PAPER9"], fw(r"\bPAPER9\s*=")), "ink_colour": V(c["INK9"], fw(r"\bINK9\s*="))},
        "sticker_border": V("paper (die-cut) + ink keyline + black drop shadow (filter f9_sh, opacity .7)", fw(r"function sticker12")),
        "fonts": {"families": V(cp["FONT9"], fw(r"^const FONT9=")), "weights": V({"stencil number": 900, "title (block)": "Bungee/Black Ops, via FONT9.block", "UI": "Oxanium 400/600/800"}, fw(r"function txt9")),
                  "sizes": V("per element: see cards_layout.json (title fs, number h); numbers at 0.72 s for the heart 3", fw(r"heart3_22"), "px (1x)")},
        "counts": {"cards": cp["card_count"], "pictograms_in_PIC10": cp["picto_count"]},
        "unit_frame": "frame units = the generator's SVG units inside the card frame; px at 1x = units * scale_1x",
    }
    g3, f6, f5, f4, t3 = wp["G3"], wp["F6"], wp["F5"], wp["F4"], wp["T3"]
    needle_src = wv(r"^function needlesWV")
    wheel = {
        "capture": {"size_px": [1920, 1080], "wheel_box_xywh": [530, 40, 860, 860], "scale": 1, "src": "wv1:build_wv3.py WHEEL_BOX"},
        "centre_xy": V([g3["cx"], g3["cy"]], wv(r"^const G3="), "px"),
        "radii": {"R0_inner": V(g3["R0"], wv(r"^const G3="), "px"), "R1_outer": V(g3["R1"], wv(r"^const G3="), "px"), "hub": V(g3["hubR"], wv(r"^const G3="), "px"),
                  "rim_ring": V("R1+6 filled #0b0e13, stroke #232b36 10 px", wv(r"function wheelWV3")), "hub_clip": V(g3["hubR"] + 12, wv(r"wv5hub"), "px")},
        "wedges": {"count": V(12, wv(r"^const angWV="), note="angle of wedge i = -90 + mod(i+rot)*30 deg (0 = east, y down)"),
                   "pitch_deg": V(30, wv(r"^const angWV=")), "paint_half_angle_deg": V(f6["paintHalf"], wv(r"^const F6="), "deg"),
                   "die_cut_half_angle_deg": V(f6["paperHalf"], wv(r"^const F6="), "deg"), "paint_radii": V([g3["R0"] + 3, g3["R1"] - 2], wv(r"^const paint6="), "px"),
                   "die_cut_radii": V([g3["R0"] - 3, g3["R1"] + 6], wv(r"^const paper6="), "px"),
                   "radial_anchors": V(wp["RA"], wv(r"^const RA="), "px", "icon / status chip / hp number radii"),
                   "buff_tag_radius": V(g3["R1"] + 19, wv(r"buffWV\(x,y,sig"), "px", "buffs at R1+19, 9.6 deg apart")},
        "needles": {"slots": V(wp["NEEDLES"], "engine FW.NEEDLES (mock_frame2.html)", note="slot q at angle -90 + 30q deg"),
                    "tip_radius": V(g3["R1"] + 36, needle_src, "px"), "base_radius": V(g3["R1"] + 74, needle_src, "px"), "base_half_angle_deg": V(4.6, needle_src, "deg"),
                    "pivot_dot_radius": V(4, needle_src, "px"), "colours": V({"normal": wp["WV"]["paper"], "threat": wp["WV"]["bad"]}, needle_src),
                    "labels": V({"ours": "x2 (stencil 30 px)", "corp_jammed": "JAMMED (mono 13)", "corp_threat": "THREAT (mono 14, red tag 92x22)"}, needle_src)},
        "hub": V({"style": wp["SA"]["hub"], "radius": g3["hubR"], "text": "TURN n; ours : corp wedge counts (stencil 50 / mono 40)"}, wv(r"^function hubWV")),
        "threat": V("corp wedge under a needle that acts; WV6: scan ring on that wedge only, no pen circle, arrow from the needle at spin end", wv(r"THREAT_CIRCLE3"),
                    note="the needle turns red and shows THREAT"),
        "palette": {k: V(v, wv(r"^const WV=")) for k, v in wp["WV"].items()},
        "type_colours": V(wp["WCAT"], wv(r"^const WCAT=")), "dv8_spray_hues": V(wp["WHUE"], wv(r"^const WHUE=")),
        "caption_colours": V(wp["CAPC"], wv(r"^const CAPC=")), "buff_colours": V(wp["BUFFC"], wv(r"^const BUFFC=")), "buff_labels": V(wp["BUFFT"], wv(r"^const BUFFT=")),
        "fonts": {k: V(v, wv(r"^const FPEN=")) for k, v in wp["fonts"].items()},
        "style": V(wp["SA"], wv(r"^const SA="), note="direction A: paint to the edges, slap stickers, splat hub; wedge spray: blobs, speck counts"),
    }
    t = t3
    send = {
        "note": "T3 = the generator's timing table, read live (wv3.js); WV4 flash / shake from F4. All seconds unless noted.",
        "intro_s": V(t["intro"], wv(r"^const T3=")), "wind_up_s": V(t["wind"], wv(r"^const T3=")), "travel_s": V(t["trav"], wv(r"^const T3=")),
        "freeze_s": V(t["frz"], wv(r"^const T3=")), "action_total_s": V(t["dur"], wv(r"^const T3="), note="the 0.5 s action: wind-up .1 + travel .2 + contact + settle"),
        "second_play_scale": V(t["second"], wv(r"^const T3="), note="the second play under a needle runs at x0.72"),
        "ripple_gap_s": V(t["rip"], wv(r"^const T3="), note="same-type wedges of one side start 0.15 s apart in act order"),
        "big_take_loss_s": V(t["big"], wv(r"^const T3=")), "threat_preroll_s": V(t["threat"], wv(r"^const T3=")), "late_ring_s": V(t["late"], wv(r"^const T3=")),
        "virus_tick_s": V(t["tick"], wv(r"^const T3=")), "side_gap_s": V(t["side"], wv(r"^const T3=")), "persist_s": V(t["persist"], wv(r"^const T3=")),
        "push_in": V(t["push"], wv(r"^const T3="), "fraction (3 %)", "scale 1 + 0.03*k toward the wedge on take / loss / THREAT; k = ease in-out of an envelope (in .2 s, out .25 s)"),
        "push_in_envelope_s": V({"in": 0.2, "out": 0.25}, wv(r"let ck=0,fx=G\.cx")),
        "chromatic_shake": {"amplitude_px": V(7, wv(r"Math\.sin\(u\*150\)\*7"), "px"), "duration_s": V(f4["shake"], wv(r"^const F4=")),
                            "angular_rate_rad_s": V(150, wv(r"Math\.sin\(u\*150\)\*7")), "vertical_ratio": V(0.3, wv(r"Math\.sin\(u\*150\)\*7"), note="red (+j, -.3j), cyan (-j, +.3j) outlines of the sector"),
                            "colours": V({"red": "#ff1f4a / #ff3355", "cyan": "#1fd8ff / #33e6ff"}, wv(r"Math\.sin\(u\*150\)\*7")), "fill_alpha": V(0.16, wv(r"Math\.sin\(u\*150\)\*7")),
                            "stroke_alpha": V(0.9, wv(r"Math\.sin\(u\*150\)\*7"))},
        "hit_flash_s": V(f4["flash"], wv(r"^const F4=")), "sparks_s": V(f4["spark"], wv(r"^const F4=")), "bloom_px": V([f4["bloom"], f4["bloomL"]], wv(r"^const F4="), "px"),
        "arches": {"alpha_forecast": V(0.3, wv(r"op=TL\.only\?\.4:\.3"), "alpha (30 %)", "unplayed forecast arch; .4 in a type clip; 1 during the intro; .6 and crossed once played"),
                   "alpha_played": V(0.6, wv(r"op=\.6;crossed")), "pen_width": "per arch, see wv3.js forecastArches3 (penStyleWV2)"},
        "corp_fx_mode": V(wp["CORP_FX"], wv(r"^let CORP_FX"))}
    spin = {
        "per_wedge_step_s": V(t["step"], wv(r"^const T3="), note="one 30 degree slot per 0.2 s (ratchet, back-out ease .8), starts 0.1 s after the spin caption"),
        "buffs_drop_s": V(t["buffs"], wv(r"^const T3=")), "ring_s": V(t["ring"], wv(r"^const T3=")), "draw_s": V(t["draw"], wv(r"^const T3=")), "hold_s": V(t["hold"], wv(r"^const T3=")),
        "streak_fade_s": V(f5["fade"], wv(r"^const F5=")), "fresh_drip_grow_s": V(f5["grow"], wv(r"^const F5=")), "grow_lag_s": V(f5["growLag"], wv(r"^const F5=")),
        "fling_px": V(f6["fling"], wv(r"^const FLING5="), "px", "WV5 = %d, WV6 = %d (a third of WV5; flingK %s, flightMax %s)" % (wp["FLING5"]["fling"], f6["fling"], f6["flingK"], f6["flightMax"])),
        "fling_k": V(f6["flingK"], wv(r"^const F6=")), "flight_max_px": V(f6["flightMax"], wv(r"^const F6="), "px"),
        "trail_px": V(f5["trail"], wv(r"^const F5="), "px"), "smears": V(f5["smears"], wv(r"^const F5=")), "flecks": V(f5["flecks"], wv(r"^const F5=")),
        "end": V("arrow (pen) from the needle to the new THREAT, no circle; a pen tick on each new corp buff, no arrows", wv(r"BUFF_ARROW5"))}
    drip = {
        "source": "scripts/ui/kit/notebook_art/drip_pass.gd (art/notebook-nb1 @ %s) + wv6.js F6" % commit(r"D:/rc_art/notebook_nb1"),
        "root_rule": V("a drip roots only at the LOWEST paint pixel of a column that has paint directly above it (probe 3 px above must be paint, 3 px below must not), in that pixel's colour (base hue + soft blobs of the wedge spray), starting 2 px up inside the paint",
                       wv(r"^function roots6")),
        "root_attach_overlap_px": V(f6["overlap"], wv(r"^const F6="), "px", "DripPass ATTACH_OVERLAP = 2"),
        "root_probe_px": V(f6["probe"], wv(r"^const F6="), "px"),
        "root_samples": V({"rim": f6["sampleRim"], "inner": f6["sampleIn"], "side": f6["sampleSide"]}, wv(r"^const F6="), "points along each paint edge"),
        "paint_sector_half_angle_deg": V(f6["paintHalf"], wv(r"^const F6="), "deg"),
        "stop_line": V("the wedge's die-cut edge: straight down the screen from the root until the paper sector (half angle %s deg, radii R0-3..R1+6) ends" % f6["paperHalf"], wv(r"^function stop6")),
        "die_cut_half_angle_deg": V(f6["paperHalf"], wv(r"^const F6="), "deg"),
        "min_length_px": V(f6["minLen"], wv(r"^const F6="), "px"),
        "length_px": V("root to stop line (not random); radial WV4 mode had 46 * (.4..1.4)", wv(r"^function stop6"), "px"),
        "count_per_wedge": V(wp["SA"]["drips"], wv(r"^const SA="), "drips", "picked along the paint edges by weight (normal y)^1.3 * edge length"),
        "width_px": V("2.2 + 3.2*u (u in 0..1, seeded, per drip) = 2.2..5.4", wv(r"const w=2\.2\+u4\*3\.2"), "px"),
        "pool": {"size_k": V("%s + %s*u (u in 0..1) times the drip width" % (f6["poolK"], f6["poolSpread"]), wv(r"^const F6="), "x drip width (rx)"),
                 "height_k": V(f6["poolH"], wv(r"^const F6="), "x drip width (ry)"), "hang_px": V(f6["hang"], wv(r"^const F6="), "px"),
                 "shape": "flat ellipse laid along the die-cut line (tilt = slope of the stop line)", "grows_in_last_share": V(0.45, wv(r"pk=Math\.max\(0,\(k-\.55\)/\.45\)"), note="pool appears over k .55..1")},
        "rim": V({"darker_rim_px": f6["rim"], "mix_toward_black": f6["edge"]}, wv(r"^const F6="), note="thin darker rim under the colour"),
        "grow_s": V(f5["grow"], wv(r"^const F5="), "s", "fresh drips grow root->stop over 0.4 s after the spin stops (lag .05)"),
        "spin_streak_fade_s": V(f5["fade"], wv(r"^const F5="), "s"), "fling_px": V(f6["fling"], wv(r"^const F6="), "px"),
        "colour_blend": V({"blob_soft": f6["blobSoft"], "blob_reach": f6["blobReach"]}, wv(r"^const F6="), note="paint colour at a pixel = base hue blended with each spray blob by its soft disc"),
        "drip_pass_constants": {k: V(v, "nb1:drip_pass.gd:" + where(os.path.join("D:/rc_art/notebook_nb1", "scripts/ui/kit/notebook_art"), r"^const %s\b" % k)) for k, v in
                                (("ATTACH_OVERLAP", 2), ("SHIFT_K", 0.3), ("BOTTOM_TOL_K", 0.12), ("RISE_K", 0.06), ("MIN_NECK_PX", 0.9), ("BEAD_MIN_K", 1.25))}}
    out = {"generated_by": "tools/art_pipeline/port_export/export_params.py (values read from the live generator objects; src = file:line, searched at export time)",
           "sources": {"fw1": {"path": pc.FW1, "branch": "art/fw1", "commit": commit(pc.FW1)}, "wv1": {"path": pc.WV1, "branch": "art/wv1", "commit": commit(pc.WV1)},
                       "notebook_nb1": {"path": "D:/rc_art/notebook_nb1", "commit": commit("D:/rc_art/notebook_nb1")}},
           "proof_card": json.load(open(os.path.join(pc.HERE, "proof_card.json"))) if os.path.exists(os.path.join(pc.HERE, "proof_card.json")) else None,
           "cards": card, "wheel": wheel, "send_it": send, "spin": spin, "drips": drip}
    json.dump(out, open(os.path.join(pc.OUT, "port_params.json"), "w"), indent=1)
    mo = load("pk_motion.json")
    mo.update({"tolerances": {"time_s": 1 / 120, "value_abs": 0.02, "px_abs": 1.5, "note": "tween values sampled at tick n = t * 60 (t = n/60 s since the start of the turn); a Godot tween passes if every sample is within value_abs (scale / alpha / progress) or px_abs (radius, offset)"},
               "fields_note": "each track: fields = column names, values[row] = one value per field at tick_start + row",
               "source": "tools/art_pipeline/port_export/pk_wheel.js pkMotion(), calling the generator's own ramp/eo/eio/env/backO/boardAt3 with T3/F4/F5 of wv3-wv6.js",
               "not_sampled": ["TAKEN / LOST big beats (stencil, peel, solvent squeegee, flakes): window only", "THREAT pre-roll scan ring: window only", "late stopwatch rings", "virus tick", "sparks positions (seeded, see wv4.js attackHit4)"]})
    json.dump(mo, open(os.path.join(pc.OUT, "sendit_motion.json"), "w"), separators=(",", ":"))
    print("params ok; motion steps", len(mo["steps"]), "camera tracks", len(mo["camera"]))


def load_cards():
    return json.load(open(os.path.join(pc.OUT, "cards_layout.json")))


if __name__ == "__main__":
    main()
