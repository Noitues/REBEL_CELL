# FWB47: SEND IT, OPERATIVE and energy as the plate's stickers

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb47 in NEW worktree D:/rc_tmp/fwb47/wt. Pattern: FWB42.
Designer 2026-12-11: "When did Send It button change to the crappy orange and black? Used to be a super stylized
sticker." then "Yes, both" (art-pass a5803569, DECISIONS "SEND IT sticker missing in Godot; port the stickers and audit kit
vs game"). Cause: scripts/ui/fw/fw_fight_view.gd has drawn SEND IT as a StyleBoxFlat button since FWB7 (0d5e982b8); the
OPERATIVE panel and the energy pips are flat too.
Target: the combat plate D:/rc_art/art-pass @ a5803569, docs/handoff/art_fw1/port/refs/wheel/idle.png (in
APPROVED_PLATES), UI layer refs/vector/wheel/idle/ui.svg. Read with `git -C D:/rc_art/art-pass show`; never edit art.
Items:
1. SEND IT: the plate's tilted torn-paper sticker, yellow spray, stencil letters, white paper rim. Keep every state it has
   today (hover, pressed, disabled, the guided-fight forced state, the RAIDUX1 confirm path if shared) in the sticker
   language: lift on hover, press down, dimmed paper when disabled. Stickers never go holo.
2. OPERATIVE panel: the tilted torn-paper panel with the heart, lives and free-loss shields (the M4FIX operative value).
3. Energy: the plate's pip style.
4. Draw from ui.svg as is (rasterize the svg layers through the kit path the four-wedge kit uses, or as Godot vector
   draws). If a part is not drawable as is, STOP on that part, list it (which element, why), keep the rest going, and the
   coordinator asks art-pass for pngs or a recipe.
5. Tests: the button keeps its signals and states (hover / pressed / disabled / forced) and its hit area; the OPERATIVE
   panel and pips read the fight state; no Label clipped.
6. Parity: the idle fight vs idle.png in the SEND IT, OPERATIVE and energy regions (tools/run_windowed.py only, muted);
   sheet D:/rc_tmp/fwb47/parity_sheet.png with per-region numbers.
7. DECISIONS "2026-12-11 FWB47".
Owns: the fight view's SEND IT / OPERATIVE / energy pieces, imported files, tests. Not: rules, art content, other screens.
Done when: `check.py pre --base <BASE>` green; selected tests (fwb, guided, m4fix) 0 failing; parity sheet exists and
every reported file is on disk.
Stop when: 2 h or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, per-region parity, parts not drawable as is.
