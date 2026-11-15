# Campaign B operation vocabulary (slice S1b; DRAFT, part 1 of the slice)

The closed set of typed operations that replaces the prototype's hand-written functions (PORT_SPEC 1 and 3.1).
Machine section: `tools/proto_web/export/ops/vocabulary.json` (the only list the export and the importer accept).
Translations: `tools/proto_web/export/ops/<kind>.ops.json`. Raids are held (RAID HOLD, DECISIONS 2026-11-14).

## Design rules
1. **Shared operations first.** A card is a list of operations. Two cards that differ only by a number share every
   operation; the number is a parameter. A behavior that fits no shared operation is a `named` operation with a reason
   in `vocabulary.json` `named_ops`; it is never a content-id check in rule code.
2. **Numbers are data.** A parameter is an `amt`: a literal, a per-tier array `[base, +, ++]`, a lever reference
   `{"lv": id, "add", "mul"}` (the lever stays live: a lever change needs no ops edit), a count `{"count": id, "mul",
   "add", "div", "cap"}`, a `sum`, or an `if`. The prototype's `c.up ? 3 : 2` becomes `[2, 3]`; `LV.x + (c.up?1:0)`
   becomes `{"lv": "x", "add": [0, 1]}`.
3. **Tiers.** Authored ops give base and + (arrays expand per tier). ++ is + plus the rider of the card's `up2_rider`
   (`cards.ops.json` `riders`; the ++ cost cut is the existing `cost_up2` field). The export writes all three lists.
4. **Selectors, counts, conditions** are closed enums (vocabulary.json). Every selector states its order (index order;
   "weakest" = integrity asc then index), which is the tie rule of CLAUDE.md rule 7 and the prototype's sort order.
5. **Hooks, not ids.** Where the engine checked a card id (`AOE_CARDS`, `DISABLERS`, `c.k==="SPLICE"`, `"BREACH"` for
   TWIN, BACKDOOR's card list, `ans`), the card carries a `tag` (`aoe`, `disabler`, `splice`, `breach`, `backdoor_ok`,
   `answer`, `snare`) and the hook names the tag. The id-keyed refusal texts in `playable` / `why` become data texts.
6. **Play conditions** (`.ok` functions) are the card's `ok` list of conditions (AND); target rules (`canTarget`) are
   the card `target` field plus `ok` plus `tgt_hp_max` (SPLICE's `spliceMax`).
7. **Behaviors of statuses, implants, uniques, powers, protocols, build riders** live in the engine of the prototype
   (`hit`, `hitMods`, `proto`, `fire`, `resolve`), not in `code_only.json` (which only has their text functions). They
   map onto three shared hook operations: `trigger` (an event plus ops, `once` per turn / fight, `every` n-th,
   `prio` = prototype code order on the same hook), `damage_mod` (an add / percent change at a named stage of the E1
   order), and `start_status` / `start_mod` (fight-start values). Their numbers are already levers.
8. **RNG.** Only `draw` (reshuffle on an empty pile), `draw_to`, `draw_until_kind`, `shuffle_discard` and the plan-step
   `junk` (shuffle after the dump) touch a stream: the fight stream, one Fisher-Yates per shuffle, discard sorted by
   card id first (ENGINE_ORDER A3). No card op draws a number from the stream.
9. **Text staleness.** Every number in a text must be a parameter of that tier's ops, a lever in the entry's
   `text_levers`, or a `text_fixed` entry with its derivation (e.g. "divisor 3 (rule)"). The export fails otherwise.

## Operations (cards; counts = cards using each, from part 1)
hit 44, status 36, draw 29, energy 13, power 12, heal 10, virus 9, turn_flag 7, branch 6, fire 6, named 6, charge 5,
guard 5, take 5, lockon 4, mark 4, scramble 4, junk_exhaust 3, nudge 3, clear_debuffs 2, clear_virus 2, seal_own 2,
unmark 2, virus_spread 2, wall_own 2, and one each: charges_advance, charges_detonate, disarm_type, draw_to,
draw_until_kind, runner_heal, shuffle_discard, spend_hp, stack_mul, virus_purge_hit, wheel_status_reset.
36 operations express all 166 non-unique card functions (174 fn of cards.json minus the 14 unique rows, plus 6 junk).
Parameters, hook and RNG per operation: `vocabulary.json` `ops`.

## Named one-off operations (each with its reason in vocabulary.json)
`bastion`, `detonate_marks`, `kill_list`, `syn_block_hp`, `virus_seed_nb`, `rider_virus`.


## Part 2: engine-inline behavior (statuses, uniques, implants, junk, protocols, plan steps, talents)
Each entry of `statuses / uniques / implants / junk / protocols / plan_steps / talents / traits .ops.json` cites the page
places it replaces (`engine`: function + line of `campaign_auto.html` v36-1). The shared hook operations carry it:
- `trigger` (on a hook of `vocabulary.json` `hooks`, documented in `hook_doc`; `once` turn / fight / end_turn, `every`
  an amt, `prio` = the page's code order on the same hook), `damage_mod` (a stage of the E1 / E2 order: `hitmods_*`,
  `hit0_*`, `virus_tick`, `corrode_tick`, `proto_out`, `fire_out`), `start_status` / `start_mod` (fight start).
- `rule_mod`: one named engine rule number changed by content (`rules` table, each rule with its engine place:
  `guard_keep`, `chain_keep`, `reach_add`, `hand_size_set`, `take_hp_add`, `draw_pen_next`, `delay_add` ...). The
  engine owns the rule; content only switches it and gives the number. It is the replacement for `s.cfg.imp.X` and
  `pwr(s,"U_X")` checks.
- Shared ops added in part 2 (each used by two or more rows, or the one generic form of a page mechanism): `retake`
  (SPAWNER, RETAKE, plan SUMMON, REBOOT), `cancel` (STUN, FILTER), `status_set`, `status_extend` (LENS), `cost_mod`
  (TEMPO, ZERODAY, POWERCELL, TOLL, U_KEY), `barrier` (WALL, PWALL), `immune` (SEALED), `health_mod` (BURN, TRACED,
  SHROUD), `play_lock` (HANDSHAKE), `replay_card` (U_TWICE), `junk_in`, `aim` / `aim_land` (LOCK ON / CRUSH, LOCK WAVE /
  WAVE), `wall_corp` (WALL, COMPARTMENTS), `seal_corp`, `scrub` (STERILIZE a / b), `defuse`, `purge_marks`, `mark_spread`
  (U_MARK), `fight_flag` (boss variants c / f).
- Plan-step boss variants and the signature step: `plan_steps.ops.json` `variants` (letter, `every`, appended ops or
  step), merged into `plans.json` `boss_variants`.

## Declared extra params (part 1 left them undeclared)
`op_mods` (any op: `if`, `if_tier`, `note`), `sel_params` (any op with a selector: `n_sel`, `unmarked`, `types`, `st`,
`wall`, `hp_max`, `reach`, `snap`, `order`, `skip_sealed`), `hit.nb_sel` / `hit.nb_n` (SCATTER), `fire.order` (SUPPRESSION),
`cond_params`, `count_params`. The export rejects any key outside these.

## Export (ops_merge.js)
`tools/proto_web/export/ops_merge.js`, run by `export_proto.js` (step `exportOps`) and alone (`node .../ops_merge.js`):
validates every op, condition, amt, selector, lever, status, kind and enum value; expands tier arrays into `ops.base /
up1 / up2` (cards; ++ appends the `up2_rider`), `ops.power` (uniques), `ops.proto / fire / passive` (protocols),
`ops.base` (the rest); writes `data/ops_vocabulary.json`; fails on a `$fn` (TK.CARDS fn / ok, TK.IUPB fn) or a row
without ops, on mojibake in a row, and on a stale text: each number of a text must be a value its ops can take, a
lever of the row / `text_levers`, a `text_amts` amount, a cost field, or a `text_fixed` derivation.
`text_known_stale` lists page texts that really are stale (WARN, not fail; a designer question each):
the TURRET and NODE `fire_text` say 2 and 1, but your TURRET / NODE fire for 2 / 1 + `gunTurretAdd` / `gunNodeAdd` = 3 / 2.
Self-test: `node tools/proto_web/export/ops_merge_selftest.js` (clean pass; stale lever, unknown op / param, missing
entry each fail).

## Raid operations (slice S1x; replaces the RAID HOLD)
The raid hold is lifted. Raid rules are PROVISIONAL (the designer has not approved them). The round resolver
(`AM.resolveRound`, campaign_auto.html L2455-2593) stays code (slice S6); content switches its fields and rules and supplies the numbers.

- **One act record per weapon** (`wCalc` L2371-2446). Weapons, mods, star riders, traits, talents and trait x tag synergies only set
  fields of that act, which the resolver reads at a fixed place. `r_act {field, mode: set|add|max|mul, n, if}` carries them; the closed
  field table `raid_fields` (65 fields, each with scope, hook and page place) is the only list of fields. `n` of a flag field is 1; some
  fields read `n` as a value (exec: hp threshold; cool, breacher, blackout: multiplier; knock: cells; shape: 1 row, 2 diamond).
- **Effects on others in a radius** (SPOTTER, UPLINK, BLACKOUT, MAST, BEACON reach, DRONE, MENDER, FORTIFIER, TINKER, OVERSEER, VOLLEY):
  `r_aura {to: ops|ops_other|all_ops|walls|devices|acts_auto, radius, field, mode, n, if}`.
- **Waves**: doctrines are `r_wave {from, to, every, at}` (per letter, in list order, first match wins) plus `r_wave_append`.
- **Engine branches** (devices, units, chains, emplacement kinds, campaign economy talents) are `rule_mod` with an `r_*` rule (one per
  resolver branch, page place in the rules table); the content supplies the lever. Units carry rules by flag (air, flank, wreck, ranged
  kind, armor), never by id.
- Conditions: `r_tag`, `r_has`, `r_alone`, `r_near_x`, `r_home`, `r_solo_weapon`. Counts: `r_auto_ops_near` (param `radius`), `r_star_above_1`.
- Hooks (documentation of where the resolver reads): `r.round_start`, `r.tick_start`, `r.shot`, `r.hit`, `r.kill`, `r.move`, `r.wall_press`,
  `r.wall_break`, `r.tick_end`, `r.round_end`, `r.aftermath`.
- **Rows**: weapons (`base`, `star3`, `star4`; the numeric row fields shots, damage, reach, wall, blast, spikes, jam, slick, pay stay row
  data and count as stated numbers for the staleness check), mods, devices (+ link effects), units, doctrines, chains, emplacement kinds
  (`asset` / `slot`), roles (labels, no ops), talents, traits, synergies. Each ops entry cites its page place in `engine`.
- Levers: raid ops read the raid domain first (7 ids exist in two domains).
- Known stale page texts (staleness check reports them, designer questions): SCOPE (+2 / 4 nodes vs longShotDmg 3 / longShotMin 3),
  MARKS ("reach 4", row reach 2). Found by hand because a number coincides with another value the check accepts: COIL ("reach 3",
  row reach 2; 3 is its cost), TINKER ("within 2 cells", tinkReach 1; 2 is devTinkShock).
