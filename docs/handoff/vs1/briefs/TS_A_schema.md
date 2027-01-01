# TS-A: tag template schema in the export data (drop A; data only)

Browser prototype task (NOT Godot). Read `docs/design/v2/TAG_SCHEMA_PLAN.md` (the plan; "Drop A" and "Port answers"
are binding) and the template: `git show claude/tag-template-9cb5a5:docs/design/power_template/TAG_TEMPLATE.md` and
`.../data/tag_template.json` (sections 2-5 and 9). Then `docs/handoff/vs1/briefs/COMMON.md` and
`tools/proto_web/export/README.md`. Budget: 120 minutes wall.

## Hard limits
- DATA ONLY. No rule, no number, no page behavior changes. The page's `BUILD_ID` does not move unless the embedded
  export needs it (say so). No golden is re-recorded: all four sets replay unchanged, and `data/golden/index.json`
  is byte-identical.
- Every new field is derived by a table in `export_proto.js` (or one helper module beside it), never typed per row in
  a JSON file. Rows the tables cannot classify are listed in the report, with the value you chose and why.
- Closed vocabulary: values come from the template only. Enum values are UPPER_CASE strings; field names snake_case;
  arrays for multi-value; `id` is the join key in every new file; no nesting deeper than one dict level.
- Old fields (`kd`, `role`, `r`, weapon type names) stay exactly as they are. Nothing is renamed.

## Deliver
1. New files in `tools/proto_web/export/data/`: `tags.json` (families with netrun face / raid face / scaler, every
   axis and its values, the `carries` matrix, bounds per object type, `legacy_map`, `template_sha` 0308cf96f),
   `hooks.json` (triggers, filters, scalers, verbs, each with `modes`), `enemies.json` (the 10 raid units keyed by
   the existing unit ids: `body`, non-default behavior fields `speed` / `layer` / `reach` / `approach` / `entry` /
   `focus` / `group`, and `armor`, `shield`, `hp` flat on the row), `assists.json` and `boss_abilities.json`
   (a `schema` list of field names and an empty `rows`).
2. New fields on existing rows, per the plan's table: growers (`object_type`, `scope`, `family`, `class`, `rarity5`
   or `tier`), cards / uniques / junk (`card_kind`, `keywords`, `target`, `lifetime`, `origin`, `enters`), weapons /
   mods / devices (`fire_pattern`, `damage_type`, `damage_tags`, `delivery`, `range_band`, `strong_vs`, `applies`),
   implants (`applies_to`), statuses (`state_id`, `side`), `raid_counter.json` (`answered_by_family`,
   `answered_by_damage_type`, `answered_by_damage_tag`: flat, not nested), every `ops/*.ops.json` row (`hook` =
   `{trigger, filters, verb, scaler}`), `ops/vocabulary.json` entries (`template_word`).
   Verify on the page before writing junk rows: corp-dumped GLITCH = `origin CORP`, `lifetime FIGHT` only if it
   really leaves the deck after the fight; report what the page does.
3. `export/tag_check.js`, run by the export, exit non-zero on: a value outside the vocabulary, an object type
   carrying an axis the `carries` matrix does not give it (or missing one it must carry), an ops row without `hook`.
4. `balance/tag_census.js` reworked on the new fields (replaces the V58a census): per family makers / readers in
   each mode, ORPHAN tags, objects with no build, UNANSWERED enemy behaviors, objects by scope. Output table into
   `docs/design/v2/TAG_CENSUS.md`. These are reported, not failed.
5. `export/README.md` "TS-A" section: every new file and field with one line each (this is what the port mirrors),
   and the list of ops whose effect needed a template word that does not exist (candidates for a ruling), not
   invented.

## Checks and output
Work in your own worktree under `D:/rc_tmp/tsa` (branch `ts-a` off the base sha given in the prompt); do not commit,
do not switch the game-v2 worktree's branch. `git add -N` new files; `git diff HEAD --binary > D:/rc_tmp/tsa/full.patch`.
`replay_golden.js`: 0 mismatches on main, `data/golden/campaigns_layout`, `data/golden/campaigns_gap0`
(`RC_LEVERS_CL='{gap1129:0}'`), `golden_port` (env line in export/README.md), with NO golden file in the patch.
`tag_check.js` exit 0. Both fuzzers 10 x 300 clean if the page changed at all.

## Report (under 40 lines)
Files and field counts; rows the tables could not classify; the census headline numbers (orphans, both-mode talents /
doctrines, raid implants, objects with no build) against the template's GAPS.md numbers (37 / 1 of 48 / 0 of 7 / 0 of
53 / 6) and why any differs; ops needing a new template word; replay counts; patch path; not done.
