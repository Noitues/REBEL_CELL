# RV1: raid view catch-up (wave preview for C5 / C6, implant chips, PRISM beam, notices) + capture sheet

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b (sha in the launch prompt). Records: DECISIONS SY23 (four units), SY24 (eight weapons, six unit
states), "Designer: PRISM laser beam is red (exception)" (SIGN_RED #FF2A2A, PRISM beam only), SY28 (raid notices:
CHAIN RUNNER, OVERRIDE, FORTIFIER floor, RELAY reach, HAGGLER prices), SY29 (implants are netrun-only).
Reuse first: scripts/ui/raid (board look, raid card, work order), scripts/ui/kit, art RU1 / RW1 icons and status pips,
TextDb. No new art. Red only for the PRISM beam. No walls of text.
Owns: scripts/ui/raid, scripts/ui/b offer / reward views (prices only), TextDb + strings.csv, view tests, captures.
Not: scripts/core rules (read only), art assets, the city look.

Items:
1. Wave preview / legend text: the four C5 units (Aegis Walker shield, Shade Rover stealth + reveal range, Crawler slow
   + armor, Scrap Swarm bodies) and the six C6 unit states (DISRUPTED, STUNNED, SLOWED, FROZEN, BURNING, CORRUPTED with
   tick counts) wherever the raid shows its incoming list / unit legend; player words, one short line each.
2. Status pips on the board for the six states (RW1 baked them; wire which state a unit shows from the frame).
3. A beam colour per weapon from config (no magic numbers); PRISM = Palette SIGN_RED, every other beam unchanged.
4. Implant chips on raid cards: implants are netrun-only now (scope2 1), so a raid card shows no implant chips; at
   scope2 0 keep today's behavior. Confirm and test.
5. Capture sheet (tools/run_windowed.py, one windowed Godot; wait for the lock if art holds it): a raid briefing with the
   new units in the preview, a round with each new weapon firing (PRISM beam red), units with status pips, a CHAIN
   RUNNER / OVERRIDE notice, a FORTIFIER wall with its floor, a relayed device reach, a shop price under HAGGLER.
   Label every frame in plain words.
Done when: `check.py pre --base <launch sha>` green; test_raid_look, test_rw1_raid_weapon_looks, test_ru1w_raid_unit_states,
test_sy23_raid_c5, test_sy24_raid_c6 and the new tests pass (one --select per name); sheet at D:/rc_tmp/captures/rv1/sheet.png.
Stop when: 2.5 h or 150k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines, with the sheet path.
