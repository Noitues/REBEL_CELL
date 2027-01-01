"""PLATES1 contact sheets (designer 2026-12-12): reads the shots and plates.json written by plates1_capture.gd and composes
one tile per piece: a numbered label, a plain-words name, the screen it is on, a readable crop of the piece in its real screen
and a small full-screen thumbnail with the piece boxed. A piece the run never showed gets a "not used in the game" tile.

    python tools/b_capture/plates1_sheet.py --cap D:/rc_tmp/plates1/cap --out D:/rc_tmp/plates1

Writes <out>/plates_sheet.png and <out>/plates_sheet_notebook.png.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

TILE_W = 760
TILE_H = 400
HEAD_H = 58
THUMB_W = 224
CROP_MAX = (TILE_W - 24, 250)
PAD = 14
COLS = 2
BG = (14, 16, 24)
TILE_BG = (28, 32, 46)
INK = (240, 240, 245)
DIM = (150, 156, 176)
BOX = (255, 60, 90)

# num, class key, plain name, screen label, preferred shots, options {path: node-name filter, cls: class to search for, rect: forced crop rect}
GROUP_A = [
    (1, "GlassPanel", "glass panel / chip: the dark glass plate with a coloured edge (here the dock along the bottom of the city map)", "city map", ["03_map"], {"path": "Dock"}),
    (2, "HudBar", "top HUD bar with heat / HQ / credits / crew", "every screen (shown on the city map)", ["03_map"], {}),
    (3, "TerminalChip", "navy terminal chip (a word and a caret on glass)", "", [], {}),
    (4, "SettingsIconChip", "settings icon chip", "", [], {}),
    (5, "KraftTag", "kraft price tag ($ price on a hanging tag)", "shop (mainframe); also the workshop", ["09_mainframe"], {"path": "PriceTag_0"}),
    (6, "BuyButton", "BUY button on a price tag", "", [], {}),
    (7, "HoldRing", "lime hold-to-confirm ring on the abandon dialog", "", [], {}),
    (8, "SegmentMark", "segment pictogram badge on a chip", "", [], {}),
    (9, "NudgeArrow", "pencil nudge arrow (aim left / right)", "", [], {}),
    (10, "TalentPickPanel", "level-up talent pick panel (pick a talent after a raid)", "HQ after a raid (staged here)", ["19_talent_pick"], {}),
    (11, "ShopC2Roll", "sticker roll backing paper (the deck's stickers in the shop book)", "shop, SLAP STACK book open", ["09b_shop_book"], {}),
    (12, "ShopC2Strip", "action strip: UPGRADE / REMOVE / TRANSFORM for the selected sticker", "shop, a sticker selected", ["09c_shop_strip"], {}),
]
GROUP_B = [
    (1, "HandPage", "notebook hand page (the page the hand stickers sit on)", "", [], {}),
    (2, "StickerSheet", "sticker sheet page (the Slap Stack: every sticker in the deck)", "reward book, Slap Stack tab opened", ["08b_stack_sheet"], {}),
    (3, "DeckPocket", "kraft deck pocket", "", [], {}),
    (4, "ClosedNotebook", "closed composition notebook (SLAP STACK on the shop counter)", "shop (mainframe)", ["09_mainframe"], {"path": "SlapStackNotebook"}),
    (5, "ClosedNotebook", "notebook cover (the sticker-bombed face; here the ARCHIVE book at the bottom of the HQ)", "HQ", ["15_hq_disk_map"], {"path": "Door_ARCHIVE"}),
    (6, "NbTabDock", "ROSTER / ARCHIVE tab dock at the top right", "every screen (shown on the city map)", ["03_map"], {"rect": (1050, 0, 220, 56)}),
    (7, "DogEarTab", "folded dog-ear tab (Slap Stack)", "reward book", ["08_reward"], {}),
]
NOT_USED = {
    "TerminalChip": "Only its font constants are read (nudge_lock_pencil); no screen builds the chip.",
    "SettingsIconChip": "Only its size is read by LegendChip, which nothing builds.",
    "BuyButton": "Only the legacy shelf (shop_item, zine_card, slice_stock_wheel) builds it; no live screen does.",
    "HoldRing": "Only the old abandon dialogs (ExitDialogs, used by a test) build it; the game uses a plain confirm.",
    "SegmentMark": "Nothing builds it.",
    "NudgeArrow": "Only the old Takeover fight view (b_fight_view) builds it; the shipped four-wedge fight does not show it.",
    "HandPage": "Only the old Takeover fight view (b_fight_view) and the kit demo build it; the shipped four-wedge fight does not.",
    "DeckPocket": "The reward page builds it but hides it at once (it is only the landing anchor for a pick's flight); never seen.",
}


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    for name in ("arialbd.ttf" if bold else "arial.ttf", "segoeui.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


def wrap(draw: ImageDraw.ImageDraw, text: str, fnt: ImageFont.FreeTypeFont, width: int) -> list[str]:
    lines: list[str] = []
    cur = ""
    for w in text.split():
        t = (cur + " " + w).strip()
        if draw.textlength(t, font=fnt) <= width:
            cur = t
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


def pick(report: dict, cls: str, shots: list[str], opts: dict) -> tuple[str, dict] | None:
    """The first preferred shot with the class; of several instances the largest area that is not the whole screen."""
    for s in shots:
        rec = report.get(s)
        if rec is None:
            continue
        cands = [f for f in rec["found"] if f["cls"] == cls and opts.get("path", "") in f["path"]]
        if cands and "rect" in opts:
            x, y, w, h = opts["rect"]
            cands = [dict(cands[0], x=x, y=y, w=w, h=h)]
        if cands:
            cands.sort(key=lambda f: -(f["w"] * f["h"]))
            return s, cands[0]
    return None


def tile(num: int, cls: str, name: str, screen: str, shots: list[str], opts: dict, cap: Path, report: dict) -> Image.Image:
    img = Image.new("RGB", (TILE_W, TILE_H), TILE_BG)
    d = ImageDraw.Draw(img)
    hit = pick(report, cls, shots, opts) if shots else None
    d.text((PAD, 8), str(num), font=font(34, True), fill=BOX)
    nx = PAD + 52
    lines = wrap(d, name, font(17, True), TILE_W - nx - PAD)
    for i, ln in enumerate(lines[:2]):
        d.text((nx, 8 + i * 20), ln, font=font(17, True), fill=INK)
    if hit is None:
        d.text((nx, 8 + 2 * 20 if len(lines) > 1 else 30), "screen: none", font=font(14), fill=DIM)
        d.text((PAD, HEAD_H + 40), "NOT USED IN THE GAME", font=font(30, True), fill=BOX)
        why = NOT_USED.get(cls, "Not reachable in a normal run (not found on any captured screen).")
        for i, ln in enumerate(wrap(d, why, font(16), TILE_W - 2 * PAD)):
            d.text((PAD, HEAD_H + 90 + i * 22), ln, font=font(16), fill=DIM)
        d.text((PAD, TILE_H - 26), "class " + cls, font=font(12), fill=DIM)
        return img
    shot, f = hit
    full = Image.open(cap / (shot + ".png")).convert("RGB")
    d.text((nx, 8 + 2 * 20 if len(lines) > 1 else 30), "on: " + screen + "   (shot " + shot + ")", font=font(14), fill=DIM)
    x0, y0, x1, y1 = f["x"], f["y"], f["x"] + f["w"], f["y"] + f["h"]
    m = 14
    cx0, cy0 = max(0, int(x0 - m)), max(0, int(y0 - m))
    cx1, cy1 = min(full.width, int(x1 + m)), min(full.height, int(y1 + m))
    x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, full.width), min(y1, full.height)
    crop = full.crop((cx0, cy0, cx1, cy1))
    k = min(CROP_MAX[0] / crop.width, CROP_MAX[1] / crop.height, 4.0)
    if k >= 1.0:
        crop = crop.resize((int(crop.width * k), int(crop.height * k)), Image.LANCZOS)
    else:
        crop = crop.resize((int(crop.width * k), int(crop.height * k)), Image.LANCZOS)
    img.paste(crop, (PAD, HEAD_H + 6))
    ImageDraw.Draw(img).rectangle((PAD - 1, HEAD_H + 5, PAD + crop.width, HEAD_H + 6 + crop.height), outline=DIM)
    # thumbnail with the piece boxed
    th = full.resize((THUMB_W, int(THUMB_W * full.height / full.width)), Image.LANCZOS)
    td = ImageDraw.Draw(th)
    s = THUMB_W / full.width
    td.rectangle((x0 * s, y0 * s, x1 * s, y1 * s), outline=BOX, width=2)
    tx, ty = TILE_W - THUMB_W - PAD, TILE_H - th.height - PAD
    img.paste(th, (tx, ty))
    d.text((PAD, TILE_H - 22), "crop %dx%d px (scaled x%.1f)   class %s" % (f["w"], f["h"], k, cls), font=font(12), fill=DIM)
    return img


def sheet(items: list, cap: Path, report: dict, out: Path, title: str) -> None:
    rows = (len(items) + COLS - 1) // COLS
    w = COLS * TILE_W + (COLS + 1) * 10
    h = 60 + rows * (TILE_H + 10) + 10
    img = Image.new("RGB", (w, h), BG)
    ImageDraw.Draw(img).text((14, 14), title, font=font(26, True), fill=INK)
    for i, (num, cls, name, screen, shots, opts) in enumerate(items):
        t = tile(num, cls, name, screen, shots, opts, cap, report)
        img.paste(t, (10 + (i % COLS) * (TILE_W + 10), 60 + (i // COLS) * (TILE_H + 10)))
    img.save(out)
    print("wrote", out, img.size)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--cap", required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    cap, out = Path(a.cap), Path(a.out)
    report = json.loads((cap / "plates.json").read_text())["shots"]
    sheet(GROUP_A, cap, report, out / "plates_sheet.png", "Plates / panels / chips / tags (each in its real screen)")
    sheet(GROUP_B, cap, report, out / "plates_sheet_notebook.png", "Notebook pieces (each in its real screen)")
    # a plain index of what was found where, for the report
    for cls in sorted({e[1] for e in GROUP_A + GROUP_B}):
        where = [s for s, r in report.items() if any(f["cls"] == cls for f in r["found"])]
        print(cls, "->", ",".join(where) if where else "NOT FOUND")


if __name__ == "__main__":
    main()
