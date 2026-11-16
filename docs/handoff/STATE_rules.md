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
