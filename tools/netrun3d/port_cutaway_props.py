"""N3D spike 7 (A-217, "modeled room interiors: use the examples we had"): ports the combat-backdrop cutaway prop
recipes (docs/concepts/combat_backdrop/v3_1/scripts/kit_lib.py, the Blender kit) and their footprints (kit_gen.CAT) to
GDScript, so Godot rebuilds the same props from the same recipes (no redraw, no hand-placed scene).

    python tools/netrun3d/port_cutaway_props.py <kit_lib.py> <kit_gen.py> scripts/city3d/netrun_cutaway_props.gd

Every `p_<name>(c, ...)` in kit_lib becomes a static `p_<name>(c: NetrunCutawayCtx, ...)`; `c.box / c.cyl / c.pyr /
c.led` and `screen(c, ...)` map onto NetrunCutawayCtx (u across, v depth from the front, z up, metres); `P['x']` is the
palette (`c.pal`); the `layer` and `skip` arguments (Blender passes) are dropped. Re-run it when the kit changes; the
output is generated (do not edit it by hand). Written as a file on purpose: never run Python from stdin here.
"""
import ast
import sys

SKIP = {"p_mannequin"}  # A-213: no people anywhere (a mannequin is a figure)
ALIAS = {"incubator_pod": "p_incubator"}  # kit_gen.CAT names whose kit_lib recipe has another name (kit_lib.BUILD)
BOX = ["u", "v", "z", "uw", "vd", "h", "col", "emit", "layer", "skip", "k"]
CYL = ["u", "v", "z", "r", "h", "col", "seg", "emit", "layer", "cap", "k", "r2"]
PYR = ["u", "v", "z", "r", "h", "col", "seg", "emit", "layer", "k"]
LED = ["u", "v", "z", "uw", "vd", "h", "col"]
SCREEN = ["c", "u", "v", "z", "uw", "h", "col", "depth"]
DEF = {"emit": "false", "k": "1.0", "seg": None, "cap": "true", "r2": "-1.0", "col": "null", "depth": "0.04"}


class Tx:
    def __init__(self, consts, funcs):
        self.consts = consts
        self.funcs = funcs  # name -> [(arg, default gd)]
        self.tmp = 0

    def ex(self, n):
        if isinstance(n, ast.Constant):
            if isinstance(n.value, bool):
                return "true" if n.value else "false"
            if n.value is None:
                return "null"
            if isinstance(n.value, str):
                return '"%s"' % n.value
            if isinstance(n.value, float):
                return repr(n.value)
            return str(n.value)
        if isinstance(n, ast.Name):
            return {"True": "true", "False": "false", "None": "null"}.get(n.id, n.id)
        if isinstance(n, ast.Attribute) and isinstance(n.value, ast.Name) and n.value.id == "math":
            return {"pi": "PI"}[n.attr]
        if isinstance(n, ast.BinOp):
            a, b = self.ex(n.left), self.ex(n.right)
            if isinstance(n.op, ast.Mod):
                return "_m(%s, %s)" % (a, b)
            if isinstance(n.op, ast.FloorDiv):
                return "floorf(float(%s) / float(%s))" % (a, b)
            if isinstance(n.op, ast.Div):
                return "(float(%s) / float(%s))" % (a, b)
            op = {ast.Add: "+", ast.Sub: "-", ast.Mult: "*"}[type(n.op)]
            return "(%s %s %s)" % (a, op, b)
        if isinstance(n, ast.UnaryOp):
            return {ast.USub: "-", ast.Not: "not ", ast.UAdd: "+"}[type(n.op)] + "(" + self.ex(n.operand) + ")"
        if isinstance(n, ast.Compare):
            ops = {ast.Eq: "==", ast.NotEq: "!=", ast.Lt: "<", ast.LtE: "<=", ast.Gt: ">", ast.GtE: ">="}
            s = self.ex(n.left)
            for o, c in zip(n.ops, n.comparators):
                s += " %s %s" % (ops[type(o)], self.ex(c))
            return "(" + s + ")"
        if isinstance(n, ast.BoolOp):
            j = " and " if isinstance(n.op, ast.And) else " or "
            return "(" + j.join(self.ex(v) for v in n.values) + ")"
        if isinstance(n, ast.IfExp):
            return "(%s if _t(%s) else %s)" % (self.ex(n.body), self.ex(n.test), self.ex(n.orelse))
        if isinstance(n, (ast.Tuple, ast.List)):
            return "[" + ", ".join(self.ex(e) for e in n.elts) + "]"
        if isinstance(n, ast.Subscript):
            if isinstance(n.value, ast.Name) and n.value.id == "P":
                return "c.pal(%s)" % self.ex(n.slice)
            return "_ix(%s, %s)" % (self.ex(n.value), self.ex(n.slice))
        if isinstance(n, ast.Call):
            return self.call(n)
        raise ValueError("expr %s" % ast.dump(n))

    def args(self, n, names, skip_first=0):
        vals = {}
        for i, a in enumerate(n.args[skip_first:]):
            vals[names[i + skip_first]] = self.ex(a)
        for kw in n.keywords:
            vals[kw.arg] = self.ex(kw.value)
        return vals

    def call(self, n):
        f = n.func
        if isinstance(f, ast.Attribute) and isinstance(f.value, ast.Name) and f.value.id == "math":
            return "%s(%s)" % (f.attr, ", ".join(self.ex(a) for a in n.args))
        if isinstance(f, ast.Attribute) and isinstance(f.value, ast.Name) and f.value.id == "c":
            m = f.attr
            if m == "box":
                v = self.args(n, BOX)
                return "c.box(%s, %s, %s, %s, %s, %s, %s, %s, %s)" % (v["u"], v["v"], v["z"], v["uw"], v["vd"], v["h"], v["col"],
                                                                v.get("emit", "false"), v.get("k", "1.0"))
            if m == "cyl":
                v = self.args(n, CYL)
                return "c.cyl(%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)" % (v["u"], v["v"], v["z"], v["r"], v["h"], v["col"],
                                                                        v.get("seg", "10"), v.get("emit", "false"), v.get("cap", "true"),
                                                                        v.get("k", "1.0"), v.get("r2", "-1.0").replace("null", "-1.0"))
            if m == "pyr":
                v = self.args(n, PYR)
                return "c.pyr(%s, %s, %s, %s, %s, %s, %s, %s, %s)" % (v["u"], v["v"], v["z"], v["r"], v["h"], v["col"],
                                                                v.get("seg", "4"), v.get("emit", "false"), v.get("k", "1.0"))
            if m == "led":
                v = self.args(n, LED)
                return "c.led(%s, %s, %s, %s, %s, %s, %s)" % (v["u"], v["v"], v["z"], v["uw"], v["vd"], v["h"], v["col"])
            raise ValueError("c.%s" % m)
        if isinstance(f, ast.Name):
            if f.id == "screen":
                v = self.args(n, SCREEN, 1)
                return "c.screen(%s, %s, %s, %s, %s, %s, %s)" % (v["u"], v["v"], v["z"], v["uw"], v["h"], v.get("col", "null"),
                                                           v.get("depth", "0.04"))
            if f.id in ("range",):
                return "range(%s)" % ", ".join("int(%s)" % self.ex(a) for a in n.args)
            if f.id in ("int", "float", "abs", "min", "max"):
                g = {"int": "int", "float": "float", "abs": "absf", "min": "minf", "max": "maxf"}[f.id]
                return "%s(%s)" % (g, ", ".join(self.ex(a) for a in n.args))
            if f.id in self.funcs:
                params = self.funcs[f.id]
                vals = [self.ex(a) for a in n.args[1:]]
                kws = {kw.arg: self.ex(kw.value) for kw in n.keywords}
                out = ["c"]
                for i, (pn, dv) in enumerate(params):
                    if i < len(vals):
                        out.append(vals[i])
                    elif pn in kws:
                        out.append(kws[pn])
                    else:
                        out.append(dv)
                return "%s(%s)" % (f.id, ", ".join(out))
        raise ValueError("call %s" % ast.dump(n))

    def assigned(self, body, out):
        for s in body:
            for n in ast.walk(s):
                if isinstance(n, (ast.Assign, ast.AugAssign)):
                    ts = n.targets if isinstance(n, ast.Assign) else [n.target]
                    for t in ts:
                        for nm in ast.walk(t):
                            if isinstance(nm, ast.Name):
                                out.add(nm.id)
                if isinstance(n, ast.For):
                    for nm in ast.walk(n.target):
                        if isinstance(nm, ast.Name):
                            out.add(nm.id)
        return out

    def unpack(self, tgt, src, ind):
        lines = []
        if isinstance(tgt, ast.Name):
            lines.append(ind + "%s = %s" % (tgt.id, src))
        else:
            for i, e in enumerate(tgt.elts):
                lines += self.unpack(e, "_ix(%s, %d)" % (src, i), ind)
        return lines

    def st(self, s, ind):
        if isinstance(s, ast.Expr):
            if isinstance(s.value, ast.Constant):
                return []
            return [ind + self.ex(s.value)]
        if isinstance(s, ast.Assign):
            out = []
            for t in s.targets:
                out += self.unpack(t, self.ex(s.value), ind)
            return out
        if isinstance(s, ast.AugAssign):
            op = {ast.Add: "+", ast.Sub: "-", ast.Mult: "*"}[type(s.op)]
            return [ind + "%s = %s %s %s" % (s.target.id, s.target.id, op, self.ex(s.value))]
        if isinstance(s, ast.If):
            out = [ind + "if _t(%s):" % self.ex(s.test)]
            for b in s.body:
                out += self.st(b, ind + "\t")
            if s.orelse:
                out.append(ind + "else:")
                for b in s.orelse:
                    out += self.st(b, ind + "\t")
            return out
        if isinstance(s, ast.While):
            out = [ind + "while _t(%s):" % self.ex(s.test)]
            for b in s.body:
                out += self.st(b, ind + "\t")
            return out
        if isinstance(s, ast.For):
            self.tmp += 1
            it = s.iter
            out = []
            if isinstance(it, ast.Call) and isinstance(it.func, ast.Name) and it.func.id == "range" and isinstance(s.target, ast.Name):
                lv = "_i%d" % self.tmp
                out.append(ind + "for %s in %s:" % (lv, self.ex(it)))
                out.append(ind + "\t%s = %s" % (s.target.id, lv))
            else:
                en = isinstance(it, ast.Call) and isinstance(it.func, ast.Name) and it.func.id == "enumerate"
                seq = self.ex(it.args[0]) if en else self.ex(it)
                lv = "_i%d" % self.tmp
                arr = "_a%d" % self.tmp
                out.append(ind + "var %s: Array = %s" % (arr, seq))
                out.append(ind + "for %s in range(%s.size()):" % (lv, arr))
                if en:
                    out.append(ind + "\t%s = %s" % (s.target.elts[0].id, lv))
                    out += self.unpack(s.target.elts[1], "%s[%s]" % (arr, lv), ind + "\t")
                else:
                    out += self.unpack(s.target, "%s[%s]" % (arr, lv), ind + "\t")
            for b in s.body:
                out += self.st(b, ind + "\t")
            return out
        if isinstance(s, ast.Pass):
            return [ind + "pass"]
        raise ValueError("stmt %s" % ast.dump(s))

    def func(self, fd):
        params = self.funcs[fd.name]
        sig = ["c: NetrunCutawayCtx"] + ["%s: Variant = %s" % (p, d) if d is not None else "%s: Variant" % p for p, d in params]
        names = sorted(self.assigned(fd.body, set()) - {p for p, _ in params} - {"c"})
        out = ["", "", "static func %s(%s) -> void:" % (fd.name, ", ".join(sig))]
        for nm in names:
            out.append("\tvar %s: Variant = 0" % nm)
        body = []
        for s in fd.body:
            body += self.st(s, "\t")
        out += body or ["\tpass"]
        return out


def main():
    lib = ast.parse(open(sys.argv[1], encoding="utf-8").read())
    gen = ast.parse(open(sys.argv[2], encoding="utf-8").read())
    consts = {}
    funcs = {}
    defs = []
    for n in lib.body:
        if isinstance(n, ast.Assign) and len(n.targets) == 1 and isinstance(n.targets[0], ast.Name) and n.targets[0].id == "GOODS":
            consts["GOODS"] = [e.value for e in n.value.elts]
        if isinstance(n, ast.FunctionDef) and n.name.startswith("p_") and n.name not in SKIP:
            a = n.args
            ds = [None] * (len(a.args) - len(a.defaults)) + list(a.defaults)
            params = []
            for arg, dv in zip(a.args[1:], ds[1:]):
                params.append((arg.arg, None if dv is None else Tx({}, {}).ex(dv)))
            funcs[n.name] = params
            defs.append(n)
    cat = {}
    for n in gen.body:
        if isinstance(n, ast.Assign) and isinstance(n.targets[0], ast.Name) and n.targets[0].id == "CAT":
            for k, v in zip(n.value.keys, n.value.values):
                cat[k.value] = [e.value for e in v.elts]
    tx = Tx(consts, funcs)
    lines = ["class_name NetrunCutawayProps", "extends RefCounted",
             "## GENERATED by tools/netrun3d/port_cutaway_props.py from the combat-backdrop cutaway kit",
             "## (docs/concepts/combat_backdrop/v3_1/scripts/kit_lib.py, kit_gen.CAT). Do not edit by hand: change the kit and",
             "## re-run the tool. N3D spike 7 (A-217): the netrun rooms' modeled interiors reuse these recipes through",
             "## NetrunCutawayCtx (u across, v depth from the front, z up, metres). A-213: the mannequin is not ported.", "",
             "## The goods colours the shop props cycle (kit_lib.GOODS).",
             "const GOODS: Array = %s" % ("[" + ", ".join('"%s"' % g for g in consts.get("GOODS", [])) + "]"),
             "## Each prop's footprint (cells of 1 m across, deep) and height (m) (kit_gen.CAT).",
             "const CAT: Dictionary = {"]
    for k, v in cat.items():
        if "p_" + k in SKIP:
            continue
        lines.append('\t"%s": [%s, %s, %s],' % (k, v[0], v[1], float(v[2])))
    lines.append("}")
    lines += ["", "", "## Builds prop `name` into `c` (false when the kit has no such prop).",
              "static func build(c: NetrunCutawayCtx, name: String) -> bool:", "\tmatch name:"]
    for d in defs:
        lines.append('\t\t"%s":' % d.name[2:])
        lines.append("\t\t\t%s(c)" % d.name)
    for k, fn in ALIAS.items():
        lines.append('\t\t"%s":' % k)
        lines.append("\t\t\t%s(c)" % fn)
    lines += ["\t\t_:", "\t\t\treturn false", "\treturn true", "", "",
              "## Python's % (floored), on ints or floats.", "static func _m(a: Variant, b: Variant) -> Variant:",
              "\tif typeof(a) == TYPE_INT and typeof(b) == TYPE_INT:", "\t\treturn posmod(a, b)", "\treturn fposmod(float(a), float(b))",
              "", "", "## Python indexing (a float index from the recipes' maths is floored; negative wraps).",
              "static func _ix(a: Variant, i: Variant) -> Variant:", "\tvar arr: Array = a", "\treturn arr[posmod(int(i), arr.size())]",
              "", "", "## Python truthiness.", "static func _t(x: Variant) -> bool:", "\tif typeof(x) == TYPE_BOOL:", "\t\treturn x",
              "\tif typeof(x) == TYPE_INT or typeof(x) == TYPE_FLOAT:", "\t\treturn x != 0", "\treturn x != null"]
    for d in defs:
        lines += tx.func(d)
    open(sys.argv[3], "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
    print("ported %d props, %d footprints" % (len(defs), len(cat)))


if __name__ == "__main__":
    main()
