# AV1: bench assists on screen + SV1 / PTT2 leftovers + one capture sheet for all of G1-G3

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b after the SY30 merge (sha in the launch prompt). Rules record: DECISIONS "2026-12-01 SY30", "SV1".
Reuse first: scripts/ui/kit (stickers, chips, buttons, TextDb), the "Active from talents" plaque (fight) and
BRaidTalentPanels (raid), BWheel2Pickers. No new art. Red stays reserved. No walls of text: one short line each.
Owns: scripts/ui (fight view, raid planning view, HQ screen layout, shop / offer chips, roster book), TextDb +
strings.csv, view flow tests, captures. Not: scripts/core rules (read only), art assets.

Items:
1. "Bench assists" panel beside "Active from talents" on the FIGHT screen only (designer 2026-12-01: assists are netrun-only;
   the raid side goes off in prototype G4, so no raid planning panel): name, class, the line
   with riders, uses left, one button per target, dimmed with its reason (WHY_* codes worded via TextDb).
   Fight: s.cfg.assists["list"], TakeoverAssist.targets(s, oid), TakeoverAssist.left / why, TakeoverAssist.forecast(s,
   K, oid, i) -> {state, ev.took, end} shown on hover (preview = result), move assist:OID@WEDGE.
2. SV1 leftovers: implant carrier line on the shop / offer chips and the roster book (c.carrier_of(k)).
3. PTT2 leftovers: the SECOND HOLSTER / MENDER panel must not overlap crew slots at 1280x720; the raid talent panels sit
   at the top of the raid info.
4. Flow tests per screen touched (the view's own bot / driver plays an assist in a fight).
5. ONE capture sheet (tools/run_windowed.py, one windowed Godot) for the designer covering G1-G3 in the build: the
   wheel with a full sheet, the fight with talents + assists panels and an assist hover forecast, raid planning with
   talent panels, the doctrine page, an implant chip with its carrier (shop and reward), the SUPPLY LINES head
   line, the raid card with EARLY WARNING, the HQ price pills, the HQ picker panel. Label every frame in plain words.
Done when: `check.py pre --base <launch sha>` green; test_sy30_g3_fight, test_sv1_g2_screens,
test_ptt2_wheel2_view and the new tests pass (one --select per name); sheet at D:/rc_tmp/captures/av1/sheet.png.
Stop when: 2.5 h or 150k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines, with the sheet path.
