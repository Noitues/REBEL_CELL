"""Netrun E13: imports a kit.json (KIT_SPEC.md schema) as the read-only content Resource NetrunKitDef.

usage: python tools/netrun_kit_import.py <kit.json> [out.tres]
       (default out: content/netrun_kit/netrun_kit.tres; deterministic: the pieces in id order, fixed formatting)

The sprites and glow layers the kit names are copied from the kit.json's folder into res://art/netrun_kit/.
"""
import json
import os
import shutil
import sys

VERSION = 1


def q(s):
    return json.dumps(str(s))


def gd_value(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v) if isinstance(v, float) else str(v)
    if isinstance(v, str):
        return q(v)
    if isinstance(v, list):
        return "[" + ", ".join(gd_value(x) for x in v) + "]"
    if isinstance(v, dict):
        return "{" + ", ".join("%s: %s" % (q(k), gd_value(v[k])) for k in sorted(v)) + "}"
    raise ValueError(v)


def tag_list(p):
    """The piece's flat "key=value" tags: kit.json's tag_list (pass 1 on), else a stub's plain list."""
    if "tag_list" in p:
        return list(p["tag_list"])
    t = p.get("tags", [])
    return list(t) if isinstance(t, list) else ["%s=%s" % (k, t[k]) for k in sorted(t)]


def copy_art(src, kit):
    """Copies the sprites (and glow layers) kit.json names from its folder into res://art/netrun_kit/ (a copy)."""
    art = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "netrun_kit")
    os.makedirs(art, exist_ok=True)
    n = 0
    for p in kit.get("pieces", []):
        for f in (p.get("file", ""), p.get("glow", "")):
            if f and os.path.exists(os.path.join(os.path.dirname(src), f)):
                shutil.copyfile(os.path.join(os.path.dirname(src), f), os.path.join(art, f))
                n += 1
    return n


def main():
    src = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "..", "content", "netrun_kit",
                                                             "netrun_kit.tres")
    kit = json.load(open(src, encoding="utf-8"))
    pieces = sorted(kit.get("pieces", []), key=lambda p: p["id"])
    lines = ['[gd_resource type="Resource" script_class="NetrunKitDef" load_steps=%d format=3]' % (len(pieces) + 3), "",
             '[ext_resource type="Script" path="res://scripts/data/netrun_kit_def.gd" id="1_def"]',
             '[ext_resource type="Script" path="res://scripts/data/netrun_kit_piece.gd" id="2_piece"]', ""]
    for i, p in enumerate(pieces):
        a = p.get("anchor", [0, p.get("h", 0)])
        lines += ['[sub_resource type="Resource" id="p_%d"]' % i, 'script = ExtResource("2_piece")',
                  "piece_id = %s" % q(p["id"]), "kind = %s" % q(p.get("kind", "")),
                  "room_kind = %s" % q(p.get("room_kind", "")), "zone = %s" % q(p.get("zone", "any")),
                  "file = %s" % q(p.get("file", "")), "glow = %s" % q(p.get("glow", "")),
                  "size = Vector2(%s, %s)" % (float(p.get("w", 0)), float(p.get("h", 0))),
                  "anchor = Vector2(%s, %s)" % (float(a[0]), float(a[1])), "tile = %s" % q(p.get("tile", "none")),
                  "layer = %d" % int(p.get("layer", 0)), "slots = %s" % gd_value(p.get("slots", {})),
                  "variant = %d" % int(p.get("variant", 0)),
                  "tags = PackedStringArray(%s)" % ", ".join(q(t) for t in tag_list(p)),
                  "family = %s" % q(p.get("family", "") or p["id"]), "part = %s" % q(p.get("part", "")),
                  "glow_pad = %s" % float(p.get("glow_pad", 0)),
                  "slice = Vector4(%s)" % ", ".join(str(float(x)) for x in (p.get("slice") or [0, 0, 0, 0])),
                  "nominal_h = %s" % float(p.get("nominal_h", 0)), ""]
    refs = ", ".join('SubResource("p_%d")' % i for i in range(len(pieces)))
    lines += ["[resource]", 'script = ExtResource("1_def")', "version = %d" % int(kit.get("version", VERSION)),
              "col_w = %s" % float(kit["col_w"]), "storey_h = %s" % float(kit["storey_h"]),
              "band_h = %s" % float(kit["band_h"]), "px_per_m = %s" % float(kit["px_per_m"]),
              "px_per_au = %s" % float(kit.get("px_per_au", 0)),
              "stub = %s" % ("true" if kit.get("stub", False) else "false"),
              'pieces = Array[ExtResource("2_piece")]([%s])' % refs, ""]
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    print("wrote", out, len(pieces), "pieces;", copy_art(src, kit), "sprites copied")


if __name__ == "__main__":
    main()
