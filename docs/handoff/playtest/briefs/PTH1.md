# PTH1: HQ look (HQ1, HQ2, HQ4, HQ6, HQ7, HQ8; designer review 2026-11-25)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md rows HQ1-HQ10 (read word for word); DECISIONS "Designer review 2026-11-25",
"Designer rulings: cobalt cost pen, no over-cap, no HQ STASH door, BUILD / DEPOT and WEAPON ORDER parked". Standing look: no black
circles, no black grease pen; credits in red pen "$N" via BCostPen; sticker RAM cost = cobalt number. Kit first: scripts/ui/kit.
Base: port-campaign-b (sha in the prompt).

Owns: the HQ screens under scripts/ui/b (crew panel, workshop, city services, /root wheel, talents -> dossier), their look knobs,
      captures under tools/b_capture, the tests they move.
Not:  rules (scripts/core, scripts/state); BUILD, DEPOT / VAULT and WEAPON ORDER (parked: leave them exactly as they are); RECRUIT
      (HQ9: leaves the HQ later with its own design; leave it where it is now); mainframe, stash, city.

Items
1. HQ1 WORKSHOP: remove "+1 STAR 20 cr"; add a STAR sticker among the device stickers; remove the pen circle + 20 under each sticker;
   grease pen "20 Credits" (red, per BCostPen) beside the WORKSHOP sticker. Same moves as now.
2. HQ2 CITY SERVICES: each service is a sticker, not a text row; its credit cost un-circled and bigger (red "$N"); READY becomes a big
   pen checkmark.
3. HQ4 /root wheel: more texture in the wedges, animated like code rain (scrolling ASCII of varied brightness), shader-based, cheap,
   deterministic look (no RngService needed for a view shader; no gameplay randomness).
4. HQ6: remove the NEXT RAID panel.
5. HQ7 CREW panel: extends down into NEXT RAID's old area; shows all 4 crew slots (crewPlaces), empty ones as dotted outlines holding
   a BOT icon.
6. HQ8: the TALENTS button becomes DOSSIER, opening a reference screen with tabs (operatives, talents, weapons, stickers, implants)
   built from the existing content data; selecting a crew member still shows its talents as now. Keep it simple and readable.
7. Sweep the HQ for black circles and black pen (the kept list in DECISIONS BC1 stays: HQ lock discs, class badges, roster slot lock).
Values in look resources; no magic numbers; new strings exported. DECISIONS entry "PTH1".

Checks: QUICK=1 commits + run_tests --select (repeat the flag) over every test you touch plus test_sc1_hq_screens,
test_s8b_hq_flow, test_b_screens_flow, test_js1_jump_starts, test_visual_lint_static, test_b_campaign_mouse; no check.py pre, no full
suite. Captures via tools/run_windowed.py, one windowed Godot at a time (`-- --jump=hq_ready` reaches the HQ). Before handing back:
godot_procs --kill-mine AND no run_tests.py of yours left.
Done when: 1-7 hold; sheet D:/rc_tmp/port_b/pth1/pth1_sheet.png (HQ before / after; workshop; city services; /root wheel frame pair
showing the rain moves; crew panel with empty BOT slots; DOSSIER open on two tabs); commit(s) on port-b/pth1.
Stop when: 2.5 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
