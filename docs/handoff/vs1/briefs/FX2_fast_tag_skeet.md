# FX2: a FAST tag so SKEET keeps the Bike (designer 2026-12-01)

Browser prototype task (NOT Godot). Designer: "Add a FAST tag so SKEET keeps the Bike". Read
`docs/handoff/vs1/briefs/FX1_autoclave_rulings_tag_reads.md` (the previous drop: same checks),
`tools/proto_web/export/ENGINE_ORDER.md` section V2, `docs/design/v2/TAG_READS.md`, `docs/handoff/vs1/briefs/COMMON.md`.
Budget: 60 minutes wall. Page version: next after the base. No win-rate benches.

## Change (inside lever `tagReads2`; at 0 the page is unchanged)
1. Units carry the template behavior value FAST as data (the Bike has it today in `enemies.json` / the census; check
   which other units should: only those the template table marks FAST; list them). In the page a unit row gets a
   `fast` flag beside `air`, exported in `enemies.json` / `units.json` on the existing behavior field (no new field
   name unless none fits; say which).
2. SKEET (talent) and the ANTIAIR mod "Flak Rounds" (they share one read, page line with `a.skeet&&`) read
   FLYING or FAST: +2 against Drone, EMP Drone and Bike (and any other FAST / FLYING unit: list them, the designer
   wants to see side effects).
3. Player-facing text of SKEET and Flak Rounds: "+2 damage on flying and fast units" (talent text also in
   `talents.json`; keep the netrun sentence it has).
4. `export_proto.js` `unit_tags.skeet` keeps exporting the lever-0 name list ["B","D"] (regex at line ~344 must still
   match: the port depends on it); add `unit_tags.skeet_tags: ["FLYING","FAST"]` for the lever-1 read. `TAG_READS.md`
   row U2 and `tag_reads_check.js` updated; `strong_vs` of SKEET / ANTIAIR gains FAST where the data lists it.

## Checks and output
Own worktree under `D:/rc_tmp/fx2` (branch `fx2` off the base sha in the prompt); do not commit;
`git diff HEAD --binary > D:/rc_tmp/fx2/full.patch` (`git add -N` new files). Goldens: re-record only what changes and
name each file with the reason (expected: raids where a SKEET or Flak Rounds holder shoots a Bike; none is also a
valid answer). `replay_golden.js` 0 mismatches on all four sets (port set with the full README env line: unchanged
env); the previous commit's goldens replay clean with `RC_LEVERS_CL='{tagReads2:0}'` for every file that was not
re-recorded by FX1 for tagReads2 (say how you checked); both fuzzers 10 x 300 clean; `tag_check.js`,
`tag_reads_check.js`, `c1`, `c2`, `c4`, `c5`, `c6`, `boss1`, `charge` fixtures exit 0; a check (in `c5_fixture.js` or
`tag_reads_check.js`) that SKEET adds 2 against B, D and E with the lever on.

## Report (under 15 lines)
Units with FAST; what SKEET / Flak Rounds hit before -> after; goldens re-recorded; replay counts; patch path.
