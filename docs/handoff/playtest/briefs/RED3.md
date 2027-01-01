# RED3: two full-suite reds (gate step 3)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/red3 in NEW worktree D:/rc_tmp/red3/wt.
Gate full suite 2026-12-11 (2411 tests): two scripts fail alone too (shard 3's other 102 only timed out under load).
1. tests/unit/test_import_b.gd :: test_no_content_id_in_port_scripts: b_dossier_screen.gd has role id literals "MEND",
   "SUPPORT", "ECON"; b_workshop_screen.gd has "ARCHIVE" (a card id). From M11HQ. Read roles / families from content or
   the kit json (talent_wheel_look.json families), and the workshop tab label from strings / a non-id key, so no content
   id literal stays in a port script. Do not weaken the test.
2. tests/integration/test_b_city_campaign_mouse.gd :: test_a_city_campaign_by_the_on_screen_controls: move
   "arm:w:HQ:0@2 (map)" has no control on screen; the multi-stop raid, the city merge and the armory buy by mouse then
   fail. Likely M11HQ (workshop tabs became WEAPONS + DOSSIER, RECRUIT and the old TALENTS tab removed) or TOOLS2 (MovesB
   arm moves). Find which control used to issue arm:w on the map / HQ and restore a reachable on-screen control for it
   (the WEAPONS tab is where an armory buy belongs). If the move itself should no longer exist from the map, say so with
   the DECISIONS entry that removed it, and change the test's route, not the rules.
Done when: `check.py pre --base <BASE>` green; both scripts pass via `python tools/run_tests.py --select <name>`.
Stop when: 90 min or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, the cause of each.
