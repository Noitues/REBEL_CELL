# FWB42: four-wedge fight header + wordless legend (art NF28, audit S6)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb42 in NEW worktree D:/rc_tmp/fwb42/wt. Pattern: FWB39.
Designer 2026-12-11 picked direction C ("1C", art-pass DECISIONS "fight header C, weapon cards A restyled, ... (NF28-NF31)").
Kit: D:/rc_art/art-pass @ 80060a37, docs/handoff/art_fw1/port/refs/fight_header/ (tab, ring_f1..6, tape, pic_* / arrow_*
png 1x + @2x + svg; fight_header.json: positions in 1280x720 px, fonts, colors, shrink rule; golden/ 3 composites);
README "NF28 fight header"; compositor tools/art_pipeline/port_export/export_nf28.py. Read with `git -C D:/rc_art/art-pass
show`; never edit art.
Look: big Anton enemy name on the wall, no plate (one line at 44 px; advance w > 340 px -> size = floor(44*340/w), so
QUARANTINE WARDEN = 38 px); a calendar tab with the turn number; a ring with the corp wedge count; the signature on hazard
tape (9-slice, width grows with the word); the SEND IT legend wordless and always on (tail picto, arrow, head picto).
Legend arrows drawn with the wheel's own arrow stroke (the arrow pngs are references only). Glow = a LabelSettings shadow.
Items:
1. Import the kit as is into assets/fw/kit/fight_header/ (FwKit.load_png / res:// that ship in a .pck).
2. Replace the header box ("NORMAL . TURN 1 . CORP WEDGES 6 / SIGNATURE VIRUS") and the 4-line text legend in the
   four-wedge fight view with the NF28 header + legend, every value from fight_header.json (no literals). The guided fight's
   "SKIP GUIDE" and the boss / assist panels (FWB37) keep their places; if one collides with the new header, move it by
   the smallest amount and say so.
3. Tests: the shrink rule over every enemy name in the content (one line, size per rule); tape width grows with the
   signature word; the turn tab and ring read the fight state; the legend has no Label text.
4. Parity: captures for the 3 golden fights vs golden/ (tools/run_windowed.py only, muted); sheet
   D:/rc_tmp/fwb42/parity_sheet.png with numbers; plus one capture each for the guided fight and AUTOCLAVE.
5. DECISIONS "2026-12-11 FWB42".
Owns: the four-wedge fight header / legend view, imported files, tests. Not: rules, art content, other screens.
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; parity sheet exists, misses listed with crops.
Stop when: 2 h or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, parity numbers, sheet path, any panel moved.
