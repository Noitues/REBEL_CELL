# Power template (designer item A, 2026-11-30)

Breadth-first tag template for every power grower, before more content or balance (rulings A-D, DECISIONS 2026-11-30).

| file | what |
|---|---|
| `STS_AUDIT.md` | Slay the Spire (2; 1 at axis level) object types, tag axes, carriers vs hookers, hook patterns. Reference only. |
| `OUR_INVENTORY.md` | every REBEL_CELL power grower, its tags, produced states and hooks (from the prototype export) |
| `TAG_TEMPLATE.md` | the proposed schema: 12 cross-mode families, axes, carriers per object type, hook vocabulary, bounds |
| `GAPS.md` | gaps vs StS and our own interconnectedness; objects with no / thin builds; rulings B and D |
| `QUESTIONS.md` | 7 designer questions with defaults |
| `data/` | `our_objects.csv`, `our_tag_census.csv`, `sts_axes.csv`, `sts_tag_census.csv`, `sts_hook_counts.csv`, `tag_template.json` |
| `scripts/` | the census scripts (run with `python -I`; ours reads `tools/proto_web/export/data`, the StS ones read `D:/rc_tmp/sts_codex`) |

Rerun ours: `python -I docs/design/power_template/scripts/our_inventory.py tools/proto_web/export/data docs/design/power_template/data`
