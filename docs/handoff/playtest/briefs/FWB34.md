# FWB34: Campaign B export with the 24 v24 perks (game-v2 00e08a9fb, FWPERKS)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb34 in NEW worktree D:/rc_tmp/fwb34/wt. Pattern: SY36 / FWB22.
Export: game-v2 @ 00e08a9fb (page v80-2), tools/proto_web/export: talent_wheel2.json 58 -> 73 (MAJOR NECRO, HANDOFF,
AFTER, CHAINB, WARM, TRANSF, REFIT, BADW; MINOR FRESH, FAR, REDLINE, STEADY, DEEP, RETOOL, SHORTF), implants.json
54 -> 63 (LEECH, BLOODBANK, QUICKCHANGE, SPAREPARTS, STRAY, REMOTE, RECLAIM, BALLAST, LASTLINE). Every new row has
`fw_only: true`; ids are the four-wedge export's campaign_b_id. No pool / RNG / golden changed (golden_port 107/14811).
Items:
1. Run the Campaign B import (tools/import_b/import_b.gd) from that export; check_import counts + hash pass. Never
   hand-edit generated content.
2. `fw_only`: the importer keeps the flag (schema field, smoke check, DECISIONS note per CLAUDE.md rule 8). Rows with
   fw_only are offered (talent wheel offers, implant offers, shop) only when the street fight is four-wedge (the
   shipped default after FWB32) and never in Takeover mode; no other offer changes. Seeded offers in Takeover mode stay
   byte-identical (golden).
3. Placeholder data kept as exported: implant rarity "uncommon", price_credits 32 (designer to confirm; note it in the
   report). RECLAIM / BALLAST / LASTLINE have family []: make sure offer filters and tag reads accept an empty family.
   Implant LEECH vs card LEECH: different tables; check no lookup collides by name.
4. The FWB28 adapter map and FWB31 PerkArt now resolve these ids: a test that each of the 24 reaches a four-wedge fight
   as its FIGHT perk and shows its NF13 sticker (PerkArt not null).
5. DECISIONS "2026-12-09 FWB34".
Owns: content/b (generated), importer, b schemas (fw_only), offer filters, fw_street_adapter map, tests.
Not: four-wedge core, art, UI layout.
Done when: `check.py pre --base <BASE>` green (smoke + validate + check_import); `run_tests --select fwb` and the import
/ offer tests it selects 0 failing.
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, counts.
