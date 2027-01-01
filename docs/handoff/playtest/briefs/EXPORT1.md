# EXPORT1: a Windows build that keeps the four-wedge art (alpha audit B3)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/export1 in NEW worktree D:/rc_tmp/export1/wt.
Audit B3 (docs/handoff/gates/ALPHA_AUDIT.md): scripts/ui/fw/fw_kit.gd:7 KIT_DIR = "res://tools/fw_lab/kit", read as raw
files (fw_kit.gd:28,51,108,123,228; fw_card_tex.gd:184 Image.load_from_file(globalize_path(...))), while the Windows
preset excludes tools/* (export_presets.cfg:11); globalize_path of res:// is not a file inside a .pck. Editor is
4.7.2.stable.mono; only non-mono 4.7.2 templates are installed. application/icon="".
Items:
1. Move the four-wedge kit the game reads at runtime (and any other runtime file under tools/, e.g. NF12 stickers in
   tools/fw_lab/kit/vector/wheel/stickers) to a shipped location (e.g. assets/fw/kit), keep tools/fw_lab pointing at
   it, and load through ResourceLoader / FileAccess on res:// paths that work inside a .pck (no globalize_path, no
   Image.load_from_file on res://). Find every runtime read under tools/ (grep scripts/ and scenes/ for res://tools).
2. Templates: if the project needs no C#, say whether the non-mono templates can export it; do NOT download templates
   (that needs the designer). Report exactly what is missing.
3. Icon: set application/icon to an existing project icon if one exists (no new art); else leave it and say so.
4. If templates allow: export once with `godot --headless --path . --export-release "Windows Desktop" <D:/rc_tmp/export1/build/rebel_cell.exe>`
   and start the .exe headless for a smoke check (e.g. a --quit-after / script that loads the fight kit and a card
   texture); report the result. Never launch it windowed outside tools/run_windowed.py.
5. A test that no script or scene under scripts/ or scenes/ reads res://tools/ at runtime.
6. DECISIONS "2026-12-10 EXPORT1".
Owns: the kit location and its loaders (fw_kit.gd, fw_card_tex.gd, any reader), export_presets.cfg, a test.
Not: rules, art content (move files, do not change them).
Done when: `check.py pre --base <BASE>` green; `run_tests --select fwb` 0 failing; the export result reported.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, export result, what is missing.
