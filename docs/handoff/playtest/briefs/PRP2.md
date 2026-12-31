# PRP2: every own wedge acts, pointed wedges act twice (CB22, designer ruling 2026-11-26 option B)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md and combat.md
Record: DECISIONS "2026-11-26 Designer rulings: pointers B, netrun reward, bench, bots" (designer: "Option B for the wedges all acting
and pointers twice. Only the pointers is too limited, and doubling that is just strange."); DECISIONS "PRP1" (what is built now: only
pointed own wedges act, numbers x2 via b_pointer_config). Base: port-campaign-b (sha in the prompt).

Owns: the fight rules (resolver, forecast, fight state), b_pointer_config (replace empower_mult by the act-twice rule; keep a knob for the
      number of pointed activations, default 2), the fight view (icons, outline), PSA1 playback as far as the new order needs, tests and
      goldens (legacy goldens keep the old rule under proto_replay).
Not:  corp-side rules (corp wedges act as now), balance tuning, city, netrun, screens.

Items
1. Rule: every own (player-held) wedge fires its normal action once each turn; a wedge under a pointer fires it twice (two separate
   activations, each resolved fully, in a fixed order: resolution order as today, the pointed second activation right after its first;
   ties by segment id). No x2 numbers. Write the exact order in DECISIONS "PRP2" with two worked examples.
2. Remove the PRP1 empowered-number path (or set it to 1) and the big / small icon swap; instead: every acting wedge outlined, pointed ones
   marked "x2" (activations) clearly.
3. Forecast = result (hover forecast shows both activations); SEND IT playback plays each activation (test_psa1_send_play stays green).
4. Fights still finish for bots; report how much shorter the bot fights get (turns to win, before / after, over the fixture fights) in
   DECISIONS so the designer can see the balance shift. Do not retune.
5. New golden; jump starts green; schema smoke + validate_content.

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_prp1_pointer_empower (update it), test_psa1_send_play,
test_deface_look, test_ptk1_fight_pen, test_ptb1_fight_input, test_js1_jump_starts, test_campaign_golden, test_street_golden,
test_takeover_golden_fights, test_takeover_end_turn, test_takeover_ops, test_takeover_effects, test_raid_route; no full suite.
Done when: 1-5 hold; sheet D:/rc_tmp/port_b/prp2/prp2_sheet.png (wheel with all acting wedges outlined, a pointed x2 wedge, the hover
forecast, 3-4 frames of the SEND IT playback showing a double activation); commit(s) on port-b/prp2.
Stop when: 2.5 h -> HANDOFF.  Report: the RESULT block of common.md, <= 15 lines.
