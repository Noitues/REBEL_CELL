# TOOLS2: playtest moves cover the whole Campaign B (TOOLS1 gaps)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/tools2 in NEW worktree D:/rc_tmp/tools2/wt. Pattern: TOOLS1
(DECISIONS "2026-12-10 TOOLS1": scripts/ui/kit/moves_b.gd MovesB, tests/integration/test_tools1_bot.gd).
TOOLS1 left gaps: doctrine picks, crew bench / sell, weapon merges, workshop tab contents (now WEAPONS + DOSSIER after
M11HQ). Since then new moves exist: the guided fight's SKIP and forced steps (FWB36), bench assists in four-wedge fights
(FWB37 `fw:assist:CLASS@slot`), racks (FWB38), the HQ boss AUTOCLAVE, the netrun-complete recruit (nreward).
Items:
1. MovesB lists every legal move on every Campaign B screen as function-call moves (no clicks; designer 11-01), each
   with the rules' own refusal words when refused: the gaps above plus the new moves. Read-only "state" per screen
   includes HQ integrity / operative integrity per mode (M4FIX), the boss panel, assists left.
2. test_tools1_bot (or a new full-tier test) plays a seeded campaign from title through the guided fight, a street to its
   rack, a raid, a recruit reward, a bench + sell, a weapon merge, a doctrine pick and the HQ boss, with frames awaited
   between moves (FWERR1), to a win or a loss; 0 engine errors in its log.
3. A coverage check: every move id the screens can issue appears in MovesB (a test that fails on a new unlisted move).
4. DECISIONS "2026-12-10 TOOLS2".
Owns: moves_b.gd, the bot test(s), small view accessors needed to read state. Not: rules, screens' look.
Done when: `check.py pre --base <BASE>` green; the bot test plays to the HQ boss and ends; coverage check green.
Stop when: 2 h or 120k context -> commit, HANDOFF with the moves still missing.
Report: the RESULT block of common.md, <= 10 lines, head sha, moves added, the bot run's end (win / loss, turn count).
