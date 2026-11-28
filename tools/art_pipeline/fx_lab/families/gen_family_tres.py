"""FX2-B (ART-FX2): writes the batch-B family configs content/config/fx/families/<family>.tres from the option
tables below (pen_draw_on, code_bits, number_pop, press_in). Each family is one Resource of its family script
(FxFamPenDrawOn ...) holding `variant` and one FxEventData per event and option (id fx_<family>_<event>_<v>) with
its effects. Edit the tables and run it again; the .tres is the config the game reads (tune there or here).

    python tools/art_pipeline/fx_lab/families/gen_family_tres.py [--only pen_draw_on]
"""
import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "content/config/fx/families"

# colours (Palette names in comments)
ACID = (0.831373, 1.0, 0.0, 1.0)  # CELL_ACID
ACID_DARK = (0.45, 0.6, 0.0, 1.0)
PINK = (1.0, 0.239216, 0.658824, 1.0)  # CELL_PINK
SHADOW = (0.0235294, 0.0117647, 0.0313725, 0.85)  # PENCIL_SHADOW
NIGHT = (0.0392157, 0.054902, 0.133333, 1.0)  # NIGHT_STREET
SLOT = (0.0392157, 0.054902, 0.133333, 0.92)
PAPER = (0.94902, 0.933333, 0.894118, 1.0)  # PAPER
PAPER_SOFT = (0.94902, 0.933333, 0.894118, 0.8)
WHITE = (1.0, 1.0, 1.0, 1.0)
STICKER = (1.0, 0.933333, 0.376471, 1.0)  # the FX1b card-play sticker ink
WELL = (0.0, 0.0, 0.0, 0.85)

PHASE = {"anticipation": 0, "impact": 1, "settle": 2}
CLOCK = {"body": 0, "free": 1}


def fx(kind, phase="impact", clock="free", start=0.0, length=100.0, anchor="at", count=0, size=0.0, spread=0.0,
       cone=360.0, fade=0.35, color=WHITE, color2=WHITE):
    return dict(kind=kind, phase=PHASE[phase], clock=CLOCK[clock], start=start, length_ms=length, anchor=anchor,
                count=count, size_px=size, spread_px=spread, cone_deg=cone, fade_share=fade, color=color, color_2=color2)


def ev(budget, tier, a=0.0, h=0.0, i=0.0, s=0.0, effects=(), overlap="", shake=0.0, hz=0.0, decay=0.0, windup=0.0,
       reach=0.0, strike=0.4, knock=0.0):
    return dict(budget_motion=budget, overlap_motion=overlap, tier=tier, anticipation_ms=a, hitstop_ms=h, impact_ms=i,
                settle_ms=s, shake_px=shake, shake_hz=hz, shake_decay=decay, windup_px=windup, reach_px=reach,
                strike_share=strike, knock=knock, effects=list(effects))


# the FX1b card-play sticker (fx_combat.tres s30): lifted off its card, flung to where it lands, squashed, held
STICKER_SLAP = fx("sticker_slap", "anticipation", "body", 0.0, 175.0, "at", 0, 26.0, 4.0, 10.0, 0.0, STICKER, WHITE)

FAMILIES = {
    "pen_draw_on": ("FxFamPenDrawOn", "pen_draw_on.gd", {
        ("route", "a"): ev("raid_route_write", "fx_beat", i=280, effects=[
            fx("pen_wax", length=280, anchor="path", size=7.0, spread=2.4, cone=0.0, fade=0.0, color=ACID, color2=SHADOW)]),
        ("route", "b"): ev("raid_route_write", "fx_beat", i=280, effects=[
            fx("pen_marker", length=280, anchor="path", count=3, size=5.5, spread=1.6, fade=0.0, color=ACID, color2=ACID_DARK)]),
        ("route", "c"): ev("raid_route_write", "fx_beat", i=280, effects=[
            fx("pen_ballpoint", length=280, anchor="path", count=3, size=3.4, spread=6.0, fade=0.0, color=ACID, color2=PAPER_SOFT)]),
        ("ring", "a"): ev("site_outline_draw", "fx_beat", i=240, effects=[
            fx("pen_wax", length=240, anchor="poly", size=7.0, spread=2.4, cone=40.0, fade=0.0, color=ACID, color2=SHADOW)]),
        ("ring", "b"): ev("site_outline_draw", "fx_beat", i=240, effects=[
            fx("pen_marker", length=240, anchor="poly", count=2, size=5.5, spread=1.6, fade=0.0, color=ACID, color2=ACID_DARK)]),
        ("ring", "c"): ev("site_outline_draw", "fx_beat", i=240, effects=[
            fx("pen_ballpoint", length=240, anchor="poly", count=3, size=3.4, spread=6.0, fade=0.0, color=ACID, color2=PAPER_SOFT)]),
    }),
    "number_pop": ("FxFamNumberPop", "number_pop.gd", {
        ("damage", "a"): ev("node_damage_number", "fx_beat", a=70, i=60, s=170, shake=2.0, hz=30.0, decay=25.0, effects=[
            fx("num_stamp", "anticipation", "body", 0.0, 300.0, count=8, size=34.0, spread=22.0, cone=8.0, color=PINK, color2=NIGHT)]),
        ("damage", "b"): ev("node_damage_number", "fx_beat", i=290, effects=[
            fx("num_pen", length=290, size=32.0, spread=0.0, fade=0.0, color=PINK, color2=NIGHT)]),
        ("damage", "c"): ev("node_damage_number", "fx_beat", i=90, s=190, shake=2.0, hz=24.0, decay=25.0, effects=[
            fx("num_flip", length=280, size=32.0, spread=16.0, cone=10.0, color=PINK, color2=SLOT)]),
        ("counter", "a"): ev("number_roll", "fx_beat", a=70, i=60, s=170, effects=[
            fx("num_stamp", "anticipation", "body", 0.0, 300.0, count=6, size=34.0, spread=16.0, cone=6.0, color=PAPER, color2=NIGHT)]),
        ("counter", "b"): ev("number_roll", "fx_beat", i=290, effects=[
            fx("num_pen", length=290, size=30.0, spread=0.0, fade=0.0, color=PAPER, color2=NIGHT)]),
        ("counter", "c"): ev("number_roll", "fx_beat", i=90, s=190, effects=[
            fx("num_flip", length=280, size=32.0, spread=16.0, cone=10.0, color=PAPER, color2=SLOT)]),
    }),
    "press_in": ("FxFamPressIn", "press_in.gd", {
        ("send_it", "a"): ev("sticker_slap", "fx_punch", a=70, h=50, i=60, s=150, shake=6.0, hz=28.0, decay=22.0, strike=0.45,
                             effects=[fx("press_slap", "impact", "free", 0.0, 280.0, count=16, size=10.0, spread=26.0,
                                         color=ACID, color2=WHITE)]),
        ("send_it", "b"): ev("sticker_slap", "fx_punch", a=60, h=50, i=40, s=170, shake=4.0, hz=34.0, decay=24.0, effects=[
            fx("press_key", "impact", "free", 0.0, 260.0, count=6, size=10.0, spread=7.0, color=PAPER, color2=WELL)]),
        ("send_it", "c"): ev("sticker_slap", "fx_punch", a=60, h=50, i=60, s=160, shake=5.0, hz=26.0, decay=22.0, effects=[
            fx("press_stamp", "anticipation", "free", 0.0, 330.0, count=12, size=5.0, spread=18.0, fade=0.35, color=ACID, color2=ACID)]),
        ("chip", "a"): ev("press_dip", "fx_whisper", a=30, i=20, s=40, strike=0.45, effects=[
            fx("press_slap", "impact", "free", 0.0, 60.0, size=6.0, spread=8.0, color=ACID, color2=WHITE)]),
        ("chip", "b"): ev("press_dip", "fx_whisper", a=30, i=10, s=50, effects=[
            fx("press_key", "impact", "free", 0.0, 60.0, size=6.0, spread=3.0, color=PAPER, color2=WELL)]),
        ("chip", "c"): ev("press_dip", "fx_whisper", a=30, i=20, s=40, effects=[
            fx("press_stamp", "anticipation", "free", 0.0, 90.0, size=3.0, spread=8.0, fade=0.35, color=ACID, color2=ACID)]),
    }),
    "code_bits": ("FxFamCodeBits", "code_bits.gd", {
        ("card_play", v): ev("card_slap_ring", "fx_beat", a=90, i=50, s=160, overlap="psa1_overlap", shake=2.0, hz=24.0,
                             decay=25.0, reach=0.2, strike=0.65, knock=0.14, effects=[STICKER_SLAP, bits])
        for v, bits in [
            ("a", fx("bits_sink", "impact", "free", 0.5, 320.0, count=12, size=24.0, spread=60.0, cone=0.0, color=ACID, color2=NIGHT)),
            ("b", fx("bits_rows", "impact", "free", 0.5, 320.0, count=4, size=18.0, spread=60.0, cone=0.0, color=ACID, color2=NIGHT)),
            ("c", fx("bits_rush", "impact", "free", 0.5, 320.0, count=12, size=18.0, spread=46.0, cone=0.0, color=ACID, color2=NIGHT)),
        ]
    } | {
        ("gain_ram", v): ev("ram_gain_bits", "fx_beat", i=60, s=190, overlap="psa1_overlap", effects=[bits])
        for v, bits in [
            ("a", fx("bits_sink", "impact", "free", 0.0, 340.0, count=10, size=20.0, spread=50.0, cone=0.0, color=ACID, color2=NIGHT)),
            ("b", fx("bits_rows", "impact", "free", 0.0, 340.0, count=3, size=20.0, spread=50.0, cone=0.0, color=ACID, color2=NIGHT)),
            ("c", fx("bits_rush", "impact", "free", 0.0, 340.0, count=10, size=20.0, spread=40.0, cone=0.0, color=ACID, color2=NIGHT)),
        ]
    }),
}


def num(v) -> str:
    if isinstance(v, int):
        return "%d" % v
    s = ("%.6f" % v).rstrip("0")
    return s + "0" if s.endswith(".") else s


def col(c) -> str:
    return "Color(%s)" % ", ".join(num(float(x)) for x in c)


def write(family: str) -> Path:
    _cls, _script, opts = FAMILIES[family]
    subs = []
    ev_ids = []
    n = 0
    for (event, v), e in sorted(opts.items(), key=lambda kv: (kv[0][0], kv[0][1])):
        fx_ids = []
        for f in e["effects"]:
            n += 1
            fid = "f%d" % n
            fx_ids.append(fid)
            lines = ['[sub_resource type="Resource" id="%s"]' % fid, 'script = ExtResource("1_fx")']
            for k in ["kind", "phase", "clock", "start", "length_ms", "anchor", "count", "size_px", "spread_px", "cone_deg",
                      "fade_share", "color", "color_2"]:
                val = f[k]
                if k in ("kind", "anchor"):
                    lines.append('%s = &"%s"' % (k, val))
                elif k in ("color", "color_2"):
                    lines.append("%s = %s" % (k, col(val)))
                elif k in ("phase", "clock", "count"):
                    lines.append("%s = %d" % (k, val))
                else:
                    lines.append("%s = %s" % (k, num(float(val))))
            subs.append("\n".join(lines))
        eid = "e_%s_%s" % (event, v)
        ev_ids.append(eid)
        lines = ['[sub_resource type="Resource" id="%s"]' % eid, 'script = ExtResource("2_ev")',
                 'id = &"fx_%s_%s_%s"' % (family, event, v), 'budget_motion = &"%s"' % e["budget_motion"],
                 'overlap_motion = &"%s"' % e["overlap_motion"], 'tier = &"%s"' % e["tier"]]
        for k in ["anticipation_ms", "hitstop_ms", "impact_ms", "settle_ms", "shake_px", "shake_hz", "shake_decay", "windup_px",
                  "reach_px", "strike_share", "knock"]:
            lines.append("%s = %s" % (k, num(float(e[k]))))
        lines.append('effects = Array[ExtResource("1_fx")]([%s])' % ", ".join('SubResource("%s")' % i for i in fx_ids))
        subs.append("\n".join(lines))
    head = ['[gd_resource type="Resource" script_class="FxFamilyData" load_steps=%d format=3]' % (len(subs) + 3), "",
            '[ext_resource type="Script" path="res://scripts/ui/kit/fx/fx_effect_data.gd" id="1_fx"]',
            '[ext_resource type="Script" path="res://scripts/ui/kit/fx/fx_event_data.gd" id="2_ev"]',
            '[ext_resource type="Script" path="res://scripts/ui/kit/fx/families/fx_family_data.gd" id="3_fam"]', ""]
    tail = ["[resource]", 'script = ExtResource("3_fam")', 'variant = &"a"',
            'options = Array[ExtResource("2_ev")]([%s])' % ", ".join('SubResource("%s")' % i for i in ev_ids), ""]
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / ("%s.tres" % family)
    path.write_text("\n".join(head) + "\n" + "\n\n".join(subs) + "\n\n" + "\n".join(tail), encoding="utf-8", newline="\n")
    return path


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    args = ap.parse_args()
    for fam in FAMILIES:
        if args.only and fam != args.only:
            continue
        print("wrote", write(fam))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
