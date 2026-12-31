# PTB1: Claude playtesters play Campaign B (gate step 2 prerequisite)

Rules: docs/process/agent_rules/common.md; doc 05 (Claude playtesters, docs/process) for the harness.
Base: port-campaign-b @ <BASE>. NEW branch port-b/ptb1 in NEW worktree D:/rc_tmp/ptb1/wt.
Designer 2026-12-11 started the alpha gate; step 2 is one Claude playtester batch ($40 cap, run_batch.py --budget 40).
tools/playtest/games.py only knows game "v2" (Shifting Waves). Testers use game moves, never clicks or keys (designer
2026-11-01); Campaign B's moves are scripts/ui/kit/moves_b.gd (MovesB, TOOLS2) with a read-only `state`.
Items:
1. Add a Campaign B game to games.py (label, build name, route prefix, template, its own playbook file, game_args for the
   default four-wedge campaign, has_tutorial: the guided first fight exists, SKIP allowed) and the rules text a tester
   reads: four-wedge fight (wedges, cards, SEND IT, forecast), the street and its rack, raids (plan, then watch), HQ,
   crew 6 (4 active + 2 bench), operative integrity in netruns vs HQ integrity in raids (M4 ruling). Plain words, no ids.
2. The harness drives MovesB (list moves + state, play one by id) the way it drives v2's GameMoves; screenshots as today.
   Every window it opens goes through tools/run_windowed.py (muted) or its existing quiet path: no sound.
3. A feedback template for Campaign B (copy the v2 one, swap the game words).
4. Smoke: ONE novice tester (TIERS novice: 60 min / $1.50) on the default build through run_batch.py --batch PTB1-SMOKE
   --mix novice=1 --budget 3; it must reach at least the first street fight and write its report. Fix the harness until it
   does. No full batch in this brief.
5. DECISIONS "2026-12-11 PTB1".
Owns: tools/playtest (games.py, harness glue, template, playbook stub), docs/playtest/claude Campaign B files. Not: the game.
Done when: tools/playtest's own tests green (test_playtest_tools.py), `check.py pre --base <BASE>` green, the smoke
tester's report exists with its cost.
Stop when: 2 h or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, smoke: how far it got, cost, report path.
