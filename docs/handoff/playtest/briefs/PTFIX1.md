# PTFIX1: playtest bugs outside the raid (PB-B-001 B1, B2, B3, B4, B5)

Rules: docs/process/agent_rules/common.md, then the area file of each item (screens.md / city.md / rules.md)
Base: port-campaign-b @ <BASE>. NEW branch port-b/ptfix1 in NEW worktree D:/rc_tmp/ptfix1/wt.
Designer 2026-12-11: "We are reworking the raid view, so only fix bugs that will not be impacted by the raid changes."
Findings: docs/playtest/claude/PB-B-001/_FINDINGS.md section 2 (repros, shots, session folders under .playtest_sessions/
PB-B-001/<tester>/: actions.log, shots/; read only, never modify). Touch NO raid code (scripts/ui/raid, b_campaign_raid,
raid_*): the raid is being redesigned. B4 is in (item 4b): the raid session confirmed it is outside the rework.
Items (one commit each):
1. B1 street view: dark slabs and no room nodes after the guided fight (kilo_echo 3.2m, softcrash 3.1m / 5.7m, ferrite).
   SMALL1 could not reproduce it on a normal start; reproduce through the testers' path (guided fight -> street, via the
   playtest bridge / MovesB as they played) and fix the cause.
2. B2 during guided fight turns 2-4 SEND IT was on screen but not in the move list ("no such move"), then offered again.
   Make MovesB list exactly what the screen lets you press at each forced step (and SEND IT whenever the step allows a
   send); test over the four forced steps.
3. B3 the campaign-lost screen reads "THREAT NEUTRALIZED" in green (looks like a win): use loss wording and the loss color
   on a loss (the win keeps its own); words through strings.csv.
4. B5 the pause menu shows two seeds ("SEED 2" in the header, "3" in the field): one source of truth, the campaign's seed.
4b. B4 credits: after a lost fight the top bar showed 0 while the HQ workshop / market showed 20 (ferrite 4.7m; also seen in
   WS1's capture: HUD 0, MARKET 4). The raid session confirms (BREACH_SPEC section 7) the Breach keeps ONE campaign credit
   wallet spent on the map; only in-raid credits and "credits to bring" go away. So every non-raid screen (HUD, market,
   workshop, armory price states) must read that one wallet. Fix outside raid code; a test that HUD and market agree.
5. DECISIONS "2026-12-11 PTFIX1", one line per bug with its cause.
Owns: the files each bug needs, tests. Not: raid code, rules beyond the bug, art.
Done when: `check.py pre --base <BASE>` green; a test per bug; selected tests 0 failing.
Stop when: 2 h or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, cause per bug.
