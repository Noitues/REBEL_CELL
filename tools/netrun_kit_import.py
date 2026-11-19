"""Netrun E13: imports a kit.json (KIT_SPEC.md schema) as the read-only content Resource NetrunKitDef.

usage: python tools/netrun_kit_import.py <kit.json> [out.tres]
       (default out: content/netrun_kit/netrun_kit.tres; deterministic: the pieces in id order, fixed formatting)

The sprites and glow layers the selectable pieces name are copied from the kit.json's folder into res://art/netrun_kit/,
each file once (a shared glow is copied once however many pieces name it).
"""
import json
import os
import shutil
import struct
import sys

VERSION = 1
## FASTPATH rev 2 R2 (coordinator): the figured plain w1 rooms of these kinds are kept beside their figure-free twins (the
## kit proof's E7 rooms bake the figure into the room and its glow; a crewed room draws them).
FIGURED_W1 = ("terminal", "router", "mainframe", "server_rack", "vault", "cache")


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


def selectable(pieces):
    """The pieces the stage can select (kit pass 3): a room with a figure-free twin (tags.figure false, the same room kind,
    width, host, finish and variant) is left out, since the stage draws the twin and seats its figure as a prop."""
    def key(p):
        t = p.get("tags", {})
        return (p.get("room_kind", ""), str(t.get("width", "")), str(t.get("host", "")), str(t.get("finish", "")),
                int(p.get("variant", 0)))
    twins = {key(p) for p in pieces if p.get("kind") == "room" and p.get("tags", {}).get("figure") is False}

    def kept(p):
        t = p.get("tags", {})
        return p.get("room_kind", "") in FIGURED_W1 and str(t.get("width", "")) == "w1" and int(p.get("variant", 0)) == 0
    return [p for p in pieces if not (p.get("kind") == "room" and p.get("tags", {}).get("figure") is True and key(p) in twins
                                       and not kept(p))]


def png_info(path):
    """(width, height, colour type, has tRNS) from a PNG's chunks (stdlib only). Colour type 2 = RGB, 3 = palette (P),
    6 = RGBA. Godot loads a palette PNG with a tRNS chunk as RGBA8 (probed), one without it as RGB8 (opaque)."""
    with open(path, "rb") as f:
        if f.read(8) != b"\x89PNG\r\n\x1a\n":
            raise ValueError("not a PNG: %s" % path)
        w = h = ct = None
        trns = False
        while True:
            head = f.read(8)
            if len(head) < 8:
                break
            n, typ = struct.unpack(">I4s", head)
            data = f.read(n)
            f.read(4)
            if typ == b"IHDR":
                w, h, _depth, ct = struct.unpack(">IIBB", data[:10])
            elif typ == b"tRNS":
                trns = True
            elif typ in (b"IDAT", b"IEND"):
                break
    return w, h, ct, trns


def check_art(root, pieces):
    """Checks the selected pieces' PNGs against kit passes 4 and 5: a sprite is RGBA or palette with tRNS (both load as
    RGBA8; a palette sprite without tRNS loads opaque, flagged when it is tagged palette_png); a glow is RGB light or
    RGBA; a glow file is the piece's glow size / glow_scale (1 px slack). Returns the problems and the colour counts."""
    bad = []
    kinds = {}
    for p in pieces:
        for f, glow in ((p.get("file", ""), False), (p.get("glow", ""), True)):
            path = os.path.join(root, f) if f else ""
            if not f or not os.path.exists(path):
                continue
            w, h, ct, trns = png_info(path)
            name = {2: "rgb", 3: "palette+trns" if trns else "palette", 6: "rgba", 0: "grey", 4: "grey+a"}.get(ct, str(ct))
            kinds[("glow " if glow else "sprite ") + name] = kinds.get(("glow " if glow else "sprite ") + name, 0) + 1
            if not glow and ct == 3 and not trns and "palette_png=True" in tag_list(p):
                bad.append("%s: palette sprite %s has no tRNS (it would load opaque)" % (p["id"], f))
            if glow:
                k = int(p.get("glow_scale", 1))
                pad = float(p.get("glow_pad", 0))
                gw, gh = (float(p.get("w", 0)) + 2 * pad) / k, (float(p.get("h", 0)) + 2 * pad) / k
                if abs(w - gw) > 1.0 or abs(h - gh) > 1.0:
                    bad.append("%s: glow %s is %dx%d, expected %.0fx%.0f (glow_scale %d)" % (p["id"], f, w, h, gw, gh, k))
    return bad, kinds


def copy_art(src, pieces):
    """Copies the sprites (and glow layers) of `pieces` from the kit.json's folder into res://art/netrun_kit/ (a copy),
    each file once: a shared glow (kit pass 4: many pieces name one glow file, which may sit in a subfolder) is followed
    to its one file. Removes the PNGs there (and their .import files) no piece names any more, and empty subfolders."""
    art = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "netrun_kit"))
    os.makedirs(art, exist_ok=True)
    root = os.path.dirname(os.path.abspath(src))
    want = set()
    refs = 0
    for p in pieces:
        for f in (p.get("file", ""), p.get("glow", "")):
            if not f:
                continue
            refs += 1
            if f in want or not os.path.exists(os.path.join(root, f)):
                continue
            if os.path.isabs(f) or ".." in f.replace("\\", "/").split("/"):
                raise ValueError("sprite path leaves the kit: %s" % f)
            os.makedirs(os.path.dirname(os.path.join(art, f)), exist_ok=True)
            shutil.copyfile(os.path.join(root, f), os.path.join(art, f))
            want.add(f)
    gone = 0
    size = 0
    for d, subs, files in os.walk(art, topdown=False):
        for f in sorted(files):
            rel = os.path.relpath(os.path.join(d, f), art).replace(os.sep, "/")
            if not f.endswith(".png"):
                continue
            if rel in want:
                size += os.path.getsize(os.path.join(d, f))
                continue
            os.remove(os.path.join(d, f))
            if os.path.exists(os.path.join(d, f + ".import")):
                os.remove(os.path.join(d, f + ".import"))
            gone += 1
        if d != art and not os.listdir(d):
            os.rmdir(d)
    print("art: %d files copied for %d references, %d stale removed, %.1f MB of PNG" % (len(want), refs, gone, size / 1e6))
    return len(want)


def main():
    src = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "..", "content", "netrun_kit",
                                                             "netrun_kit.tres")
    kit = json.load(open(src, encoding="utf-8"))
    pieces = sorted(selectable(kit.get("pieces", [])), key=lambda p: p["id"])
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
                  "nominal_h = %s" % float(p.get("nominal_h", 0)),
                  "glow_scale = %d" % int(p.get("glow_scale", 1)), ""]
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
    print("wrote", out, len(pieces), "of", len(kit.get("pieces", [])), "pieces (the selectable ones)")
    bad, kinds = check_art(os.path.dirname(os.path.abspath(src)), pieces)
    print("png colour types:", ", ".join("%s %d" % (k, kinds[k]) for k in sorted(kinds)))
    for b in bad:
        print("WARNING:", b)
    copy_art(src, pieces)


if __name__ == "__main__":
    main()
