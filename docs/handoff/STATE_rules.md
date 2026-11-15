# STATE — rules (Campaign B port, slice S1x raid operations) — 2026-11-14

Branch `port-b/s1x` (from `port-campaign-b` d70a95ab). Brief: `D:/rc_tmp/port_b/briefs/S1x_raid_operations.md`.
Status: HANDOFF after the reading + design pass (context budget). Nothing of the export / importer is changed yet.

## Done
- Read the whole raid engine: tables L1771-1990 (UNITS, DEV, LINKFX, WPN, W19, MODS, ROLES, CHAINS, TRAITS, SYN, TALENTS),
  ASSETS L2000, doctrineWave L2031, helpers L2206-2339, opCalc L2361, wCalc L2371-2446, resolveRound L2455-2593.
- The cut is written as data: `tools/proto_web/export/ops/raid_vocabulary.json` (design notes, 4 ops, 67 raid_fields each
  with hook + page place, 6 conditions, 2 counts, 11 raid hooks, 40 raid rules for rule_mod). Not loaded by anything yet.

## The cut (why)
- The raid engine works on ONE act record per weapon (wCalc). Weapons' flags, star riders, mods, traits, talents and the
  trait x tag synergies (SYN) only set act fields that resolveRound reads at a fixed place -> `r_act {field, mode, n, if}`.
- Effects on others within a radius (SPOTTER, UPLINK, BLACKOUT, VOLLEY, BEACON, MAST, BARRICADE cover, FORT, MENDER, DRONE,
  TINKER, OVERSEER) -> `r_aura {to, radius, field, mode, n, if}`.
- Devices, units, chains, emplacements, economy talents (LEARN, TRAINER, BANK, INVESTOR, HAGGLE, PACK, CROSS) -> the
  existing `rule_mod` with new `r_*` rules (one per resolver branch, page place in the rules table, n = the lever).
- Doctrines -> `r_wave {from, to, every, at}` (+ `r_wave_append` for BLITZ's extra "B"), from doctrineWave L2031.
- Roles: no behavior (labels for chain readiness, crewRoles L1907): ops [] with a note, like S1b's text-only rows.
- Weapon base numbers stay row fields; the staleness check must accept a row's numeric fields (shots, damage, reach, wall,
  blast, spikes, jam, slick, pay, cost) like card cost fields. Star scaling (x st) is engine (wCalc L2379-2382).

## Next steps (in order)
1. Fold raid_vocabulary.json into vocabulary.json (ops, conditions, counts, hooks + hook_doc, rules) and add the key
   `raid_fields` (export: ops_merge enumOk list "raid_fields"; Godot: BOpVocabularyData field + OP_VOCABULARY_KEYS +
   BOpData._enum_ok case + schema smoke check + DECISIONS line). Add cond_params "field", count_params "radius".
2. Raid levers: build the merge's lever map preferring domain raid (7 ids are duplicated across domains).
3. export_proto.js serT: render lever text functions with `AM.LVDEF` (tryTx(v, AL)) so device / mod / s4 / chain texts
   exist as {"$fn", text}; importer `_split_tx` already accepts that form.
4. Author `ops/weapons.ops.json` (base / star3 / star4), `mods`, `devices` (+ link_effects), `emplacements` (asset +
   slot kinds), `units`, `doctrines`, `chains`, `roles`, raid `talents` + `traits` (+ SYN synergies), each row with
   `engine` = page function + line (table above / raid_vocabulary.json). Replace `held` in talents / traits ops.
5. ops_merge.js: raid section (validate, staleness over raid texts, write `ops`), FILES += raid files; ops_coverage.js
   raid kinds, 0 held; regenerate OPS_COVERAGE.md; OPERATIONS.md raid section.
6. Re-export twice (byte-identical), `node tools/proto_web/export/replay_golden.js` 0 mismatches.
7. Importer: OPS_SLOTS for weapon (base, star3, star4), mod, device, unit, doctrine, chain, role, talent, trait; drop the
   opaque `*_fn` refs where ops cover them; grep test covers raid ids; `python tools/run_tests.py --tier importer`.
8. `QUICK=1 bash tools/precommit.sh --base game-v2` (TEMP / TMP = D:/rc_tmp/tmp, log to a file).

## Stale texts already seen (expect them in the staleness check; designer questions, text_known_stale)
- SCOPE (LONG SHOT) says "4 or more nodes"; lever longShotMin = 3.
- TINKER says "within 2 cells"; tinkReach = 1 (OVERSEER says 1).
- COIL text says "reach 3", row reach 2 (MARKS says "reach 4", row reach 2): check for a base reach offset before
  calling them stale.

## Scratch helpers
`D:/rc_tmp/port_b/s1x/gl.py <regex> <before> <after> [limit]` (page grep with line numbers), `fns.js <prefix> [n]`
(code_only sources), `survey.js <file>` (data shapes).
