"""FX1a / FX1b capture (ART-FX1): films the fx lab on the real fight, each windowed run under the slot-3 lock:
today (the tree as it is), fx1b (docs/handoff/art_fx1/FX1a_seams.patch applied in a throwaway state: the current kit)
and fx1a (the patch plus the FX1a kit files checked out from FX1A_REF, put back after). Then it builds per event a
side-by-side clip "today | FX1a | FX1b" (GIF, <= 4 s), a frame strip PNG (9 frames, one row per mode) and one index
sheet <tag>_index.png. The kit files must be committed before a run (the swap restores them from HEAD).

    python tools/art_pipeline/fx_lab/fx_capture.py --out D:/rc_tmp/critic/fx/fx1b [--skip-run] [--modes today,fx1a,fx1b]
"""
import argparse
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
PATCH = ROOT / "docs/handoff/art_fx1/FX1a_seams.patch"
LOCK = Path("D:/rc_tmp/critic/godot_slot3.lock")
LOCK_WAIT_S = 900
# the FX1a kit (the brief's base for FX1b) and the files that differ from it
FX1A_REF = "f8f0192b5"
KIT_PATHS = ["scripts/ui/kit/fx", "content/config/fx", "scripts/ui/fx/vfx_tier.gd"]
MODES = ["today", "fx1a", "fx1b"]
TITLES = {"today": "today", "fx1a": "FX1a", "fx1b": "FX1b"}
EVENTS = ["attack", "hit", "shield", "shatter", "shatter_ours", "card_play"]
# crop boxes on the 1280x720 frame: the wheel (BFightView CENTER 640,280, R_OUT 222, + margin), the card play (wheel + hand)
WHEEL = (370, 10, 910, 550)
CARD = (240, 0, 1040, 720)
STRIP_FRAMES = 9
FPS = 30
MAX_CLIP_S = 4.0
PAD_PRE = 4
INK = (17, 17, 17)
PAPER = (242, 238, 228)


def take_lock() -> bool:
    t0 = time.time()
    while time.time() - t0 < LOCK_WAIT_S:
        try:
            fd = os.open(str(LOCK), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            os.write(fd, ("fx capture pid %d since %s\n" % (os.getpid(), time.ctime())).encode())
            os.close(fd)
            return True
        except FileExistsError:
            print("fx_capture: slot-3 lock held; waiting", flush=True)
            time.sleep(10)
    return False


def drop_lock() -> None:
    try:
        if LOCK.read_text(errors="replace").startswith("fx capture pid %d " % os.getpid()):
            LOCK.unlink()
    except FileNotFoundError:
        pass


def git(*args: str) -> int:
    return subprocess.run(["git", *args], cwd=str(ROOT)).returncode


def patch_applied() -> bool:
    return subprocess.run(["git", "apply", "--check", "-R", str(PATCH)], cwd=str(ROOT), capture_output=True).returncode == 0


def kit_clean() -> bool:
    return subprocess.run(["git", "diff", "--quiet", "HEAD", "--", *KIT_PATHS], cwd=str(ROOT)).returncode == 0


def run_lab(raw: Path, mode: str, logs: Path) -> int:
    cmd = [sys.executable, str(ROOT / "tools/run_windowed.py"), "--log", str(logs / ("fx_lab_%s.log" % mode)), "--timeout", "600",
           "--", "--resolution", "1280x720", "--fixed-fps", str(FPS), "res://tools/art_pipeline/fx_lab/fx_lab.tscn", "--",
           "--out=%s" % raw.as_posix(), "--mode=%s" % mode]
    if not take_lock():
        print("fx_capture: lock timeout")
        return 2
    try:
        return subprocess.run(cmd, cwd=str(ROOT)).returncode
    finally:
        drop_lock()


def run_mode(raw: Path, mode: str, logs: Path) -> int:
    """One run: today on the clean tree; fx1b with the patch; fx1a with the patch and the FX1a kit (put back after)."""
    if mode == "today":
        return run_lab(raw, mode, logs)
    if git("apply", str(PATCH)) != 0:
        return 1
    try:
        if mode == "fx1a":
            if git("checkout", FX1A_REF, "--", *KIT_PATHS) != 0:
                return 1
            try:
                return run_lab(raw, mode, logs)
            finally:
                git("checkout", "HEAD", "--", *KIT_PATHS)
        return run_lab(raw, mode, logs)
    finally:
        git("apply", "-R", str(PATCH))


def frames(raw: Path, mode: str, ev: str) -> list[Path]:
    return sorted((raw / mode / ev).glob("f_*.jpg"))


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


def build(raw: Path, out: Path, tag: str, budgets: dict) -> list[Path]:
    strips = []
    names = " | ".join(TITLES[m] for m in MODES)
    for ev in EVENTS:
        takes = [frames(raw, m, ev) for m in MODES]
        if not all(takes):
            print("fx_capture: missing frames for", ev, [m for m, f in zip(MODES, takes) if not f])
            continue
        box = CARD if ev == "card_play" else WHEEL
        n = min(min(len(f) for f in takes), int(MAX_CLIP_S * FPS))
        scale = 0.5 if ev == "card_play" else 0.7
        clip = []
        for i in range(n):
            ims = [Image.open(f[i]).convert("RGB").crop(box) for f in takes]
            row = Image.new("RGB", (sum(im.width for im in ims) + 8 * (len(ims) - 1), ims[0].height), PAPER)
            x = 0
            for im in ims:
                row.paste(im, (x, 0))
                x += im.width + 8
            row = row.resize((int(row.width * scale), int(row.height * scale)))
            clip.append(label(row, "%s   %s   budget %s s   frame %d" % (ev, names, budgets.get(ev, "?"), i), 16))
        gif = out / ("%s_%s.gif" % (tag, ev))
        clip[0].save(gif, save_all=True, append_images=clip[1:], duration=int(1000 / FPS), loop=0)
        # the strip: STRIP_FRAMES frames from the trigger to the end of the shortest take, one row per mode
        span = range(PAD_PRE, n)
        picks = [span[round(k * (len(span) - 1) / (STRIP_FRAMES - 1))] for k in range(STRIP_FRAMES)]
        tw = (box[2] - box[0]) // 2
        th = (box[3] - box[1]) // 2
        rows = len(MODES)
        strip = Image.new("RGB", (STRIP_FRAMES * (tw + 4) + 90, rows * (th + 4) + 44), PAPER)
        d = ImageDraw.Draw(strip)
        d.text((6, 4), "%s  (budget %s s; frames at 30 fps from the trigger)" % (ev, budgets.get(ev, "?")), fill=INK, font=font(16))
        for r, src in enumerate(takes):
            d.text((6, 30 + r * (th + 4) + th // 2), TITLES[MODES[r]], fill=INK, font=font(16))
            for k, fi in enumerate(picks):
                im = Image.open(src[fi]).convert("RGB").crop(box).resize((tw, th))
                strip.paste(im, (90 + k * (tw + 4), 26 + r * (th + 4)))
        for k, fi in enumerate(picks):
            d.text((92 + k * (tw + 4), 26 + rows * (th + 4) + 2), "+%d ms" % round((fi - PAD_PRE) * 1000 / FPS), fill=INK, font=font(12))
        sp = out / ("%s_%s_strip.png" % (tag, ev))
        strip.save(sp)
        strips.append(sp)
        print("fx_capture:", gif, sp)
    if strips:
        ims = [Image.open(s) for s in strips]
        w = max(i.width for i in ims) // 2
        sheet = Image.new("RGB", (w, sum(i.height // 2 for i in ims) + 40), PAPER)
        ImageDraw.Draw(sheet).text((8, 8), "%s combat effects: %s (one row per mode)" % (tag.upper(), names), fill=INK, font=font(18))
        y = 40
        for i in ims:
            sheet.paste(i.resize((i.width // 2, i.height // 2)), (0, y))
            y += i.height // 2
        sheet.save(out / ("%s_index.png" % tag))
        print("fx_capture:", out / ("%s_index.png" % tag))
    return strips


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="D:/rc_tmp/critic/fx/fx1b")
    ap.add_argument("--tag", default="fx1b")
    ap.add_argument("--skip-run", action="store_true", help="only rebuild the sheets from <out>/raw")
    ap.add_argument("--modes", default=",".join(MODES), help="the modes to film (the sheets always use all three)")
    args = ap.parse_args()
    out = Path(args.out)
    raw = out / "raw"
    logs = out / "logs"
    out.mkdir(parents=True, exist_ok=True)
    logs.mkdir(exist_ok=True)
    budgets = {"attack": 0.55, "hit": 0.3, "shield": 0.45, "shatter": 0.4, "shatter_ours": 0.4, "card_play": 0.3}  # x1
    if not args.skip_run:
        if not kit_clean():
            print("fx_capture: commit the kit first (the FX1a swap restores it from HEAD)")
            return 1
        was = patch_applied()
        if was and git("apply", "-R", str(PATCH)) != 0:
            return 1
        try:
            for mode in args.modes.split(","):
                shutil.rmtree(raw / mode, ignore_errors=True)
                if run_mode(raw, mode, logs) != 0:
                    return 1
        finally:
            if was:
                git("apply", str(PATCH))
    build(raw, out, args.tag, budgets)
    return 0


if __name__ == "__main__":
    sys.exit(main())
