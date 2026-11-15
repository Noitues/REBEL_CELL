# STATE — rules (Campaign B port, slice S3 fight core, part 2) — 2026-11-15

| | |
|---|---|
| Session | S3b fix-rules agent, Opus (second session of S3) |
| Branch / commit | port-b/s3 (see the hand-back RESULT for the sha; pushed: no) |
| Context at handoff | about 60 % of the window |
| Reason | threshold; the play phase is done and green, the rest is listed below |

## Goal
Briefs `D:/rc_tmp/port_b/briefs/S3b_card_play_handlers.md` and `S3_fight_core.md` (machine rules binding).

## Done (part 1 + EG1 + part 2)
- Part 1: state, setup bit for bit (`test_takeover_setup`), digest, registry. EG1: spins, wheel status starts, POWER rows,
  IUPB as data.
- Part 2 (this session):
  - `scripts/core/takeover_session.gd` (A2: why_not codes as data, cost0 / cardCost, canTarget, play, afterPlay, replay,
    boss_check, check, seal_fix, undo, golden move ids `play:I`, `play:I@T`, `play:I@+1/-1`, `undo`).
  - `scripts/core/takeover_hit.gd` (hitMods / hit / hit0 / flip / coreDisarm / fire (yours) / spike_fire / giveSt /
    fire_charges / isPS / psPay), `takeover_hooks.gd` (live rows: rows / fire / damage / cost / rule_n),
    `takeover_event.gd` (page ev: took, flips, fresh, fired, gb, blk, the act in progress).
  - `takeover_rules.gd` gained nb / within / nbx / withinx / wl_blocked / adj_ours / corp_segs / throttled / draw_n /
    lock_on / spin_now / pointer_lands / delay_of / has_junk / junk_out / ours / armed_types (+ `armed_types_fn` for S4).
  - Effects: selectors (about 30), conditions (about 60), counts (about 30) in `takeover_effects.gd`; 54 handler files
    `takeover_op_<id>.gd` (12 are standing rows: trigger, damage_mod, cost_mod, rule_mod, start_status, start_mod,
    status_extend, play_lock, barrier, immune, fight_flag, health_mod).
  - Harness `tests/unit/test_takeover_golden_fights.gd`: 63 / 63 match up to the first END TURN; 2 of them
    (05_ref_pointer_strong_boss, 33_fight_unique_key) only up to their DISARM move (needs armed types = S4 resolver).
    203 of 212 moves replayed. `tests/unit/test_takeover_ops.gd`: one test per handler group (23 tests).
  - Translation fixes (DECISIONS "Takeover card play and the operation handlers"): aoe tags, disabler tags + SNARE,
    junk `exhaust_rank` (export reads JUNKPRI from the page source; `BJunkData.exhaust_rank` + smoke check).
  - GDD v3 section 2 rules draft in `docs/design/campaign_b/GDD_v3_OUTLINE.md`.
  - Bare `.sort()` in the takeover scripts switched to `IdSort.sort_ids`.

## Open items (in order)
1. S4: register `TakeoverRules.armed_types_fn` (resolve on a copy, disarm cleared) -> the 2 DISARM fights replay fully
   (remove them from NEEDS_RESOLVER in the harness). SNAP NUDGE (`nudge` asserts) needs the same resolver.
2. Ops still without a handler (END TURN pickers): aim, aim_land, junk_in, seal_corp, wall_corp, wall_own
   (`test_takeover_ops.gd` PENDING lists them; remove from it as they land).
3. Statuses: play-phase behavior is covered through the hooks (FOCUS, STATIC, EXPOSED, ADAPT, TETHER, BRITTLE, THORNS,
   PLATING, REBOOTW, ENRAGE, TEMPO, FRAGILE, SEALED, STUN give-rules). Per-status unit tests for each hook row are thin:
   the END TURN ones (CORRODE, HARDEN, PLATING tick, REBOOT, JAMMED, THROTTLED, TRACED, SHROUD, STUN proto cancel) are
   S4's call order; add a test per status there (rule 6).
4. Named ops not ported: kill_list, virus_seed_nb, rider_virus (assert loudly).
5. Data order gaps for the coordinator (DECISIONS entry): hitmods_card prio (FOCUS / STATIC / EXPOSED vs MARKSMAN /
   HOLLOWPOINT), boss variant f damp rounding, corp_fw_nb naming. Plan rows of boss variants are not a hook source yet.
6. Remaining literals EG1 left (class bonuses in fight_config, pointer positions [0,4,8] / [0,3,6,9] in ptrs, boss
   phase test): untouched.

## Gotchas (new)
- `TakeoverEffects.run` treats an op's `if` as the op_mods guard EXCEPT for ops in OWN_IF (branch, trigger, damage_mod,
  r_*), whose `if` is their own parameter. A branch whose condition was false used to vanish.
- Hit / status / heal re-check the selector's side per segment (`sel_side`; `target` follows the card's target kind).
- Re-export: `node tools/proto_web/export/export_proto.js --no-golden` (several minutes; run in the background), then
  `git checkout tools/proto_web/export/data/export_info.json` (--no-golden drops the golden counts), then
  `godot --headless --path . -s tools/import_b/import_b.gd`. A crashed export leaves half-written data: `git checkout` it.
- Debug a move: `D:/rc_tmp/port_b/s3b/peek_move.py <fight prefix> <move index>` (card, before / after).
