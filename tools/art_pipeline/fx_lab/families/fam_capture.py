"""FX3-B capture (ART-FX3): films the batch-B family lab (fam_lab.tscn: every event of the four families, the winning
option, on the real fight) in one windowed run under the slot-3 lock, then builds one GIF per event
(<out>/<family>/<event>.gif, real speed, <= 3 s: 30 fps, the frames of the lab's fixed clock), a contact strip per
family (<family>_strip.png) and the manifest <out>/manifest_b.tsv (family, event, tier, ms, gif path, real | lab,
one-line description).

    python tools/art_pipeline/fx_lab/families/fam_capture.py [--families pen_draw_on,code_bits] [--skip-run] [--out DIR]
"""
import argparse
import os
import re
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import review_webp  # noqa: E402

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[4]
LOCK = Path("D:/rc_tmp/critic/godot_slot3.lock")
LOCK_WAIT_S = 1800
FPS = 30
PAD_PRE = 4
MAX_GIF_S = 3.0
TILE = 420
STRIP_TILE = 240
INK = (17, 17, 17)
PAPER = (242, 238, 228)
WHEEL = (370, 10, 910, 550)
# (family, event): "real" when the event is shown on the piece it belongs to (the fight wheel, hand, hub, SEND IT), "lab"
# when the fight's wheel stands in for a raid / campaign / notebook piece; and what it is
EVENTS = {
    "pen_draw_on": [
        ("route", "real", "FX5: a grease-pen route on the wheel runs radially, hub side to rim along the spoke, arrowhead at the rim"),
        ("threat_route", "lab", "the corp's threat route: six wax dashes in pink, held"),
        ("ring", "real", "FX5: an oval ring round a wedge that holds most of it draws on and overshoots its start"),
        ("retaken", "real", "FX5: RETAKEN is a green grease-pen oval round the wedge we took back (no sticker)"),
        ("outline", "real", "an outline round the acting wedge draws on, holds (forecast_acting_outline)"),
        ("x_mark", "lab", "pink pen X on a target: two strokes, borrowed from the felt marker"),
        ("strike", "lab", "grey strike through a number (stop banner fell, dead route)"),
        ("chain_link", "lab", "pen line between two chained wedges (chain_callout)"),
        ("reach_hatch", "lab", "reach hatch fills a circle in six strokes (hover_placed_reach)"),
        ("legal_cells", "lab", "pencil outlines round the legal cells, one after another"),
        ("frame_select", "lab", "FX5: the lime frame draws on round the selected card (a hand card stands in for the crew card on the map)"),
        ("ink_over_pencil", "lab", "ink line draws over a pencil line on paper (reward_ink_final)"),
    ],
    "code_bits": [
        ("card_play", "real", "the real sticker slaps ON the target wedge, then dissolves into small 0/1 glyphs in the owner's colour that sink into it"),
        ("gain_ram", "real", "small owner-colour 0/1 glyphs sink into the RAM hub (no boxes, no circle)"),
        ("take_us", "real", "rising water: owner-colour bits are the water line rising from the hub until the wedge is filled"),
        ("reward_bits", "lab", "reward sticker turns to owner-colour glyphs that sink toward the hand (stand-in: fight wheel for the reward screen)"),
        ("room_bits", "lab", "a room sticker dissolves into owner-colour glyphs that drift up (stand-in: fight wheel)"),
        ("credits_flight", "real", "owner-colour glyphs stream to the HUD CREDITS tag"),
        ("dissolve", "real", "the public dissolve FX5-1 calls for SEND IT: a sticker on the wheel core breaks into glyphs that sink in"),
    ],
    "number_pop": [
        ("credits_count", "real", "map HUD: a +12 sticker drops onto CREDITS with a hard stop and dissolves into bits"),
        ("charge_tick", "real", "a countdown ticks on its wedge's number, hot pink at 1 left (Whisper)"),
        ("hud_tag", "real", "map HUD: a +1 sticker on CREW dissolves into bits"),
        ("heat_rail", "real", "map HUD: a +1 sticker on the HEAT gauge dissolves into bits"),
        ("raid_hit", "lab", "a raid hit's number (paused with the raid work; stand-in: fight wheel)"),
        ("counter", "real", "the hub's counter stamps over and throws 0/1 bits, not ink specks"),
    ],
    "press_in": [
        ("send_it", "real", "FX5: SEND IT peels from its top-right corner, flies to the wheel core, slaps with a hard stop, dissolves into code bits"),
        ("deploy", "lab", "FX5: a control presses: speed and a hard stop, nothing thrown (a hand card stands in for DEPLOY)"),
        ("verb", "lab", "FX5: a verb sticker presses: speed and a hard stop, no paper reaction (a hand card stands in)"),
        ("chip", "real", "FX5: a chip presses like a verb: speed and a hard stop"),
        ("continue", "lab", "FX5: a continue chip presses: speed and a hard stop (a hand card stands in)"),
        ("menu_chip", "lab", "FX5: a menu chip presses: speed and a hard stop (a hand card stands in)"),
    ],
}
BOXES = {
    ("code_bits", "card_play"): (240, 0, 1040, 720),
    ("pen_draw_on", "frame_select"): (240, 100, 1040, 720),
    ("code_bits", "reward_bits"): (370, 10, 910, 720),
    ("number_pop", "credits_count"): (240, 0, 880, 260),
    ("number_pop", "hud_tag"): (360, 0, 1000, 260),
    ("number_pop", "heat_rail"): (0, 0, 640, 260),
    ("code_bits", "credits_flight"): (240, 0, 1040, 560),
}
MANIFEST = "manifest_b.tsv"


def take_lock() -> bool:
    t0 = time.time()
    while time.time() - t0 < LOCK_WAIT_S:
        try:
            fd = os.open(str(LOCK), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            os.write(fd, ("fx3b capture pid %d since %s\n" % (os.getpid(), time.ctime())).encode())
            os.close(fd)
            return True
        except FileExistsError:
            print("fam_capture: slot-3 lock held; waiting", flush=True)
            time.sleep(15)
    return False


def drop_lock() -> None:
    try:
        if LOCK.read_text(errors="replace").startswith("fx3b capture pid %d " % os.getpid()):
            LOCK.unlink()
    except FileNotFoundError:
        pass


def run_lab(raw: Path, families: list, log: Path) -> int:
    cmd = [sys.executable, str(ROOT / "tools/run_windowed.py"), "--log", str(log), "--timeout", "1500", "--",
           "--resolution", "1280x720", "--fixed-fps", str(FPS), "res://tools/art_pipeline/fx_lab/families/fam_lab.tscn", "--",
           "--out=%s" % raw.as_posix(), "--families=%s" % ",".join(families)]
    if not take_lock():
        print("fam_capture: lock timeout")
        return 2
    try:
        return subprocess.run(cmd, cwd=str(ROOT)).returncode
    finally:
        drop_lock()


def font(px: int):
    for f in ["C:/Windows/Fonts/consolab.ttf", "C:/Windows/Fonts/arialbd.ttf"]:
        if Path(f).exists():
            return ImageFont.truetype(f, px)
    return ImageFont.load_default()


def boxes_from_log(log: Path) -> dict:
    out = {}
    if log.exists():
        for m in re.finditer(r"FAM_LAB box (\w+) (\w+) (-?\d+) (-?\d+) (-?\d+) (-?\d+)", log.read_text(errors="replace")):
            out[(m.group(1), m.group(2))] = tuple(int(m.group(i)) for i in range(3, 7))
    return out


def info_from_log(log: Path) -> dict:
    out = {}
    if log.exists():
        for m in re.finditer(r"FAM_LAB (\w+) (\w) (\w+) frames=(\d+) end=([\d.]+) tier=(\w+) ms=(\d+)", log.read_text(errors="replace")):
            out[(m.group(1), m.group(3))] = {"end": float(m.group(5)), "tier": m.group(6), "ms": int(m.group(7))}
    return out


def fit(im: Image.Image, side: int) -> Image.Image:
    s = side / max(im.width, im.height)
    im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))))
    canvas = Image.new("RGB", (side, side), (0, 0, 0))
    canvas.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    return canvas


def build(raw: Path, out: Path, fam: str, boxes: dict, info: dict, rows: list) -> None:
    fdir = out / fam
    fdir.mkdir(parents=True, exist_ok=True)
    strip_tiles = []
    for ev, kind, desc in EVENTS[fam]:
        frames = sorted((raw / fam / "A" / ev).glob("f_*.jpg"))
        if not frames:
            print("fam_capture: missing", fam, ev)
            continue
        box = boxes.get((fam, ev), BOXES.get((fam, ev), WHEEL))
        clip = []
        for f in frames:
            tile = fit(Image.open(f).convert("RGB").crop(box), TILE)
            row = Image.new("RGB", (TILE, TILE + 24), PAPER)
            row.paste(tile, (0, 24))
            ImageDraw.Draw(row).text((6, 3), "%s  %s" % (fam, ev), fill=INK, font=font(15))
            clip.append(row)
        clip = clip[: int(MAX_GIF_S * FPS)]
        gif = fdir / ("%s.gif" % ev)
        clip[0].save(gif, save_all=True, append_images=clip[1:], duration=int(1000 / FPS), loop=0)
        review_webp.emit(clip, fam, ev, FPS)  # FX4: the review WebP + poster PNG
        meta = info.get((fam, ev), {"tier": "?", "ms": 0, "end": 0.0})
        rows.append("\t".join([fam, ev, meta["tier"], str(meta["ms"]), gif.as_posix(), kind, desc]))
        end = meta["end"] if meta["end"] > 0 else (len(frames) - PAD_PRE * 2) / FPS
        last = min(len(frames) - 1, PAD_PRE + int(end * FPS) + 3)
        picks = [PAD_PRE + round(k * (last - PAD_PRE) / 3) for k in range(4)]
        for fi in picks:
            strip_tiles.append((ev, round((fi - PAD_PRE) * 1000 / FPS), fit(Image.open(frames[fi]).convert("RGB").crop(box), STRIP_TILE)))
        print("fam_capture:", gif, meta["tier"], meta["ms"], "ms", kind)
    if not strip_tiles:
        return
    cols = 4
    nrows = (len(strip_tiles) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * (STRIP_TILE + 4) + 4, nrows * (STRIP_TILE + 24) + 30), PAPER)
    d = ImageDraw.Draw(sheet)
    d.text((6, 4), "FX3-B %s: every event, final option (4 frames each, from the trigger to the held end)" % fam, fill=INK, font=font(15))
    for k, (ev, ms, im) in enumerate(strip_tiles):
        x = 4 + (k % cols) * (STRIP_TILE + 4)
        y = 28 + (k // cols) * (STRIP_TILE + 24)
        sheet.paste(im, (x, y))
        d.text((x + 2, y + STRIP_TILE + 3), "%s +%d ms" % (ev, ms), fill=INK, font=font(12))
    sheet.save(fdir / ("%s_strip.png" % fam))


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="D:/rc_tmp/critic/fx/fx3")
    ap.add_argument("--families", default=",".join(EVENTS))
    ap.add_argument("--skip-run", action="store_true")
    args = ap.parse_args()
    out = Path(args.out)
    raw = out / "raw_b"
    log = out / "logs" / "fam_lab_b.log"
    log.parent.mkdir(parents=True, exist_ok=True)
    fams = [f for f in args.families.split(",") if f]
    if not args.skip_run:
        rc = run_lab(raw, fams, log)
        if rc != 0:
            print("fam_capture: lab exit", rc)
            return rc
    boxes = boxes_from_log(log)
    info = info_from_log(log)
    rows: list = []
    for fam in fams:
        build(raw, out, fam, boxes, info, rows)
    (out / MANIFEST).write_text("\n".join(rows) + "\n", encoding="utf-8")
    print("fam_capture: manifest", out / MANIFEST, len(rows), "events")
    return 0


if __name__ == "__main__":
    sys.exit(main())
