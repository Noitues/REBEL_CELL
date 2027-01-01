# RED2: the five fast-tier reds from the 2026-12-10 merges

Rules: docs/process/agent_rules/common.md, then the area file of each test's code (screens.md / rules.md)
Base: port-campaign-b @ <BASE>. NEW branch port-b/red2 in NEW worktree D:/rc_tmp/red2/wt.
SMALL1's last fast tier (DECISIONS "2026-12-10 SMALL1") left five reds, each from a merge of 2026-12-10:
1. test_art1_material_kit: talent_wheel_ink shader (FWB39) is not in the kit register -> register it the way the other
   kit shaders are.
2. test_bot1_campaign_bot: "assist never taken" -> since FWB37 the four-wedge bench assist is `fw:assist:CLASS@slot`; teach
   the bot the four-wedge assist (or point its assist check at the four-wedge path), Takeover assist kept for --takeover.
3. test_pto1_cobalt_cost: uses the HQ RECRUIT door M11HQ removed (recruiting is a netrun-complete reward, DECISIONS HQ9 /
   M11HQ) -> reach the recruit through nreward / the `recruit:` move; the cost rule it checks stays.
4. test_no_bare_id_sort: `ks.sort()` in scripts/ui/kit/talent_wheel_look.gd -> IdSort.sort_ids (or a sort on a
   documented non-id key if ks is not ids).
5. test_ptc1_hover_zoom: find which merge broke it (bisect among 2026-12-10 merges) and fix the cause.
Rule: fix the cause in the code that changed; change a test only when it checks a removed path, and say so.
Done when: `check.py pre --base <BASE>` green; `python tools/run_tests.py --tier fast -j 4` once at the end: 0 failing
(any red left is explained with its cause).
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, the fast tier totals, the cause per red.
