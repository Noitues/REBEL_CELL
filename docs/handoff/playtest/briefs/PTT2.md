# PTT2: talent wheel 2 on screen (wheel, pickers, active-from-talents lists, prices)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b after the SY28 merge (sha in the launch prompt). Rules record: DECISIONS "2026-12-01 SY28" parts
1-4; designer rulings game-v2 DECISIONS "effects-by-class sheet, round 2" and the wheel rulings ("rings resized, thick
for majors, thin for minors"). Reference: the prototype page's wheel2 screens (tools/proto_web, page v68-3).
Reuse first: scripts/ui/b/talent_wheel_view.gd / _geom.gd / _hit.gd, scripts/ui/kit/hq_stickers (talent pictograms,
stickers), the PT5a close sticker, the DISCARD verb (SY17), TextDb. No new art: ring thickness and radii are geometry
in the existing view, from config (no magic numbers). Red stays reserved.
Owns: scripts/ui (talent wheel view, offer / reward screens, raid info panel, raid HUD procs, map / brief / after /
recruit / nreward pickers), TextDb keys + strings.csv, view flow tests, captures. Not: scripts/core rules (read only),
art assets, other screens.

Items (view NEEDS from SY28):
1. Wheel: at wheel2 1 draw signature core + one THICK major ring (cells 0-2) + two THIN minor rings (cells 3-8), no
   adjacency marks; read BTalentWheelConfigData.major_slots / minor_slots / ring_kinds. Placement clicks build the move
   talent:OID@I@P (MAJOR cell, then the two MINOR cells); legal choices on a full wheel from TalentWheel2.places;
   skip via TalentWheel2.why_skip. Sticker text from w2_talents (text_netrun first; raid line first on the raid
   operative page). wheel2 0 keeps today's wheel exactly.
2. Prices: every shown price calls PriceRules.hag(gs.c, price) (b_offer_view, b_reward_screen) so preview = paid.
3. "Active from talents": in a fight, TalentWheel2.fight_list(op) as a short list; in a raid, one panel per stationed
   operative at the top of the raid info: RaidActs.make(s, K).g1_raid_list(o).
4. Pickers: SECOND HOLSTER (map, safe, brief, after, recruit): gs.holster_keys(op), gs.holster_why, move
   holster:OPID:KEY. MENDER (map, brief, after, nreward; cell doctrine + wheel2): when c.mend_q > 0 one mend:W per
   c.root_dmg wedge, why text gs.cell.mend_why(W).
5. Raid HUD: tick-0 (QUICK DRAW) kills land in the tick-1 frame; procs "CHAIN RUNNER" and "<label> (OVERRIDE)";
   FORTIFIER walls show their floor; relayed device reach via RaidActs.g1_relay(d).
6. A flow test per screen touched; capture pack via tools/run_windowed.py (one windowed Godot): the wheel empty / full /
   a sheet offer, a fight with the list, a raid with the panels, each picker.
Done when: `check.py pre --base <launch sha>` green; test_sy28_wheel2, test_sy28d_moves, test_ptt8_talent_wheel_art,
test_pk1_fixed_stickers and the new flow tests pass (one --select per name); capture sheet at D:/rc_tmp/captures/ptt2/.
Stop when: 2.5 h or 150k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines, with the capture sheet path.
