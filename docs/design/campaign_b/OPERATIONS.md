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

## Still to write (slice S1b part 2; see docs/handoff/STATE_rules.md)
Statuses (25), uniques (14), implants (53) + build riders (12 `iupb`), junk (6), protocols / segment types (8),
plan steps (28 + boss variants: scrub, defuse, compartments, damp), fight-side traits and talents (raid ones:
"raid, held", with a count), the export merge + staleness check, the schema (`BOpData`), importer and coverage report.
