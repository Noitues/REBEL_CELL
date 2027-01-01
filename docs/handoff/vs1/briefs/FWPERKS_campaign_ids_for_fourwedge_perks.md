# FWPERKS: Campaign B ids for the 24 new four-wedge perks

Port request 2026-12-09: four-wedge v24 (export at 339ad002c, branch claude/four-wedge-proto-abf076; read with
`git show 339ad002c:tools/proto_web/export_fourwedge/data/{talents,implants}.json`, never check out) has 24 FIGHT perk
rows with no Campaign B sticker / implant id, so the campaign's street offer cannot reach them: 8 majors, 7 minors,
6 implants with new ids, plus I_RECLAIM, I_BALLAST, I_LASTLINE. (DEADMAN / FILTER / PLATED / ETCHING / SNAPNUDGE
already have ids.) Designer 12-08: the old fight core gets no updates; this session does only drops the port needs.

## The change (content rows only)
- Find the 24 rows: every four-wedge talent / implant row at 339ad002c whose campaign id is missing from the Campaign B
  page content (`tools/proto_web/campaign_auto.html`: implants, wheel2 stickers) and its export
  (`export/data/implants.json`, the wheel2 / talent sticker file). List them; if you do not count 24, report the
  difference, do not pad.
- Add each to the Campaign B content with the id, name, family (tag template v1.3 words), tier (major / minor) or
  implant price class, and its four-wedge line as the text, copied from the four-wedge export. Use the four-wedge
  export's id where it gives one; otherwise follow the page's id pattern and list every id you coined.
- They have NO effect in the old fight (no old-core rule). Mark each row `fw_only: true`.
- They must NOT enter any offer, shop, wheel or reward pool of the old page: old-page behavior and RNG stay
  identical. The port reads the rows from the export.
- Page version v80-2. No lever.

## Done when
- `D:/rc_tmp/fwperks/full.patch` applies on base with `git apply --check --index`.
- Export regenerated (LF copy; the checkout is CRLF). All four replay sets replay with 0 mismatches and NO golden
  file changes (main 127 / 24195, layout 7 / 29110, gap0 7 / 23375, golden_port 107 / 14811).
- cell_fuzz, wheel_fuzz, tag_check, tag_reads_check pass (tag census may list the new rows as fw_only).
- A table: four-wedge row -> Campaign B id -> where added -> coined or copied.

## Stop when
2 h, or a golden changes: stop and report HANDOFF. Do not commit, do not push; hand back the patch.
