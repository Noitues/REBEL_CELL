"""FX2-A (ART-FX2): writes the four family configs of batch A (sticker_slap, stamp_thunk, peel_away, refuse) to
content/config/fx/families/<family>.tres from the specs below: one FxEventData per option (A / B / C), its effects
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


FAMILIES = {
    "sticker_slap": ("FxFamilyOptions", "res://scripts/ui/kit/fx/families/fx_family_options.gd", [
        # A drop: fall (quad in) 150, contact (expo out) 50, settle (back out) 100; lift 0.45 of its size, squash 0.16
        ev("sticker_slap_a", "sticker_slap", "fx_beat", 150, 0, 50, 100, [(QUAD, IN), (EXPO, OUT_), (BACK, OUT_)], [
            fx("ss_drop", length=300, size=3.0, spread=70.0, cone=10.0, color=PAPER, color_2=WHITE),
            fx("ss_lines", IMP, FREE, length=170, count=8, size=3.0, spread=18.0, color=PAPER),
        ], shake=(2.0, 30.0, 18.0), reach=0.45, knock=0.16),
        # B press: unroll (sine in-out) 190, thumb 50, gloss 60; squash 0.03 (the press)
        ev("sticker_slap_b", "sticker_slap", "fx_beat", 190, 0, 50, 60, [(SINE, INOUT), (SINE, INOUT), (QUAD, OUT_)], [
            fx("ss_roll", length=300, size=3.0, color=PAPER, color_2=WHITE),
            fx("ss_bubbles", IMP, FREE, length=140, count=4, size=3.5, color=WHITE, color_2=INK, fade=0.3),
        ], knock=0.03),
        # C flick: flight (linear) 110, skid (quad out) 90, wobble 100; 1.25 turns, skid 0.35 of its width
        ev("sticker_slap_c", "sticker_slap", "fx_beat", 110, 0, 90, 100, [(LIN, IN), (QUAD, OUT_), (LIN, IN)], [
            fx("ss_flick", length=300, size=3.0, spread=150.0, cone=3.0, color=PAPER, color_2=WHITE),
            fx("ss_scuff", IMP, FREE, length=190, size=2.0, spread=10.0, color=SCUFF, fade=0.4),
            fx("ss_flecks", IMP, FREE, start=0.7, length=160, count=6, size=3.0, spread=26.0, cone=70.0, color=PAPER,
               color_2=INK, fade=0.4),
        ], reach=1.25, knock=0.35),
    ]),
    "stamp_thunk": ("FxFamilyOptions", "res://scripts/ui/kit/fx/families/fx_family_options.gd", [
        # A thunk: block drop (quad in) 120, contact (expo out) 60, lift-off 110; block from 1.6x, contact pop 0.06
        ev("stamp_thunk_a", "psa1_take", "fx_beat", 120, 0, 60, 110, [(QUAD, IN), (EXPO, OUT_), (QUAD, OUT_)], [
            fx("st_thunk", length=290, size=4.0, spread=46.0, cone=7.0, color=INK),
            fx("st_squeeze", IMP, FREE, length=200, count=10, size=3.0, color=INK),
        ], reach=0.6, knock=0.06),
        # B rocker: roll (linear) 220, lift 50, rest 30
        ev("stamp_thunk_b", "psa1_take", "fx_beat", 220, 0, 50, 30, [(LIN, IN), (QUAD, OUT_), (QUAD, OUT_)], [
            fx("st_rock", length=300, size=4.0, spread=46.0, cone=4.0, color=INK),
        ]),
        # C double tap: ghost tap + hover 150, real hit (back out) 70, rest 80; pop 0.14
        ev("stamp_thunk_c", "psa1_take", "fx_beat", 150, 0, 70, 80, [(LIN, IN), (BACK, OUT_), (QUAD, OUT_)], [
            fx("st_double", length=300, size=4.0, spread=46.0, cone=7.0, color=INK),
            fx("st_blots", IMP, FREE, start=0.3, length=200, count=4, size=2.5, spread=12.0, cone=7.0, color=INK),
        ], knock=0.14),
    ]),
    "peel_away": ("FxFamilyOptions", "res://scripts/ui/kit/fx/families/fx_family_options.gd", [
        # A flick: corner lift (sine out) 110, flick (quad in) 150; fold 0.6, ends 0.45 of its size
        ev("peel_away_a", "sticker_peel", "fx_beat", 110, 0, 150, 0, [(SINE, OUT_), (QUAD, IN), (QUAD, OUT_)], [
            fx("pa_flick", length=260, size=40.0, spread=90.0, cone=70.0, color=PAPER, color_2=PAPER_ALT),
        ], reach=0.45, knock=0.6),
        # B rip: resist (quad in) 90, rip (expo out) 60, flutter + residue 150; stretch 0.07
        ev("peel_away_b", "sticker_peel", "fx_beat", 90, 0, 60, 150, [(QUAD, IN), (EXPO, OUT_), (SINE, IN)], [
            fx("pa_rip", length=300, size=40.0, spread=90.0, cone=40.0, color=PAPER),
            fx("pa_fibres", IMP, FREE, length=200, count=8, size=40.0, spread=14.0, color=WHITE, fade=0.5),
        ], reach=0.7, knock=0.07),
        # C roll: roll up (sine in-out) 170, pop off (back in) 90, ghost 40; ends 0.5
        ev("peel_away_c", "sticker_peel", "fx_beat", 170, 0, 90, 40, [(SINE, INOUT), (BACK, IN), (QUAD, OUT_)], [
            fx("pa_roll", length=300, size=40.0, spread=70.0, cone=25.0, color=PAPER),
        ], reach=0.5),
    ]),
    "refuse": ("FxFamilyOptions", "res://scripts/ui/kit/fx/families/fx_family_options.gd", [
        # A wobble: 150 ms, 3 px, 2.5 cycles
        ev("refuse_a", "button_refused", "fx_whisper", 150, 0, 0, 0, [(LIN, IN), (LIN, IN), (LIN, IN)], [
            fx("rf_wobble", length=150, size=3.0, cone=2.5, color=PINK),
        ]),
        # B cross: 150 ms, two strokes on twos, 3.5 px line, wiped in the last 25 %
        ev("refuse_b", "button_refused", "fx_whisper", 150, 0, 0, 0, [(LIN, IN), (LIN, IN), (LIN, IN)], [
            fx("rf_cross", clock=FREE, length=150, size=4.0, color=PINK, fade=0.2),
        ]),
        # C bump: 150 ms, 4 px shove down, ticks
        ev("refuse_c", "button_refused", "fx_whisper", 150, 0, 0, 0, [(LIN, IN), (LIN, IN), (LIN, IN)], [
            fx("rf_bump", length=150, size=4.0, cone=90.0, color=PINK),
            fx("rf_ticks", clock=FREE, length=150, size=2.5, spread=40.0, color=PINK, fade=0.35),
        ]),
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
    tail = "\n".join(["[resource]", 'script = ExtResource("3_fam")', 'variant = &"A"',
                      "options = Array[ExtResource(\"2_ev\")]([%s])" % ", ".join('SubResource("%s")' % i for i in ev_ids), ""])
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / ("%s.tres" % family)).write_text(head + "\n" + "\n".join(subs) + "\n" + tail, encoding="utf-8", newline="\n")
    print("fx2a_make_tres:", OUT / ("%s.tres" % family))


def main() -> None:
    for fam, (cls, script, events) in FAMILIES.items():
        write(fam, cls, script, events)


if __name__ == "__main__":
    main()
