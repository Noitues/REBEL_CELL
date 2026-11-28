"""FX2-A capture (ART-FX2): films batch A's families (fx2a_lab.tscn, one windowed run under the slot-3 lock) and
builds, per family, into <out>/<family>/: <family>_<A|B|C>.gif (both events back to back, real speed, <= 3 s),
<family>_<A|B|C>_strip.png (8 frames per event, one row per event) and <family>_compare.png (the three strips
stacked, labelled).

    python tools/art_pipeline/fx_lab/families/fx2a_capture.py --out D:/rc_tmp/critic/fx/fx2 [--skip-run] [--families a,b]
"""
import argparse
import json
import os
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[4]
LOCK = Path("D:/rc_tmp/critic/godot_slot3.lock")
LOCK_WAIT_S = 1800
FAMILIES = ["sticker_slap", "stamp_thunk", "peel_away", "refuse"]
EVENTS = {"sticker_slap": ["block", "mark"], "stamp_thunk": ["taken", "turn"], "peel_away": ["discard", "expiry"],
          "refuse": ["card", "wedge"]}
OPTIONS = ["A", "B", "C"]
STRIP_FRAMES = 8
FPS = 30
PAD_PRE = 4
PAD_POST = 6
MAX_GIF_S = 3.0
TILE_H = 150
INK = (17, 17, 17)
PAPER = (242, 238, 228)


def take_lock() -> bool:
    t0 = time.time()
    while time.time() - t0 < LOCK_WAIT_S:
        try:
            fd = os.open(str(LOCK), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            os.write(fd, ("fx2a capture pid %d since %s\n" % (os.getpid(), time.ctime())).encode())
            os.close(fd)
            return True
        except FileExistsError:
            print("fx2a_capture: slot-3 lock held; waiting", flush=True)
            time.sleep(10)
    return False


def drop_lock() -> None:
    try:
        if LOCK.read_text(errors="replace").startswith("fx2a capture pid %d " % os.getpid()):
            LOCK.unlink()
    except FileNotFoundError:
        pass


def run_lab(out: Path, families: list[str]) -> int:
    logs = out / "logs"  # out: the work dir
    logs.mkdir(parents=True, exist_ok=True)
    cmd = [sys.executable, str(ROOT / "tools/run_windowed.py"), "--log", str(logs / "fx2a_lab.log"), "--timeout", "900",
           "--", "--resolution", "1280x720", "--fixed-fps", str(FPS), "res://tools/art_pipeline/fx_lab/families/fx2a_lab.tscn",
           "--", "--out=%s" % out.as_posix(), "--families=%s" % ",".join(families)]
    if not take_lock():
        print("fx2a_capture: lock timeout")
        return 2
    try:
        return subprocess.run(cmd, cwd=str(ROOT)).returncode
    finally:
        drop_lock()


def font(px: int) -> ImageFont.ImageFont:
    for f in ["C:/Windows/Fonts/consolab.ttf", "C:/Windows/Fonts/arialbd.ttf"]:
        if Path(f).exists():
            return ImageFont.truetype(f, px)
    return ImageFont.load_default()


def frames(raw: Path, fam: str, opt: str, ev: str) -> list[Path]:
    return sorted((raw / fam / opt / ev).glob("f_*.jpg"))


def tile(path: Path, box: list[int], h: int) -> Image.Image:
    im = Image.open(path).convert("RGB").crop(tuple(box))
    return im.resize((max(1, round(im.width * h / im.height)), h))


def build(work: Path, out: Path, fam: str, boxes: dict) -> Path | None:
    raw = work / "raw"
    dst = out / fam
    dst.mkdir(parents=True, exist_ok=True)
    strips = []
    for opt in OPTIONS:
        takes = {ev: frames(raw, fam, opt, ev) for ev in EVENTS[fam]}
        if not all(takes.values()):
            print("fx2a_capture: missing frames", fam, opt, [e for e, f in takes.items() if not f])
            return None
        # the GIF: each event's take at real speed, side by side would mix clocks: back to back instead, one size
        gh = 300
        clip = []
        for ev, fr in takes.items():
            for p in fr:
                im = tile(p, boxes["%s/%s" % (fam, ev)], gh)
                canvas = Image.new("RGB", (560, gh + 26), PAPER)
                canvas.paste(im, ((560 - im.width) // 2, 26))
                ImageDraw.Draw(canvas).text((8, 4), "%s %s   %s   (real speed)" % (fam, opt, ev), fill=INK, font=font(16))
                clip.append(canvas)
        clip = clip[: int(MAX_GIF_S * FPS)]
        clip[0].save(dst / ("%s_%s.gif" % (fam, opt)), save_all=True, append_images=clip[1:], duration=int(1000 / FPS), loop=0)
        # the strip: 8 frames from the trigger to the take's last drawn frame, one row per event
        rows = []
        for ev, fr in takes.items():
            span = list(range(PAD_PRE, len(fr) - PAD_POST + 1))
            picks = [span[round(k * (len(span) - 1) / (STRIP_FRAMES - 1))] for k in range(STRIP_FRAMES)]
            ims = [tile(fr[i], boxes["%s/%s" % (fam, ev)], TILE_H) for i in picks]
            row = Image.new("RGB", (110 + sum(i.width + 4 for i in ims), TILE_H + 18), PAPER)
            d = ImageDraw.Draw(row)
            d.text((6, TILE_H // 2 - 8), ev, fill=INK, font=font(15))
            x = 110
            for i, im in zip(picks, ims):
                row.paste(im, (x, 0))
                d.text((x + 2, TILE_H + 2), "+%d ms" % round((i - PAD_PRE) * 1000 / FPS), fill=INK, font=font(12))
                x += im.width + 4
            rows.append(row)
        w = max(r.width for r in rows)
        strip = Image.new("RGB", (w, sum(r.height for r in rows) + 30), PAPER)
        ImageDraw.Draw(strip).text((6, 6), "%s option %s   (frames at 30 fps from the trigger)" % (fam, opt), fill=INK, font=font(17))
        y = 30
        for r in rows:
            strip.paste(r, (0, y))
            y += r.height
        sp = dst / ("%s_%s_strip.png" % (fam, opt))
        strip.save(sp)
        strips.append(strip)
    w = max(s.width for s in strips)
    sheet = Image.new("RGB", (w, sum(s.height + 10 for s in strips) + 40), PAPER)
    ImageDraw.Draw(sheet).text((8, 8), "FX2-A %s: options A / B / C" % fam, fill=INK, font=font(20))
    y = 40
    for s in strips:
        sheet.paste(s, (0, y))
        y += s.height + 10
    cp = dst / ("%s_compare.png" % fam)
    sheet.save(cp)
    print("fx2a_capture:", cp)
    return cp


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="D:/rc_tmp/critic/fx/fx2")
    ap.add_argument("--skip-run", action="store_true")
    ap.add_argument("--families", default=",".join(FAMILIES))
    args = ap.parse_args()
    out = Path(args.out)
    fams = [f for f in args.families.split(",") if f]
    work = out / "_fx2a_work"  # the raw frames and logs (delete when the sheets are done)
    if not args.skip_run:
        rc = run_lab(work, fams)
        if rc != 0:
            print("fx2a_capture: lab exit", rc)
            return rc
    boxes = json.loads((work / "raw" / "boxes.json").read_text())
    ok = True
    for fam in fams:
        ok = build(work, out, fam, boxes) is not None and ok
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
