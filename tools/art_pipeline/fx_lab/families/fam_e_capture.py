"""FX3-E capture (ART-FX1 FX3): films fam_e_lab (every event of panel_drop, notebook_open and moment_outcome, the finalized
default look, on the real map) in one windowed run under the slot-3 lock, then per event <family>/<event>.gif (real
speed, <= 3 s) and one manifest line in manifest_e.tsv (family, event, tier, ms, gif path, real|lab, description).

    python tools/art_pipeline/fx_lab/families/fam_e_capture.py --out D:/rc_tmp/critic/fx/fx3 [--skip-run] [--only <family>]
"""
import argparse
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
FAMILIES = ["panel_drop", "notebook_open", "moment_outcome"]
FPS = 30
MAX_CLIP_S = 3.0
PAD_PRE = 4
GIF_SCALE = 0.5
INK = (17, 17, 17)
PAPER = (242, 238, 228)
# the crop on the 1280x720 frame and its zoom, per family (panel pieces are small: crop the middle and zoom)
CROP = {"panel_drop": (240, 140, 1040, 720), "notebook_open": (0, 0, 1280, 720), "moment_outcome": (0, 0, 1280, 720)}
CROP_ZOOM = {"panel_drop": 1.2, "notebook_open": 1.0, "moment_outcome": 1.0}
# the toast sits at the foot of the screen, so its clip is the full frame
CROP_EVENT = {"toast_note": (0, 0, 1280, 720), "hq_result_toast": (0, 0, 1280, 720)}
DESC = {
    "toast_note": "a paper slip drops at the screen foot, torn masking tape snaps on, holds",
    "hq_result_toast": "the HQ result slip drops with tape (same drop, longer reach)",
    "menu_toggle": "the in-game menu drops on tape while the scrim comes up",
    "menu_open": "a menu page slides in level from the side, no tape",
    "map_door": "a door panel drops on tape with a seeded tilt",
    "work_order_unfold": "the work order unfolds from its top edge",
    "rows_rise_in": "a row drops in on twos with a 1 px overshoot",
    "map_beacon_pop": "a map beacon pops on from small with a back-out",
    "sign_warmup": "a neon sign flickers on, two stutters then steady",
    "roster": "ROSTER book parked at the foot slides up, parks 60 ms, splays open, settles; closes in reverse",
    "slap_stack": "the slap stack's book slides up, parks, splays open; closes in reverse",
    "archive_door": "the ARCHIVE book slides up, parks, splays open; closes in reverse",
    "page_turn": "a page turns over to the left in one Beat; turns back in reverse",
    "archive_tab": "an archive tab turns its page (shorter turn); back in reverse",
    "sheet_back": "a slap-stack sheet closes back like the cover (whisper)",
    "combat_loss": "LOST in magenta: stamp comes down, thunk, whole word with spray edge, drips, clears at 1.0 s",
    "raid_held": "FX5: the corp's voice: STILL AT LARGE in its holo stamp (chromatic split, torn bands, scanlines), clears at 1.0 s",
    "raid_lost": "FX5: the corp's voice: TARGET CAPTURED in its holo stamp (chromatic split, torn bands, scanlines), clears at 1.0 s",
    "level_up": "LEVEL UP in acid: shorter stamp (0.8 s)",
    "campaign_end": "campaign end stamp in acid: the longest Moment (1.2 s)",
}


def take_lock() -> bool:
    t0 = time.time()
    while time.time() - t0 < LOCK_WAIT_S:
        try:
            fd = os.open(str(LOCK), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            os.write(fd, ("fx3-e capture pid %d since %s\n" % (os.getpid(), time.ctime())).encode())
            os.close(fd)
            return True
        except FileExistsError:
            print("fam_e_capture: slot-3 lock held; waiting", flush=True)
            time.sleep(10)
    return False


def drop_lock() -> None:
    try:
        if LOCK.read_text(errors="replace").startswith("fx3-e capture pid %d " % os.getpid()):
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


def events_of(logs: Path) -> list:
    rows = []
    for ln in (logs / "fam_e_lab.log").read_text(errors="replace").splitlines():
        if ln.startswith("FAM_E_EVENT "):
            p = ln.split()
            rows.append({"family": p[1], "event": p[2], "tier": p[3], "ms": p[4], "kind": p[5]})
    return rows


def build(raw: Path, out: Path, row: dict) -> str:
    fam, ev = row["family"], row["event"]
    fr = sorted((raw / fam / ev).glob("f_*.jpg"))
    if not fr:
        print("fam_e_capture: no frames", fam, ev)
        return ""
    dest = out / fam
    dest.mkdir(parents=True, exist_ok=True)
    box = CROP_EVENT.get(ev, CROP[fam])
    clip = []
    for i in range(min(len(fr), int(MAX_CLIP_S * FPS))):
        im = Image.open(fr[i]).convert("RGB").crop(box)
        sc = GIF_SCALE * (1.0 if ev in CROP_EVENT else CROP_ZOOM[fam])
        im = im.resize((int(im.width * sc), int(im.height * sc)))
        clip.append(label(im, "%s %s  %s %s ms  +%d ms" % (fam, ev, row["tier"], row["ms"], round((i - PAD_PRE) * 1000 / FPS))))
    gif = dest / ("%s.gif" % ev)
    clip[0].save(gif, save_all=True, append_images=clip[1:], duration=int(1000 / FPS), loop=0)
    review_webp.emit(clip, fam, ev, FPS)  # FX4: the review WebP + poster PNG
    print("fam_e_capture:", gif, "frames", len(fr))
    return gif.as_posix()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="D:/rc_tmp/critic/fx/fx3")
    ap.add_argument("--only", default="")
    ap.add_argument("--skip-run", action="store_true", help="only rebuild the GIFs from <out>/raw_e")
    args = ap.parse_args()
    out = Path(args.out)
    raw = out / "raw_e"
    logs = out / "logs_e"
    raw.mkdir(parents=True, exist_ok=True)
    logs.mkdir(parents=True, exist_ok=True)
    if not args.skip_run and run_lab(raw, logs, args.only) != 0:
        return 1
    lines = []
    for row in events_of(logs):
        if args.only and args.only != row["family"]:
            continue
        gif = build(raw, out, row)
        if gif:
            lines.append("\t".join([row["family"], row["event"], row["tier"], row["ms"], gif, row["kind"], DESC[row["event"]]]))
    man = out / "manifest_e.tsv"
    old = [ln for ln in (man.read_text().splitlines() if man.exists() else []) if args.only and ln.split("\t")[0] != args.only]
    man.write_text("\n".join(old + lines) + "\n")
    print("fam_e_capture: manifest", man, len(old + lines), "events")
    return 0


if __name__ == "__main__":
    sys.exit(main())
