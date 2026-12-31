# Art slice PZ2L: the real-city netrun, look match against today's plate

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Worktree: D:/rc_art/pz2_look (branch art/pz2-look, base bc2ecfa6e = port-campaign-b with PZ2A-D merged behind the city_config
flag zr_pz2_on, off by default). Round tag: PZ2L
Request: build ART PZ2-LOOK (designer 2026-11-28 answer 4A: "once 1-3 are in, the look match against today's plate goes to
art-pass"). Read: DECISIONS "2026-11-28 Designer: the netrun is the final stretch of real street before the target" (real
buildings only, no invented facades, gaps ok, overview then a focus camera on the current + next columns), "2026-11-28
Designer answers on the PZ2C sheet" (rows band, readable overview markers, a LIGHT tower dim), the earlier "look and feel
like the diorama today"; docs/handoff/STATE_city_pz2.md; DECISIONS PZ2A-PZ2D. Code: NetrunLotSlice / CityNetrunLot /
b_street_view framings. Capture: tools/b_capture/pcn1_capture --step (see STATE). Latest sheet:
D:/rc_tmp/port_b/pz2d/pz2d_sheet.png (col 1 = today's plate = the look target).
Gaps (coordinator): in the focus framings the rooms are a thin strip at the bottom and lit tower walls fill ~70 % of the
frame (plate: mostly rooms, a little street and sky); the overview reads as a wall of towers with tiny markers; the tower
dim is barely visible (keep it light, but rooms must lead); rooms lack the plate's warmth and interior detail.
Owns: netrun look in the real city: framing values (city_config / content config), NetrunLotSlice / CityNetrunLot look
code (room interiors, warmth, palette, the tower dim), shaders they use, a look lab, tests for them.
Not: the wall dissolve, pen and stickers on the 3D rooms (build's PZ2 S6-S8), scripts/core, scripts/state, the street
rules (which lots / columns), raid code. Keep the flag behaviour (off = today's plate unchanged).

## Items (one commit each)
- PZ2L.1 Focus framing: rooms lead. The current + next columns' rooms fill most of the frame (about 60-70 %), a band of
  street below and a sliver of tower / sky above, like the plate; inside the rulings (real buildings, no invented facades).
- PZ2L.2 Overview: reads as the run's street, not a wall of towers: frame lower and closer on the rows band, readable
  room markers (the plate's white pen boxes / ROUTER tags scale), towers recede (the light dim, plus depth haze if needed).
- PZ2L.3 Rooms: the plate's warmth and interior detail: warm interior light spilling out, props / silhouettes of
  furniture and racks (no people), varied per room type, lit window frames; palette matched to the plate (sample both).
- PZ2L.4 Tower dim: visible but light (towers clearly behind the rooms; never black), tuned on the sheet.
- PZ2L.5 Sheet D:/rc_tmp/critic/world/pz2l/pz2l_sheet.png: for seeds 7, 11, 5: plate | PZ2D | PZ2L overview | PZ2L focus
  1-2 | PZ2L focus 3-4, at 1920x1080 in place (flag on). Looked at. DECISIONS line. Seam changes as commits on this branch
  (build merges the branch) or a patch if they touch build-owned views; say which.

Done when: QUICK `python tools/dev/check.py pre --base bc2ecfa6e` green; PZ2 tests (test_*pz2*, test_city3d_*) green at
-j 2; schema smoke + validate_content green; the sheet exists; flag off unchanged (one capture to prove it); tree clean.
Godot: windowed under D:/rc_tmp/critic/godot_slot3.lock; at most 2 headless.
Stop when: 3 h, or 30 min without progress -> HANDOFF.
Report: RESULT block, 12 lines or fewer, with the sheet path and the framing numbers before/after.
