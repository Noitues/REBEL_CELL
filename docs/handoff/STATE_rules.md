# STATE — rules (Campaign B port, slice SY3: sync to prototype v40, dock at the site) — 2026-11-15

| | |
|---|---|
| Session | SY3 fix-rules agent, Opus (previous: S7b) |
| Branch / commit | port-b/sy3 from port-campaign-b 2f003777 + game-v2 8609e64a (sha in the RESULT; not pushed) |
| Reason | see the RESULT block |

## Goal
Brief `D:/rc_tmp/port_b/briefs/SY3_sync_v40.md`: the port carries page v40 (`dockRule` 1: the operative is a fixed
beacon, weapons dock on street-intersection sockets), every harness re-proven bit-exact. Raids are PROVISIONAL.

## Done (SY3)
- Merge of game-v2 8609e64a; page `v40-2` (hooks + pinRule text kept); hook proof 100 files / 16730 steps, 0 diffs;
  replay_golden 0 mismatches; export twice byte-identical.
- Selection: the prototype's v40 raids (renumbered, `dock-purge-4`) + the port's `siteraid-50-2`, `siteraid-75-0`;
  campaigns re-recorded (`--record-campaigns 2,3,4`). Every fixture exporter re-run; new probes: `raid_fixture.js`
  `dock` (junctions, sockets, dockWhy short codes), `raid_plan_fixture.js` dock / undock / beacon place.
- Rules: `scripts/core/raid_dock.gd` RaidDock; RaidActs (docked weapons fire from the socket), RaidRoundResolver
  (anchors, beacon cover, dockHit, dockOverrun), RaidPlacement / RaidPlan (beacons not placed or benched, dock moves,
  sock cleared on equip / unequip), RaidSiteBuilder.auto_place -> beacons, BCampaignRaid.dock_lv / docks record,
  RaidDigest (sock only when docking).
- Tests: `test_raid_dock` (new: page probes, refusals, preview == result with levers flipped, dockRule 0 = v39 on
  `tests/fixtures/b_raid/v39_dock0`), counts in test_raid_golden / test_raid_setup / test_import_b, plan coverage.

## Re-export recipe (unchanged, plus SY3)
`node tools/proto_web/export/export_proto.js` (after a rules change in the page that moves the bot:
`--record-campaigns 2,3,4` first), then `hook_proof.js <plain page>`, `replay_golden.js`, then every fixture exporter:
street_fixture, raid_fixture, raid_crafted, campaign_fixture, raid_plan_fixture, `tools/import_b/golden_fight_inputs.js`;
then `import_b.gd`, `check_import.gd`, and re-probe test_raid_setup's GEN_REFUSED (D:/rc_tmp/port_b/sy3/genref.js).

## Next
- S8 screens (dock gestures: tap a weapon, then a socket; the refusals' short codes are the badges).
- Balance shas from game-v2: re-sync the same way (data only, per PORT_SPEC 15).

## Open items carried
- Designer: the player word for the fixed operative (NAME_MAP proposes **post**; "beacon" is the BEACON device).
- S6b designer question (entry_on_other_path layouts; `dock-purge-4` is one); S8 readability strings to TextDb.
