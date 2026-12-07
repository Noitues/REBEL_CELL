"""PK3 helper: walk a layer SVG (refs/vector/...) and yield leaves with the accumulated 2D matrix, effective opacity, filter ids, clip ids.
Pure stdlib. Matrix = (a, b, c, d, e, f) as in SVG (x' = a x + c y + e, y' = b x + d y + f)."""
import math, re
import xml.etree.ElementTree as ET

NS = "{http://www.w3.org/2000/svg}"
SKIP = {"defs", "clipPath", "filter", "radialGradient", "linearGradient", "pattern", "mask", "style", "title", "desc"}
IDENT = (1.0, 0.0, 0.0, 1.0, 0.0, 0.0)


def mul(m, n):
    """m applied after n: x -> m(n(x))"""
    return (m[0] * n[0] + m[2] * n[1], m[1] * n[0] + m[3] * n[1], m[0] * n[2] + m[2] * n[3], m[1] * n[2] + m[3] * n[3],
            m[0] * n[4] + m[2] * n[5] + m[4], m[1] * n[4] + m[3] * n[5] + m[5])


def parse_transform(s):
    m = IDENT
    for name, args in re.findall(r"(\w+)\s*\(([^)]*)\)", s or ""):
        v = [float(x) for x in re.split(r"[\s,]+", args.strip()) if x]
        if name == "translate":
            t = (1, 0, 0, 1, v[0], v[1] if len(v) > 1 else 0)
        elif name == "scale":
            t = (v[0], 0, 0, v[1] if len(v) > 1 else v[0], 0, 0)
        elif name == "rotate":
            a = math.radians(v[0]); c, s_ = math.cos(a), math.sin(a)
            t = (c, s_, -s_, c, 0, 0)
            if len(v) == 3:
                t = mul((1, 0, 0, 1, v[1], v[2]), mul(t, (1, 0, 0, 1, -v[1], -v[2])))
        elif name == "matrix":
            t = tuple(v)
        else:
            continue
        m = mul(m, t)
    return m


def url_id(s):
    r = re.search(r"url\(#([^)]+)\)", s or "")
    return r.group(1) if r else None


def walk(path):
    """yield dicts: tag, el (Element), m (matrix), op (product of opacity attrs), filters (ids outer->inner), clips, order (document index)"""
    root = ET.parse(path).getroot()
    out = []

    def rec(el, m, op, flt, clp):
        tag = el.tag.replace(NS, "")
        if tag in SKIP:
            return
        m2 = mul(m, parse_transform(el.get("transform")))
        o2 = op * float(el.get("opacity", 1))
        f2 = flt + ([url_id(el.get("filter"))] if url_id(el.get("filter")) else [])
        c2 = clp + ([url_id(el.get("clip-path"))] if url_id(el.get("clip-path")) else [])
        if tag in ("g", "svg"):
            for ch in el:
                rec(ch, m2, o2, f2, c2)
        else:
            out.append(dict(tag=tag, el=el, m=m2, op=o2, filters=f2, clips=c2, order=len(out)))
    rec(root, IDENT, 1.0, [], [])
    return out


def decompose(m):
    """(sx, sy, rot_deg, skew_ok): uniform similarity check"""
    sx = math.hypot(m[0], m[1])
    sy = math.hypot(m[2], m[3])
    rot = math.degrees(math.atan2(m[1], m[0]))
    det = m[0] * m[3] - m[1] * m[2]
    dot = (m[0] * m[2] + m[1] * m[3]) / (sx * sy + 1e-9)
    return sx, sy, rot, abs(dot) < 0.02 and det > 0


def apply(m, x, y):
    return (m[0] * x + m[2] * y + m[4], m[1] * x + m[3] * y + m[5])
