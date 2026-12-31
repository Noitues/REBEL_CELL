"""FX5 (ART-FX1 round 1): small, repeatable edits of the 2D family configs (content/config/fx/families/<family>.tres)
the designer's reel notes asked for: drop an event (its FxEventData and the effects only it uses), drop every effect
of a kind (the motion lines behind stickers), set an event's effect kind or field. Idempotent; run from the repo root.

    python tools/art_pipeline/fx_lab/families/fx5_tres_edit.py
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
FAM = ROOT / "content/config/fx/families"
BLOCK = re.compile(r'\[sub_resource type="Resource" id="(\w+)"\]\n(.*?)(?=\n\[)', re.S)


def _blocks(s: str) -> dict:
    return {m.group(1): m.group(2) for m in BLOCK.finditer(s)}


def _event_sub(s: str, eid: str) -> str:
    for sid, body in _blocks(s).items():
        if re.search(r'^id = &"%s"$' % re.escape(eid), body, re.M):
            return sid
    return ""


def _remove_sub(s: str, sid: str) -> str:
    s = re.sub(r'\[sub_resource type="Resource" id="%s"\]\n.*?\n(?=\[)' % sid, "", s, flags=re.S)
    s = re.sub(r',? ?SubResource\("%s"\)' % sid, "", s)
    return s.replace("([, ", "([")


def _refs(body: str) -> list:
    return re.findall(r'SubResource\("(\w+)"\)', body)


def drop_event(family: str, event: str) -> None:
    """Removes event `<family>_<event>` and the effects no other event uses."""
    p = FAM / ("%s.tres" % family)
    s = p.read_text(encoding="utf-8")
    sid = _event_sub(s, "%s_%s" % (family, event))
    if sid == "":
        return
    mine = _refs(_blocks(s)[sid])
    s = _remove_sub(s, sid)
    others = set(r for b in _blocks(s).values() for r in _refs(b)) | set(_refs(s.split("[resource]")[-1]))
    for e in mine:
        if e not in others:
            s = _remove_sub(s, e)
    p.write_text(s, encoding="utf-8", newline="\n")


def drop_kind(family: str, kind: str) -> None:
    """Removes every effect of `kind` from the family's events."""
    p = FAM / ("%s.tres" % family)
    s = p.read_text(encoding="utf-8")
    for sid, body in list(_blocks(s).items()):
        if re.search(r'^kind = &"%s"$' % re.escape(kind), body, re.M):
            s = _remove_sub(s, sid)
    p.write_text(s, encoding="utf-8", newline="\n")


def set_field(family: str, event: str, field: str, value: str, kind: str = "") -> None:
    """Sets `field` = `value` (tres text) on event `<family>_<event>` itself (kind empty) or on its effects of `kind`."""
    p = FAM / ("%s.tres" % family)
    s = p.read_text(encoding="utf-8")
    sid = _event_sub(s, "%s_%s" % (family, event))
    if sid == "":
        return
    targets = [sid] if kind == "" else [e for e in _refs(_blocks(s)[sid])
                                        if re.search(r'^kind = &"%s"$' % re.escape(kind), _blocks(s).get(e, ""), re.M)]
    for t in targets:
        body = _blocks(s)[t]
        nb = re.sub(r"^%s = .*$" % field, "%s = %s" % (field, value), body, flags=re.M)
        s = s.replace('id="%s"]\n%s' % (t, body), 'id="%s"]\n%s' % (t, nb))
    p.write_text(s, encoding="utf-8", newline="\n")


def _part_sub(s: str, family: str, event: str, kind: str) -> str:
    sid = _event_sub(s, "%s_%s" % (family, event))
    for e in _refs(_blocks(s).get(sid, "")):
        if re.search(r'^kind = &"%s"$' % re.escape(kind), _blocks(s).get(e, ""), re.M):
            return e
    return ""


def set_part(family: str, event: str, kind: str, body: str) -> None:
    """Replaces the body of event `<family>_<event>`'s effect of `kind` (the first) with `body` (tres lines)."""
    p = FAM / ("%s.tres" % family)
    s = p.read_text(encoding="utf-8")
    e = _part_sub(s, family, event, kind)
    if e == "":
        return
    s = s.replace('id="%s"]\n%s' % (e, _blocks(s)[e]), 'id="%s"]\n%s\n' % (e, body.strip("\n")))
    p.write_text(s, encoding="utf-8", newline="\n")


def drop_part(family: str, event: str, kind: str) -> None:
    """Removes event `<family>_<event>`'s effect of `kind`."""
    p = FAM / ("%s.tres" % family)
    s = p.read_text(encoding="utf-8")
    e = _part_sub(s, family, event, kind)
    if e != "":
        p.write_text(_remove_sub(s, e), encoding="utf-8", newline="\n")


HOLO = '''script = ExtResource("1_fx")
kind = &"holo"
count = 6
size_px = 7
spread_px = 4'''
CORP_OWNER = '''script = ExtResource("1_fx")
kind = &"owner"
color = Color(1, 0.54902, 0.101961, 1)'''


CRYSTAL = '''script = ExtResource("1_fx")
kind = &"ss_crystal"
phase = 0
clock = 1
start = 0
length_ms = 600
anchor = &"at"
count = 14
size_px = 4
spread_px = 0
cone_deg = 0
color = Color(0.360784, 0.882353, 1, 1)
color_2 = Color(0.92, 0.98, 1, 1)
fade_share = 0.25
trans = 4
ease = 1'''


def shield_events() -> None:
    """#3, #8: `block` and the new `shield` are the crystal, then the sticker drops on (sticker_slap.tres)."""
    p = FAM / "sticker_slap.tres"
    s = p.read_text(encoding="utf-8")
    if 'id = &"sticker_slap_shield"' in s:
        return
    vid = _event_sub(s, "sticker_slap_block")
    drop = _refs(_blocks(s)[vid])[0]
    body = _blocks(s)[drop]
    body = re.sub(r"^start = .*$", "start = 0.75", body, flags=re.M)
    s = s.replace('id="%s"]\n%s' % (drop, _blocks(s)[drop]), 'id="%s"]\n%s' % (drop, body))
    ev = _blocks(s)[vid]
    for f, v in (("budget_motion", '&"shield_hex"'), ("tier", '&"fx_punch"'), ("anticipation_ms", "400"), ("impact_ms", "60"),
                 ("settle_ms", "140")):
        ev = re.sub(r"^%s = .*$" % f, "%s = %s" % (f, v), ev, flags=re.M)
    ev = ev.replace('[SubResource("%s")]' % drop, '[SubResource("%s"), SubResource("fx5_crystal_b")]' % drop)
    s = s.replace('id="%s"]\n%s' % (vid, _blocks(s)[vid]), 'id="%s"]\n%s' % (vid, ev))
    # the shield: the same, in the corp's colour by default (the caller's poly_color wins), its own drop and crystal
    sh_drop = body.replace("color = Color(0.94902, 0.933333, 0.894118, 1)", "color = Color(1, 0.54902, 0.101961, 1)")
    sh = ev.replace('id = &"sticker_slap_block"', 'id = &"sticker_slap_shield"').replace(
        '[SubResource("%s"), SubResource("fx5_crystal_b")]' % drop, '[SubResource("fx5_drop_s"), SubResource("fx5_crystal_s")]')
    # a sub-resource is declared before the event that uses it
    head = '[sub_resource type="Resource" id="%s"]' % vid
    s = s.replace(head, '[sub_resource type="Resource" id="fx5_crystal_b"]\n%s\n\n%s' % (CRYSTAL, head))
    add = ('[sub_resource type="Resource" id="fx5_drop_s"]\n%s\n'
           '[sub_resource type="Resource" id="fx5_crystal_s"]\n%s\n\n[sub_resource type="Resource" id="v_fx5_shield"]\n%s\n'
           % (sh_drop, CRYSTAL, sh))
    s = s.replace("[resource]\n", add + "[resource]\n")
    s = s.replace('SubResource("%s"), ' % vid, 'SubResource("%s"), SubResource("v_fx5_shield"), ' % vid, 1)
    p.write_text(s, encoding="utf-8", newline="\n")


def pen_ovals() -> None:
    """#48: the ring is an oval holding most of the wedge; #9: RETAKEN is that oval in green grease pen."""
    set_field("pen_draw_on", "ring", "anchor", '&"oval"', "pen_wax")
    p = FAM / "pen_draw_on.tres"
    s = p.read_text(encoding="utf-8")
    if 'id = &"pen_draw_on_retaken"' in s:
        return
    vid = _event_sub(s, "pen_draw_on_ring")
    ev = _blocks(s)[vid]
    fx = _blocks(s)[_refs(ev)[0]]
    green = re.sub(r"^color = .*$", "color = Color(0.482353, 0.878431, 0.482353, 1.0)", fx, flags=re.M)
    rv = ev.replace('id = &"pen_draw_on_ring"', 'id = &"pen_draw_on_retaken"').replace(
        'SubResource("%s")' % _refs(ev)[0], 'SubResource("fx5_retaken_wax")')
    add = ('[sub_resource type="Resource" id="fx5_retaken_wax"]\n%s\n[sub_resource type="Resource" id="e_retaken_a"]\n%s\n'
           % (green, rv))
    s = s.replace('[sub_resource type="Resource" id="%s"]' % vid, add + '[sub_resource type="Resource" id="%s"]' % vid, 1)
    s = s.replace('SubResource("e_ring_a"), ', 'SubResource("e_retaken_a"), SubResource("e_ring_a"), ', 1)
    p.write_text(s, encoding="utf-8", newline="\n")


DOUBLE_FIRE = '''script = ExtResource("1_fx")
kind = &"double_fire"
phase = 1
clock = 1
start = 0.0
length_ms = 550.0
anchor = &"at"
count = 0
size_px = 2.5
spread_px = 30.0
cone_deg = 6.0
color = Color(0.94902, 0.933333, 0.894118, 1.0)
color_2 = Color(0.831373, 1.0, 0.0, 1.0)
fade_share = 0.0
trans = 4
ease = 1'''


def main() -> None:
    shield_events()
    for ev in ("block", "shield"):  # round-1 look: bigger bits so they read on the acid vinyl
        set_field("sticker_slap", ev, "size_px", "6", "ss_crystal")
        set_field("sticker_slap", ev, "count", "18", "ss_crystal")
    pen_ovals()
    # #98: a double activation fires the wedge visibly twice, "x2" stamped with the second (stand-in budget: a wedge
    # acting, psa1_attack, until build adds its own entry)
    set_part("wheel_ratchet", "double_activation", "ratchet_click", DOUBLE_FIRE)
    for f, v in (("budget_motion", '&"psa1_attack"'), ("tier", '&"fx_punch"'), ("impact_ms", "250.0"), ("settle_ms", "300.0")):
        set_field("wheel_ratchet", "double_activation", f, v)
    # #1: the attacking wedge is picked up and swings round the wheel into its target (impact_punch orbit_ram)
    set_field("impact_punch", "attack", "kind", '&"orbit_ram"', "lunge")
    for f, v in (("anticipation_ms", "240.0"), ("impact_ms", "100.0"), ("settle_ms", "180.0"), ("strike_share", "0.65")):
        set_field("impact_punch", "attack", f, v)
    set_field("impact_punch", "attack", "length_ms", "100.0", "poly_flash")
    # #71: SEND IT peels from its top-right corner (the wind-up's first half), flies to the core, slaps with a hard stop
    for f, v in (("anticipation_ms", "250.0"), ("hitstop_ms", "40.0"), ("impact_ms", "60.0"), ("settle_ms", "100.0"),
                 ("strike_share", "0.5")):
        set_field("press_in", "send_it", f, v)
    set_field("press_in", "send_it", "cone_deg", "18.0", "press_slap")
    set_field("press_in", "send_it", "length_ms", "450.0", "press_slap")
    # #130, #131 (designer, 2026-11-28): the raid outcome Moments are the corp's voice, its holo print, its colour
    for ev in ("raid_held", "raid_lost"):
        set_part("moment_outcome", ev, "edge", HOLO)
        drop_part("moment_outcome", ev, "blob")
        drop_part("moment_outcome", ev, "drip")
        set_part("moment_outcome", ev, "owner", CORP_OWNER)
    # #7, #10-#16, ruling: no speed / motion lines behind stickers
    drop_kind("sticker_slap", "ss_lines")
    # #9: RETAKEN is a green grease-pen circle (pen_draw_on ring), not a sticker
    drop_event("sticker_slap", "retaken")
    # #19, #27: no TAKEN stamp for flips (FX5-2's fill), no SAVED stamp
    drop_event("stamp_thunk", "taken")
    drop_event("stamp_thunk", "saved")
    # #22, #130, #131: the raid outcome stamps are the corp's voice: its holo print
    set_field("stamp_thunk", "held", "kind", '&"st_holo"', "st_thunk")
    set_field("stamp_thunk", "target_acquired", "kind", '&"st_holo"', "st_thunk")
    # #43: refuse nothing_picked is not needed
    drop_event("refuse", "nothing_picked")


if __name__ == "__main__":
    main()
