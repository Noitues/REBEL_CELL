# STATE — rules (Campaign B port, slice S5 street) — 2026-11-15

| | |
|---|---|
| Session | S5 fix-rules agent, Opus (previous: S4b) |
| Branch / commit | port-b/s5 (the sha is in the hand-back RESULT; not pushed) |
| Context at handoff | see the RESULT |
| Reason | slice done (see the RESULT for what is open) |

## Goal
Brief `D:/rc_tmp/port_b/briefs/S5_street.md`; its machine rules are binding.

## Done
- Street state, generator, session, rewards, prices (TECH_SPEC 5.9; DECISIONS "slice S5").
- Export: `cards.json` / `implants.json` `key_order`, card `one_per_cell`, `street_gen.json` `asset_keys`, `asset_cap`,
  `implant_exclusive`; imported into BTakeoverRulesData (`card_order`, `implant_order`), BCardData (`one_per_cell`),
  BStreetRulesData (`asset_keys`, `asset_cap`, `implant_exclusive`).
- Fixtures `tests/fixtures/b_street/` from `node tools/proto_web/export/street_fixture.js` (reads the page, no hook).
- Tests: `test_street_generator`, `test_street_golden`, `test_street_rules`; the content-id grep of `test_import_b`
  now covers street_*.gd, reward_rules.gd, price_rules.gd.

## Next (S6 / S7)
- The campaign goldens replay street by street from snapshots; S7 replaces the snapshot with a new campaign (newCampaign,
  op / start / recruit, enterSite with stations, claimSite and the clear Heat, toCity, advance) and S6 the raid
  interludes, then one replay from move 0.
- The page's HQ hacks (POWER, VOLT, ARMOR, KILL, PLANS) are named in `street_session.gd` consts; S7 makes them data.
- The page passes no `impUp` to street fights (prototype bug, mirrored; DECISIONS slice S5).

## Recipes
- Re-export (no Godot running): `node tools/proto_web/export/export_proto.js --no-golden`, `git checkout
  tools/proto_web/export/data/export_info.json`, `godot --headless --path . -s tools/import_b/import_b.gd`,
  `godot --headless --path . --import`. The export takes about 4 minutes.
- Street fixtures: `node tools/proto_web/export/street_fixture.js` (about 1 minute).
- Page functions by name: `python D:/rc_tmp/port_b/s5/jsfn.py <name> ...` or `--grep <regex>`.
