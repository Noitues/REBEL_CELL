"""FX5-3 capture (ART-FX1, designer notes #126-#128): films fx5_turn_lab (notebook_open's page turns LEFT and RIGHT on the
real ARCHIVE and ROSTER spreads) in one windowed run under the slot-3 lock, then per clip the review WebP + poster PNG
(review_webp.emit, 640 px) under <review>/notebook_open/ and the round's lines in <review>/r1_3.json (index.json's fields
plus note_ids and change).

    python tools/art_pipeline/fx_lab/families/fx5_turn_capture.py [--out D:/rc_tmp/critic/fx/fx5_3] [--skip-run]
"""
import argparse
import json
import os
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
FPS = 60
INK = (17, 17, 17)
PAPER = (242, 238, 228)
FAMILY = "notebook_open"
# clip -> (event id it answers, ms, one line, change)
CLIPS = {
    "page_turn_left": ("page_turn", 290, "ARCHIVE spread, next pages: the RIGHT page lifts by its bottom corner, bends, "
                       "travels over the spine and lands left; its back is the new left page, the new right page under it",
                       "new bending turn LEFT on the splayed spread (was the cover flip replayed)"),
    "page_turn_right": ("page_turn", 290, "ARCHIVE spread, previous pages: the LEFT page lifts, bends, travels right and "
                        "lands (the left turn mirrored)", "new bending turn RIGHT (mirrored)"),
    "archive_tab": ("archive_tab", 270, "ARCHIVE kind tab: a tab further on turns LEFT, a tab back turns RIGHT, the same "
                    "bending turn", "uses the page turns (was a shorter cover flip)"),
    "sheet_back": ("sheet_back", 270, "ROSTER: opening an operative's file turns LEFT (page_turn), back to the crew "
                   "page turns RIGHT (sheet_back)", "uses the RIGHT page turn; tier whisper -> beat so the turn has "
                   "time to read (was a 140 ms cover close)"),
}


def take_lock() -> bool:
    t0 = time.time()
    while time.time() - t0 < LOCK_WAIT_S:
        try:
            fd = os.open(str(LOCK), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            os.write(fd, ("fx5-3 capture pid %d since %s\n" % (os.getpid(), time.ctime())).encode())
            os.close(fd)
            return True
        except FileExistsError:
            print("fx5_turn_capture: slot-3 lock held; waiting", flush=True)
            time.sleep(10)
    return False


def drop_lock() -> None:
    try:
        if LOCK.read_text(errors="replace").startswith("fx5-3 capture pid %d " % os.getpid()):
            LOCK.unlink()
    except FileNotFoundError:
        pass


def run_lab(raw: Path, log: Path) -> int:
    cmd = [sys.executable, str(ROOT / "tools/run_windowed.py"), "--log", str(log), "--timeout", "900",
           "--", "--resolution", "1280x720", "--fixed-fps", str(FPS), "res://tools/art_pipeline/fx_lab/families/fx5_turn_lab.tscn",
           "--", "--out=%s" % raw.as_posix()]
    if not take_lock():
        print("fx5_turn_capture: lock timeout")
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


def label(img: Image.Image, text: str, px: int = 14) -> Image.Image:
    out = Image.new("RGB", (img.width, img.height + px + 10), PAPER)
    out.paste(img, (0, px + 10))
    ImageDraw.Draw(out).text((8, 4), text, fill=INK, font=font(px))
    return out


def segments(d: Path) -> list:
    out = []
    p = d / "segments.txt"
    for ln in (p.read_text().splitlines() if p.exists() else []):
        if "\t" in ln:
            a, b = ln.split("\t", 1)
            out.append((int(a), b))
    return out


def build(raw: Path, clip: str) -> tuple:
    d = raw / clip
    fr = sorted(d.glob("f_*.jpg"))
    if not fr:
        print("fx5_turn_capture: no frames", clip)
        return ("", "")
    segs = segments(d)
    frames = []
    for i, f in enumerate(fr):
        im = Image.open(f).convert("RGB")
        im = im.resize((640, 360), Image.LANCZOS)
        seg = ""
        for a, b in segs:
            if i >= a:
                seg = b
        frames.append(label(im, "%s %s  %s" % (FAMILY, clip, seg)))
    return review_webp.emit(frames, FAMILY, clip, FPS)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="D:/rc_tmp/critic/fx/fx5_3")
    ap.add_argument("--review", default="D:/rc_tmp/critic/fx/review")
    ap.add_argument("--skip-run", action="store_true")
    args = ap.parse_args()
    out, review = Path(args.out), Path(args.review)
    raw = out / "raw"
    raw.mkdir(parents=True, exist_ok=True)
    if not args.skip_run and run_lab(raw, out / "fx5_turn_lab.log") != 0:
        return 1
    rows = []
    for clip, (ev, ms, line, change) in CLIPS.items():
        webp, png = build(raw, clip)
        if not webp:
            return 1
        rows.append({"family": FAMILY, "event": clip, "area": "campaign", "tier": "fx_beat", "ms": ms, "real_or_lab": "real",
                     "one_line": line, "webp": webp, "png": png, "note_ids": [126] if ev == "page_turn" else
                     ([127] if ev == "archive_tab" else [128]), "change": change, "answers_event": ev})
    # the page turns replace the old one-way clip of each event
    for ev in ("page_turn",):
        rows.append({"family": FAMILY, "event": ev, "removed": True, "note_ids": [126],
                     "change": "replaced by page_turn_left / page_turn_right (one event, ctx dir -1 / +1)"})
    (review / "r1_3.json").write_text(json.dumps(rows, indent=1), encoding="utf-8")
    print("fx5_turn_capture: %d lines -> %s" % (len(rows), review / "r1_3.json"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
