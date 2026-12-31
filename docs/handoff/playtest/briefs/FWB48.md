# FWB48: fight UI sticker finish (art NF45, FWB47 follow-up)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE> (after STFX1). NEW branch port-b/fwb48 in NEW worktree D:/rc_tmp/fwb48/wt. Pattern: FWB47.
Art-pass answer to FWB47's three asks. Kit: D:/rc_art/art-pass @ 37f0f9c66, refs/fight_ui/ (png 1x + @2x per layer,
fight_ui.json); README "NF45 fight UI stickers"; compositor + check export_nf45.py. Read with `git -C D:/rc_art/art-pass
show`; never edit art.
Items:
1. SEND IT lettering: use the baked letters with the f14_sp1 mottle (recipe numbers in the json) instead of solid ink.
2. FREE LOSSES and ENERGY n/m: ShareTechMono per fight_ui.json (font, size, placement; baked where the kit bakes them;
   the live energy count still reads the fight state). Oxanium stays out (overnight default, art-pass DECISIONS).
3. Shadows: the kit's gaussian shadow pngs per sticker (dx 1.5, dy 3, std 2, opacity 0.6), the energy pips too; drop
   FWB47's linear-ramp approximation. Keep STFX1's lift / shadow growth working on top.
4. Tests: FWB47's and STFX1's tests stay green; the energy label reads the state; no Label clipped.
5. Parity rerun of FWB47's three regions vs idle.png (tools/run_windowed.py only, muted), at the plate's resolution if
   possible (say if upscaled); sheet D:/rc_tmp/fwb48/parity_sheet.png with per-region numbers; every file on disk.
6. DECISIONS "2026-12-11 FWB48".
Owns: FwSendSticker, FwOperativePlate, the pips, fight_ui kit files, tests. Not: rules, art content.
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; parity sheet exists.
Stop when: 90 min or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, per-region parity before (FWB47) and after.
