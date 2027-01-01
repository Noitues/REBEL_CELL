"""FX3-A capture (ART-FX3): films batch A's families (fx3a_lab.tscn, one windowed run under the slot-3 lock) and builds,
per event, <out>/<family>/<event>.gif (real speed, <= 3 s, cropped to the effect's reach), one contact sheet per family
(<out>/<family>/<family>_sheet.png, six frames per event, for a look) and the manifest line of each event in
<out>/manifest_a.tsv: family, event, tier, ms, gif path, real|lab, one-line description.

    python tools/art_pipeline/fx_lab/families/fx3a_capture.py --out D:/rc_tmp/critic/fx/fx3 [--skip-run] [--families a,b]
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
FAMILIES = ["sticker_slap", "stamp_thunk", "peel_away", "refuse"]
FPS = 30
PAD_PRE = 4
PAD_POST = 6
MAX_GIF_S = 3.0
GIF_H = 300
TILE_H = 150
INK = (17, 17, 17)
PAPER = (242, 238, 228)

DESC = {
    "sticker_slap": {
        "default": "FX5: a sticker drops, squashes flat with a hard stop (no lines), corner lifts, gloss sweeps",
        "block": "FX5: blue / clear bits rise up our wedge from the hub, set into clear glass, a sheen passes, BLOCK drops on",
        "shield": "FX5: the corp's seal: bits rise up its wedge, clear glass, a sheen, the SHIELD sticker drops on",
        "bought": "BOUGHT sticker slaps in (beat)",
        "sold": "SOLD sticker slaps in (beat)",
        "crew": "CREW sticker slaps on its card (beat)",
        "brief_sticker": "brief sticker drops from higher, corp colour lines (beat)",
        "outcome_sticker": "outcome sticker slaps big with a hit-stop (punch)",
        "crew_result": "crew result sticker slaps in (beat)",
        "go_stay": "GO / STAY sticker slaps in (beat)",
        "heat_tag": "FX5: a pink +1 taps down on the HUD HEAT bar (gauge shown for the take)",
    },
    "stamp_thunk": {
        "default": "FX5: no block: the ink print lands at the contact, misregistered word and wet speckle",
        "lost": "LOST stamps hard, 120 ms stop, 12 px shake (moment)",
        "held": "FX5: the corp's holo stamp STILL AT LARGE (we held), glitches in, chromatic split closes (raid outcome on the hub)",
        "target_acquired": "FX5: the corp's holo stamp TARGET CAPTURED (we lost), corp colour, scanlines (raid outcome on the hub)",
        "cleared": "CLEARED stamps, 50 ms stop (punch)",
        "site_claimed": "SITE CLAIMED stamps, 50 ms stop (punch)",
        "incoming": "INCOMING stamps in corp colour (punch)",
        "closed": "CLOSED stamps, no stop (beat)",
        "level_up": "LEVEL UP stamps with a burst of speckle (punch)",
        "turn": "FX5: the turn number stamps over the wheel core, 150 ms (whisper)",
    },
    "peel_away": {
        "default": "the top-right corner lifts and folds back on a clean crease, then the die-cut sticker flicks off (no tear, no trail)",
        "discard": "the hand card's real sticker peels from its top-right corner and flicks to the Deleted tab",
        "expiry": "an expiring status peels from its top-right corner in 200 ms",
        "undo": "the discard backwards: the real sticker comes back from the Deleted tab and its corner lays down last",
        "toast_out": "a toast peels from its top-right corner (stand-in: fight wheel for the campaign toast)",
        "overlay_close": "an overlay peels away short and flat (stand-in: fight wheel)",
        "sell_tear_out": "a photo peels on a deep fold, no tear line (stand-in: fight wheel)",
        "reward_skip": "a reward card peels away (stand-in: fight wheel)",
    },
    "refuse": {
        "default": "pink pen X: two thin strokes on twos, hold, smear wipe",
        "card": "FX5: refused card: the pen X corner to corner over the whole sticker",
        "wedge": "FX5: refused wedge: the pen X centred on the wedge",
        "place": "refused placement gets the pen X",
        "price": "refused price gets a small pen X",
        "disabled_reason": "disabled reason: one pen stroke",
        "move": "refused move gets the pen X",
    },
}


def take_lock() -> bool:
    t0 = time.time()
    while time.time() - t0 < LOCK_WAIT_S:
        try:
            fd = os.open(str(LOCK), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            os.write(fd, ("fx3a capture pid %d since %s\n" % (os.getpid(), time.ctime())).encode())
            os.close(fd)
            return True
        except FileExistsError:
            print("fx3a_capture: slot-3 lock held; waiting", flush=True)
            time.sleep(10)
    return False


def drop_lock() -> None:
    try:
        if LOCK.read_text(errors="replace").startswith("fx3a capture pid %d " % os.getpid()):
            LOCK.unlink()
    except FileNotFoundError:
        pass


def run_lab(out: Path, families: list[str]) -> int:
    logs = out / "logs"
    logs.mkdir(parents=True, exist_ok=True)
    cmd = [sys.executable, str(ROOT / "tools/run_windowed.py"), "--log", str(logs / "fx3a_lab.log"), "--timeout", "900",
           "--", "--resolution", "1280x720", "--fixed-fps", str(FPS), "res://tools/art_pipeline/fx_lab/families/fx3a_lab.tscn",
           "--", "--out=%s" % out.as_posix(), "--families=%s" % ",".join(families)]
    if not take_lock():
        print("fx3a_capture: lock timeout")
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


def tile(path: Path, box: list[int], h: int) -> Image.Image:
    im = Image.open(path).convert("RGB").crop(tuple(box))
    return im.resize((max(1, round(im.width * h / im.height)), h))


def build(work: Path, out: Path, fam: str, boxes: dict, meta: dict) -> list[str]:
    raw = work / "raw"
    dst = out / fam
    dst.mkdir(parents=True, exist_ok=True)
    lines = []
    cells = []
    for (f, ev), (tier, ms, kind) in meta.items():
        if f != fam:
            continue
        fr = sorted((raw / fam / ev).glob("f_*.jpg"))
        if not fr:
            print("fx3a_capture: missing frames", fam, ev)
            continue
        box = boxes["%s/%s" % (fam, ev)]
        clip = [tile(p, box, GIF_H) for p in fr[max(0, PAD_PRE - 1):]]
        clip = clip[: int(MAX_GIF_S * FPS)]
        gif = dst / ("%s.gif" % ev)
        clip[0].save(gif, save_all=True, append_images=clip[1:], duration=int(1000 / FPS), loop=0)
        review_webp.emit(clip, fam, ev, FPS)  # FX4: the review WebP + poster PNG
        lines.append("\t".join([fam, ev, tier, str(ms), gif.as_posix(), kind, DESC[fam][ev]]))
        span = list(range(PAD_PRE, max(PAD_PRE + 1, len(fr) - PAD_POST + 1)))
        picks = [span[round(k * (len(span) - 1) / 5)] for k in range(6)]
        cells.append((ev, ms, [(i, tile(fr[i], box, TILE_H)) for i in picks]))
    if cells:
        w = max(110 + sum(im.width + 4 for _, im in c[2]) for c in cells)
        sheet = Image.new("RGB", (w, 30 + sum(TILE_H + 20 for _ in cells)), PAPER)
        d = ImageDraw.Draw(sheet)
        d.text((6, 6), "FX3-A %s (frames at 30 fps from the trigger)" % fam, fill=INK, font=font(17))
        y = 30
        for ev, ms, ims in cells:
            d.text((6, y + TILE_H // 2 - 8), ev[:12], fill=INK, font=font(13))
            x = 110
            for i, im in ims:
                sheet.paste(im, (x, y))
                d.text((x + 2, y + TILE_H + 2), "+%d" % round((i - PAD_PRE) * 1000 / FPS), fill=INK, font=font(11))
                x += im.width + 4
            y += TILE_H + 20
        sheet.save(dst / ("%s_sheet.png" % fam))
    return lines


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="D:/rc_tmp/critic/fx/fx3")
    ap.add_argument("--skip-run", action="store_true")
    ap.add_argument("--families", default=",".join(FAMILIES))
    args = ap.parse_args()
    out = Path(args.out)
    fams = [f for f in args.families.split(",") if f]
    work = out / "_fx3a_work"
    if not args.skip_run:
        rc = run_lab(work, fams)
        if rc != 0:
            print("fx3a_capture: lab exit", rc)
            return rc
    boxes = json.loads((work / "raw" / "boxes.json").read_text())
    meta = {}
    for ln in (work / "raw" / "meta.tsv").read_text().splitlines():
        f, ev, tier, ms, kind = ln.split("\t")
        meta[(f, ev)] = (tier, int(ms), kind)
    lines = []
    for fam in fams:
        lines += build(work, out, fam, boxes, meta)
    (out / "manifest_a.tsv").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("fx3a_capture: %d events, manifest %s" % (len(lines), out / "manifest_a.tsv"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
