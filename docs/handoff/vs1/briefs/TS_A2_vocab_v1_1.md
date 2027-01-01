# TS-A2: template v1.1 vocabulary in the export data (data only)

Browser prototype export task (NOT Godot). Read `docs/design/v2/TAG_SCHEMA_PLAN.md` ("Drop A2", "Port answers"),
`tools/proto_web/export/README.md` sections "TS-A" and "TS-B", `tools/proto_web/export/tags_derive.js`, and the
addendum: `git show d1e51e68c:docs/design/power_template/ADDENDUM_v1_1.md` and
`git show d1e51e68c:docs/design/power_template/data/tag_template_v1_1.json`. Budget: 75 minutes wall.

## Hard limits
Data only: no rule, no number, no page behavior, no golden changes (the page changes only if a status -> state table
that TS-B moved into the page's `TAGDATA` must gain the v1.1 words; then the page's results must still not move).
Derivation tables only, closed vocabulary, UPPER_CASE values, snake_case fields, no nesting deeper than one dict
level, old fields untouched, `grower_tier` not `tier`.

## Deliver
1. `tags.json` / `hooks.json`: the v1.1 verbs (CLEAR, PREVENT, CAPTURE, MOVE_CARD, ADVANCE), triggers (ON_HIT in
   both modes, ON_ENEMY_ACTS, ON_TICK, ON_RAID_END, ON_FIGHT_END), states (EMPOWERED, HASTED, DRAINED, RESISTANT) and
   the `holder` vocabulary (YOU, YOURS, CORP, UNIT, THEIRS); `template_sha` d1e51e68c.
2. Every ops row's `hook` re-derived with the v1.1 words; `legacy_map.op_no_word` and `legacy_map.trigger_approx`
   end empty, or each remaining row is listed with why.
3. `statuses.json`: `state_id` for the 12 statuses that were null, per the addendum's mapping, and a new field
   `holder` on every status row.
4. Census (`balance/tag_census.js --write`): the FUSE, MOMENTUM and SURGE readers the addendum names are counted;
   `docs/design/v2/TAG_CENSUS.md` regenerated with a "v1.1" line comparing the headline numbers before and after.
5. README "TS-A2" section (new field `holder`, new vocabulary), for the port.

## Checks and output
Own worktree under `D:/rc_tmp/tsa2` (branch `ts-a2` off the base sha in the prompt); do not commit; `git add -N` new
files; `git diff HEAD --binary > D:/rc_tmp/tsa2/full.patch` with no golden file in it. `tag_check.js` exit 0;
`tag_reads_check.js` exit 0; `replay_golden.js` 0 mismatches on the main set (the other three only if the page
changed). Old-field check: stripping the new and changed tag fields gives the HEAD data.

## Report (under 25 lines)
Words added, rows still without a word, status mapping table, census headline before -> after, files changed,
patch path, not done.
