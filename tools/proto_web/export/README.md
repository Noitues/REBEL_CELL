# Prototype export for the Godot port

Machine-readable half of the port spec (designer 2026-11-14: the game is data driven, tuning must not cost reintegration work).
Source: `tools/proto_web/campaign_auto.html`, build id in `data/export_info.json` (`v35-1 (2026-11-14)`); branch `game-v2`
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
| `street_gen.json`, `campaign.json`, `classes.json` | street generation levers + 10 sample streets, city / Heat / raid / HQ / recruit / price levers, the 4 classes |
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
**Proposal until the name map is approved** (PORT_SPEC section 4; names may change with `docs/design/campaign_b/NAME_MAP.md`).

| prototype concept | suggested Godot home |
|---|---|
| RNG (`rng.json`) | `core/proto_rng.gd` + `RngService` streams |
| TK fight state, card play, END TURN | `core/takeover_rules.gd`, `takeover_resolver.gd`, `takeover_session.gd`; `state/takeover_state.gd`, `takeover_segment_state.gd`, `takeover_deck_state.gd` |
| Card effects (`TK.CARDS.<id>.fn`) | `core/takeover_effects/` one handler per operation (S1b vocabulary) |
| Statuses | `core/takeover_statuses.gd` (+ handlers) |
| Corp plans (`SEQS`), WALL, SEAL, CRUSH, WAVE, boss phases | `core/takeover_plan.gd` |
| Exact forecast | `core/takeover_forecast.gd` (the resolver on a copy) |
| Strength table (`TK.TIER`) | config + `core/takeover_setup.gd` (tier and node type only) |
| Street generation, node types, rewards, shop, prices, unique roll | `core/street_generator.gd`, `street_session.gd`, `reward_rules.gd`, `price_rules.gd`; `state/street_state.gd` |
| AM raid layout and validator | `core/raid_layout.gd`, `raid_layout_validator.gd` |
| AM raid tick resolution, targeting, movement | `core/raid_resolver.gd` (name collides with the existing v0.9 file: see S0_INVENTORY), `raid_session.gd`; `state/raid_state.gd`, `raid_unit_state.gd` |
| Roles and chains | `core/raid_chains.gd` |
| Emplacements on claimed sites, supply, retake | `core/raid_sites.gd` |
| Campaign: sites, claims, Heat, raid triggers, HQ integrity, recruit, operative loss, win / lose | `core/war_campaign_rules.gd`, `heat_rules.gd` (reworked); `state/campaign_state.gd` (reworked), `operative_state.gd` |
| Session log | `core/session_log.gd` + `SaveService` |
| Bots (`CMA_BOT`, `AMR_BOT`) | `tools/` only |
| Levers (`levers.json`) | generated `content/config/b_{fight,street,raid,campaign}_config.tres` |
| Cards, implants, uniques, statuses, builds, classes, talents, traits | `content/b/...` resources via `tools/import_b/import_b.gd` |
| Weapons, mods, devices, emplacements, units, doctrines, chains, roles, layouts | `content/b/raid/...` |
| Reference decks and crews, scenarios, golden runs | test fixtures, a dev scenario menu, parity tests |

Filled by the coordinator 2026-11-14: the mapping lives in `docs/design/campaign_b/PORT_SPEC.md` section 4 (rules 4.1, data 4.2, views 4.3); the port session copies it here in slice S0 once the name map is approved, and keeps it current. Known gaps of this export: PORT_SPEC section 3.1.
