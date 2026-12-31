# FWB15: four-wedge in-game art review (designer 2026-12-08 B2 "still want to do an in game art review")

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ a93099a14 (port-fw + FWB14 merged). Work on a NEW branch port-b/fwb15 in a NEW worktree
D:/rc_tmp/fwb15/wt. Pattern: FW8 / FWB6-FWB8 briefs (kit refresh, run_windowed captures, sheets).
Items:
1. Kit: refresh tools/fw_lab/kit from D:/rc_art/art-pass @ 9d26878e, docs/handoff/art_fw1/port (art NF1 + NF2: all 85 v21
   card faces, EXPOSED_V21 = a proposal for EXPOSED, card 87, "proposal_for"; picto_POWERS / picto_TOXIN in refs/icons). The
   65 locked faces are byte-equal there; say if any differ here. Read with git -C D:/rc_art/art-pass show / archive; never
   commit in that clone.
2. Faces: the fight scene draws the kit face for every card that had a placeholder (AMP, OVERCLOCK, RANGE, SPIKE, the 14
   uniques, GLITCH, WEAKENED, TOXIN, EXPLOIT, SIDE EFFECT, SHORT CIRCUIT). EXPOSED keeps its locked face; EXPOSED_V21 only
   on the sheet, labelled "proposal".
3. Integrity at scale 15 (FWB14): the player's integrity read on the fight screen fits and reads at 15 (and 1); simplest
   fix in the existing look (e.g. one pip per 3, or a number beside a shorter row); log it.
4. Capture, in the real campaign with the switch on (`--fw`, through tools/run_windowed.py, one window): a street node
   opening a four-wedge fight; the opening hand incl. a unique and GLITCH; a mid SEND IT frame; a corp mode wedge
   (TURRET or SIGNAL); the win and the loss end; the SECOND HOLSTER pick row on the talents panel; integrity at 15 and low.
   Plus one card-face strip of all 85 faces + EXPOSED_V21 as drawn by Godot. Sheet: D:/rc_tmp/captures/fwb_art/sheet.png
   (labelled frames, 1280x720 source crops), faces strip D:/rc_tmp/captures/fwb_art/faces.png.
5. A one-paragraph list on the sheet's notes (D:/rc_tmp/captures/fwb_art/NOTES.md): what still looks placeholder, what
   differs from the locked look (port-b/fw-lab 2514adf2a stills), the B3d texture gaps still open.
6. DECISIONS "2026-12-08 FWB15" (kit sha, integrity read change).
Owns: tools/fw_lab/kit, scripts/ui/fw, scenes/fw, capture scripts. Not: four_wedge rules, campaign rules, art-pass clone.
Done when: `check.py pre --base a93099a14` green; test_fwb* pass; sheet + faces + NOTES exist.
Stop when: 2 h or 130k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 15 lines, with the sheet paths.
