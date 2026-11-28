"""FX2-D capture (ART-FX2): films world_fx_lab (the world-space families' options on the real 3D raid city) in one
windowed run under the slot-3 lock, then per family and option builds <family>_<X>.gif (real speed, <= 3 s, cropped
round the two events), <family>_<X>_strip.png (8 frames from the first event on) and <family>_compare.png (the three
strips stacked and labelled) in <out>/<family>/.

    python tools/art_pipeline/fx_lab/families/world_fx_capture.py --out D:/rc_tmp/critic/fx/fx2 [--family all] [--skip-run]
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
FAMILIES = ["place_snap", "world_spawn_tracer", "world_kill_burst"]
OPTIONS = ["A", "B", "C"]
TITLES = {
    "world_kill_burst": {"A": "A spark pop", "B": "B smoke and debris", "C": "C shockwave"},
    "world_spawn_tracer": {"A": "A drop-in", "B": "B holo column", "C": "C pen call-out"},
    "place_snap": {"A": "A drop and dust", "B": "B clamp light", "C": "C pen ring"},
}
EVENTS = {
    "world_kill_burst": "unit kill, then breach at core",
    "world_spawn_tracer": "enemy spawn, then snipe to the core",
    "place_snap": "dock weapon, then place operative",
}
RES = (1280, 720)
FPS = 30
MAX_CLIP_S = 3.0
STRIP_FRAMES = 8
STRIP_STEP = 4
CROP_MIN = (448, 252)
CROP_MARGIN = 90
INK = (17, 17, 17)
PAPER = (242, 238, 228)


def take_lock() -> bool:
    t0 = time.time()
    while time.time() - t0 < LOCK_WAIT_S:
        try:
            fd = os.open(str(LOCK), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            os.write(fd, ("fx2-d capture pid %d since %s\n" % (os.getpid(), time.ctime())).encode())
            os.close(fd)
            return True
        except FileExistsError:
            print("world_fx_capture: slot-3 lock held; waiting", flush=True)
            time.sleep(15)
    return False


def drop_lock() -> None:
    try:
        if LOCK.read_text(errors="replace").startswith("fx2-d capture pid %d " % os.getpid()):
            LOCK.unlink()
    except FileNotFoundError:
        pass


def run_lab(raw: Path, family: str, log: Path) -> int:
    cmd = [sys.executable, str(ROOT / "tools/run_windowed.py"), "--log", str(log), "--timeout", "900", "--",
           "--resolution", "%dx%d" % RES, "--fixed-fps", str(FPS), "res://tools/art_pipeline/fx_lab/families/world_fx_lab.tscn", "--",
           "--out=%s" % raw.as_posix(), "--family=%s" % family]
    if not take_lock():
        print("world_fx_capture: lock timeout")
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


def label(img: Image.Image, text: str, px: int = 18) -> Image.Image:
    out = Image.new("RGB", (img.width, img.height + px + 10), PAPER)
    out.paste(img, (0, px + 10))
    ImageDraw.Draw(out).text((8, 4), text, fill=INK, font=font(px))
    return out


def crop_box(pts: list) -> tuple:
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    x0, x1 = min(xs) - CROP_MARGIN, max(xs) + CROP_MARGIN
    y0, y1 = min(ys) - CROP_MARGIN, max(ys) + CROP_MARGIN
    w = max(x1 - x0, CROP_MIN[0], (y1 - y0) * 16 / 9)
    h = w * 9 / 16
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    w, h = min(w, RES[0]), min(h, RES[1])
    cx = min(max(cx, w / 2), RES[0] - w / 2)
    cy = min(max(cy, h / 2), RES[1] - h / 2)
    return (int(cx - w / 2), int(cy - h / 2), int(cx + w / 2), int(cy + h / 2))


def build(raw: Path, out: Path, fam: str) -> Path | None:
    dest = out / fam
    dest.mkdir(parents=True, exist_ok=True)
    strips = []
    for o in OPTIONS:
        src = raw / ("%s_%s" % (fam, o))
        fr = sorted(src.glob("f_*.jpg"))
        meta_p = src / "meta.json"
        if not fr or not meta_p.exists():
            print("world_fx_capture: missing", src)
            continue
        meta = json.loads(meta_p.read_text())
        box = crop_box(meta["pts"])
        n = min(len(fr), int(MAX_CLIP_S * FPS))
        clip = [Image.open(f).convert("RGB").crop(box) for f in fr[:n]]
        scale = 640 / clip[0].width
        clip = [im.resize((640, int(im.height * scale)), Image.LANCZOS) for im in clip]
        clip[0].save(dest / ("%s_%s.gif" % (fam, o)), save_all=True, append_images=clip[1:], duration=int(1000 / FPS), loop=0)
        # the strip: 8 frames from just before the first event, every STRIP_STEP frames (both events in it)
        e0 = max(0, int(meta["events"][0]) - 1)
        picks = [min(len(clip) - 1, e0 + i * STRIP_STEP) for i in range(STRIP_FRAMES)]
        th = [clip[i].resize((320, int(clip[i].height * 320 / clip[i].width)), Image.LANCZOS) for i in picks]
        strip = Image.new("RGB", (sum(t.width for t in th) + 4 * (len(th) - 1), th[0].height), PAPER)
        x = 0
        for i, t in zip(picks, th):
            strip.paste(t, (x, 0))
            ImageDraw.Draw(strip).text((x + 4, 2), "+%d ms" % int((i - e0) * 1000 / FPS), fill=(255, 255, 255), font=font(14))
            x += t.width + 4
        strip = label(strip, "%s  %s  (%s)" % (fam, TITLES[fam][o], EVENTS[fam]))
        strip.save(dest / ("%s_%s_strip.png" % (fam, o)))
        strips.append(strip)
    if not strips:
        return None
    sheet = Image.new("RGB", (max(s.width for s in strips), sum(s.height for s in strips) + 8 * (len(strips) - 1)), PAPER)
    y = 0
    for s in strips:
        sheet.paste(s, (0, y))
        y += s.height + 8
    p = dest / ("%s_compare.png" % fam)
    sheet.save(p)
    print("world_fx_capture:", p)
    return p


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="D:/rc_tmp/critic/fx/fx2")
    ap.add_argument("--family", default="all")
    ap.add_argument("--raw", default="D:/rc_tmp/fx2_d/raw")
    ap.add_argument("--skip-run", action="store_true")
    a = ap.parse_args()
    raw, out = Path(a.raw), Path(a.out)
    raw.mkdir(parents=True, exist_ok=True)
    if not a.skip_run:
        rc = run_lab(raw, a.family, raw.parent / "world_fx_lab.log")
        if rc != 0:
            print("world_fx_capture: lab exit", rc)
    fams = FAMILIES if a.family == "all" else [a.family]
    ok = [build(raw, out, f) for f in fams]
    return 0 if all(ok) else 1


if __name__ == "__main__":
    sys.exit(main())
