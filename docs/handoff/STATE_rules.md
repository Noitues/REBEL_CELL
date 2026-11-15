# STATE — rules (Campaign B port, slice SY2 sync to v38 / v39) — 2026-11-15

| | |
|---|---|
| Session | SY2 fix-rules agent, Opus (previous: S5) |
| Branch / commit | port-b/sy2 (merge of game-v2 e593243d into port-campaign-b 97ca473a; sha in the RESULT; not pushed) |
| Reason | SY2b closed the 5 street diffs; merge committed |

## Goal
Brief `D:/rc_tmp/port_b/briefs/SY2_sync_v38.md`, plus the coordinator's updates: merge e593243d (v39, lever
`raidWaitStreet`) instead of bd6dc71f; no street replay stops for a mid-street raid.

## Done
- Merge, page `v39-2` (hooks + pinRule text), hook proof 0 differences (101 files, 16,048 steps; plain page
  `git show e593243d:tools/proto_web/campaign_auto.html`).
- Export twice byte-identical (138 files), replay_golden 0 mismatches, campaigns re-recorded on v39 (3 won).
- Exporter: `stations` without `held`, `stations.site_raids`; raid digest `support:` stations and `site_raid` (same edit in
  replay_golden.js). ops_coverage.js: 0 held. Importer + BCampaignRulesData + smoke check + test_import_b for site raids.
- `raidWaitStreet` ported (`StreetSession.raids_wait_for_street_end`, test in test_street_rules).
- Fixtures regenerated: tests/fixtures/b_golden_fights/inputs.json (unchanged), tests/fixtures/b_street/*.
- Docs: export README, golden README, ENGINE_ORDER G (+ G.7), NAME_MAP rows + clash note, DECISIONS "slice SY2".
- Tests green: test_takeover_* (63 / 63, 929 forecasts), test_street_generator, test_street_rules, test_import_b,
  schema smoke, check_import. RED: test_street_golden 46 / 51.

## SY2b (done): the 5 street diffs
- Two fight translation gaps (DECISIONS "slice SY2b"): one-debuff clear order (BTakeoverRulesData.debuff_order, page DEBUFFS)
  and the LEAK floor (selector param `hp_over`). Streets 51 / 51, fights 63 / 63, 929 / 929 forecasts.
- Probes kept under D:/rc_tmp/port_b/sy2b/: dump_fight.js (page fight digest after every move of a street),
  probe_street.gd (Godot side, first differing move), page_ev.js (page END TURN acts / ev on a clone).

## Not done
- Nothing for SY2 / SY2b (merge committed, port-campaign-b merged in, one precommit --base game-v2 at hand-back).
- Next: S6 raid core (site raids), S7 campaign (stations). The HQ hack consts in street_session.gd are still consts.

## Recipes
- Full export: `node tools/proto_web/export/export_proto.js` (about 6 min); campaigns: `--record-campaigns 2,3,4`.
- Pipeline used: `D:/rc_tmp/port_b/sy2/run39.sh` (record, export x2 + hash, replay, hook proof); fixtures
  `D:/rc_tmp/port_b/sy2/fix39.sh`; then `godot --headless --path . -s tools/import_b/import_b.gd`.
