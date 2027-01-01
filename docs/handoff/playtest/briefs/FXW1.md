# FXW1: wire the ART-FX1 follow-ups (designer "Ship to build" 2026-11-28)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md and rules.md
Record: DECISIONS "2026-11-28 ART-FX1 shipped to build"; docs/handoff/art_fx1/FX_ship_seams.patch header (every call site, strings,
hooks to add); docs/handoff/art_fx1/ANIMATION_PHILOSOPHY.md (approved), FEEDBACK_R1.md; docs/handoff/fx/FX0_inventory.md.
Art owns scripts/ui/kit/fx/* (do not edit; report bugs). Base: port-campaign-b (sha in the prompt).

Owns: the hooks in game screens (HUD, fight view, notebook hosts), strings, the resolver events (scripts/core takeover resolver: new
      trace entries only; results unchanged), tests.
Not:  raid FX (paused), the kit's look.

Items
1. Strings: STILL AT LARGE, TARGET CAPTURED, CAPTURED, x2 (strings.csv re-exported).
2. HUD: credits / crew / heat changes call FxFamNumberPop with hud_ctx on the HUD sticker.
3. crew_death: an operative lost calls the kit's crew_death effect where it is shown (reward / roster / map as the patch header says).
4. Resolver events (rules): a hit stopped by a seal or BULWARK, a FIREWALL damage cut, TIME BOMB / LOCK countdown ticks and status
   expiry each add a trace entry; BFightPlay plays them through the kit. Board results unchanged: preview = result and seeded replays
   identical (test_psa1_send_play, goldens).
5. Notebook page turns: PNC1's NotebookStage / spreads call FxESeams.book / turn (left / right).
6. Motion off / headless: end states at once; MotionSkip lands them.
DECISIONS entry "FXW1".

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_psa1_send_play, test_pcn2_cine, test_deface_look,
test_ptk1_fight_pen, test_ptb1_fight_input, test_prp1_pointer_empower, test_takeover_golden_fights, test_takeover_end_turn,
test_campaign_golden, test_pnc1_notebook_pages, test_pna1_notebooks, test_js1_jump_starts, test_b_screens_flow; no full suite.
Done when: 1-6 hold; sheet D:/rc_tmp/port_b/fxw1/fxw1_sheet.png (one 4-frame strip per new hook); commit(s) on port-b/fxw1.
Stop when: 2.5 h or low context -> commit, HANDOFF.  Report: the RESULT block, <= 15 lines.
