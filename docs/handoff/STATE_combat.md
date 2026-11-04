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

## Update (end of this session)
- Shipped k3 in proto_config.tres (1sh layout, drone 5 HP, 5 waves of 3, Shove bump 2). 200 seeds: GREEDY 3.47 lost /
  1.00 win, RANDOM 0.305 win, no flags; MISSES: BEST 2.39 lost (<= 2 wanted), near-distinct 0.55 (>= 0.7 wanted).
  All tries are in COMBAT_PROTO_TUNING.md (iteration 2 section). COMBAT_PROTO.md matches the shipped rules and numbers.
- Shots recaptured with k3: D:/rc_tmp/proto1/shots (24 x png / _nw.png / json). Quiz q2 (8000-token replies; q1 was
  cut off by thinking): Sonnet a 97 / b 100 / c 90 / d 100 %, Haiku a 94 / b 89 / c 92 / d 83 %; spend $1.00 of $3.

## Next
1. Near-ties: try a second SHIELD with 5 HP drones and 5 waves, hand 5 at energy 2, then check the targets at 200 seeds.
2. If the config changes: recapture the shots and re-quiz (about $0.60, `--spent 1.00`).
3. Step arcs are the weakest read (c 90 %): make them thicker and put the head on the ring if a re-quiz happens anyway.
4. QUICK precommit via Git bash: `& "C:\Program Files\Git\bin\bash.exe" tools/precommit.sh --base game-v2` from PowerShell.
