# STATE combat: PROTO1 iteration 2 (2026-11-03, branch v2-proto-combat)

## Done (committed)
- Iteration 1 (handed back at 0d174ebd): prototype P1 under tools/proto_combat/, tests, tuning log.
- Iteration 2 rules R1-R5 (474d10b2): free tower turning (ProtoRules.turn_tower, no Turn cards, deck Zap/Shove/Brace),
  Shove INNER only (why_not_target), next wave markers (ProtoRules.incoming), ghost outline + arc along OUTER, END TURN
  playback from end_turn(s, cfg, phases) snapshots (view `_play`, skip by click / Space, none headless unless
  `playback_in_headless`). Tests 26/26 green. Solver: lines = cards x 6 rotations; near-ties by outcome; `--beam=0` fast
  screen (greedy / baseline / random only).
- tools/proto_combat/proto_quiz.py: Batch quiz (one request per board and model, kinds a-d), grader self-checked.

## In progress
- Tuning to the coordinator's targets (200 seeds): GREEDY loses 3-8 and wins >= 0.9; RANDOM wins 0.3-0.7; BEST loses <= 2;
  2+ near-distinct >= 0.7; no card > 0.90 or < 0.05; <= ~5 drones on board (wave 2-3).
  Tries so far: D:/rc_tmp/proto1/i2*.out (a1-a8, b1-b8; s1-s14 screening). Finding: careful play is ~15x better than
  random (random rotations miss the shields), so GREEDY stays near 0 while RANDOM loses ~15. Levers tried: drone hp/hit,
  energy 1, one-shield and two-gun layouts, fewer Zap/Brace, 5 waves.

## Next
1. Pick the config, run `--seeds=200 --beam=6` on it, put it in proto_config.tres.
2. Update docs/design/proto/COMBAT_PROTO.md (rules R1-R5 + numbers) and append the iteration-2 tries to
   COMBAT_PROTO_TUNING.md (table via D:/rc_tmp/proto1/table.py).
3. Recapture shots: `python tools/run_windowed.py --timeout 300 --log <log> -- res://tools/proto_combat/proto_combat.tscn -- --shots=D:/rc_tmp/proto1/shots`.
4. Quiz: `python tools/proto_combat/proto_quiz.py --shots D:/rc_tmp/proto1/shots --work D:/rc_tmp/proto1/quiz --name q1 --submit --wait`
   (cap $3; estimate $0.37). If a kind < 90 % for Sonnet: fix the drawing, recapture, re-quiz once (--spent).
5. QUICK precommit via Git bash: `& "C:\Program Files\Git\bin\bash.exe" tools/precommit.sh --base game-v2` from PowerShell.
