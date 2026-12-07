# Power template (designer item A, 2026-11-30)

Breadth-first tag template for every power grower, before more content or balance (rulings A-D, DECISIONS 2026-11-30).

| file | what |
|---|---|
| `STS_AUDIT.md` | Slay the Spire (2; 1 at axis level) object types, tag axes, carriers vs hookers, hook patterns. Reference only. |
| `OUR_INVENTORY.md` | every REBEL_CELL power grower, its tags, produced states and hooks (from the prototype export) |
| `TAG_TEMPLATE.md` | the proposed schema: 12 cross-mode families, axes, carriers per object type, hook vocabulary, bounds |
| `GAPS.md` | gaps vs StS and our own interconnectedness; objects with no / thin builds; rulings B and D |
| `QUESTIONS.md` | 7 designer questions with defaults |
| `ADDENDUM_v1_1.md` | template v1.1 words (verbs, triggers, states, family readers); section 6 = v1.2, the audit v2 rulings (2026-12-02) |
| `POWER_GROWTH_AUDIT_v2.md` | **the audit reworked on the template (2026-12-02)**: builds, gaps, proposals, 7 designer questions |
| `AUDIT_v2_OBJECTS.md` | every object (335), one row each: builds, role, gap, proposal (generated) |
| `STS_FAMILY_PASS.md` | **the Slay the Spire family pass (2026-12-04)**: StS allocated to the twelve four-wedge families twice, identities, rework, 29 misfits in our content, 7 questions |
| `STS_FAMILY_MEMBERS.md` | every StS object (1158) by family after pass 2 (generated) |
| `TAG_STATUS_SHEET.html` | **the full tag and status sheet (2026-12-04)**: 129 rows, twelve families and their sub-families, four-wedge EXISTS / RENAME / NEW / CUT, tiers, gap; review page https://claude.ai/artifact/7t9AFYCD3rHPkTVdvpqRM1 (generated from `data/tag_status_sheet.json` by `scripts/tag_status_sheet.js`; then `scripts/tag_template_states.js` refreshes the template states) |
| `data/` | `our_objects.csv`, `our_tag_census.csv`, `sts_axes.csv`, `sts_tag_census.csv`, `sts_hook_counts.csv`, `tag_template.json` |
| `scripts/` | the census scripts (run with `python -I`; ours reads `tools/proto_web/export/data`, the StS ones read `D:/rc_tmp/sts_codex`) |

Rerun the v2 audit (game-v2 checkout G): `node scripts/audit_v2_dump.js G D:/rc_tmp/audit_v2.jsonl`, then
`python -I scripts/audit_v2_build.py D:/rc_tmp/audit_v2.jsonl docs/design/power_template` (hand notes: `data/audit_v2_notes.txt`).

Rerun the StS family pass: `node scripts/sts_family_pass.js D:/rc_tmp/sts_codex/eng 2 D:/rc_tmp/fw/pass2.csv`, then
`node scripts/sts_family_members.js D:/rc_tmp/fw/pass2.csv docs/design/power_template` (hand calls: `data/sts_family_overrides_p1.txt`, `_p2.txt`).

Rerun ours: `python -I docs/design/power_template/scripts/our_inventory.py tools/proto_web/export/data docs/design/power_template/data`
