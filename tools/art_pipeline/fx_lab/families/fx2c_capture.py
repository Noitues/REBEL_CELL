"""FX3-C capture (ART-FX3): films fx2c_lab.tscn (every game event of the batch C families, the final option, on the
real fight) one windowed run per family under the slot-3 lock, then builds in <out>:
  <family>/<event>.gif         the event at real speed (30 fps), the last frame held (<= 3 s)
  <family>/<family>_sheet.png  8 frames per event from the trigger to the end, one row per event (to look at)
  manifest_c.tsv               family, event, tier, ms, gif path, real | lab, description (one line per event)

    python tools/art_pipeline/fx_lab/families/fx2c_capture.py [--families glass_shatter,...] [--skip-run]
"""
import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import review_webp  # noqa: E402

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import fx_capture as fx1  # noqa: E402  the FX1 capture's lock, fonts and labels

ROOT = fx1.ROOT
OUT = Path("D:/rc_tmp/critic/fx/fx3")
# family -> [(event, where: real = on the fight wheel, lab = a stand-in panel / screen over it, description)]
FAMILIES = {
    "glass_shatter": [
        ("shatter_plank", "real", "our plank: tape cover tears along the crack into paper halves and ink bits"),
        ("shatter_seal", "real", "corp seal: holo glass in its colour cracks a frame early, halves gone ~170 ms"),
        ("shatter_wall", "real", "corp wall: holo glass split, tiny stepped shards gone by 400 ms"),
        ("block_break", "real", "BLOCK tag rips in two along the crack, paper halves and ink bits, 50 ms stop"),
    ],
    "impact_punch": [
        ("attack", "real", "FX5: the corp wedge is picked up, swings round the wheel and rams ours: flash, die-cut burst and spray on the number"),
        ("hit", "real", "FX5: a hit with no source: flash, small die-cut burst, spray and bits on the wedge's number"),
        ("health_change", "real", "run health loss at the hub: ink burst and pink bits, 2 px shake"),
        ("hq_damage", "lab", "HQ damage on a stand-in panel: pink flash, ink burst, spray, shake"),
    ],
    "holo_glitch": [
        ("take_corp", "real", "corp takes our wedge from the rim toward the hub: scan wipe with corp-colour 0/1 bits on the front, our vinyl peels, the corp wedge is left underneath"),
        ("corp_special_flash", "real", "corp special: a fast translucent scan wash, one-step tear, clean cut"),
        ("corp_special_other", "real", "other corp special: a lighter scan wash on the target, no stop"),
        ("intent_reveal", "real", "intent tag scans on in the corp colour (Whisper)"),
        ("shield_wall", "real", "corp wall scans in over its wedge, held clean"),
        ("corp_plate", "lab", "brief corp plate scans in on a stand-in panel"),
        ("screen_enter_raid", "lab", "raid enter: the screen scans open from the left (reveal)"),
        ("screen_leave_raid", "lab", "raid leave: the screen scans shut in the corp colour"),
        ("hq_open", "lab", "one HQ panel scans in (the view staggers them 50 ms)"),
        ("loading_done", "lab", "loading veil scans out (Whisper)"),
    ],
    "wheel_ratchet": [
        ("spin", "real", "END TURN spin, 3 slots: hop per slot, a hard pawl tick each, lands by 300 ms, ink thunk"),
        ("spin2", "real", "the second spin, 1 slot: one hop, tick, thunk"),
        ("nudge", "real", "a nudge, 1 slot in its 160 ms: hop, tick, thunk"),
        ("double_activation", "real", "FX5: our wedge fires visibly twice (two pulses), x2 stamped with the second"),
    ],
}
FPS = 30
PAD_PRE = 4
PAD_POST = 8
HOLD = 14
MAX_GIF_S = 3.0
STRIP_FRAMES = 8
BOX = fx1.WHEEL
GIF_SCALE = 0.7
FULL_SCALE = 0.45
PLAN = re.compile(r"FX_LAB plan (\w+) (\w+) tier=(\w+) total=([\d.]+) end=([\d.]+)")


def run(family: str, raw: Path, logs: Path) -> int:
    cmd = [sys.executable, str(ROOT / "tools/run_windowed.py"), "--log", str(logs / ("fx3c_%s.log" % family)), "--timeout", "600",
           "--", "--resolution", "1280x720", "--fixed-fps", str(FPS), "res://tools/art_pipeline/fx_lab/families/fx2c_lab.tscn",
           "--", "--out=%s" % raw.as_posix(), "--family=%s" % family]
    if not fx1.take_lock():
        print("fx2c_capture: lock timeout")
        return 2
    try:
        return subprocess.run(cmd, cwd=str(ROOT)).returncode
    finally:
        fx1.drop_lock()


def plans(log: Path) -> dict:
    out = {}
    if log.exists():
        for m in PLAN.finditer(log.read_text(errors="replace")):
            out[(m.group(1), m.group(2))] = (m.group(3), round(float(m.group(4)) * 1000))
    return out


def take(raw: Path, family: str, ev: str) -> list:
    return sorted((raw / family / ev).glob("f_*.jpg")) or sorted((raw / "fx3c" / family / ev).glob("f_*.jpg"))


def frame(path: Path, where: str) -> Image.Image:
    im = Image.open(path).convert("RGB")
    if where == "real":
        return im.crop(BOX)
    return im.resize((int(im.width * FULL_SCALE / GIF_SCALE * 0.9), int(im.height * FULL_SCALE / GIF_SCALE * 0.9)))


def build(family: str, raw: Path, out: Path, info: dict) -> list:
    rows = []
    sheet_rows = []
    for ev, where, desc in FAMILIES[family]:
        t = take(raw, family, ev)
        if not t:
            print("fx2c_capture: missing", family, ev)
            continue
        tier, ms = info.get((family, ev), ("?", 0))
        n_eff = len(t) - PAD_PRE - PAD_POST
        clip = []
        for i in range(min(PAD_PRE + n_eff + HOLD, int(MAX_GIF_S * FPS))):
            im = frame(t[min(i, PAD_PRE + n_eff - 1)], where)
            im = im.resize((int(im.width * GIF_SCALE), int(im.height * GIF_SCALE)))
            clip.append(fx1.label(im, "%s / %s  %s %d ms  +%d ms" % (family, ev, tier, ms, max(0, round((i - PAD_PRE) * 1000 / FPS))), 14))
        gif = out / ("%s.gif" % ev)
        clip[0].save(gif, save_all=True, append_images=clip[1:], duration=int(1000 / FPS), loop=0)
        review_webp.emit(clip, family, ev, FPS)  # FX4: the review WebP + poster PNG
        picks = [PAD_PRE + round(k * (n_eff - 1) / (STRIP_FRAMES - 1)) for k in range(STRIP_FRAMES)]
        sheet_rows.append((ev, [frame(t[fi], where) for fi in picks], [round((fi - PAD_PRE) * 1000 / FPS) for fi in picks]))
        rows.append("\t".join([family, ev, tier, str(ms), gif.as_posix(), where, desc]))
        print("fx2c_capture:", gif)
    if sheet_rows:
        tw, th = 220, 220
        sheet = Image.new("RGB", (STRIP_FRAMES * (tw + 4) + 150, len(sheet_rows) * (th + 22) + 40), fx1.PAPER)
        d = ImageDraw.Draw(sheet)
        d.text((6, 6), "FX3-C %s: every event, 8 frames from the trigger to the end" % family, fill=fx1.INK, font=fx1.font(18))
        for r, (ev, ims, mss) in enumerate(sheet_rows):
            y = 34 + r * (th + 22)
            d.text((6, y + th // 2), ev, fill=fx1.INK, font=fx1.font(13))
            for k, (im, msk) in enumerate(zip(ims, mss)):
                im = im.copy()
                im.thumbnail((tw, th))
                sheet.paste(im, (150 + k * (tw + 4), y))
                d.text((152 + k * (tw + 4), y + th + 2), "+%d ms" % msk, fill=fx1.INK, font=fx1.font(11))
        sheet.save(out / ("%s_sheet.png" % family))
        print("fx2c_capture:", out / ("%s_sheet.png" % family))
    return rows


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(OUT))
    ap.add_argument("--families", default=",".join(FAMILIES))
    ap.add_argument("--skip-run", action="store_true")
    args = ap.parse_args()
    root = Path(args.out)
    manifest = root / "manifest_c.tsv"
    lines = {}
    if manifest.exists():
        for ln in manifest.read_text(encoding="utf-8").splitlines()[1:]:
            parts = ln.split("\t")
            if len(parts) >= 2:
                lines[(parts[0], parts[1])] = ln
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
        for row in build(family, raw, out, plans(logs / ("fx3c_%s.log" % family))):
            p = row.split("\t")
            lines[(p[0], p[1])] = row
    order = [(f, ev) for f in FAMILIES for ev, _, _ in FAMILIES[f]]
    body = [lines[k] for k in order if k in lines]
    manifest.write_text("family\tevent\ttier\tms\tgif\twhere\tdescription\n" + "\n".join(body) + "\n", encoding="utf-8")
    print("fx2c_capture:", manifest, len(body), "events")
    return 0


if __name__ == "__main__":
    sys.exit(main())
