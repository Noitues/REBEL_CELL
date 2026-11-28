"""FX2-B capture (ART-FX2): films the batch-B family lab (fam_lab.tscn) on the real fight in one windowed run under
the slot-3 lock, then per family builds, for each option A / B / C: <family>_<V>.gif (both events back to back, real
speed, <= 3 s), <family>_<V>_strip.png (8 frames: 4 per event, from the trigger to the end), and <family>_compare.png
(the three strips stacked and labelled). Writes into <out>/<family>/ (default D:/rc_tmp/critic/fx/fx2).

    python tools/art_pipeline/fx_lab/families/fam_capture.py [--families pen_draw_on,code_bits] [--skip-run]
"""
import argparse
import math
import os
import re
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[4]
LOCK = Path("D:/rc_tmp/critic/godot_slot3.lock")
LOCK_WAIT_S = 1800
FPS = 30
PAD_PRE = 4
MAX_GIF_S = 3.0
TILE = 360
STRIP_TILE = 300
INK = (17, 17, 17)
PAPER = (242, 238, 228)
WHEEL = (370, 10, 910, 550)
EVENTS = {
    "pen_draw_on": ["route", "ring"],
    "code_bits": ["card_play", "gain_ram"],
    "number_pop": ["damage", "counter"],
    "press_in": ["send_it", "chip"],
}
BOXES = {
    ("code_bits", "card_play"): (240, 0, 1040, 720),
}
NAMES = {
    "pen_draw_on": {"a": "wax china-marker: one thick pass, arrive curve, crumbly taper, overshoot / arrowhead",
                    "b": "felt marker, lifted: even strokes with pen lifts, ink pools, X on the target",
                    "c": "ballpoint build-up: rough passes firm up into the line, hatch ticks"},
    "code_bits": {"a": "decompile and sink: grid -> 0/1 glyphs sink into the target, outline pulse",
                  "b": "scan to rows: scan bar turns the sticker into code rows that stream in with ghosts",
                  "c": "burst, hang, rush: glyphs spring out, hang flickering, rush in and stamp"},
    "number_pop": {"a": "ink stamp thunk: new number drops from big, specks, double impression",
                   "b": "grease-pen rewrite: strike-through, new number written above, change ringed",
                   "c": "flip counter: digits roll on a spring in a slot, change pops as a die-cut tag"},
    "press_in": {"a": "sticker slap: lift, slam squashed, spring back; slap flash + tape-snap ticks",
                 "b": "keycap travel: sinks straight, bottoms out hard, gap + click lines, spring up",
                 "c": "ink stamp: pushes in evenly, leaves a broken stamp frame that thunks on and fades"},
}


def take_lock() -> bool:
    t0 = time.time()
    while time.time() - t0 < LOCK_WAIT_S:
        try:
            fd = os.open(str(LOCK), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            os.write(fd, ("fx2b capture pid %d since %s\n" % (os.getpid(), time.ctime())).encode())
            os.close(fd)
            return True
        except FileExistsError:
            print("fam_capture: slot-3 lock held; waiting", flush=True)
            time.sleep(15)
    return False


def drop_lock() -> None:
    try:
        if LOCK.read_text(errors="replace").startswith("fx2b capture pid %d " % os.getpid()):
            LOCK.unlink()
    except FileNotFoundError:
        pass


def run_lab(raw: Path, families: list, log: Path) -> int:
    cmd = [sys.executable, str(ROOT / "tools/run_windowed.py"), "--log", str(log), "--timeout", "900", "--",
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


def ends_from_log(log: Path) -> dict:
    out = {}
    if log.exists():
        for m in re.finditer(r"FAM_LAB (\w+) (\w) (\w+) frames=(\d+) end=([\d.]+)", log.read_text(errors="replace")):
            out[(m.group(1), m.group(2), m.group(3))] = float(m.group(5))
    return out


def fit(im: Image.Image, side: int) -> Image.Image:
    s = side / max(im.width, im.height)
    im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))))
    canvas = Image.new("RGB", (side, side), (0, 0, 0))
    canvas.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    return canvas


def build(raw: Path, out: Path, fam: str, boxes: dict, ends: dict) -> Path:
    fdir = out / fam
    fdir.mkdir(parents=True, exist_ok=True)
    strips = []
    for v in ["a", "b", "c"]:
        clip = []
        strip_tiles = []
        for ev in EVENTS[fam]:
            frames = sorted((raw / fam / v / ev).glob("f_*.jpg"))
            if not frames:
                print("fam_capture: missing", fam, v, ev)
                continue
            box = boxes.get((fam, ev), BOXES.get((fam, ev), WHEEL))
            for f in frames:
                tile = fit(Image.open(f).convert("RGB").crop(box), TILE)
                row = Image.new("RGB", (TILE, TILE + 26), PAPER)
                row.paste(tile, (0, 26))
                ImageDraw.Draw(row).text((6, 4), "%s %s  %s" % (fam, v.upper(), ev), fill=INK, font=font(16))
                clip.append(row)
            end = ends.get((fam, v, ev), (len(frames) - PAD_PRE * 2) / FPS)
            last = min(len(frames) - 1, PAD_PRE + int(math.ceil(end * FPS)))
            picks = [PAD_PRE + round(k * (last - PAD_PRE) / 3) for k in range(4)]
            for fi in picks:
                strip_tiles.append((ev, round((fi - PAD_PRE) * 1000 / FPS), fit(Image.open(frames[fi]).convert("RGB").crop(box), STRIP_TILE)))
        if not clip:
            continue
        clip = clip[: int(MAX_GIF_S * FPS)]
        gif = fdir / ("%s_%s.gif" % (fam, v.upper()))
        clip[0].save(gif, save_all=True, append_images=clip[1:], duration=int(1000 / FPS), loop=0)
        sw = len(strip_tiles) * (STRIP_TILE + 4) + 4
        strip = Image.new("RGB", (sw, STRIP_TILE + 64), PAPER)
        d = ImageDraw.Draw(strip)
        d.text((6, 4), "%s  %s: %s" % (fam, v.upper(), NAMES[fam][v]), fill=INK, font=font(15))
        for k, (ev, ms, im) in enumerate(strip_tiles):
            x = 4 + k * (STRIP_TILE + 4)
            strip.paste(im, (x, 26))
            d.text((x + 2, 28 + STRIP_TILE), "%s +%d ms" % (ev, ms), fill=INK, font=font(13))
        sp = fdir / ("%s_%s_strip.png" % (fam, v.upper()))
        strip.save(sp)
        strips.append(sp)
        print("fam_capture:", gif, sp)
    ims = [Image.open(s) for s in strips]
    sheet = Image.new("RGB", (max(i.width for i in ims), sum(i.height for i in ims) + 40), PAPER)
    ImageDraw.Draw(sheet).text((8, 8), "FX2-B %s: options A / B / C (8 frames each: 4 per event, 30 fps, from the trigger)" % fam,
                               fill=INK, font=font(18))
    y = 40
    for i in ims:
        sheet.paste(i, (0, y))
        y += i.height
    cp = fdir / ("%s_compare.png" % fam)
    sheet.save(cp)
    print("fam_capture:", cp)
    return cp


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="D:/rc_tmp/critic/fx/fx2")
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
    ends = ends_from_log(log)
    for fam in fams:
        build(raw, out, fam, boxes, ends)
    return 0


if __name__ == "__main__":
    sys.exit(main())
