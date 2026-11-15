# STATE — rules (Campaign B port, slice S4 END TURN, part 2) — 2026-11-15

| | |
|---|---|
| Session | S4b fix-rules agent, Opus (previous: S4 part 1) |
| Branch / commit | port-b/s4 (the sha is in the hand-back RESULT; not pushed) |
| Context at handoff | under 60 % |
| Reason | slice done |

## Goal
Briefs `D:/rc_tmp/port_b/briefs/S4_end_turn.md` and `S4b_end_turn_parity.md`; their machine rules are binding.

## Done
- Part 1: the resolver, plan, forecast and trace (DECISIONS "slice S4, part 1").
- Part 2 (DECISIONS "slice S4, part 2"):
  - the rest of the play-phase vocabulary;
  - SNAP NUDGE;
  - hit `live_if` / COUNT_ONCE / count `cap_n`;
  - the selector params `no_jam` and `wall`;
  - translation fixes (data and code);
  - the golden harness accepts a refusal the page made too.
- Tests: `test_takeover_vocabulary` (new, fast), `test_takeover_end_turn` 18 / 18, `test_takeover_golden_fights`
  63 / 63 (3322 moves, 929 END TURNs, 929 forecasts), `test_takeover_ops`, `test_takeover_setup`, `test_takeover_effects`.

## Checks
- Exports twice byte-identical, replay_golden.js and hook_proof.js results: see the hand-back RESULT.
- Precommit `--base game-v2`: see the hand-back RESULT.

## Next (S5)
- The street (moves after the fight: the reward screen's `continue`) is S5's; the golden harness stops at the fight's end.
- Upgraded-implant riders (BBuildData.implant_up_ops): no golden uses them yet (takeover_setup.gd note).

## Recipes
- Re-export, with no Godot running:
  1. `node tools/proto_web/export/export_proto.js --no-golden`
  2. `git checkout tools/proto_web/export/data/export_info.json`
  3. `godot --headless --path . -s tools/import_b/import_b.gd`
  4. `godot --headless --path . --import`
- Check the log for `unknown ... key`: an unknown param fails the export. The count / condition / selector params are
  listed in vocabulary.json (`count_params`, `cond_params`, `sel_params`, the op params).
- Page before / after for one move: `D:/rc_tmp/port_b/s3b/peek_move.py <prefix> <idx>`. The port's side:
  `D:/rc_tmp/port_b/s4/dbg.gd`. Copy it to `tools/batch/` to run it, and delete it before the commit.
