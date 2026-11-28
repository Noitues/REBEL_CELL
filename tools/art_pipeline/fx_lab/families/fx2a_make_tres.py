"""FX2-A (ART-FX2): writes the four family configs of batch A (sticker_slap, stamp_thunk, peel_away, refuse) to
content/config/fx/families/<family>.tres from the specs below: one FxEventData per event (FX3: the winning option tuned per event), its effects
the family's own kinds (scripts/ui/kit/fx/families/fx_<family>.gd) and the kit's. Tune here, re-run, commit both.

    python tools/art_pipeline/fx_lab/families/fx2a_make_tres.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "content/config/fx/families"

# Tween.TransitionType / EaseType
LIN, SINE, QUAD, EXPO, CUBIC, BACK = 0, 1, 4, 5, 7, 10
IN, OUT_, INOUT = 0, 1, 2
ANT, IMP, SET = 0, 1, 2
BODY, FREE = 0, 1


def hexc(h: str, a: float = 1.0) -> str:
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    return "Color(%g, %g, %g, %g)" % (round(r, 6), round(g, 6), round(b, 6), a)


INK = hexc("111111")
PAPER = hexc("F2EEE4")
PAPER_ALT = hexc("E9E4D6")
WHITE = hexc("FFFFFF")
PINK = hexc("FF3DA8")
ACID = hexc("D4FF00")
SCUFF = hexc("F2EEE4", 0.5)


def fx(kind, phase=ANT, clock=BODY, start=0.0, length=300.0, count=0, size=0.0, spread=0.0, cone=0.0, color=INK,
       color_2=WHITE, fade=0.0, trans=QUAD, ease=OUT_):
    return dict(kind=kind, phase=phase, clock=clock, start=start, length_ms=length, count=count, size_px=size,
                spread_px=spread, cone_deg=cone, color=color, color_2=color_2, fade_share=fade, trans=trans, ease=ease)


def ev(id_, budget, tier, a, h, i, s, eases, effects, shake=(0.0, 0.0, 0.0), windup=0.0, reach=0.0, strike=0.4, knock=0.0):
    return dict(id=id_, budget_motion=budget, tier=tier, anticipation_ms=a, hitstop_ms=h, impact_ms=i, settle_ms=s,
                eases=eases, shake=shake, windup_px=windup, reach_px=reach, strike_share=strike, knock=knock,
                effects=effects)


CYAN = hexc("5CE1FF")
AMBER = hexc("FFB000")
# colours by owner: ours = acid, corp = the net cyan (the seam passes ctx.accent = the corp's own colour over it),
# neutral = paper, no = the player's pink pen
OWNER = {"ours": ACID, "corp": CYAN, "neutral": PAPER, "alert": PINK, "amber": AMBER}


def slap(name, owner, tier, a, h, i, s, shake, count, lift=0.45, knock=0.16, fall=70.0, size=3.0, line_px=18.0):
    """sticker_slap event: drop (quad in) a, contact (expo out) i, settle (back out) s; six lines at most."""
    effects = [fx("ss_drop", length=a + i + s, size=size, spread=fall, cone=10.0, color=PAPER, color_2=WHITE)]
    if count > 0:
        effects.append(fx("ss_lines", IMP, FREE, length=170, count=count, size=3.0, spread=line_px, color=OWNER[owner]))
    return ev("sticker_slap_" + name, "sticker_slap", tier, a, h, i, s, [(QUAD, IN), (EXPO, OUT_), (BACK, OUT_)], effects,
              shake=shake, reach=lift, knock=knock)


def stamp(name, owner, tier, a, h, i, s, shake, count=6, reach=0.35, knock=0.06, budget="psa1_take"):
    """stamp_thunk event: block drop (quad in) a, contact (expo out) i, lift-off s (a frame shorter than FX2)."""
    effects = [fx("st_thunk", length=a + i + s, size=4.0, spread=46.0, cone=7.0, color=INK)]
    if count > 0:
        effects.append(fx("st_squeeze", IMP, FREE, length=200, count=count, size=2.5, color=OWNER[owner]))
    return ev("stamp_thunk_" + name, budget, tier, a, h, i, s, [(QUAD, IN), (EXPO, OUT_), (QUAD, OUT_)], effects,
              shake=shake, reach=reach, knock=knock)


def peel(name, tier, a, i, ghosts, fold=0.6, end=0.45, turn=70.0, far=90.0, budget="sticker_peel"):
    """peel_away event: corner lift (sine out) a, flick (quad in) i; `ghosts` smear ghosts."""
    return ev("peel_away_" + name, budget, tier, a, 0, i, 0, [(SINE, OUT_), (QUAD, IN), (QUAD, OUT_)], [
        fx("pa_flick", length=a + i, count=ghosts, size=40.0, spread=far, cone=turn, color=PAPER, color_2=PAPER_ALT),
    ], reach=end, knock=fold)


def refuse(name, strokes=2, line=2.5, size=56.0):
    """refuse event: a pen X, `strokes` strokes (cone_deg), 150 ms whisper: draw 40, hold 70, wipe 40."""
    return ev("refuse_" + name, "button_refused", "fx_whisper", 150, 0, 0, 0, [(LIN, IN), (LIN, IN), (LIN, IN)], [
        fx("rf_cross", clock=FREE, length=150, size=line, spread=size, cone=float(strokes), color=PINK),
    ])


FAMILIES = {
    "sticker_slap": ("FxFamilyOptions", "res://scripts/ui/kit/fx/families/fx_family_options.gd", [
        slap("default", "neutral", "fx_beat", 150, 0, 50, 100, (2.0, 30.0, 18.0), 6),
        slap("block", "ours", "fx_beat", 150, 0, 50, 100, (2.0, 30.0, 18.0), 6),
        slap("retaken", "corp", "fx_punch", 140, 40, 60, 150, (4.0, 30.0, 18.0), 6, lift=0.6, knock=0.2, line_px=24.0),
        slap("bought", "ours", "fx_beat", 140, 0, 50, 100, (2.0, 30.0, 18.0), 6),
        slap("sold", "neutral", "fx_beat", 140, 0, 50, 100, (2.0, 30.0, 18.0), 6),
        slap("crew", "ours", "fx_beat", 150, 0, 50, 100, (2.0, 30.0, 18.0), 6),
        slap("brief_sticker", "corp", "fx_beat", 130, 0, 50, 100, (2.0, 30.0, 18.0), 6, fall=90.0),
        slap("outcome_sticker", "ours", "fx_punch", 170, 50, 60, 160, (4.0, 30.0, 18.0), 6, lift=0.6, knock=0.2, fall=90.0, line_px=26.0),
        slap("crew_result", "ours", "fx_beat", 130, 0, 50, 100, (2.0, 30.0, 18.0), 6),
        slap("go_stay", "ours", "fx_beat", 140, 0, 50, 100, (2.0, 30.0, 18.0), 6),
        slap("heat_tag", "alert", "fx_whisper", 60, 0, 30, 60, (0.0, 0.0, 0.0), 0, lift=0.3, knock=0.1, fall=30.0),
    ]),
    "stamp_thunk": ("FxFamilyOptions", "res://scripts/ui/kit/fx/families/fx_family_options.gd", [
        stamp("default", "neutral", "fx_beat", 120, 0, 60, 77, (2.0, 30.0, 18.0)),
        stamp("taken", "ours", "fx_punch", 110, 40, 60, 110, (4.0, 30.0, 18.0), count=10, knock=0.08),
        stamp("lost", "alert", "fx_moment", 110, 120, 60, 130, (12.0, 30.0, 18.0), count=14, knock=0.1),
        stamp("held", "ours", "fx_moment", 110, 120, 60, 130, (8.0, 30.0, 18.0), count=14, knock=0.1),
        stamp("target_acquired", "alert", "fx_moment", 110, 120, 60, 130, (8.0, 30.0, 18.0), count=14, knock=0.1),
        stamp("cleared", "ours", "fx_punch", 110, 50, 60, 100, (4.0, 30.0, 18.0), count=10),
        stamp("site_claimed", "ours", "fx_punch", 110, 50, 60, 100, (4.0, 30.0, 18.0), count=10),
        stamp("incoming", "corp", "fx_punch", 110, 40, 60, 100, (4.0, 30.0, 18.0), count=10),
        stamp("closed", "neutral", "fx_beat", 120, 0, 60, 77, (2.0, 30.0, 18.0)),
        stamp("saved", "neutral", "fx_whisper", 50, 0, 30, 70, (0.0, 0.0, 0.0), count=0, reach=0.25),
        stamp("level_up", "ours", "fx_punch", 120, 50, 60, 110, (4.0, 30.0, 18.0), count=12, knock=0.1),
        stamp("turn", "neutral", "fx_whisper", 50, 0, 30, 70, (0.0, 0.0, 0.0), count=0, reach=0.25, knock=0.08),
    ]),
    "peel_away": ("FxFamilyOptions", "res://scripts/ui/kit/fx/families/fx_family_options.gd", [
        peel("default", "fx_beat", 110, 150, 2),
        peel("discard", "fx_beat", 110, 150, 2),
        peel("expiry", "fx_beat", 70, 110, 1),
        peel("undo", "fx_whisper", 50, 100, 0, fold=0.5),
        peel("toast_out", "fx_whisper", 50, 100, 0, fold=0.4, turn=30.0),
        peel("overlay_close", "fx_whisper", 40, 110, 0, fold=0.3, end=0.8, turn=10.0),
        peel("sell_tear_out", "fx_beat", 130, 150, 2, fold=0.9, turn=95.0),
        peel("reward_skip", "fx_beat", 100, 150, 2),
    ]),
    "refuse": ("FxFamilyOptions", "res://scripts/ui/kit/fx/families/fx_family_options.gd", [
        refuse("default"),
        refuse("card"),
        refuse("wedge", size=64.0),
        refuse("place"),
        refuse("price", line=2.0, size=36.0),
        refuse("nothing_picked", line=3.0, size=80.0),
        refuse("disabled_reason", strokes=1, line=2.0, size=40.0),
        refuse("move"),
    ]),
}


def write(family: str, cls: str, script: str, events: list) -> None:
    subs = []
    ev_ids = []
    n = 0
    for e in events:
        fx_ids = []
        for f in e["effects"]:
            n += 1
            sid = "e%d" % n
            fx_ids.append(sid)
            subs.append("\n".join([
                '[sub_resource type="Resource" id="%s"]' % sid, 'script = ExtResource("1_fx")',
                'kind = &"%s"' % f["kind"], "phase = %d" % f["phase"], "clock = %d" % f["clock"],
                "start = %g" % f["start"], "length_ms = %g" % f["length_ms"], 'anchor = &"at"',
                "count = %d" % f["count"], "size_px = %g" % f["size_px"], "spread_px = %g" % f["spread_px"],
                "cone_deg = %g" % f["cone_deg"], "color = %s" % f["color"], "color_2 = %s" % f["color_2"],
                "fade_share = %g" % f["fade_share"], "trans = %d" % f["trans"], "ease = %d" % f["ease"], ""]))
        n += 1
        sid = "v%d" % n
        ev_ids.append(sid)
        (at, ae), (it, ie), (st, se) = e["eases"]
        subs.append("\n".join([
            '[sub_resource type="Resource" id="%s"]' % sid, 'script = ExtResource("2_ev")', 'id = &"%s"' % e["id"],
            'budget_motion = &"%s"' % e["budget_motion"], 'tier = &"%s"' % e["tier"],
            "anticipation_ms = %g" % e["anticipation_ms"], "hitstop_ms = %g" % e["hitstop_ms"],
            "impact_ms = %g" % e["impact_ms"], "settle_ms = %g" % e["settle_ms"],
            "anticipation_trans = %d" % at, "anticipation_ease = %d" % ae, "impact_trans = %d" % it,
            "impact_ease = %d" % ie, "settle_trans = %d" % st, "settle_ease = %d" % se,
            "shake_px = %g" % e["shake"][0], "shake_hz = %g" % e["shake"][1], "shake_decay = %g" % e["shake"][2],
            "windup_px = %g" % e["windup_px"], "reach_px = %g" % e["reach_px"], "strike_share = %g" % e["strike_share"],
            "knock = %g" % e["knock"],
            "effects = Array[ExtResource(\"1_fx\")]([%s])" % ", ".join('SubResource("%s")' % i for i in fx_ids), ""]))
    head = "\n".join([
        '[gd_resource type="Resource" script_class="%s" load_steps=%d format=3]' % (cls, len(subs) + 4), "",
        '[ext_resource type="Script" path="res://scripts/ui/kit/fx/fx_effect_data.gd" id="1_fx"]',
        '[ext_resource type="Script" path="res://scripts/ui/kit/fx/fx_event_data.gd" id="2_ev"]',
        '[ext_resource type="Script" path="%s" id="3_fam"]' % script, ""])
    tail = "\n".join(["[resource]", 'script = ExtResource("3_fam")', 'variant = &"default"',
                      "options = Array[ExtResource(\"2_ev\")]([%s])" % ", ".join('SubResource("%s")' % i for i in ev_ids), ""])
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / ("%s.tres" % family)).write_text(head + "\n" + "\n".join(subs) + "\n" + tail, encoding="utf-8", newline="\n")
    print("fx2a_make_tres:", OUT / ("%s.tres" % family))


def main() -> None:
    for fam, (cls, script, events) in FAMILIES.items():
        write(fam, cls, script, events)


if __name__ == "__main__":
    main()
