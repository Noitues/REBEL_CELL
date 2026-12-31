"""FX2-D / FX3-D capture (ART-FX1): films world_fx_lab (every event of the world-space families, final option, on the
real 3D raid city) in one windowed run under the slot-3 lock, then per event builds <out>/<family>/<event>.gif (real
speed, <= 3 s, cropped round the event) and a contact strip, and writes <out>/manifest_d.tsv: family, event, tier, ms,
gif path, real / lab, a one-line description (the event row's note).

    python tools/art_pipeline/fx_lab/families/world_fx_capture.py --out D:/rc_tmp/critic/fx/fx3 [--family all] [--skip-run]

With the FX3-D seam patch applied for the run, the lab adds seam/playback.gif (the round's playback through the
view's seam: cues and the kill hit-stop).
"""
import argparse
import json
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
CONFIGS = ROOT / "content/config/fx/families"
RES = (1280, 720)
FPS = 30
MAX_CLIP_S = 3.0
STRIP_FRAMES = 8
STRIP_STEP = 2
CROP_MIN = (448, 252)
CROP_MARGIN = 120
INK = (17, 17, 17)
PAPER = (242, 238, 228)


def take_lock() -> bool:
    t0 = time.time()
    while time.time() - t0 < LOCK_WAIT_S:
        try:
            fd = os.open(str(LOCK), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            os.write(fd, ("fx3-d capture pid %d since %s\n" % (os.getpid(), time.ctime())).encode())
            os.close(fd)
            return True
        except FileExistsError:
            print("world_fx_capture: slot-3 lock held; waiting", flush=True)
            time.sleep(15)
    return False


def drop_lock() -> None:
    try:
        if LOCK.read_text(errors="replace").startswith("fx3-d capture pid %d " % os.getpid()):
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


def notes() -> dict:
    """{(family, event): note} from the family configs' event rows."""
    out = {}
    for p in CONFIGS.glob("*.tres"):
        fam = p.stem
        for block in p.read_text(encoding="utf-8").split("[sub_resource")[1:]:
            ev = re.search(r'^event = &"([^"]+)"', block, re.M)
            nt = re.search(r'^note = "([^"]*)"', block, re.M)
            if ev:
                out[(fam, ev.group(1))] = nt.group(1) if nt else ""
    return out


def font(px: int) -> ImageFont.ImageFont:
    for f in ["C:/Windows/Fonts/consolab.ttf", "C:/Windows/Fonts/arialbd.ttf"]:
        if Path(f).exists():
            return ImageFont.truetype(f, px)
    return ImageFont.load_default()


def crop_box(pts: list) -> tuple:
    if not pts:
        return (0, 0, RES[0], RES[1])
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


def build(src: Path, out: Path, note: str) -> list | None:
    fr = sorted(src.glob("f_*.jpg"))
    meta_p = src / "meta.json"
    if not fr or not meta_p.exists():
        print("world_fx_capture: missing", src)
        return None
    meta = json.loads(meta_p.read_text())
    fam, ev = meta["family"], meta["event"]
    dest = out / fam
    dest.mkdir(parents=True, exist_ok=True)
    box = crop_box(meta["pts"])
    n = min(len(fr), int(MAX_CLIP_S * FPS))
    clip = [Image.open(f).convert("RGB").crop(box) for f in fr[:n]]
    scale = 640 / clip[0].width
    clip = [im.resize((640, int(im.height * scale)), Image.LANCZOS) for im in clip]
    gif = dest / ("%s.gif" % ev)
    clip[0].save(gif, save_all=True, append_images=clip[1:], duration=int(1000 / FPS), loop=0)
    review_webp.emit(clip, fam, ev, FPS)  # FX4: the review WebP + poster PNG
    e0 = max(0, int(meta["events"][0]) - 1)
    picks = [min(len(clip) - 1, e0 + i * STRIP_STEP) for i in range(STRIP_FRAMES)]
    th = [clip[i].resize((240, int(clip[i].height * 240 / clip[i].width)), Image.LANCZOS) for i in picks]
    strip = Image.new("RGB", (sum(t.width for t in th) + 4 * (len(th) - 1), th[0].height + 26), PAPER)
    ImageDraw.Draw(strip).text((6, 4), "%s / %s  %s %d ms  (%s)" % (fam, ev, meta["tier"], meta["ms"], meta["kind"]), fill=INK, font=font(16))
    x = 0
    for i, t in zip(picks, th):
        strip.paste(t, (x, 26))
        ImageDraw.Draw(strip).text((x + 4, 28), "+%d ms" % int((i - e0) * 1000 / FPS), fill=(255, 255, 255), font=font(13))
        x += t.width + 4
    strip.save(dest / ("%s_strip.png" % ev))
    return [fam, ev, meta["tier"], str(meta["ms"]), gif.as_posix(), meta["kind"], note]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="D:/rc_tmp/critic/fx/fx3")
    ap.add_argument("--family", default="all")
    ap.add_argument("--raw", default="D:/rc_tmp/fx3_d/raw")
    ap.add_argument("--skip-run", action="store_true")
    a = ap.parse_args()
    raw, out = Path(a.raw), Path(a.out)
    raw.mkdir(parents=True, exist_ok=True)
    out.mkdir(parents=True, exist_ok=True)
    if not a.skip_run:
        rc = run_lab(raw, a.family, raw.parent / "world_fx_lab.log")
        if rc != 0:
            print("world_fx_capture: lab exit", rc)
    nts = notes()
    rows = []
    for src in sorted(raw.iterdir()):
        if not src.is_dir() or "__" not in src.name:
            continue
        fam, ev = src.name.split("__", 1)
        note = nts.get((fam, ev), "the round's playback through the view's seam (cues, kill hit-stop)")
        r = build(src, out, note)
        if r:
            rows.append(r)
    man = out / "manifest_d.tsv"
    with man.open("w", encoding="utf-8") as f:
        f.write("family\tevent\ttier\tms\tgif\tpiece\tdescription\n")
        for r in rows:
            f.write("\t".join(r) + "\n")
    print("world_fx_capture: %d clips; %s" % (len(rows), man))
    return 0 if rows else 1


if __name__ == "__main__":
    sys.exit(main())
