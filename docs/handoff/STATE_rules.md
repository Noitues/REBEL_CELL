# STATE — rules (Campaign B port, slice RC1: the real city, Solace only, a city per seed) — 2026-11-16

| | |
|---|---|
| Session | RC1 fix-rules agent, Opus (previous: SY4b) |
| Branch / commit | port-b/rc1 from port-campaign-b d44936b3 (sha in the RESULT; not pushed) |
| Reason | HANDOFF: the city-side code is done; the session / raid / view wiring waits for port-b/sy4d to be merged (brief) |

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

## Next (after merging port-b/sy4d; the coordinator says when it is committed)
1. `BCampaignState`: `city_seed` (CampaignRules.city_seed_for(seed)) and `city_mode`, saved (b_campaign_save; say the
   save format change).
2. `BCampaignSession.new_campaign(seed, K, RK, city_mode := false)`: city mode sets the city seed and the corp from
   `BCityConfigData.corp` (the pick draws no RNG, so streams do not move); `set_city(map: BCityMap)` (the view / test
   builds it with BCitySource: the core never loads city code); `room_lot(node)` / `street_polyline()` for the view.
3. `BCampaignRaid.begin_raid`: with a city map, `gs["layout"] = map.raid_layout(rt, rt.lanes, grid_w, grid_h,
   RK.cfg).layout` and `gs["city"] = {origin, cell_lots}` (for both road and site raids, replacing the library layout of
   a small route); golden mode unchanged. `brief_preview` follows the same gspec. Test: a city-mode campaign plays its
   raids on validator-legal city layouts; all raid / campaign goldens still exact.
4. Views (minimum): BGame builds the map on new / load; the map view places sites at `site_place(id).pos`; the street
   view frames `street_polyline` and places rooms at `room_lot` (drop the staged-street run picking:
   `CityZoomTarget.for_layers` at the polyline); the raid view lays the board at `gspec.city.origin` with
   `cell_lots` (BRaidStage) instead of `target_lot`.
5. Player text "post" -> "pinned" (sy4d's strings: "ON POST", "the operative's post", "to post them elsewhere").
6. ONE `JOBS=2 bash tools/precommit.sh --base port-campaign-b` (log D:/rc_tmp/port_b/rc1/, cap 2400 s).

## Re-export recipe (unchanged from SY4b)
`node tools/proto_web/export/export_proto.js` (after a page change that moves the bot: `--record-campaigns 2,3,4`
first), `hook_proof.js <plain page>`, `replay_golden.js`, then street_fixture, raid_fixture, raid_crafted,
campaign_fixture, raid_plan_fixture, `tools/import_b/golden_fight_inputs.js`; then `import_b.gd`, `check_import.gd`, and
re-probe GEN_REFUSED with `D:/rc_tmp/port_b/sy4b/genref.js`.

## Open items carried
- Designer: (a) the other corps' HQ districts still stand in the 3D city (art's model): hide or neutral blocks?
  (b) road raid cells grow with the route (seeds 1-4, 60 routes: 2-12 lots a cell, median 7): keep, or cut only the last stretch home
  at 2-lot cells?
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
