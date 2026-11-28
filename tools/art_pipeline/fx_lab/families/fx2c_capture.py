"""FX2-C capture (ART-FX2): films fx2c_lab.tscn (the batch C families' three options on the real fight) one windowed run
per family under the slot-3 lock, then builds per family in <out>/<family>/:
  <family>_<V>.gif        the option at real speed (30 fps), its events side by side, the last frame held (<= 3 s)
  <family>_<V>_strip.png  8 frames from the trigger to the end, one row per event
  <family>_compare.png    the three strips stacked and labelled

    python tools/art_pipeline/fx_lab/families/fx2c_capture.py [--families glass_shatter,...] [--skip-run]
"""
import argparse
import shutil
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import fx_capture as fx1  # noqa: E402  the FX1 capture's lock, fonts and labels

ROOT = fx1.ROOT
OUT = Path("D:/rc_tmp/critic/fx/fx2")
FAMILIES = {
    "glass_shatter": ["shatter", "shatter_ours"],
    "impact_punch": ["attack"],
    "holo_glitch": ["take_corp"],
    "wheel_ratchet": ["spin"],
}
VARIANTS = ["A", "B", "C"]
BUDGET = {"shatter": 0.4, "shatter_ours": 0.4, "attack": 0.55, "take_corp": 0.5, "spin": 0.45}
FPS = 30
PAD_PRE = 4
PAD_POST = 8
HOLD = 14
MAX_GIF_S = 3.0
STRIP_FRAMES = 8
BOX = fx1.WHEEL
GIF_SCALE = 0.7


def run(family: str, raw: Path, logs: Path) -> int:
    cmd = [sys.executable, str(ROOT / "tools/run_windowed.py"), "--log", str(logs / ("fx2c_%s.log" % family)), "--timeout", "600",
           "--", "--resolution", "1280x720", "--fixed-fps", str(FPS), "res://tools/art_pipeline/fx_lab/families/fx2c_lab.tscn",
           "--", "--out=%s" % raw.as_posix(), "--family=%s" % family]
    if not fx1.take_lock():
        print("fx2c_capture: lock timeout")
        return 2
    try:
        return subprocess.run(cmd, cwd=str(ROOT)).returncode
    finally:
        fx1.drop_lock()


def take(raw: Path, family: str, v: str, ev: str) -> list[Path]:
    return sorted((raw / "fx2c" / family / ("%s_%s" % (v, ev))).glob("f_*.jpg")) or \
        sorted((raw / family / ("%s_%s" % (v, ev))).glob("f_*.jpg"))


def build(family: str, raw: Path, out: Path) -> None:
    evs = FAMILIES[family]
    strips = []
    for v in VARIANTS:
        takes = [take(raw, family, v, ev) for ev in evs]
        if not all(takes):
            print("fx2c_capture: missing", family, v, [e for e, t in zip(evs, takes) if not t])
            continue
        effs = [len(t) - PAD_PRE - PAD_POST for t in takes]
        n_eff = max(effs)
        clip = []
        for i in range(min(PAD_PRE + n_eff + HOLD, int(MAX_GIF_S * FPS))):
            ims = []
            for t, ne in zip(takes, effs):
                fi = min(i, PAD_PRE + ne - 1)  # past its end: hold its last frame (the lab board does not land)
                ims.append(Image.open(t[fi]).convert("RGB").crop(BOX))
            row = Image.new("RGB", (sum(im.width for im in ims) + 8 * (len(ims) - 1), ims[0].height), fx1.PAPER)
            x = 0
            for im in ims:
                row.paste(im, (x, 0))
                x += im.width + 8
            row = row.resize((int(row.width * GIF_SCALE), int(row.height * GIF_SCALE)))
            ms = max(0, round((i - PAD_PRE) * 1000 / FPS))
            clip.append(fx1.label(row, "%s %s   %s   budget %s s   +%d ms" % (family, v, " | ".join(evs), BUDGET[evs[0]], ms), 16))
        gif = out / ("%s_%s.gif" % (family, v))
        clip[0].save(gif, save_all=True, append_images=clip[1:], duration=int(1000 / FPS), loop=0)
        tw = (BOX[2] - BOX[0]) // 2
        th = (BOX[3] - BOX[1]) // 2
        strip = Image.new("RGB", (STRIP_FRAMES * (tw + 4) + 110, len(evs) * (th + 4) + 50), fx1.PAPER)
        d = ImageDraw.Draw(strip)
        d.text((6, 4), "%s option %s  (frames at 30 fps from the trigger, budget %s s)" % (family, v, BUDGET[evs[0]]), fill=fx1.INK, font=fx1.font(18))
        for r, (t, ne) in enumerate(zip(takes, effs)):
            picks = [PAD_PRE + round(k * (ne - 1) / (STRIP_FRAMES - 1)) for k in range(STRIP_FRAMES)]
            d.text((6, 30 + r * (th + 4) + th // 2), evs[r], fill=fx1.INK, font=fx1.font(14))
            for k, fi in enumerate(picks):
                im = Image.open(t[fi]).convert("RGB").crop(BOX).resize((tw, th))
                strip.paste(im, (110 + k * (tw + 4), 28 + r * (th + 4)))
                if r == len(evs) - 1:
                    d.text((112 + k * (tw + 4), 28 + len(evs) * (th + 4) + 2), "+%d ms" % round((fi - PAD_PRE) * 1000 / FPS), fill=fx1.INK, font=fx1.font(12))
        sp = out / ("%s_%s_strip.png" % (family, v))
        strip.save(sp)
        strips.append((v, sp))
        print("fx2c_capture:", gif, sp)
    if strips:
        ims = [Image.open(s) for _, s in strips]
        w = max(i.width for i in ims)
        sheet = Image.new("RGB", (w, sum(i.height + 6 for i in ims) + 40), fx1.PAPER)
        ImageDraw.Draw(sheet).text((8, 8), "FX2-C %s: options %s (each row: frames from the trigger)" % (family, ", ".join(v for v, _ in strips)), fill=fx1.INK, font=fx1.font(20))
        y = 40
        for i in ims:
            sheet.paste(i, (0, y))
            y += i.height + 6
        sheet.save(out / ("%s_compare.png" % family))
        print("fx2c_capture:", out / ("%s_compare.png" % family))


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(OUT))
    ap.add_argument("--families", default=",".join(FAMILIES))
    ap.add_argument("--skip-run", action="store_true")
    args = ap.parse_args()
    root = Path(args.out)
    for family in args.families.split(","):
        out = root / family
        raw = out / "raw"
        logs = out / "logs"
        out.mkdir(parents=True, exist_ok=True)
        logs.mkdir(exist_ok=True)
        if not args.skip_run:
            shutil.rmtree(raw, ignore_errors=True)
            raw.mkdir(parents=True)
            if run(family, raw, logs) != 0:
                return 1
        build(family, raw, out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
