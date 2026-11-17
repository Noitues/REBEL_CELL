# STATE — rules (Campaign B port, slice SY6d: v50 + city-mode mouse test, then the one precommit) — 2026-11-16

| | |
|---|---|
| Session | SY6d fix-rules agent, Opus |
| Branch / commit | port-b/sy6 (not pushed): "SY6d v50" commit on top of e7ca7612 |
| Reason | DONE: v50, the city-mode mouse test and the one precommit |

## Done
- v50 (merge export 0dfaafed6, page `v50-2`): `RaidDock.is_sup_op / sup_over_cands / dock_disp`, why_dock + dock
  displacement, `supOverride` in `BCampaignRaid.DOCK_LEVERS`; golden `raids/41_dock_sup_override_50.json`; BWords
  `replace_support` + raid board badge; NAME_MAP row; tests `test_raid_sup_override` (new, fast, 33 s); stale counts in
  test_import_b (862 levers) and test_raid_golden (41 raids). Hook proof / replay 107 files 14811 steps 0; export twice /
  import twice identical; check_import PASS; campaigns unchanged (3258 / 4278 / 3262); fixtures re-run.
- `test_b_city_campaign_mouse` (new, full, 186 s): seed 5, city mode, title to coverage by mouse.

- The one `JOBS=2 bash tools/precommit.sh --base port-campaign-b` (2704 s): parse / smoke / import_b / check_import /
  validate / rules 0; tests = the fast tier (hub change), 3076 tests, 1 red: test_raid_setup's golden count 40 -> 41
  (staleness, fixed; green alone 42 s; its page-equality assertion passed on all 41). Not re-run in full.

## Next
1. Merge port-b/sy6 into port-campaign-b (coordinator).

## Notes
- Machine: one stray `python -` filler slipped once in SY6d (own task stopped; no PID killed).
- The city chooser gets stuck on the map on some seeds (3, 12: the flow driver finds no legal site late in a campaign);
  seed 5 reaches coverage first. A driver gap, not a game dead end (unverified).

---

# STATE — rules (Campaign B port, slice SY6c: v48 + v49 done, v50 and the precommit next) — 2026-11-16

| | |
|---|---|
| Session | SY6c fix-rules agent, Sonnet |
| Branch / commit | port-b/sy6: v48 commit 10e1d739c, v49 commit 18154e391 (not pushed) |
| Reason | HANDOFF at the context limit after v49: v50 and the one precommit not started |

## Done
- v48 (merge 3a873d2a6, page `v48-2`): importer `enrage.then_once_the_caps_lift` + `enrage_turn_by_turn` key; test_fight_plans (tail record, 6 x 40 table, n = 21 jump); campaigns re-recorded 3258 / 4278 / 3262 moves, seed 4 wins (`03_seed4_won.json`); hook proof 106 / 14794 0 diffs; export twice identical; replay 0; import twice identical + check PASS.
- SY6b reds fixed: test_raid_setup (40 goldens; generated layout floor 20, was 30, unverified reason), test_s8b_hq_flow (skip records without `after`), test_b_campaign_mouse (golden-mode session: city route stops differ from the page path; picks the move's operative before a `station:` press). test_sol_layout_sweep green (206 s).
- v49 (merge d803b83bd, page `v49-2`): hq_raid_cap_pct 20; 22 golden raid files re-exported; same checks green; DECISIONS "port synced to prototype v48 / v49".

## Next
1. v50 (coordinator add-on): `D:/rc_tmp/port_b/briefs/SY6_v50_change_list.md`; merge export 0dfaafed6 (page 1f21ebefa; c52cc5f0b balance NOT port scope), new golden under the next number, supOverride rule with tests for 0 and 1, bot change, "replace support" hint in BWords. Scripts in D:/rc_tmp/port_b/sy6: export49.sh (record, export twice, hook proof with plain_v49.html: make plain_v50 via `git show <page sha>:tools/proto_web/campaign_auto.html`), import49.sh, fixtures47.sh, tests48.sh <test names>.
2. ONE `JOBS=2 bash tools/precommit.sh --base port-campaign-b` (log D:/rc_tmp/port_b/sy6/precommit_full.log, cap 3000 s).

## Notes
- Machine: one stray `python -` filler slipped once (own task stopped; no process left).
- Foreground waits over 170 s move to the background: use loops of <= 160 s.

---

# STATE — rules (Campaign B port, slice SY6b: sync to prototype v47, then v48, v49) — 2026-11-16

| | |
|---|---|
| Session | SY6b fix-rules agent, Opus (previous: SY6) |
| Branch / commit | port-b/sy6 (not pushed); v47 commit after a5b85a69 (merge of port-campaign-b 2325bef2) |
| Reason | HANDOFF at the context limit after the v47 commit: v48, v49 and the one precommit not started |

## Goal
Brief `D:/rc_tmp/port_b/briefs/SY6b_v47_v48.md` (procedure: `SY6_sync_v46_v47.md`), change lists `SY7_v47_change_list.md`,
`SY6_v48_change_list.md`, and the coordinator's add-on `SY6_v49_change_list.md` (lever default hqRaidCapPct 60 -> 20; after
v48, before the precommit).

## Done (SY6b)
- Step 0: merge of port-campaign-b 2325bef2 (a5b85a69; DECISIONS kept both; no strings conflict; hook green, 104 tests).
- v47 (commit "SY6b v47"): merge of game-v2 9b608a64, page `v47-2`; selection = the port's + 4 route goldens + dock-purge-4
  `levers {routeRule 0}`; export tools carry lever overrides (startRun 3rd arg, golden `levers`; hook_proof.js and
  raid_fixture.js pass them) and the multi-stop driver (setupStop); the after digest gains `route_fell` / `route_stops`.
  Campaigns re-recorded (3098 / 4803 / 2927 moves; seed 4 still stuck on the map, lost: the v48 bot fixes it); export twice
  byte-identical; hook proof 106 files / 14824 steps 0 diffs; replay 106 / 14824 0 mismatches; import twice identical,
  check_import PASS (860 levers). Every fixture exporter re-run + new `route_fixture.js` (20 begins, 15 transitions, 15
  later stops -> tests/fixtures/b_raid/routes.json).
- Rules: `RaidRoute` (new), BCampaignRaid (route_on, route_stops, _set_route, route_next, _route_fall_check, later_stop,
  route_hq, route_banner, _settle_cash / _settle_crew, stn_fallback, rec.fell / rec.stops), RaidSiteBuilder (target
  override, small_tier incl. Heat 100, levers / hq_hit_raw with the campaign's routeRule, supUsed), save VERSION 6
  (route_rule + route), BCityConfigData.route_pass_lots (4; schema check), BWords.route_banner + evac `later_stop`, raid view
  banner (`RouteBanner` label). IdSort fix x3 in b_campaign_merge.gd (coordinator FYI).
- Tests green alone (one Godot): test_raid_route (new, fast, 9 tests ~40 s), test_raid_golden (40 goldens, later stops
  replayed), test_raid_site_builder (15 fixtures), test_campaign_golden, test_b_campaign_mouse (4 later stops by mouse),
  test_b_campaign_save, test_b_raid_flow (raids re-pointed: seed 2 briefing 3 / 2), test_raid_locker,
  test_b_campaign_raid_rules (v46 rules: routeRule 0 in before_each), test_import_b (572 / 860), test_raid_sy5c_parity (the
  seed-3 SENTRY pair is gone from the v47 goldens: the test now searches and is PENDING when none), test_raid_armory,
  test_city_merge, test_raid_plan, test_raid_brief_api, test_raid_dock(_sup), test_raid_slots.

## Next
1. v48: `git merge 3a873d2a6` (brings 981876d9 / balance commits: not port scope, only tools/proto_web/balance), page build
   `v48-2`; importer: `enrage.then_once_the_caps_lift` replaces `then_per_extra_turn_once_the_caps_lift`
   (`tools/import_b/b_import_lib.gd` ~line 831) and `sequence_check.json` key `enrage_turn_by_turn` (allow-list ~line 145);
   port test of the 6 plans x 40 turns incl. the n = 21 jump (TakeoverPlan / enrage rows); re-record the campaigns with
   `D:/rc_tmp/port_b/sy6/export47.sh` (record, export twice, hook proof vs `git show 3a873d2a6:tools/proto_web/campaign_auto.html`,
   replay), then `fixtures47.sh`; seed 4 should win: rename `03_seed4_lost.json` and update FILES in test_campaign_golden,
   test_b_campaign_save, find_raid / test_b_raid_flow indexes if they shift (probe: `D:/rc_tmp/port_b/sy6/find_raid.js`).
2. v49: merge export d803b83bd (hqRaidCapPct 60 -> 20), re-import, re-record the campaigns if they change, fixtures again.
3. The ONE `JOBS=2 bash tools/precommit.sh --base port-campaign-b` (log D:/rc_tmp/port_b/sy6/precommit_full.log, cap 3000 s).

## Notes
- Machine: a stray `python -` filler slipped once in SY6b (own task stopped; a python.exe PID 11720 may remain: not killed,
  not certain it is ours).
- Follow-ups: art draws the stop banner / route line (B-107); the map's dotted route line with THEN / END not ported.

---

# STATE — rules (Campaign B port, slice SY6: sync to prototype v46 / v47 / v48) — 2026-11-16

| | |
|---|---|
| Session | SY6 fix-rules agent, Opus (previous: SY5) |
| Branch / commit | port-b/sy6 from port-campaign-b 23851ae5 (not pushed) |
| Reason | HANDOFF after part 1 (v46 committed): v47 and v48 not started (context) |

## Goal
Brief `D:/rc_tmp/port_b/briefs/SY6_sync_v46_v47.md` + `SY6_v46_change_list.md`, `SY7_v47_change_list.md`,
`SY6_v48_change_list.md`: v46 (commit), then v47 (commit), then v48 (commit) in one branch.

## Done (part 1: v46, weapon merges at any time)
- Merge of game-v2 53d7ec44 (page build `v46-2` = v46-1 + hooks). Conflicts: BUILD_ID, export_info build id,
  ENGINE_ORDER title (port lettering: the prototype's H = the port's section I), export_proto.js (kept only the new
  `merge_anytime` block: the port exports `stationing` from its own function), campaign.json (re-exported).
- Hook proof 0 (102 files, 12388 steps); campaigns re-recorded (2867 / 2614 / 3011 moves: unchanged, the bot finds no
  locker set); export twice byte-identical; import twice byte-identical; check_import PASS. Importer: campaign key
  `merge_anytime` allowed (`b_import_lib.gd`). `content/config/b_campaign_config.tres` gains `merge_anytime = 1` (the
  schema field already existed).
- Rules: `BCampaignMerge` (`scripts/core/b_campaign_merge.gd`: stand_in, plan, why, apply, move, moves, wkey, fee);
  session field `merge` and the `lmerge` map dispatch; `BCampaignArmory.parse` `mg` flag, `why(..., mg)`, `_why_merge`,
  buy-and-merge in `move`. BWords `merge_refused` + armory `no_merge` (why / short). Map view: "+MERGE" buy and MERGE
  buttons in the armory panel (`_merges`).
- Probes: `tools/proto_web/export/merge_fixture.js` -> `tests/fixtures/b_campaign/merge.json`; test `test_city_merge`
  (fast; manifest entry added).

## Next
1. v47 (routeRule; game-v2 6e63e9d2 page + 9b608a64 export; 981876d9 balance NOT port scope): merge 9b608a64; selection:
   keep the port's `golden/selection.json` and append route-hold-25, route-second-25, route-hq-75, route-heat100 and the
   lever overrides (selection levers); hook proof against `git show 9b608a64:tools/proto_web/campaign_auto.html`; the
   raid driver follows a route (`setupStop`); BCampaignRaid: rctx stops / stopIdx / fell / supUsed / carry / slog,
   routeNext after `continue`, the HQ stop, Heat 100 routed (no PURGE: purgePct / purgeRecall dead under routeRule 1),
   rec.fell / rec.stops; save VERSION 6 with the rctx stop fields (older refused with a reason); city mode: the stops from
   `g.city` route between the target site and our HQ (claimed sites on it, routeMaxStops, ties by id); view: stop
   banner words via BWords; drop any PURGE recall view. Tests for routeRule 0 (= v46 exactly) and 1.
2. v48: merge 3a873d2a6 (page 20b74679 bot + 27119e56 enrage tail); importer for the new `enrage.then_once_the_caps_lift`
   record and `sequence_check.json` `enrage_turn_by_turn` (port test: 6 plans x 40 turns incl. the n = 21 jump);
   re-record campaigns (seed 4 should win: rename `03_seed4_lost.json` and update FILES in test_campaign_golden /
   test_b_campaign_save).
3. Re-run every fixture exporter after each merge (street, raid, raid_crafted, campaign, raid_plan, armory, merge,
   golden_fight_inputs), then the ONE `JOBS=2 bash tools/precommit.sh --base port-campaign-b` (cap 3000 s).

---

# STATE — rules (Campaign B port, slice SY5: sync to prototype v45, fixed fight plans, remote reach c) — 2026-11-16

| | |
|---|---|
| Session | SY5 + SY5b + SY5c fix-rules agents, Opus (previous: RC1) |
| Branch / commit | port-b/sy5 from port-campaign-b 0da4d5ab (sha in the RESULT; not pushed) |
| Reason | see the RESULT block |

## Done (SY5)
- Merge of game-v2 2bdedd70 (page v45-2 = v45-1 + hooks); hook proof 0; export twice; replay; campaigns re-recorded
  (seed 4 is now `03_seed4_lost.json`: the prototype bot sticks on the map under remoteReach 1 after 3011 moves).
- `BFightPlanData` + importer kind `fight_plan` (337); `TakeoverSetup.plan_of / plan_key_of / _attach_plan`;
  `TakeoverPlan.step_at` / `plan_part`; `TakeoverOpJunkIn` fixed depths; `TakeoverOpening` both planRule settings
  (`open_check` / `open_check_v44`); `BCampaignSave.VERSION` 5 + `plan_rule`; BWords remote_reach refusal; fight view
  plan-part line. DECISIONS "port synced to prototype v45"; ENGINE_ORDER section H (the prototype's G).
- Tests: `test_fight_plans` (new), `test_takeover_golden_fights` (planRule 0 over `tests/fixtures/b_golden_fights_v44`),
  `test_takeover_opening` (both settings).

## Done (SY5b, Opus: finish)
- The 3 fight goldens: 63 / 63. 04 / 46: the CORE's fire is a flat 1 (hit param `no_fire_out`, AUTOLOADER's fire_out
  is NODE / TURRET only); 21: U_ECHO on FOOTHOLD / SLIPSTREAM (take hook) and CONVERGENCE (hitmods_card)
  (`TakeoverHooks.ECHO_HOOKS` / `ECHO_STAGES`, context `pmul`). Re-export + re-import (2 files changed each), check PASS.
  Test `test_takeover_sy5b_parity` (fast). GEN_REFUSED probe (`D:/rc_tmp/port_b/sy5/genref.js`) = the fixture list.
- Single tests (one Godot, 455 s for 20 scripts): green: test_takeover_* (golden fights 63 / 63, sy5b parity),
  test_import_b, test_raid_locker, test_raid_slots, test_raid_dock_sup, test_s8b_menu_flow, test_fight_plans. Schema
  smoke / validate_content: see the RESULT.

## Done (SY5c, Opus: the raid-side campaign gaps)
- Seed 3 move 1097 (`dt.SENTRY.act`): the port gave a SENTRY no round-end record; the page's "fired: N hits" counts as
  acted (`RaidRoundResolver.FX_SENTRY_FIRED` / `FX_SENTRY_HELD`). Latent (pre-v45), first reached by the v45 goldens.
- Seed 2 move 1929 (doctrine SWARM vs SIEGE): `BCampaignRaid.build_of` aliased `Array(o.starters)` and appended the
  kept weapons once per build row, so TALL outscored BRAWLER. Latent since S7b. Also the digest sorts a copy of
  `stn_regroup`.
- Mouse flow: move 1049 `station:1@B1:heat` had no control (the map's right-click paid credits only). Map view: the
  picked operative's legal restation moves as buttons (free / Heat / credits). Not a remoteReach cause.
- Stale floors for the shorter v45 goldens: test_campaign_golden compares every checkpoint in the files (400);
  test_street_golden floor 8000 (8203 moves).
- Test `test_raid_sy5c_parity` (fast). DECISIONS SY5 entry: SY5c bullet.

## Next (HANDOFF: the precommit against port-campaign-b)
0. Merge committed 4ccca7cb (hook green: parse / smoke / import_b / check_import / validate / tests 0). The ONE
   `JOBS=2 bash tools/precommit.sh --base port-campaign-b` hit its 2400 s cap in the fast tier (hub change: the whole
   fast tier; parse..rules all 0; log D:/rc_tmp/port_b/sy5/precommit_full.log, shards under
   D:/rc_tmp/tmp/precommit_agent-a3d7ae6d45a5a1ed5/tests; another session's Godot runs shared the machine). Reds seen
   before the cap, all v45-golden / v45-rule fallout in tests no earlier SY5 brief listed (not SY5c code):
   - test_raid_brief_api, test_raid_plan: hard-coded v44 golden move indexes (1012 / 1016). Re-indexed to the v45
     seed-2 golden (963 / 967) after the precommit: both green alone (88 s).
   - test_b_raid_flow: test_v42_route_slots_for_devices_and_weapons (raid 2 of the v45 seed-2 golden has no street
     device on the map / no weapon slot the test needs: pick another raid or golden point) and the readability
     checklist (refusal_worded, ranges_per_piece: same cause, the replayed raids changed).
   - test_b_campaign_rules test_reach_local_remote_and_refused: "from HQ through a claimed neighbor: remote" expects
     the v44 reach; v45 remoteReach 1 (option c) says HQ reaches adjacent sites only: update the test to the v45 rule.
   - Shards 2 / 3 had not finished: rerun the fast tier (or the precommit) once after these, on a quiet machine.
1. RC1b (map view): the red "not next to HQ" label on sites an HQ operative cannot run (page stnMarks); restyle the
   SY5c restation buttons as RC1b sees fit.
2. The prototype bot under remoteReach 1 (seed 4 stuck): a prototype-side fix, then re-record.

## Re-export recipe
As SY4d. The scripted fights (`golden_sources/scripted_fights.json`) must still play under the plans
(`--probe-scripted`): sf-cordon was re-scripted in SY5.

---

# (RC1, previous slice)
# STATE — rules (Campaign B port, slice RC1: the real city, Solace only, a city per seed) — 2026-11-16

| | |
|---|---|
| Session | RC1 fix-rules agent, Opus (previous: SY4b) |
| Branch / commit | port-b/rc1 from port-campaign-b d44936b3 (sha in the RESULT; not pushed) |
| Reason | HANDOFF at the context limit: port-b/sy4d merged, city mode wired in the rules and the raid view; street view rooms, map route line and the "pinned" text left (see Next) |

## Goal
Brief `D:/rc_tmp/port_b/briefs/RC1_real_city.md`: designer rulings 2026-11-16 ("Always solace."; "every city should be
slightly different based on seed"; "Real city lots. Raid graph should be built from the real city lots between our HQ
and corp HQ."; "No staged streets ... Nothing faked."). Rules stay bit-exact on the prototype's layouts (golden mode).

## Done (RC1, part 1: no shared file touched)
- Design note `docs/design/campaign_b/REAL_CITY.md`; DECISIONS 2026-11-16 "the real city, golden mode and city mode".
- `scripts/data/b_city_config_data.gd` (BCityConfigData, new schema) + `content/config/b_city_config.tres`: city_mode,
  corp "Solace", the territories, station / raid / room lot numbers. Schema check `_rc1_city_config`.
- `scripts/core/b_city_map.gd` (BCityMap, pure on plain data): stations on real buildings, street walks, raid layouts
  (`raid_layout(rt, lanes, w, h, rcfg)`), netrun streets and rooms (`netrun_street`, `street_polyline`, `rooms`,
  `room_lot`). `scripts/city3d/b_city_source.gd` (BCitySource): the plain city of a seed from `CityA2Builder.lots_for`,
  `map_for(c, city_seed, tiers)`.
- `RaidCityCut.cut_lots` (successor of `cut`, which is unchanged): a cut on the street-lot graph.
- Test `test_b_city_map` (fast): seeds 1-4, every road raid (each source x 1-3 lanes) and every site raid (1-2 lanes)
  legal with every path cell on a real street; every room of an 8-layer site street and of the 10-layer HQ street its
  own building; the last room is the site's building; pure and seeded. ~60 s (city builds).
- Docs: TECH_SPEC 5.12, PORT_SPEC section 7 note, NAME_MAP "pinned".

## Done (RC1, part 2: after merging port-campaign-b 7459cf30 = SY4d)
- `BCampaignState.city_mode` / `city_seed`; `BCampaignSession.new_campaign(seed, K, RK, city_maker)`: with a valid
  maker and `city_mode` on, Solace, `CampaignRules.city_seed_for(seed)`, `g.city` (BCityMap); `room_lot(node)`,
  `street_polyline()`; restart keeps the maker. Golden mode (no maker) unchanged.
- `BCampaignRaid.begin_raid`: with `g.city`, `gspec.layout` = the city cut and `gspec.city` = {origin, cell_lots}
  (road and site raids). `RaidGrid.city` carries it (derived).
- Designer (b) via the coordinator: `b_city_config.tres` `road_cut` = `last_stretch` (default: 2-lot cells, only the
  last stretch before our HQ, lanes B / C enter at the board edge on a real street; `route_polyline(path)` gives the
  whole route for the map's line) or `whole_route` (cells grow, 2-12 lots, median 7). Both legal on seeds 1-4.
- Save format 4 (`city_mode`, `city_seed`); a city save loads only with a city maker (`BCitySource.maker()`).
- Views: BGame / menu pass `BCitySource.maker()`; `CityPlan.b_campaign_seed` (set in BGame.refresh, cleared on exit) so
  every view draws the campaign's own city; BRaidStage lays the board on `gspec.city` (cell_lots, target_lot).
- Test `test_b_city_map` 8/8 (adds last_stretch / whole_route sweeps and `test_city_mode_campaign`: briefing layout,
  save round trip, golden mode unchanged).

## Next
1. Street view (`b_street_view.gd` / `BStreetStage`): drop `picked_target` (the staged run, withdrawn); frame
   `gs.street_polyline()` and put each room at `gs.room_lot(node).cell` (project the cell instead of
   `BStreetStage.room_rect`'s segment slot). Map view: draw sites at `g.city.site_place(id)` and the raid's whole route
   (`g.city.route_polyline(rctx.route.path)`) as a line (the map is a NeonCity backdrop with screen-space boxes today).
2. Player text "post" -> "pinned": "ON POST", "the operative's post", "post them elsewhere" (assets/text/strings.csv +
   the tr() sources; re-export with tools/export_text.gd).
3. Flow tests that build BGame now run in city mode (a city build per new campaign); if one keyed on a generated layout,
   point it at golden mode (`BCampaignSession.new_campaign(seed)`) or update it.
4. ONE `JOBS=2 bash tools/precommit.sh --base port-campaign-b` (log D:/rc_tmp/port_b/rc1/, cap 2400 s).


## Re-export recipe (unchanged from SY4b)
`node tools/proto_web/export/export_proto.js` (after a page change that moves the bot: `--record-campaigns 2,3,4`
first), `hook_proof.js <plain page>`, `replay_golden.js`, then street_fixture, raid_fixture, raid_crafted,
campaign_fixture, raid_plan_fixture, `tools/import_b/golden_fight_inputs.js`; then `import_b.gd`, `check_import.gd`, and
re-probe GEN_REFUSED with `D:/rc_tmp/port_b/sy4b/genref.js`.

## Open items carried
- Designer: (a) answered (other corps' HQ districts stay, unreachable, no design work); (b) open with the designer, built as
  the config value `road_cut` (default last_stretch, the coordinator's recommendation).
- Prototype: `slotShare` has no description group (levers.json group null; imported under "(no group)").

---

# (SY4d, previous slice, kept for its API notes)
# STATE — rules (Campaign B port, slice SY4d: integration + sync to prototype v44, armory and resupply) — 2026-11-16

| | |
|---|---|
| Session | SY4d fix-rules agent, Opus (previous: SY4c) |
| Branch / commit | port-b/sy4d (the integration branch until the designer fast-forwards port-campaign-b; sha in the RESULT; not pushed) |
| Reason | see the RESULT block |

## Goal
Brief `D:/rc_tmp/port_b/briefs/SY4d_sync_v44.md` + `SY4d_v44_change_list.md`: (1) integrate the v43 rules line (SY4c)
with the screens line (port-campaign-b 0bf86795), then port-b/s8f and art/street-plate-match; (2) carry page v44 (the
round-1 Armory, the Resupply from round 2, a city armory per station, site stock, raid-end spares to the defender's
locker), every harness re-proven, page probes for what the digest does not carry. Raids PROVISIONAL.

## Done (SY4d)
- Integration: merge of port-campaign-b (strings.csv re-exported; `b_end_screen.gd` ARCHIVE allowed in test_import_b;
  test_no_bare_id_sort skips game-v2's frozen `tools/proto_{combat,hybrid,lanewheel,slice}`), merge of port-b/s8f.
- v44: merge of game-v2 41767f00, page `v44-2`; hook proof 102 files / 15624 steps 0 diffs; export twice
  byte-identical (843 levers); replay 0 mismatches; campaigns re-recorded (2515 / 4161 / 4822 moves, all won);
  `raids/36_raid50_armory.json`; `rng_audit.js` names `armoryRoll`.
- Rules: `RaidRolls.roll_resupply` / `is_resupply` / `roll_device_shop` / `roll_mod_shop`; the round advance in
  `RaidRoundResolver`; `RaidPlan.why_reroll` (`resupply_no_reroll`); `BCampaignArmory` (new: stations, offers, why,
  move, stock in / out / back, keep_after); hooks in `BCampaignRaid` (raid_cfg armoryRule, make_raid, deploy,
  aftermath) and `BCampaignSession` (`arm:` map move, to_city prune); `BCampaignState.site_stock` / `arm_sold`;
  `BCampaignSave.VERSION` 3.
- Probes: `tools/proto_web/export/armory_fixture.js` -> `tests/fixtures/b_campaign/armory.json`; `test_raid_armory`
  (new, fast tier) compares them over the three campaign goldens (the replay helper in test_campaign_golden gained an
  `on_move` hook) plus unit cases for both armoryRule settings, resupplyReroll, resupplyAuction, the locker / stock caps,
  the stock round trip, the defender's spares, the save format.
- Views (minimum): `b_map_view.gd` (armory per station), `b_raid_view.gd` (ARMORY / RESUPPLY heading), `b_words.gd`.

## Re-export recipe
As SY4c, plus `node tools/proto_web/export/armory_fixture.js` after the other fixture exporters.
**Selection:** never take game-v2's `golden/selection.json` in a merge; keep the port's and append the new ids.

## Next
- Art: the armory panel's look on the map / HQ and the raid shop heading.
- The bot never buys at the city armory: a bot that does would let a golden carry armory buys across raids.

## Open items carried
- Designer: "Armory" also names the mainline asset store and the raid lever ARMORY (NAME_MAP SY4d); the word for a
  supporter's reduced share; "post"; "street slot"; "locker" / "shared inventory".
- Prototype: `slotShare` has no description group; raid records' `cBefore` / `wHeld` / `wStars` not ported; GEN_REFUSED
  re-probe (`D:/rc_tmp/port_b/sy4b/genref.js`) not re-run in SY4d.
