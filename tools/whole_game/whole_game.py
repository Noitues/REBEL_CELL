"""The whole game as one sheet, for blind critics: plays the joined game by itself (whole_game.tscn) and lays what it saw.

    source tools/cloud/setup.sh; python3 tools/whole_game/whole_game.py --out <dir> [--only raid,end] [--jobs 2] [--sheets-only]

Writes critics_game_01.jpg and so on at 1920x1080 in the order a player meets them, critics_game_sheet_1.jpg and _2.jpg, and critics_game_list.txt
with what each number shows: the sheets themselves carry numbers only, so that a critic is not told what to see.
It takes about 20 minutes on a machine without a graphics card. `--only` takes some chapters again, the other pictures stay. A picture that did not
come is named at the end and leaves a gap in the numbers, never another picture's number; exit code 1.
"""
import argparse
import os
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
CHAPTERS = ["start", "run", "panels", "raid", "end"]
# The order of the pictures and their words in the list.
SHOTS = [
    ("title", "title"), ("options", "options"), ("new_campaign", "a new campaign"), ("first_operative", "first operative"), ("city_first_evening", "city, first evening"),
    ("jack_in", "jack in"), ("street", "street, choosing"), ("street_overview", "street, overview"), ("room_before_the_fight", "a room"),
    ("fight", "fight"), ("victory", "victory"), ("reward", "reward"), ("shop", "shop"),
    ("stash", "stash"), ("way_out", "way out"), ("run_reward", "what the run brought"), ("city_after_a_win", "city after a win"),
    ("crew", "crew"), ("talents", "talents"), ("hq_table", "HQ"), ("hq_root", "HQ, /root"), ("pause", "pause"),
    ("raid_announced", "raid announced"), ("raid_planning", "raid, planning"), ("raid_combo", "raid, a combo"), ("raid_end", "raid, its end"),
    ("campaign_file", "the campaign's file")]
PLAY = ["--resolution", "1920x1080", "--fixed-fps", "10", "res://tools/whole_game/whole_game.tscn", "--"]
LONGEST = 1500
# Every chapter has a virtual screen of its own from this number on: two that look for a free one at the same moment take the same.
SCREEN = 140
COLUMNS, WIDE, GAP, WORDS = 3, 960, 12, 34
GROUND, INK = (16, 18, 24), (214, 218, 226)


def play(chapter, shots, scan=False):
    """Plays one chapter; the pictures of its last time are gone first."""
    log = shots / f"{chapter}.log"
    windowed = [sys.executable, str(ROOT / "tools/run_windowed.py"), "--allow-main-checkout", "--timeout", str(LONGEST), "--log", str(log), "--", *PLAY,
                f"--chapter={chapter}", f"--out={shots}", *(["--scan"] if scan else [])]
    if sys.platform.startswith("linux") and not os.environ.get("DISPLAY"):
        windowed = ["xvfb-run", "-a", "-n", str(SCREEN + CHAPTERS.index(chapter)), "-s", "-screen 0 1920x1080x24", *windowed]
    subprocess.run(windowed, cwd=ROOT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
    said = log.read_text(errors="replace") if log.exists() else ""
    lines = [line for line in said.splitlines() if line.startswith(("NEVER", "SCRIPT ERROR", "SHADER ERROR"))]
    whole = f"CHAPTER DONE {chapter}" in said
    print(f"{chapter}: {'done' if whole else 'NOT DONE'}, {said.count('SHOT ')} pictures" + "".join(f"\n  {line}" for line in dict.fromkeys(lines)), flush=True)
    return whole


def sheet(tiles, path):
    rows = (len(tiles) + COLUMNS - 1) // COLUMNS
    high = WIDE * 9 // 16
    out = Image.new("RGB", (COLUMNS * (WIDE + GAP) + GAP, rows * (high + WORDS + GAP) + GAP), GROUND)
    pen = ImageDraw.Draw(out)
    font = ImageFont.truetype(str(ROOT / "assets/fonts/IBMPlexSansCondensed-Medium.ttf"), 22)
    for i, (number, picture) in enumerate(tiles):
        x, y = GAP + i % COLUMNS * (WIDE + GAP), GAP + i // COLUMNS * (high + WORDS + GAP)
        pen.text((x, y + 2), f"{number:02d}", font=font, fill=INK)
        with Image.open(picture) as im:
            out.paste(im.resize((WIDE, high), Image.LANCZOS), (x, y + WORDS))
    out.save(path, quality=88)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", required=True, type=Path)
    ap.add_argument("--only", default=",".join(CHAPTERS), help="chapters, with commas: " + ", ".join(CHAPTERS))
    ap.add_argument("--jobs", type=int, default=2, help="chapters at once (about 4 GB of memory each)")
    ap.add_argument("--scan", action="store_true", help="also shots/<name>.json: every text and button that shows, its size and contrast (page_scan.gd)")
    ap.add_argument("--sheets-only", action="store_true", help="lay the sheets from the pictures that are there")
    args = ap.parse_args()
    only = args.only.split(",")
    if set(only) - set(CHAPTERS):
        ap.error("no such chapter: " + ", ".join(sorted(set(only) - set(CHAPTERS))))
    if not args.sheets_only and not shutil.which(os.environ.get("GODOT", "godot")):
        sys.exit("no godot on the path: source tools/cloud/setup.sh first")
    out = args.out.resolve()
    shots = out / "shots"
    shots.mkdir(parents=True, exist_ok=True)
    whole = True
    if not args.sheets_only:
        for chapter in only:
            for old in SHOTS_OF[chapter]:
                (shots / f"{old}.jpg").unlink(missing_ok=True)
        with ThreadPoolExecutor(args.jobs) as pool:
            whole = all(list(pool.map(lambda c: play(c, shots, args.scan), only)))
    tiles, listed, missing = [], [], []
    for number, (name, words) in enumerate(SHOTS, 1):
        numbered = out / f"critics_game_{number:02d}.jpg"
        numbered.unlink(missing_ok=True)
        if (shots / f"{name}.jpg").exists():
            shutil.copyfile(shots / f"{name}.jpg", numbered)
            tiles.append((number, numbered))
            listed.append(f"{number:02d}  {words}")
        else:
            missing.append(f"{number:02d} {name}")
    (out / "critics_game_list.txt").write_text("\n".join(listed) + "\n")
    half = (len(SHOTS) + 1) // 2
    for i, part in enumerate([[t for t in tiles if t[0] <= half], [t for t in tiles if t[0] > half]], 1):
        path = out / f"critics_game_sheet_{i}.jpg"
        path.unlink(missing_ok=True)
        if part:
            sheet(part, path)
    print(f"{len(tiles)} of {len(SHOTS)} pictures in {out}" + (", missing: " + ", ".join(missing) if missing else ""))
    return 0 if whole and not missing else 1


SHOTS_OF = {
    "start": ["title", "options", "new_campaign", "first_operative", "city_first_evening", "jack_in", "street", "street_overview", "room_before_the_fight", "fight", "victory", "reward"],
    "run": ["shop", "stash", "way_out", "run_reward", "city_after_a_win"], "panels": ["crew", "talents", "hq_table", "hq_root", "pause"],
    "raid": ["raid_announced", "raid_planning", "raid_combo", "raid_end"], "end": ["campaign_file"]}

if __name__ == "__main__":
    sys.exit(main())
