"""FX1a capture (ART-FX1): films the fx lab twice on the real fight (today: the tree as it is; fx1a: with
docs/handoff/art_fx1/FX1a_seams.patch applied in a throwaway state, reverted after), each windowed run under the
slot-3 lock, then builds per event a side-by-side clip "today | FX1a" (GIF, <= 4 s), a frame strip PNG (9 frames,
today above FX1a) and one index sheet fx1a_index.png.

    python tools/art_pipeline/fx_lab/fx_capture.py --out D:/rc_tmp/critic/fx/fx1a [--skip-run]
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
EVENTS = ["attack", "hit", "shield", "shatter", "card_play"]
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
            os.write(fd, ("fx1a capture pid %d since %s\n" % (os.getpid(), time.ctime())).encode())
            os.close(fd)
            return True
        except FileExistsError:
            print("fx_capture: slot-3 lock held; waiting", flush=True)
            time.sleep(10)
    return False


def drop_lock() -> None:
    try:
        if LOCK.read_text(errors="replace").startswith("fx1a capture pid %d " % os.getpid()):
            LOCK.unlink()
    except FileNotFoundError:
        pass


def git(*args: str) -> int:
    return subprocess.run(["git", *args], cwd=str(ROOT)).returncode


def patch_applied() -> bool:
    return subprocess.run(["git", "apply", "--check", "-R", str(PATCH)], cwd=str(ROOT), capture_output=True).returncode == 0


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


def build(raw: Path, out: Path, budgets: dict) -> list[Path]:
    strips = []
    for ev in EVENTS:
        a = frames(raw, "today", ev)
        b = frames(raw, "fx1a", ev)
        if not a or not b:
            print("fx_capture: missing frames for", ev)
            continue
        box = CARD if ev == "card_play" else WHEEL
        n = min(len(a), len(b), int(MAX_CLIP_S * FPS))
        clip = []
        for i in range(n):
            ia = Image.open(a[i]).convert("RGB").crop(box)
            ib = Image.open(b[i]).convert("RGB").crop(box)
            pair = Image.new("RGB", (ia.width * 2 + 8, ia.height), PAPER)
            pair.paste(ia, (0, 0))
            pair.paste(ib, (ia.width + 8, 0))
            pair = label(pair, "%s   today | FX1a   budget %s s   frame %d" % (ev, budgets.get(ev, "?"), i))
            clip.append(pair.resize((pair.width * 3 // 4, pair.height * 3 // 4)))
        gif = out / ("fx1a_%s.gif" % ev)
        clip[0].save(gif, save_all=True, append_images=clip[1:], duration=int(1000 / FPS), loop=0)
        # the strip: STRIP_FRAMES frames from the trigger to the end of the shorter take, today above FX1a
        span = range(PAD_PRE, n)
        picks = [span[round(k * (len(span) - 1) / (STRIP_FRAMES - 1))] for k in range(STRIP_FRAMES)]
        tw = (box[2] - box[0]) // 2
        th = (box[3] - box[1]) // 2
        strip = Image.new("RGB", (STRIP_FRAMES * (tw + 4) + 90, 2 * (th + 4) + 30), PAPER)
        d = ImageDraw.Draw(strip)
        d.text((6, 4), "%s  (budget %s s; frames at 30 fps from the trigger)" % (ev, budgets.get(ev, "?")), fill=INK, font=font(16))
        for row, src in enumerate([a, b]):
            d.text((6, 30 + row * (th + 4) + th // 2), ["today", "FX1a"][row], fill=INK, font=font(16))
            for k, fi in enumerate(picks):
                im = Image.open(src[fi]).convert("RGB").crop(box).resize((tw, th))
                strip.paste(im, (90 + k * (tw + 4), 26 + row * (th + 4)))
                if row == 0:
                    d.text((92 + k * (tw + 4), 26 + 2 * (th + 4) - 2), "+%d ms" % round((fi - PAD_PRE) * 1000 / FPS), fill=INK, font=font(12))
        sp = out / ("fx1a_%s_strip.png" % ev)
        strip.save(sp)
        strips.append(sp)
        print("fx_capture:", gif, sp)
    if strips:
        ims = [Image.open(s) for s in strips]
        w = max(i.width for i in ims) // 2
        sheet = Image.new("RGB", (w, sum(i.height // 2 for i in ims) + 40), PAPER)
        ImageDraw.Draw(sheet).text((8, 8), "FX1a combat effects: today | FX1a (each row pair: today above, FX1a below)", fill=INK, font=font(18))
        y = 40
        for i in ims:
            sheet.paste(i.resize((i.width // 2, i.height // 2)), (0, y))
            y += i.height // 2
        sheet.save(out / "fx1a_index.png")
        print("fx_capture:", out / "fx1a_index.png")
    return strips


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="D:/rc_tmp/critic/fx/fx1a")
    ap.add_argument("--skip-run", action="store_true", help="only rebuild the sheets from <out>/raw")
    args = ap.parse_args()
    out = Path(args.out)
    raw = out / "raw"
    logs = out / "logs"
    out.mkdir(parents=True, exist_ok=True)
    logs.mkdir(exist_ok=True)
    budgets = {"attack": 0.55, "hit": 0.3, "shield": 0.45, "shatter": 0.4, "card_play": 0.3}  # psa1_* / card_slap_ring (x1)
    if not args.skip_run:
        was = patch_applied()
        if was and git("apply", "-R", str(PATCH)) != 0:
            return 1
        try:
            shutil.rmtree(raw, ignore_errors=True)
            if run_lab(raw, "today", logs) != 0:
                return 1
            if git("apply", str(PATCH)) != 0:
                return 1
            try:
                if run_lab(raw, "fx1a", logs) != 0:
                    return 1
            finally:
                git("apply", "-R", str(PATCH))
        finally:
            if was:
                git("apply", str(PATCH))
    build(raw, out, budgets)
    return 0


if __name__ == "__main__":
    sys.exit(main())
