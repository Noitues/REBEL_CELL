# Prototype export for the Godot port

Machine-readable half of the port spec (designer 2026-11-14: the game is data driven, tuning must not cost reintegration work).
Source: `tools/proto_web/campaign_auto.html`, build id in `data/export_info.json` (`v37-1 (2026-11-15)`); branch `game-v2`
(the commit is the one that contains this folder: `git log -1 -- tools/proto_web/export`).

## Regenerate
```
node tools/proto_web/export/export_proto.js            # all tables + golden runs (reads golden/selection.json)
node tools/proto_web/export/export_proto.js --select   # re-choose the golden runs (slow, minutes; writes golden/selection.json)
node tools/proto_web/export/export_proto.js --no-golden
node tools/proto_web/export/replay_golden.js           # replays every golden run through a fresh page; exit 0 = all digests equal
```
No dependencies, no DOM. The script loads the page in a `vm`, reads its tables, prints the counts and FAILS LOUDLY when an expected
table is missing. Two runs give identical bytes (tested). Page hooks: none added (the tables are read through the page's own
exports `TK`, `AM`, `CMA`, top-level consts reachable by `vm.runInContext`, and the source text of closure-internal items).

## Files (`data/`)
| file | content |
|---|---|
| `levers.json` | every lever: id, domain (netrun / raid / campaign), default, group (text before the colon of the description), description |
| `cards.json`, `implants.json`, `uniques.json`, `statuses.json`, `builds.json`, `junk.json` | netrun content; card numbers live in the card's hand-written `fn` (see `code_only.json`), the page's own `text_base / text_up1 / text_up2` hold them as text |
| `wheels.json`, `plans.json`, `strength_table.json`, `protocols.json` | netrun corp: 29 wheels with plan and wall / seal rule, plan steps, `TK.TIER` rows and the site-tier -> row mapping, segment types and protocols |
| `street_gen.json`, `campaign.json`, `classes.json` | street generation levers + 10 sample streets, city / Heat / raid / HQ / recruit / price levers, the 4 classes; `campaign.json` -> `stationing` (v37): the stationed-cells levers, state fields, move ids, adjacency |
| `weapons.json`, `mods.json`, `devices.json`, `emplacements.json`, `talents.json`, `traits.json`, `units.json`, `doctrines.json`, `raid_levels.json`, `chains.json`, `roles.json`, `rbuilds.json`, `layouts.json`, `site_slots.json` | raid content |
| `ref_decks.json`, `ref_crews.json`, `scenarios.json` | 180 resolved reference decks, the 60 raid reference crews, all 2217 built-in scenario specs |
| `rng.json` | the RNG algorithm, how each stream is seeded, 20 samples per stream for seed 1 |
| `code_only.json` | source text of every hand-written function the data refers to (`"$fn:<path>"`): the port hand-writes these |
| `golden/` | recorded runs (fights, raids) with a digest after every move; `golden/README.md` states the digest format |
| `export_info.json` | build id, counts, warnings of the last export |
| `../ENGINE_ORDER.md` | the order of resolution, from the code |

Conventions: pretty JSON, keys sorted, rows sorted by id, US English. `"$fn:<path>"` = the behavior is a function in the page; its source
is `code_only.json` -> `functions[<path>]`. Domain-qualified lever ids: the netrun and raid lever sets share some names.

## Prototype concept -> suggested Godot home
(left empty for the coordinator)

| prototype concept | suggested Godot home |
|---|---|
| | |

Filled by the coordinator 2026-11-14: the mapping lives in `docs/design/campaign_b/PORT_SPEC.md` section 4 (rules 4.1, data 4.2, views 4.3); the port session copies it here in slice S0 once the name map is approved, and keeps it current. Known gaps of this export: PORT_SPEC section 3.1.
