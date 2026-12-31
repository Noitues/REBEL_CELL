"""FX2-B / FX3-B (ART-FX2 / ART-FX3): writes the batch-B family configs content/config/fx/families/<family>.tres from the option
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


# the FX1b card-play sticker (fx_combat.tres s30): lifted off its card, flung to the target wedge, squashed, held ON it
# for the whole play (300 ms), where its cells then take over
STICKER_SLAP = fx("sticker_slap", "anticipation", "body", 0.0, 300.0, "at", 0, 26.0, 4.0, 10.0, 0.0, STICKER, WHITE)
INK_DARK = (0.07, 0.07, 0.1, 1.0)
GREY = (0.62, 0.62, 0.64, 1.0)
PENCIL = (0.85, 0.85, 0.8, 1.0)


def pen(budget, tier, ms, anchor, size, spread, cone=0.0, count=0, color=ACID):
    """One wax stroke event (FxFamPenDrawOn: anchor = geometry, count = dashes / hatch strokes, cone = wing / overshoot)."""
    return ev(budget, tier, i=ms, effects=[fx("pen_wax", length=ms, anchor=anchor, count=count, size=size, spread=spread,
                                              cone=cone, fade=0.0, color=color, color2=SHADOW)])


def stamp(budget, tier, a, i, s, ink, size, drop, cone=8.0, specks=0, shake=0.0):
    """One ink-stamp number event (FxFamNumberPop): a = the drop, i + s the settle, drop = the fall height (px)."""
    return ev(budget, tier, a=a, i=i, s=s, shake=shake, hz=30.0 if shake else 0.0, decay=25.0 if shake else 0.0, effects=[
        fx("num_stamp", "anticipation", "body", 0.0, a + i + s, count=specks, size=size, spread=drop, cone=cone, color=ink, color2=NIGHT)])


def slap(budget, tier, a, i, s, ink, ticks, tick_px, fly, peel, h=0.0, shake=0.0, strike=0.4):
    """One sticker-slap press event (FxFamPressIn): ticks = tape-snap ticks (0: flash only), peel = corner px (0: none)."""
    return ev(budget, tier, a=a, h=h, i=i, s=s, shake=shake, hz=28.0 if shake else 0.0, decay=22.0 if shake else 0.0, strike=strike,
              effects=[fx("press_slap", "impact", "free", 0.0, a + h + i + s, count=ticks, size=tick_px, spread=fly, cone=peel,
                          color=ink, color2=WHITE)])


def bits(budget, tier, i, s, count, size, spread, color, start=0.0, length=300.0, phase="impact", a=0.0, overlap="", **kw):
    """One decompile-and-sink bits event with no sticker (FxFamCodeBits)."""
    return ev(budget, tier, a=a, i=i, s=s, overlap=overlap, effects=[
        fx("bits_sink", phase, "free", start, length, "at", count, size, spread, 0.0, color=color, color2=NIGHT)], **kw)


FAMILIES = {
    "pen_draw_on": ("FxFamPenDrawOn", "pen_draw_on.gd", {
        # raid / brief route (brief_path_reveal, map_raid_incoming, raid_route): the wax pass, an arrowhead flick at its end
        ("route", "a"): pen("raid_route_write", "fx_beat", 280, "path", 7.0, 2.4, cone=28.6),
        # the corp's threat route (brief_threat_route): dashes, in the corp's colour (ctx.ink), no head
        ("threat_route", "a"): pen("raid_route_write", "fx_beat", 280, "path", 6.0, 2.4, count=6, color=PINK),
        # a ring round a site / post / pick (stop_marks_rings, map_site_click_launch, shop arm, talents): overshoots its start
        ("ring", "a"): pen("site_outline_draw", "fx_beat", 240, "poly", 7.0, 2.4, cone=40.0),
        # an outline round a thing that acts (forecast_acting_outline, roster_polaroids holder)
        ("outline", "a"): pen("site_outline_draw", "fx_whisper", 150, "poly", 5.0, 1.8),
        # the pen X on a target (move / place refused, hover_invalid_cell, unit_kill): FX2-B's X, in wax
        ("x_mark", "a"): pen("raid_mark_write", "fx_whisper", 120, "x", 5.0, 1.0, color=PINK),
        # a strike through a thing (stop_banner fell, a dead netrun route): grey, one stroke
        ("strike", "a"): pen("raid_mark_write", "fx_beat", 200, "strike", 6.0, 2.0, color=GREY),
        # the line between chained units (chain_callout)
        ("chain_link", "a"): pen("raid_mark_write", "fx_beat", 220, "path", 5.0, 2.0),
        # the hatch of a placed piece's reach (hover_placed_reach): 100 ms
        ("reach_hatch", "a"): pen("raid_mark_write", "fx_whisper", 100, "hatch", 3.5, 1.0, count=6),
        # pencil round each legal cell round a held piece (plan_legal_cells_grid)
        ("legal_cells", "a"): pen("raid_mark_write", "fx_whisper", 150, "cells", 3.0, 1.2, color=PENCIL),
        # a frame selects a thing (frame select)
        ("frame_select", "a"): pen("site_outline_draw", "fx_whisper", 140, "poly", 4.5, 1.4),
        # ink over the pencil (reward_ink_final): ink on paper, over a line already there
        ("ink_over_pencil", "a"): pen("raid_route_write", "fx_beat", 260, "path", 4.5, 1.6, color=INK_DARK),
    }),
    "number_pop": ("FxFamNumberPop", "number_pop.gd", {
        # a wedge's hit number: the damage ink, a small shake (<= 250 ms whole)
        ("damage", "a"): stamp("node_damage_number", "fx_beat", 60, 50, 140, PINK, 34.0, 22.0, specks=8, shake=2.0),
        # a health change: loss pink (ctx.ink acid for a gain), a small shake
        ("hp_dip", "a"): stamp("hp_chip_pulse", "fx_beat", 60, 50, 140, PINK, 30.0, 18.0, specks=6, shake=2.0),
        ("credits_count", "a"): stamp("count_up", "fx_beat", 60, 50, 140, ACID, 30.0, 18.0, specks=6),
        # the charge tick: Whisper, no specks; hot pink at 1 left (ctx.ink)
        ("charge_tick", "a"): stamp("number_roll", "fx_whisper", 40, 30, 70, PAPER, 24.0, 12.0, cone=5.0),
        # a turn number / HUD tag stamps over (back-out)
        ("hud_tag", "a"): stamp("number_roll", "fx_whisper", 40, 30, 70, PAPER, 28.0, 14.0, cone=6.0),
        ("heat_rail", "a"): stamp("heat_number_pop", "fx_beat", 60, 50, 140, PINK, 26.0, 16.0, specks=6),
        # a raid hit's number: 150 ms, a 2 px shake
        ("raid_hit", "a"): stamp("node_damage_number", "fx_beat", 50, 40, 60, PINK, 30.0, 18.0, specks=6, shake=2.0),
        ("counter", "a"): stamp("number_roll", "fx_beat", 60, 50, 140, PAPER, 34.0, 16.0, cone=6.0, specks=6),
    }),
    "press_in": ("FxFamPressIn", "press_in.gd", {
        ("send_it", "a"): slap("sticker_slap", "fx_punch", 70, 60, 150, ACID, 12, 5.0, 20.0, 12.0, h=50.0, shake=6.0, strike=0.45),
        ("deploy", "a"): slap("sticker_slap", "fx_beat", 50, 40, 110, ACID, 8, 5.0, 16.0, 9.0, shake=2.0, strike=0.45),
        ("verb", "a"): slap("sticker_slap", "fx_beat", 60, 50, 140, PAPER, 8, 5.0, 18.0, 9.0, shake=2.0),
        # a chip is the flash only (no ticks, no peel, no shadow)
        ("chip", "a"): slap("press_dip", "fx_whisper", 30, 20, 40, ACID, 0, 0.0, 8.0, 0.0, strike=0.45),
        ("continue", "a"): slap("press_dip", "fx_whisper", 30, 20, 30, ACID, 0, 0.0, 8.0, 0.0),
        ("menu_chip", "a"): slap("press_dip", "fx_whisper", 25, 15, 30, PAPER, 0, 0.0, 6.0, 0.0),
    }),
    "code_bits": ("FxFamCodeBits", "code_bits.gd", {
        # the sticker slaps ON the target wedge and holds through the play; its cells (its own colours) take over in the
        # 135 ms overlap (psa1_overlap) and sink into the wedge
        ("card_play", "a"): ev("card_slap_ring", "fx_beat", a=90, i=50, s=160, overlap="psa1_overlap", shake=2.0, hz=24.0,
                               decay=25.0, reach=0.2, strike=0.65, knock=0.14, effects=[
            STICKER_SLAP, fx("bits_sink", "settle", "free", 1.0, 135.0, "at", 8, 28.0, 60.0, 0.0, color=STICKER, color2=NIGHT)]),
        ("gain_ram", "a"): bits("ram_gain_bits", "fx_beat", 60, 190, 8, 26.0, 50.0, ACID, length=340.0, overlap="psa1_overlap"),
        ("take_us", "a"): bits("pcn2_bits_fly", "fx_beat", 60, 240, 10, 26.0, 70.0, ACID),
        ("reward_bits", "a"): bits("market_fly", "fx_beat", 60, 240, 6, 24.0, 60.0, ACID),
        ("room_bits", "a"): bits("bits_flight", "fx_beat", 60, 240, 8, 24.0, 60.0, ACID),
        ("credits_flight", "a"): bits("home_number_fly", "fx_beat", 40, 260, 6, 22.0, 50.0, PAPER),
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
