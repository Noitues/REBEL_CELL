"""FX2-E capture (ART-FX1 FX2): films fam_e_lab (the three batch E families, options A / B / C, on the real map) in one
windowed run under the slot-3 lock, then per family: <family>_<V>.gif (real speed, <= 3 s), <family>_<V>_strip.png
(8 frames from the trigger) and <family>_compare.png (the three strips stacked, labelled).

    python tools/art_pipeline/fx_lab/families/fam_e_capture.py --out D:/rc_tmp/critic/fx/fx2 [--skip-run] [--only <family>]
"""
import argparse
import os
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[4]
LOCK = Path("D:/rc_tmp/critic/godot_slot3.lock")
LOCK_WAIT_S = 1800
FAMILIES = ["panel_drop", "notebook_open", "moment_outcome"]
VARIANTS = ["A", "B", "C"]
FPS = 30
MAX_CLIP_S = 3.0
STRIP_FRAMES = 8
PAD_PRE = 4
GIF_SCALE = 0.5
STRIP_SCALE = 0.25
INK = (17, 17, 17)
PAPER = (242, 238, 228)
# per family: the crop on the 1280x720 frame, its zoom against the full frame's scale, and the strip's frame window
# (first, end): panel_drop the dialog's beat frame by frame, notebook_open the open, moment_outcome the HELD Moment
CROP = {"panel_drop": (240, 140, 1040, 720), "notebook_open": (0, 0, 1280, 720), "moment_outcome": (0, 0, 1280, 720)}
CROP_ZOOM = {"panel_drop": 1.6, "notebook_open": 1.0, "moment_outcome": 1.0}
WINDOW = {"panel_drop": (20, 28), "notebook_open": (3, 26), "moment_outcome": (3, 42)}
# what each strip samples: (first frame, last frame) of the clip's first beat; None = the whole clip
NOTES = {
    "panel_drop": "toast then abandon dialog",
    "notebook_open": "slide up, park, flip open, hold, close",
    "moment_outcome": "HELD (acid) then LOST (magenta)",
}


def take_lock() -> bool:
    t0 = time.time()
    while time.time() - t0 < LOCK_WAIT_S:
        try:
            fd = os.open(str(LOCK), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            os.write(fd, ("fx2-e capture pid %d since %s\n" % (os.getpid(), time.ctime())).encode())
            os.close(fd)
            return True
        except FileExistsError:
            print("fam_e_capture: slot-3 lock held; waiting", flush=True)
            time.sleep(10)
    return False


def drop_lock() -> None:
    try:
        if LOCK.read_text(errors="replace").startswith("fx2-e capture pid %d " % os.getpid()):
            LOCK.unlink()
    except FileNotFoundError:
        pass


def run_lab(raw: Path, logs: Path, only: str) -> int:
    cmd = [sys.executable, str(ROOT / "tools/run_windowed.py"), "--log", str(logs / "fam_e_lab.log"), "--timeout", "900",
           "--", "--resolution", "1280x720", "--fixed-fps", str(FPS), "res://tools/art_pipeline/fx_lab/families/fam_e_lab.tscn",
           "--", "--out=%s" % raw.as_posix()]
    if only:
        cmd.append("--only=%s" % only)
    if not take_lock():
        print("fam_e_capture: lock timeout")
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


def label(img: Image.Image, text: str, px: int = 16) -> Image.Image:
    out = Image.new("RGB", (img.width, img.height + px + 10), PAPER)
    out.paste(img, (0, px + 10))
    ImageDraw.Draw(out).text((8, 4), text, fill=INK, font=font(px))
    return out


def build(raw: Path, out: Path, fam: str) -> None:
    dest = out / fam
    dest.mkdir(parents=True, exist_ok=True)
    strips = []
    for v in VARIANTS:
        fr = sorted((raw / fam / v).glob("f_*.jpg"))
        if not fr:
            print("fam_e_capture: no frames", fam, v)
            continue
        n = min(len(fr), int(MAX_CLIP_S * FPS))
        clip = []
        for i in range(n):
            im = Image.open(fr[i]).convert("RGB").crop(CROP[fam])
            sc = GIF_SCALE * CROP_ZOOM[fam]
            im = im.resize((int(im.width * sc), int(im.height * sc)))
            clip.append(label(im, "%s %s   %s   +%d ms" % (fam, v, NOTES[fam], round((i - PAD_PRE) * 1000 / FPS))))
        gif = dest / ("%s_%s.gif" % (fam, v))
        clip[0].save(gif, save_all=True, append_images=clip[1:], duration=int(1000 / FPS), loop=0)
        a, b = WINDOW[fam]  # the frame before the trigger first: the state it starts from
        span = range(a, min(b, len(fr)))
        picks = [span[round(k * (len(span) - 1) / (STRIP_FRAMES - 1))] for k in range(STRIP_FRAMES)]
        box = CROP[fam]
        tw, th = int((box[2] - box[0]) * STRIP_SCALE * CROP_ZOOM[fam]), int((box[3] - box[1]) * STRIP_SCALE * CROP_ZOOM[fam])
        strip = Image.new("RGB", (STRIP_FRAMES * (tw + 4) + 4, th + 44), PAPER)
        d = ImageDraw.Draw(strip)
        d.text((6, 4), "%s %s  (%s; 30 fps from the trigger)" % (fam, v, NOTES[fam]), fill=INK, font=font(16))
        for k, fi in enumerate(picks):
            im = Image.open(fr[fi]).convert("RGB").crop(box).resize((tw, th))
            strip.paste(im, (4 + k * (tw + 4), 26))
            d.text((6 + k * (tw + 4), 26 + th + 2), "+%d ms" % round((fi - PAD_PRE) * 1000 / FPS), fill=INK, font=font(12))
        sp = dest / ("%s_%s_strip.png" % (fam, v))
        strip.save(sp)
        strips.append(sp)
        print("fam_e_capture:", gif, sp, "frames", len(fr))
    if strips:
        ims = [Image.open(s) for s in strips]
        sheet = Image.new("RGB", (max(i.width for i in ims), sum(i.height + 6 for i in ims) + 34), PAPER)
        ImageDraw.Draw(sheet).text((8, 8), "FX2-E %s: options A / B / C (one strip each)" % fam, fill=INK, font=font(18))
        y = 34
        for i in ims:
            sheet.paste(i, (0, y))
            y += i.height + 6
        sheet.save(dest / ("%s_compare.png" % fam))
        print("fam_e_capture:", dest / ("%s_compare.png" % fam))


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="D:/rc_tmp/critic/fx/fx2")
    ap.add_argument("--only", default="")
    ap.add_argument("--skip-run", action="store_true", help="only rebuild the sheets from <out>/raw_e")
    args = ap.parse_args()
    out = Path(args.out)
    raw = out / "raw_e"
    logs = out / "logs_e"
    raw.mkdir(parents=True, exist_ok=True)
    logs.mkdir(parents=True, exist_ok=True)
    if not args.skip_run and run_lab(raw, logs, args.only) != 0:
        return 1
    for fam in FAMILIES:
        if not args.only or args.only == fam:
            build(raw, out, fam)
    return 0


if __name__ == "__main__":
    sys.exit(main())
