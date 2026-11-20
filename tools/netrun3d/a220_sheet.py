"""N3D A-220: a contact sheet of the modeled interiors, one row per room kind, one crop per interior set seen.

    python tools/netrun3d/a220_sheet.py <out.png> <capture dir> [<capture dir> ...]

Each capture dir holds one netrun_b4_capture --dump run: slice_<tag>.txt (the slice: each room's id, kind, interior),
rooms_<tag>_close_hover.json and rooms_<tag>_mid_run.json (the rooms' px rects) and the shots <tag>_03_close_hover.png
and <tag>_01_mid_run.png. For every (kind, set) the largest fully on-screen crop wins (the close view first), from a
room that carries no sticker (not the current, next, hovered or vault room) when there is one. Kinds or sets no
capture showed are listed on the sheet as missing. Written as a file on purpose: never run Python from stdin
on this machine.
"""
import json
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw

CELL = (420, 280)
LABEL_H = 22
KINDS = ["router", "courier_hall", "workshop", "tunnel_room", "lab", "mainframe", "server_rack", "terminal", "vault"]
SETS = {"router": ["router_hub", "router_b"], "courier_hall": ["courier_hall", "courier_b"],
        "workshop": ["workshop", "workshop_b"], "tunnel_room": ["tunnel_room", "tunnel_b"], "lab": ["bio_lab", "lab_b"],
        "mainframe": ["mainframe_hall", "mainframe_b"], "server_rack": ["server_room", "server_b"],
        "terminal": ["terminal_ops", "records_office", "event_room", "lobby"], "vault": ["vault", "vault_b"]}


def slice_rooms(path: Path) -> dict:
    s = path.read_text(encoding="utf-8")
    seg = s[s.index('"rooms": ['):]
    out = {}
    for m in re.finditer(r'\{([^{}]*"id": \d+[^{}]*)\}', seg):
        b = m.group(1)
        if '"interior"' not in b or '"kind"' not in b:
            continue
        rid = int(re.search(r'"id": (\d+)', b).group(1))
        kind = re.search(r'"kind": "(\w+)"', b).group(1)
        it = re.search(r'"interior": "(\w*)"', b).group(1)
        st = re.search(r'"state": "(\w*)"', b)
        vault = re.search(r'"vault": true', b) is not None
        tagged = vault or (st is not None and st.group(1) in ("current", "next"))
        out[rid] = (kind, it, tagged)
    return out


def main() -> int:
    out = Path(sys.argv[1])
    best = {}  # (kind, set) -> (area, image, box, label)
    for d in map(Path, sys.argv[2:]):
        sl = next(d.glob("slice_*.txt"), None)
        if sl is None:
            continue
        tag = sl.stem[len("slice_"):]
        rooms = slice_rooms(sl)
        for state, shot in (("close_hover", f"{tag}_03_close_hover.png"), ("mid_run", f"{tag}_01_mid_run.png")):
            rj, sp = d / f"rooms_{tag}_{state}.json", d / shot
            if not rj.exists() or not sp.exists():
                continue
            img = Image.open(sp).convert("RGB")
            for r in json.loads(rj.read_text(encoding="utf-8")):
                if r["id"] not in rooms:
                    continue
                x0, y0, x1, y1 = r["x"], r["y"], r["x"] + r["w"], r["y"] + r["h"]
                if x0 < 0 or y0 < 0 or x1 > img.width or y1 > img.height:
                    continue
                kind, it, tagged = rooms[r["id"]]
                area = r["w"] * r["h"] * (2.0 if state == "close_hover" else 1.0) * (0.01 if tagged else 1.0)
                key = (kind, it)
                if key not in best or area > best[key][0]:
                    best[key] = (area, img, (int(x0), int(y0), int(x1), int(y1)), f"{kind} / {it}  ({tag} {state} #{r['id']})")
    cols = max(len(v) for v in SETS.values())
    sheet = Image.new("RGB", (CELL[0] * cols, (CELL[1] + LABEL_H) * len(KINDS)), (16, 14, 24))
    dr = ImageDraw.Draw(sheet)
    missing = []
    for j, k in enumerate(KINDS):
        for i, sn in enumerate(SETS[k]):
            x, y = i * CELL[0], j * (CELL[1] + LABEL_H)
            if (k, sn) in best:
                _, img, box, label = best[(k, sn)]
                crop = img.crop(box)
                crop.thumbnail(CELL)
                sheet.paste(crop, (x + (CELL[0] - crop.width) // 2, y + LABEL_H))
                dr.text((x + 6, y + 4), label, fill=(230, 230, 230))
            else:
                missing.append(f"{k}/{sn}")
                dr.text((x + 6, y + 4), f"{k} / {sn}: not in these captures", fill=(150, 150, 150))
    out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out)
    print(f"sheet {out}: {len(best)} crops; missing: {', '.join(missing) if missing else 'none'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
