"""FX4: normalize the 2D effect family configs (content/config/fx/families/*.tres) into the one FxFamilyData shape.

Run after a batch generator (fx2a_make_tres.py, gen_family_tres.py) or a hand edit in an old shape: FxFamilyOptions /
FxFamilyEvents / FX2-B FxFamilyData files become {family, variant A, events}, ids <family>_<event>, default first.
Idempotent; the 3D families (WorldFxFamilyData) are left alone. Usage: python fx4_unify_tres.py [families dir]
"""
import re, glob, os
import sys
D = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "..", "content", "config", "fx", "families")
NEW = 'path="res://scripts/ui/kit/fx/families/fx_family_data.gd"'
for f in sorted(glob.glob(D + "/*.tres")):
    fam = os.path.basename(f)[:-5]
    s = open(f, encoding="utf-8").read()
    if "world_fx_family_data.gd" in s:
        continue
    s = s.replace('path="res://scripts/ui/kit/fx/families/fx_family_options.gd"', NEW)
    s = s.replace('path="res://scripts/ui/kit/fx/families/fx_family_events.gd"', NEW)
    head, res = s.split("[resource]\n", 1)
    lines = res.rstrip("\n").split("\n")
    kv = {}
    order = []
    for ln in lines:
        k, v = ln.split(" = ", 1)
        kv[k] = v; order.append(k)
    def arr_items(v):
        return re.findall(r'SubResource\("[^"]+"\)', v)
    m = re.match(r'(Array\[ExtResource\("[^"]+"\)\]\()', kv.get("events", kv.get("options", "")))
    arr_pre = m.group(1)
    items = arr_items(kv.get("options", "")) + arr_items(kv.get("events", ""))
    # ids
    def fix_id(mm):
        i = mm.group(1)
        mb = re.match(r"fx_%s_(.+)_a$" % re.escape(fam), i)
        if mb:
            i = "%s_%s" % (fam, mb.group(1))
        elif not i.startswith(fam + "_"):
            i = "%s_%s" % (fam, i)
        return 'id = &"%s"' % i
    head = re.sub(r'^id = &"([^"]+)"', fix_id, head, flags=re.M)
    out = ["script = " + kv["script"], 'family = &"%s"' % fam, 'variant = &"A"',
           "events = %s[%s])" % (arr_pre, ", ".join(items))]
    s = head + "[resource]\n" + "\n".join(out) + "\n"
    open(f, "w", encoding="utf-8", newline="\n").write(s)
    print(fam, len(items), re.findall(r'^id = &"([^"]+)"', head, flags=re.M)[:2])
