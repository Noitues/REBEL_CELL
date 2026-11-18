"""Critic loop (art, 2026-11-17), UI lane: captures one round of the UI screen groups and writes its manifest.

Runs each capture tool once, one windowed Godot at a time, through tools/run_windowed.py at 1920x1080 (the
critic_hires wrapper sets Settings.resolution and mounts the tool), into <out>/_stage/<tool>/, then copies the shots
named in SHOTS to <out>/<group>_<NN>_<state>.png, writes <out>/manifest.json
([{file, group, state, refs, source}]) and <out>/refs_sheet_<group>.jpg (the group's reference plates tiled, PIL,
max 2400 px wide). Every tool replays a fixed seed / golden save and holds or seeks the clocks its shots depend on,
so a later round recaptures the same states.

    python tools/critic/run_ui_round.py --out D:/rc_tmp/critic/ui/r0
    python tools/critic/run_ui_round.py --out D:/rc_tmp/critic/ui/r1 --tools fight,sc3      # some tools only
    python tools/critic/run_ui_round.py --out D:/rc_tmp/critic/ui/r1 --no-capture           # manifest + sheets only

Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
CONCEPTS = Path("D:/rc_art/art-pass/docs/concepts")
HIRES = "res://tools/critic/critic_hires.tscn"
TIMEOUT_S = 1500

# tool key -> the tool scene the wrapper mounts
TOOLS: dict[str, str] = {
    "fight": "res://tools/critic/critic_fight_capture.tscn",
    "sc3": "res://tools/b_capture/b_sc3_capture.tscn",
    "sc2": "res://tools/b_capture/b_sc2_capture.tscn",
    "g3": "res://tools/b_capture/b_g3_capture.tscn",
    "hq": "res://tools/critic/critic_hq_capture.tscn",
    "sc1": "res://tools/b_capture/b_sc1_capture.tscn",
    "look": "res://tools/b_capture/b_look_capture.tscn",
    "sc3b": "res://tools/b_capture/b_sc3b_capture.tscn",
    "end": "res://tools/critic/critic_end_capture.tscn",
}


def ref(*parts: str) -> str:
    return str(CONCEPTS.joinpath(*parts)).replace("\\", "/")


V3 = ("takeover_board", "v3")
DF3 = ("takeover_board", "inspiration", "rendered")
B107 = ("screens_b107",)
T6 = ("transitions", "v6", "plates")
# Reward A2 (designer pick, 2026-11-17): the alternative's frames, outside the concepts tree
A2 = Path("D:/rc_tmp/critic/alts/reward_n")


def a2(name: str) -> str:
    return str(A2 / name).replace("\\", "/")


# Shop C2 (designer pick, 2026-11-17): the street stall alternative
C2 = "D:/rc_tmp/critic/alts/shop/alt_C2.png"



# (group, state, tool, stage file stem (or several: the first that exists), refs)
SHOTS: list[tuple[str, str, str, list[str], list[str]]] = [
    ("fight", "rest", "fight", ["fight_rest"], [ref(*V3, "v3_board.png"), ref("card_icons", "fight_hand_after.png")]),
    ("fight", "forecast_hover", "fight", ["fight_forecast_hover"], [ref(*V3, "v3_forecast.png")]),
    ("fight", "worm_held_picks", "fight", ["fight_held_picks"], [ref(*V3, "v3_worm.png"), ref(*V3, "v3_play.png")]),
    ("fight", "cannot_stick", "fight", ["fight_cannot_stick"], [ref(*DF3, "df3_invalid.png"), ref(*V3, "v3_play.png")]),
    ("fight", "resolve_mid_step", "fight", ["fight_resolve_mid"], [ref(*V3, "v3_resolve.png")]),
    ("fight", "page_flip", "fight", ["fight_page_flip"], ["D:/rc_tmp/critic/alts/fight_clash/alt_A4_flip.png"]),
    ("fight", "win", "fight", ["fight_win"], [ref(*V3, "v3_win.png")]),
    ("reward", "router_first_fight", "fight", ["reward_page"],
     [ref(*B107, "netrun_reward_a.png"), ref("card_icons", "reward_router_before_after.png")]),
    ("reward", "bits_to_purse_deck_early", "fight", ["reward_bits_early"], [ref(*T6, "t4_w6.jpg"), ref(*T6, "t4_w5.jpg")]),
    ("reward", "bits_to_purse_deck_mid", "fight", ["reward_bits_mid"], [ref(*T6, "t4_w6.jpg")]),
    ("reward", "bits_to_purse_deck_late", "fight", ["reward_bits_late"], [ref(*T6, "t4_w6.jpg"), ref(*T6, "t4_w7.jpg")]),
    ("reward", "router", "sc3", ["01_router"], [a2("alt_A2_router.png"), ref(*B107, "netrun_reward_a.png")]),
    ("reward", "elite", "sc3", ["02_elite"], [a2("alt_A2.png"), a2("alt_A2_implants.png"), ref(*B107, "netrun_reward_b.png")]),
    ("reward", "terminal_hurt", "sc3", ["03_terminal"], [a2("alt_A2_terminal.png"), ref(*B107, "netrun_reward_c.png")]),
    ("reward", "terminal_full_health", "sc3", ["04_terminal_full_health"], [a2("alt_A2_terminal.png")]),
    ("reward", "rack_mid", "sc3", ["05_rack_mid"], [a2("alt_A2_rack.png"), ref(*B107, "netrun_reward_d_mid.png")]),
    ("reward", "rack_final", "sc3", ["06_rack_final"], [a2("alt_A2_rack.png"), ref(*B107, "netrun_reward_d_final.png")]),
    ("reward", "loss_printout_runner_lost", "sc3", ["07_lost_runner", "08_lost_runner"],
     [ref("transitions", "netrun_fail", "C_trace_printout.png")]),
    ("reward", "loss_printout_safety_net", "sc3", ["07_lost_safety_net", "08_lost_safety_net"],
     [ref("transitions", "netrun_fail", "C_trace_printout.png")]),
    ("reward", "field_supply", "sc2", ["b_field_supply"],
     [ref(*B107, "raid", "raid_b_setup_armory.png"), ref("raid_v3", "r3_shop.png")]),
    ("reward", "field_supply_weapon_held", "sc2", ["b_held", "b_held_replace_support"],
     [ref(*B107, "raid", "raid_b_setup_armory.png"), ref("raid_v3", "r3_shop.png")]),
    ("reward", "field_supply_resupply", "sc2", ["d_resupply"],
     [ref(*B107, "raid", "raid_b_setup_armory.png"), ref(*B107, "raid", "raid_d_site_falls.png")]),
    ("reward", "mainframe_shop_c2", "fight", ["shop_c2"], [C2]),
    ("reward", "mainframe_shop", "g3", ["00_shop"], [ref("round33_shop", "shop_v3_layout.png"), ref("round34_firmware_daemons", "shop_v5.png")]),
    # SC5b: a page with an implant offer is shot on its programs page first (then the implant page under the old stem)
    ("reward", "router_programs", "sc3", ["01_router_programs"], [a2("alt_A2.png")]),
    ("reward", "elite_programs", "sc3", ["02_elite_programs"], [a2("alt_A2.png")]),
    ("reward", "rack_mid_programs", "sc3", ["05_rack_mid_programs"], [a2("alt_A2_rack.png")]),
    ("reward", "rack_final_programs", "sc3", ["06_rack_final_programs"], [a2("alt_A2_rack.png")]),
    ("hq", "recruit", "hq", ["recruit"], [ref(*B107, "hq_recruit.png")]),
    ("hq", "recruit_cant_afford", "hq", ["recruit_cant_afford"], [ref(*B107, "hq_recruit.png")]),  # unreachable (no paid hire)
    ("hq", "recruit_no_offer", "hq", ["recruit_no_offer"], [ref(*B107, "hq_recruit.png")]),
    ("hq", "weapons_stash", "hq", ["weapons"], [ref(*B107, "hq_weapons.png"), ref("glyphs_hq", "glyph_sheet.png")]),
    ("hq", "weapons_bought_sold", "hq", ["weapons_bought_sold"], [ref(*B107, "hq_weapons.png"), ref("glyphs_hq", "b108_sheet.png")]),
    ("hq", "weapons_cant_afford", "hq", ["weapons_cant_afford"], [ref(*B107, "hq_weapons.png")]),
    ("hq", "talents_dossier", "hq", ["talents_dossier"], [ref(*B107, "hq_talents.png")]),
    ("hq", "talents_pick_waiting", "hq", ["talents_pick_waiting"], [ref(*B107, "hq_talents.png")]),
    ("hq", "defense_over_map", "hq", ["defense"], [ref("round42_hq_room", "hq_actions.png"), ref("round42_hq_room", "hq_room.png")]),
    ("hq", "defense_stage3", "hq", ["defense_stage3"], [ref("round42_hq_room", "hq_actions.png"), ref("round42_hq_room", "hq_room.png")]),
    ("hq", "damage_stage_0", "look", ["hq_stage_0"], [ref("round42_hq_room", "hq_room.png")]),
    ("hq", "damage_stage_1", "look", ["hq_stage_1"], [ref("round42_hq_room", "hq_room.png")]),
    ("hq", "damage_stage_2", "look", ["hq_stage_2"], [ref("round42_hq_room", "hq_room.png")]),
    ("hq", "damage_stage_3", "look", ["hq_stage_3"], [ref("round42_hq_room", "hq_room.png")]),
    ("hq", "damage_stage_4", "look", ["hq_stage_4"], [ref("round42_hq_room", "hq_room.png")]),
    ("end", "won_memo", "look", ["end_won"], [ref("solace_endscreens", "d1_win.png")]),
    ("end", "lost_memo_arriving", "end", ["lost_memo_arriving"], [ref("solace_endscreens", "d1_lose.png")]),
    ("end", "lost_memo", "end", ["lost_memo"], [ref("solace_endscreens", "d1_lose.png")]),
    ("end", "won_in_game", "end", ["won_in_game"], [ref("solace_endscreens", "d1_win.png")]),
    ("end", "lost_in_game", "end", ["lost_in_game"], [ref("solace_endscreens", "d1_lose.png")]),
    ("end", "dossier_arriving", "sc3b", ["01_dossier_arriving"], [ref(*B107, "loss_printout.png")]),
    ("end", "dossier", "sc3b", ["02_dossier"], [ref(*B107, "loss_printout.png")]),
]

GROUPS = ["fight", "reward", "hq", "end"]
SHEET_W = 2400
COLS = 3
PAD = 12
LABEL_H = 34


def run_tool(key: str, stage: Path, logs: Path) -> int:
    out = stage / key
    if out.exists():
        shutil.rmtree(out)
    out.mkdir(parents=True)
    log = logs / f"{key}.log"
    cmd = [sys.executable, str(ROOT / "tools" / "run_windowed.py"), "--log", str(log), "--timeout", str(TIMEOUT_S), "--",
           "--resolution", "1920x1080", HIRES, "--", f"--tool={TOOLS[key]}", f"--out={out.as_posix()}"]
    print("run:", " ".join(cmd), flush=True)
    return subprocess.call(cmd, cwd=str(ROOT), timeout=TIMEOUT_S + 120)


def write_sheet(group: str, refs: list[str], path: Path) -> None:
    from PIL import Image, ImageDraw, ImageFont
    cell_w = (SHEET_W - PAD * (COLS + 1)) // COLS
    thumbs: list[tuple[Image.Image, str]] = []
    for r in refs:
        p = Path(r)
        if not p.exists():
            continue
        im = Image.open(p).convert("RGB")
        h = round(im.height * cell_w / im.width)
        label = str(p.relative_to(CONCEPTS)) if p.is_relative_to(CONCEPTS) else p.name
        thumbs.append((im.resize((cell_w, h), Image.LANCZOS), label.replace("\\", "/")))
    if not thumbs:
        return
    rows = [thumbs[i:i + COLS] for i in range(0, len(thumbs), COLS)]
    row_h = [max(t[0].height for t in row) + LABEL_H for row in rows]
    sheet = Image.new("RGB", (SHEET_W, sum(row_h) + PAD * (len(rows) + 1)), (24, 24, 28))
    draw = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("arial.ttf", 22)
    except OSError:
        font = ImageFont.load_default()
    y = PAD
    for row, h in zip(rows, row_h):
        x = PAD
        for im, label in row:
            sheet.paste(im, (x, y))
            draw.text((x + 4, y + im.height + 6), label, fill=(230, 230, 230), font=font)
            x += cell_w + PAD
        y += h + PAD
    sheet.save(path, quality=88)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True, help="round dir, e.g. D:/rc_tmp/critic/ui/r0")
    ap.add_argument("--tools", default=",".join(TOOLS), help="comma list of tool keys to run: " + ",".join(TOOLS))
    ap.add_argument("--no-capture", action="store_true", help="only copy from the stage, write manifest and sheets")
    ap.add_argument("--groups", default=",".join(GROUPS),
                    help="groups to (re)write; the round's manifest keeps the other groups' entries as they are")
    a = ap.parse_args()
    groups = [g for g in a.groups.split(",") if g]
    out = Path(a.out)
    stage = out / "_stage"
    logs = out / "_logs"
    stage.mkdir(parents=True, exist_ok=True)
    logs.mkdir(parents=True, exist_ok=True)
    status: dict[str, int] = {}
    if not a.no_capture:
        for key in [k for k in a.tools.split(",") if k]:
            status[key] = run_tool(key, stage, logs)
            print(f"tool {key}: exit {status[key]}", flush=True)
    manifest: list[dict] = []
    old = out / "manifest.json"
    if old.exists():
        manifest = [e for e in json.loads(old.read_text(encoding="utf-8")) if e["group"] not in groups]
    missing: list[str] = []
    n_of: dict[str, int] = {}
    for group, state, tool, stems, refs in SHOTS:
        if group not in groups:
            continue
        # the number is the row's place in its group (shot or not), so a stem never changes between rounds
        n_of[group] = n_of.get(group, 0) + 1
        src = next((stage / tool / f"{s}.png" for s in stems if (stage / tool / f"{s}.png").exists()), None)
        if src is None:
            missing.append(f"{group}/{state} ({tool}: {', '.join(stems)})")
            continue
        name = f"{group}_{n_of[group]:02d}_{state}.png"
        shutil.copyfile(src, out / name)
        manifest.append({"file": str(out / name).replace("\\", "/"), "group": group, "state": state, "refs": refs,
                         "source": f"{TOOLS[tool]} :: {src.name}"})
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    for g in groups:
        seen: list[str] = []
        for e in manifest:
            if e["group"] == g:
                for r in e["refs"]:
                    if r not in seen:
                        seen.append(r)
        write_sheet(g, seen, out / f"refs_sheet_{g}.jpg")
    print(f"manifest: {out / 'manifest.json'} ({len(manifest)} shots)")
    for m in missing:
        print("MISSING:", m)
    for k, v in status.items():
        print(f"tool {k}: exit {v}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
