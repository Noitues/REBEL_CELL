# STATE — rules (Campaign B port, slice S3 fight core) — 2026-11-15

| | |
|---|---|
| Session | S3 fix-rules agent, Opus (first session of S3) |
| Branch / commit | port-b/s3 from port-campaign-b @ 41d218c4 (pushed: no) |
| Context at handoff | about 60 % of the window |
| Reason | threshold (the brief: "This slice is large: stop at 60 %") |

## Current goal
Brief `D:/rc_tmp/port_b/briefs/S3_fight_core.md` (read it first). PORT_SPEC 6, S3: "Every operation and status has a
test; golden fights replay up to their first END TURN." Scope: everything up to, not including, END TURN.

## Done (part 1)
- State: `scripts/state/takeover_state.gd`, `takeover_segment_state.gd`, `takeover_deck_state.gd`,
  `takeover_card_state.gd`, `takeover_fight_config.gd`, `takeover_fight_request.gd`.
- Setup: `scripts/core/takeover_setup.gd` (fightCfg0 + fightCfg + applyUq + startStreetFight numbers; newFight +
  startImps). **Bit-exact on all 63 goldens**: whole cfg and the post-setup digest incl. the fight-stream state
  (`tests/unit/test_takeover_setup.gd`, 3 tests green).
- Content access: `scripts/core/takeover_content.gd` (kinds by proto id, levers id -> value from the 4 configs).
- Engine primitives: `scripts/core/takeover_rules.gd` (cnt_key, null_on, pwr, soft_on, ptrs, draw1 / draw,
  plan_step_name / plan_list = seqStepAt names for the digest).
- Digest + comparator: `scripts/core/takeover_digest.gd`.
- Handler registry: `scripts/core/takeover_effects/` (`TakeoverEffects` registry + selectors / conditions / counts,
  `TakeoverAmt`, `TakeoverOpContext`, `TakeoverOpHandler`; ONE handler so far: `takeover_op_mark.gd`). Selectors
  ported: target, it/self, corp_all, ours_all, corp_weakest, corp_strongest; counts: status_stacks; conditions: none.
  Unknown ones assert (fail loudly).
- Fixture tool: `tools/import_b/golden_fight_inputs.js` (node, run by path) -> `tests/fixtures/b_golden_fights/inputs.json`:
  per golden fight the request inputs, the page cfg and the page's setup digest. Re-run after any re-export.
- Importer fix: `BWheelData.hp` default -1 -> 0 (14 wheels re-imported). DECISIONS "Takeover fight start ported bit
  for bit; one importer default fixed; three export gaps (slice S3, part 1)".
- `test_import_b` id grep now also scans `takeover_*.gd` (allowed literal: `sig` in takeover_fight_config.gd = page cfg field).
- TECH_SPEC 5.7 "Takeover core" written (short).

## Checks
- `python tools/run_tests.py -j 1 --select test_takeover` 7/7, `--select test_import_b` 9/9, `--select test_suite_integrity` 8/8.
- QUICK precommit: see the commit's RESULT block.

## Open items (part 2, in order)
1. **Card play A2** in `scripts/core/takeover_session.gd`: `play(s, hand_index, target)` with the page order: refuse
   (outcome, `playable`, `canTarget`), pay (`cardCost`, freePerTurn / freeN), card to discard / exh, playHp, the card's
   ops (`BCardData.ops` base / up1 / up2 by tier; `ops_ok` conditions; `ops_tgt_hp_max`), afterPlay riders (CHAIN, echo,
   `up2_rider`), kind counters, bossCheck, check (won / lost), fresh flips. Unusable reasons as data (`why` text).
   Read the page: `tools/proto_web/campaign_auto.html` L1145-1167 (canTarget / playable / play), L1501 (afterPlay),
   L753 (hitMods), L1051 (flip), L1076-1099 (hit / hit0), L1168-1173 (check / bossCheck). Moves are `play:I` / `play:I@T`.
2. **Handlers** for every op the 63 goldens hit before their first `end` (71 distinct cards; list via
   `D:/rc_tmp/port_b/s3/scope.py`), then the rest of the 61 fight ops (raid `r_*` are S6). Each with a unit test in
   `test_takeover_effects.gd` (or one file per group, add to the manifest).
3. **Parity harness** `tests/unit/test_takeover_golden_fights.gd` (parity tier in the manifest): from inputs.json build
   the fight, apply each golden move up to the first `end`, compare `TakeoverDigest.of` with `steps[i].digest`
   (first diff: file, move index, field). 212 play moves in all.
4. Statuses: holder / duration / tick from `BStatusData`; END-TURN hooks as pure handlers (call order is S4).
5. GDD v3 section 2 (Combat) first draft from ENGINE_ORDER A1 / A2 into `docs/design/campaign_b/GDD_v3_OUTLINE.md`.
6. `QUICK=1 bash tools/precommit.sh --base game-v2` at the end (known pre-existing red: test_no_bare_id_sort).

## Export gaps (NEEDS for the coordinator; held as const tables meanwhile)
- `SPINS` and the corp wheel-status start values (`ST[k].init()`): `takeover_setup.gd` consts.
- Behavior rows of the 12 non-unique POWER cards (OVERFLOW etc.): `TakeoverRules.POWER_RULE` names three.
- Upgraded implants (IUPB, `cfg.impUp`): not ported, no golden uses them; setup asserts empty.
- Boss variant step names (STERILIZE / DEFUSE / COMPARTMENTS suffixes) are literal in `plan_step_name`; they belong
  in `plans.json` boss_variants (BTakeoverRulesData.boss_variants) — switch to the data when S4 runs the steps.

## Next three actions
1. Read the page's play / playable / canTarget / cardCost (L1145-1167) and write `takeover_session.gd`.
2. Write `test_takeover_golden_fights.gd` early (it reports the first failing op per file) and iterate handlers.
3. Port hit / hitMods / hit0 / flip into `takeover_rules.gd` (E1 order), then the `hit` / `status` / `draw` /
   `energy` handlers (the most used ops).

## Gotchas (new this session)
- `godot -s addons/gut/gut_cmdln.gd -gtest=...` runs the WHOLE suite here (the .gutconfig dirs win): use
  `python tools/run_tests.py -j 1 --select <name>` only.
- Python `open(...,'w')` on Windows writes CRLF: use `newline=''`. `test_import_b`'s id grep splits on "\n" literally,
  so a CRLF test file makes every literal look like a hit.
- Plan step `effects` entries are `{"kind", "params"}` (not the page's `{"k"}`).
- Node is available (v24); load the page in `vm` like `replay_golden.js` to dump any page state for debugging.
