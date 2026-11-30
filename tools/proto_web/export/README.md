# Prototype export for the Godot port

Machine-readable half of the port spec (designer 2026-11-14: the game is data driven, tuning must not cost reintegration work).
Source: `tools/proto_web/campaign_auto.html`, build id in `data/export_info.json` (`v44-2 (2026-11-16)`); branch `game-v2`
(the commit is the one that contains this folder: `git log -1 -- tools/proto_web/export`).

## Regenerate
```
node tools/proto_web/export/export_proto.js            # all tables + golden runs (reads golden/selection.json)
node tools/proto_web/export/export_proto.js --select   # re-choose the golden runs (slow, 40+ min; writes golden/selection.json; KEEP_RAIDS=1 keeps the chosen raids and takes a few minutes)
node tools/proto_web/export/export_proto.js --probe-scripted [id]   # runs only the scripted fights (golden_sources/scripted_fights.json) and prints the rare tags each one covers
node tools/proto_web/export/export_proto.js --record-campaigns 2,3,4   # re-records the bot-played campaigns (golden_sources/campaigns.json), about 2 min each
node tools/proto_web/export/rng_audit.js               # prints the RNG audit of campaign 1 alone (the export runs it over all recorded campaigns)
node tools/proto_web/export/export_proto.js --no-golden
node tools/proto_web/export/replay_golden.js           # replays every golden run (fights, raids, campaigns) through a fresh page; exit 0 = all digests equal
node tools/proto_web/export/replay_golden_legacy.js    # HISTORICAL (old digest format; it no longer matches the regenerated goldens). The replay of the first export (old digest format): proves a page edit changed no behavior against goldens exported at 9d1d0a6e
```
No dependencies, no DOM. The script loads the page in a `vm`, reads its tables, prints the counts and FAILS LOUDLY when an expected
table is missing. Two runs give identical bytes (tested). Page hooks now present in `campaign_auto.html` (both are export-only, no behavior change; proven by `replay_golden_legacy.js` = 0 mismatches over 83 files / 3227 steps
before any golden was regenerated): `AM.__export` (TURRET_SITES, SYS, DOCTRINE_PUN / DOCTRINE_SYN, RB19, genLayout, genPaths, doctrineWave, wCalc: closure data and functions the
export could not reach) and the switch `__XP = {rng, cov}` (null in play: the export sets `__XP.rng` to count RNG draws per stream and call site and `__XP.cov` to see every status
the fight applies). Everything else is read through the page's own exports `TK`, `AM`, `CMA`, top-level consts and the source text of closure-internal items.

## Files (`data/`)
| file | content |
|---|---|
| `levers.json` | every lever (822): id, domain (netrun / raid / campaign), default, group (text before the colon of the description = a prototype version label), description, `config` |
| `cards.json`, `implants.json`, `uniques.json`, `statuses.json`, `builds.json`, `junk.json` | netrun content; card numbers live in the card's hand-written `fn` (see `code_only.json`), the page's own `text_base / text_up1 / text_up2` hold them as text |
| `wheels.json`, `plans.json`, `strength_table.json`, `protocols.json` | netrun corp: 29 wheels with plan and wall / seal rule, plan steps, `TK.TIER` rows and the site-tier -> row mapping, segment types and protocols |
| `street_gen.json`, `campaign.json`, `classes.json` | street generation levers + 10 sample streets, city / Heat / raid / HQ / recruit / price levers, the 4 classes |
| `weapons.json`, `mods.json`, `devices.json`, `emplacements.json`, `talents.json`, `traits.json`, `units.json`, `doctrines.json`, `raid_levels.json`, `chains.json`, `roles.json`, `rbuilds.json`, `layouts.json`, `site_slots.json` | raid content |
| `ref_decks.json`, `ref_crews.json`, `scenarios.json` | 180 resolved reference decks, the 60 raid reference crews, all 2439 built-in scenario specs |
| `rng.json` | the RNG algorithm, how each stream is seeded (eleven streams: the ten first documented + the raid doctrine pick found by the audit), 20 samples per stream for seed 1, `draw_order` (per drawing function: streams, draw counts per call site, the first call sequence) and `audit` (verdict over the 3 campaigns: 602k draws) |
| `code_only.json` | source text of every hand-written function the data refers to (`"$fn:<path>"`): the port hand-writes these |
| `golden/` | recorded runs: 63 fights (12 hand-scripted), 34 raids (3 site raids and the docked PURGE `dock-purge-4`; each ends in the raid aftermath), 3 full bot-played campaigns (3 won, re-recorded for v42; 418 checkpoints) with digests; `golden/README.md` states the digest format and the coverage |
| `export_info.json` | build id, counts, warnings of the last export |
| `../ENGINE_ORDER.md` | the order of resolution, from the code |

**`config` rule (levers.json).** Each lever names the generated Godot config it goes to: `fight`, `street`, `raid` or `campaign`. Domain `raid` -> `raid`; domain `campaign` -> `campaign`; domain `netrun` -> `street` when every read of the lever (`LV.<id>`) sits in reward / offer / implant roll / upgrade price code (`rollOffer`, `rollPowers`, `rollImps`, `classOffers`, `starterCards`, `up2Cost`) or the id is a reward-weight family read through a computed name (`rwC1..`, `iwU2..`); every other `netrun` lever (card, status, unique, plan and wheel rules) -> `fight`. The `group` field stays the prototype's version label.

Counts of the last export are in `data/export_info.json` (`counts`); the page build is `v44-2` (v44-1 of the prototype, game-v2 41767f00, + the export hooks + the `pinRule` description edit; SY1, SY2, SY3, SY4a, SY4b, SY4c, SY4d).

**Weapon merges at any time (v46, SY6).** New campaign lever `mergeAnytime` 1 (0 = v45: merges only in raid setup). Moves `lmerge:OPID:KEY:STAR` and the buy-and-merge `arm:w:STATION:I@OPID:m`. No golden covers it (the prototype checks it with node assertions); `node tools/proto_web/export/merge_fixture.js` writes the page probes `tests/fixtures/b_campaign/merge.json` (read only; run it after the other fixture exporters), compared by `test_city_merge`. ENGINE_ORDER section I (the prototype section H).

**Armory and resupply (v44, SY4d).** New campaign levers `armoryRule` 1 (0 = v43), `armoryCityOffers` 3, `armoryCityDevices` 2, `lockerMax` 2, `siteStockMax` 3; new raid levers `armoryRule` 0 (the campaign sets it), `resupplyOffers` 2, `resupplyReroll` 0, `resupplyAuction` 1. Campaign moves `arm:w:STATION:I@OPID` / `arm:d:STATION:I` (hand-written map flow like `shop:`; no content row needs an operation); campaign fields `C.siteStock`, `C.armSold`. No digest format change; no existing golden changed. The prototype's `raid50-armory` is appended after the port's raids (`raids/36_raid50_armory.json`). The raid digest does not carry the shop contents, the reroll block or the city armory: `armory_fixture.js` (new, read only) writes `tests/fixtures/b_campaign/armory.json`, page probes over the campaign goldens (the Armory / Resupply shops at every new planning round, every station's offers and prices, armory moves on copies, crafted full stock / full locker cases), compared by `test_raid_armory`. `rng_audit.js` names the city armory roll (`armoryRoll`, its own state per station and raid) as a documented stream. The three campaigns re-recorded (`--record-campaigns 2,3,4`); the bot never buys at the city armory.

**Weapon lockers (v43, SY4c).** New campaign levers `lockerRule` 1 (0 = v42: only the best merged weapon plus PACK RAT's extra is kept) and `lockerPackSpare` 1. The crew's `keep` entries are the locker `{k, st, mod, lk, eq}`; raid weapons gain `lk` (the locker's owner id) and `cy` (arrived from the shared inventory `C.carry`, which a lost operative's locker also fills). No digest format change; no existing golden changed. The prototype's new `raid50-locker` is appended after the port's raids (`raids/35_raid50_locker.json`); the three campaigns re-recorded (`--record-campaigns 2,3,4`). The balance bench (`tools/proto_web/balance/`) is not port scope.

**Route slots and the opening rule (v42, SY4b).** New levers: `slotRule` (campaign 1; raid 0 = v41), `slotShare` 0 (0 / 1 / 2), `remoteReach` 0 (measurement only), `openMaxLoss` 4, `openSeeds` 6, `openGuard` 1, `openTries` 24, `openHpCap` 12; `dockMax` / `dockMaxHq` 0 (no cap), `siteRaidRadius` 6, `siteRaidHp50` 90, `siteRaidHp75` 80, `purgePct` 500. New file `sequence_check.json` (the page's opening check: levers, `start_bonus` = OPEN_START, one row per wheel x row x boss variant, `violations`; imported into BTakeoverRulesData). SY4b port-side export edits: sequence_check.json `check` (what the check walks, read from openingRows), `raid_fixture.js` `slot` probe (sockets, dockWhy, whyDev, wallCellFor in the four slot modes), `golden_fight_inputs.js` carries the guard's levers. `tools/proto_web/balance/` (the prototype's bench) is not read by the export or the port.

**Docked raid balance (v41, SY4a).** New levers on both sides: `dockSupKeep`, `dockSupPct`, `dockSupSide`, `dockSupReach`, `dockSupMax` (config groups `v41 dock`; the campaign copies them onto a docking raid with the v40 dock levers). Changed defaults: `dockHit` 1, `siteRaidHp25` 140, `siteRaidWavePct50` 74, `siteRaidHp50` 105, `siteRaidWavePct75` 60, `siteRaidHp75` 92; the WEAK reference crews; the campaign bot's `BOT_RETRY` (campaigns re-recorded). SY4a port-side export edit: `raid_fixture.js` writes a `sup` probe (the page with the supporter levers on) for every docking site raid with a supporter.

**Dock at the site (v40): IN the port scope (designer 2026-11-15, PORT_SPEC 15).** Levers `dockRule` (campaign 1; raid 0 = v39 exactly, the campaign copies `dockRule`, `dockRadius`, `dockRadiusHq`, `dockPerSocket`, `dockMin`, `dockMax`, `dockMaxHq`, `dockGap`, `dockOverrun`, `dockHit` and sets `dockHq` for the PURGE), config groups `v40 dock`. Moves `dock:W@CELL` / `undock:W` (hand-written raid flow like `place:`; no content row needs an operation). SY3 port-side export edits: the raid digest's weapon rows carry the socket (`[id, k, st, mod, hold, sock]`) only when the raid docks (every other digest is byte-for-byte the v39 format); `raid_fixture.js` writes a `dock` probe (the page's junctions, every beacon's sockets, the dockWhy short code of every weapon on every cell) for every docking raid; the raid selection is the prototype session's v40 one plus the port's `siteraid-50-2` and `siteraid-75-0` (a docked supporter, a Heat 75 site raid); the three campaigns re-recorded (`--record-campaigns 2,3,4`: the bot docks).

**Stationed cells (v37), site raids (v38), no raid inside a street (v39): IN the port scope (designer 2026-11-15, PORT_SPEC 14).** Levers `stationing` (0 = the v36 rules), `siteRaid` (0 = the v37 road raids), `raidWaitStreet` (0 = the v38 mid-street interlude); all default 1. `campaign.json` `stations` holds the pin table (read from the page's `pinOf` / `moveFree`), the move grammar, state fields and `$fn:` references; `stations.site_raids` the site-raid levers, numbered rules, state fields (`claimedAt`, the route's `sr` block, roster kinds) and `$fn:` references. Nothing is held (no `held` marker; the importer fails on one): this is campaign / raid flow, hand-written code like `campaign.json` `flow_code`, no content row needs an operation. The campaign digest carries `stations`; the raid digest a station per operative (`HQ`, a site id, or `support:<from site>:<side>` for a site-raid supporter) and, in a site raid only, `site_raid` (kind, target, why, n, core side, lanes, rounds, core, income, wave sizes).

```
node tools/proto_web/export/hook_proof.js <plain page.html> [filter]   # every golden file through the plain page (git show game-v2:tools/proto_web/campaign_auto.html) and the hooked page: 0 differences = the hooks change no behavior
```

EG1: `wheels.json` also holds `spins` (the corp pointer spin table) and `spin_back`; every wheel-status row of `statuses.json` has `init` (its start value: a lever, 0 or empty text); the 12 non-unique POWER cards carry `ops_power` (the standing rows, from `ops/powers.ops.json`).

Conventions: pretty JSON, keys sorted, rows sorted by id, US English. `"$fn:<path>"` = the behavior is a function in the page; its source
is `code_only.json` -> `functions[<path>]`. Domain-qualified lever ids: the netrun and raid lever sets share some names.

## Prototype concept -> Godot home
**Approved 2026-11-14** with the name map (`docs/design/campaign_b/NAME_MAP.md`, DECISIONS "name map and S0 inventory calls approved"). Filled and checked against the tree at G5c (2026-11-21); paths are under `scripts/` unless stated.

| prototype concept | Godot home (as shipped) |
|---|---|
| RNG (`rng.json`) | `core/proto_rng.gd`, `core/proto_streams.gd`, number helpers `core/proto_num.gd`; `RngService.proto_*` |
| TK fight state, card play, END TURN | `core/takeover_rules.gd`, `takeover_resolver.gd`, `takeover_session.gd`, `takeover_setup.gd`, `takeover_hit.gd`; `state/takeover_state.gd`, `takeover_segment_state.gd`, `takeover_deck_state.gd`, `takeover_card_state.gd` |
| Card effects (`TK.CARDS.<id>.fn`) | `core/takeover_effects/` (one `takeover_op_*.gd` handler per operation of the S1b vocabulary, `takeover_effects.gd` dispatches) |
| Statuses and implant / POWER hooks | `core/takeover_hooks.gd`, `takeover_content.gd` (rows from `content/b/status`, `content/b/implant`) |
| Corp plans (`SEQS`), WALL, SEAL, CRUSH, WAVE (named SURGE in the port), boss phases | `core/takeover_plan.gd`, `takeover_opening.gd` |
| Exact forecast | `core/takeover_forecast.gd` (END TURN run on a copy) |
| Strength table (`TK.TIER`) | `content/b/strength_row`, config `content/config/b_fight_config.tres`, `core/takeover_setup.gd` (tier and node type only) |
| Street generation, node types, rewards, shop, prices, unique roll | `core/street_generator.gd`, `street_session.gd`, `reward_rules.gd`, `price_rules.gd`, `b_street_run.gd`; `state/street_state.gd`, `street_node_state.gd`, `street_offer_state.gd` |
| AM raid layout and validator | `core/raid_layout.gd`, `raid_layout_gen.gd`, `raid_layout_validator.gd`, `raid_city_cut.gd` |
| AM raid tick resolution, targeting, movement | `core/raid_round_resolver.gd`, `raid_acts.gd`, `raid_setup.gd`, `raid_plan.gd`, `raid_dock.gd`, `raid_digest.gd`; `state/b_raid_state.gd` |
| Roles and chains | `core/raid_acts.gd`, `raid_round_resolver.gd` (chain rows from `content/b/chain`, `content/b/role`) |
| Emplacements on claimed sites, supply, retake, site raids and routes | `core/raid_site_builder.gd`, `raid_route.gd`, `raid_outcome.gd`, `raid_rolls.gd` |
| Campaign: sites, claims, Heat, raid triggers, HQ integrity, recruit, operative loss, win / lose | `core/b_campaign_session.gd`, `b_campaign_raid.gd`, `b_campaign_armory.gd`, `b_campaign_merge.gd`, `b_city_map.gd`, `heat_rules.gd`; `state/b_campaign_state.gd`, `b_operative_state.gd` |
| Session log, saves, restart | `core/b_campaign_save.gd` (inputs replayed on load; save version 6) + `SaveService` |
| Bots (`CMA_BOT`, `AMR_BOT`) | `tools/` only (the prototype's own; the port reads their moves as golden inputs) |
| Levers (`levers.json`) | generated `content/config/b_{fight,street,raid,campaign}_config.tres` (schemas `scripts/data/b_*_config_data.gd`) |
| Cards, implants, uniques, statuses, builds, classes, talents, traits | `content/b/...` resources via `tools/import_b/import_b.gd` (schemas `scripts/data/b_*_data.gd`) |
| Weapons, mods, devices, emplacements, units, doctrines, chains, roles, layouts | `content/b/` (`mod`, `device`, `doctrine`, `chain`, `role`, `layout`, ...) via the importer |
| Reference decks and crews, scenarios, golden runs | `content/b/ref_deck`, `ref_crew`; test fixtures under `tests/fixtures/b_*`; parity tests `test_takeover_golden_fights`, `test_street_golden`, `test_raid_golden`, `test_campaign_golden` |

The mapping rules live in `docs/design/campaign_b/PORT_SPEC.md` section 4 (rules 4.1, data 4.2, views 4.3). Known gaps of this export: PORT_SPEC section 3.1.

## VS1 notes (2026-11-29)
- Scripts, `ops/` and fixtures are the port's versions (port-campaign-b); local changes: `replay_golden.js` env `GOLD` (another golden folder) and `RC_LEVERS_CL` / `RC_LEVERS_LV` (JSON lever overrides on every fresh page); `export_proto.js` drops a scripted fight that no longer plays (warning, not fatal: `sf-cordon` under V51 rules).
- `golden_port/` = the port's own goldens (63 fights, 41 raids, 3 campaigns, recorded under its `proto_replay` old rules). They replay with 0 mismatches (107 files, 14811 steps) through this page with the V51 levers at their old values:
  `GOLD=tools/proto_web/export/golden_port RC_LEVERS_CL='{overCapPay:1,mfFreeMove:1,stashUp:0,rosterRule:0,cellRule:0,wheelRule:0,streetBranch:0,gridSource:0,bossHpBase:3,gap1129:0}' RC_LEVERS_LV='{allAct:0,drawReshuffle:0}' node tools/proto_web/export/replay_golden.js`
- V52: `data/start_config.json` (b_start_config.tres fields), `roster_fixture.js` (take / bench / field / sell checks, preview == paid), `--record-campaigns` uses `CMA_BOT.startMoves`.
- V53: `data/cell_config.json` (b_cell_config.tres fields) and `data/cell_doctrine.json` (one row per cell_doctrine .tres), `cell_fixture.js` (rules checks), `cell_fuzz.js` (random-move campaigns: throws / no-legal-move / wedge mismatches); campaign goldens: 7 under cellRule 1 (2 stress goldens carry `levers`), digests gain `cell`; the port goldens replay with `rosterRule:0,cellRule:0` added to `RC_LEVERS_CL`.
- V54: item 0 DEAD MAN'S SWITCH fix (`fights/02_ref_fire_strong_boss.json` re-recorded; `golden_port` unchanged), `data/talent_wheel_config.json` (b_talent_wheel_config.tres fields) and `data/talent_wheel.json` (one row per content/talent_wheel .tres), `wheel_fixture.js` (200 random placements vs a transcription of talent_wheel.gd + rule checks), `wheel_fuzz.js` (random-move campaigns), `lever_fingerprint.js` (5-seed move-list hash: lever-old fingerprints). The port goldens replay with `RC_LEVERS_CL='{overCapPay:1,mfFreeMove:1,stashUp:0,rosterRule:0,cellRule:0,wheelRule:0}'`.
- V55: `city_grids/` (the port's RGD1 raid grids, copied as-is from port-campaign-b @ ae30fc5a9; `city_grids_embed.js` writes the compact copy into the page), `data/street_branch.json` (PNB1 streets, config + 288 sample streets), lever `gridSource` (1 city grids, 0 = v54), lever `streetBranch` (1 branching street, 0 = v54; `streetStarts` 3, `streetMaxLinks` 2), move `tal:OPID@A@B`. `street_gen.json` keeps the v54 street (streetBranch 0). The 7 campaign goldens, 1 new raid golden (`raids/*_dock_purge_4_tal`: the PURGE raid followed by 3 `tal:` moves; selection entry `"tal": 3`) and the raid goldens that play a site raid were re-recorded; `campaign_fixture.js`, `armory_fixture.js`, `merge_fixture.js` now honor a golden's header `levers`. The port goldens replay with `RC_LEVERS_CL='{overCapPay:1,mfFreeMove:1,stashUp:0,rosterRule:0,cellRule:0,wheelRule:0,streetBranch:0,gridSource:0,bossHpBase:3,gap1129:0}'`.
- V57: master lever `gap1129` (campaign, 1; 0 = v56 exactly) and everything it gates (new ids `new_1129: true`, list in docs/design/v2/VS1_NEW_TONIGHT.md; numbers in ENGINE_ORDER.md section P). `data/cell_doctrine.json` +ENTRENCH, `data/talent_wheel.json` +W_TILL / W_PATCH / W_RIG, `data/levers.json` +gap1129 / aimRepair / botBenchOne / botLoseFirst / t3aHp / t3bHp and new defaults (fireHardHp 12, fireSuppressN 10, b18Focus 6, b18Line 10, siteRaidHp25 / 50 / 75, siteRaidWavePct75). Campaign goldens (`golden_sources/campaigns.json`, `data/golden/campaigns`, `campaigns_layout`) keep their recorded moves and carry `gap1129: 0` in their header levers (not re-recorded: the 6th sticker and the new minors change the offers, so the old move lists are valid only with the master lever at 0); fight and raid goldens are replayed under the new defaults by the export. `golden_port` replays with `gap1129:0` in the env line above.
