# STATE — rules (Campaign B port, slice S7 part 2 = S7b: raids in the campaign, save / load) — 2026-11-15

| | |
|---|---|
| Session | S7b fix-rules agent, Opus (previous: S7 part 1) |
| Branch / commit | port-b/s7b from port-campaign-b 4f972996 (sha in the RESULT; not pushed) |
| Reason | DONE: G2 rule parity reached on the port side; the gate run is the coordinator's |

## Goal
Briefs `D:/rc_tmp/port_b/briefs/S7b_campaign_raids.md` and `S7_campaign.md`. G2 = the 3 campaign goldens replay
bit-exact from move 0 to the end incl. raids, plus save / load. Raids are PROVISIONAL.

## Done (S7b)
- `scripts/core/b_campaign_raid.gd` BCampaignRaid: briefing (beginRaid, routeFor, trace road, site route, slots,
  routeTrack), the hand-over (raidCfg, makeRaid), brief moves (`slot:`, `evac:`, `deploy[:n]`), `round`, `undo`, the
  aftermath (PACK RAT keep, HQ damage cap, take-back / retake, relics, stations), afterDone (HQ 0 = lost), after moves.
- `scripts/core/raid_plan.gd` RaidPlan: every raid planning move with `why_*` and words; 2655 / 2655 page probes.
- `scripts/core/b_campaign_save.gd` BCampaignSave (seed + inputs + digest, version 1, refusals); session log and seeded
  restart in BCampaignSession; map `shop:` moves; `ws:order`.
- Data: campaign.json `raid_side` (relics, carry relic, slot kinds, tiers, doctrine pools, build order, device stars,
  hack effects) -> BCampaignRulesData; StreetSession reads the HQ hacks through it.
- Fixtures / exporters: `tools/proto_web/export/campaign_fixture.js` -> `tests/fixtures/b_campaign/campaign_raids.json`
  (the page state before / after every bot step), `raid_plan_fixture.js` -> `raid_plan.json` (planning probes).
- Tests: `test_campaign_golden` (432 / 432 checkpoints, 61 pre-injection proofs), `test_b_campaign_save` (save / load at
  4 points per golden = no-save run, refusals, text round trip, log, restart; tier full, ~130 s),
  `test_raid_plan`, `test_b_campaign_raid_rules` (8 rule tests).

## Next
- The G2 gate run (coordinator). S8 screens read BCampaignSession / BCampaignRaid / RaidPlan; the refusal texts and the
  page record strings (raid names, startLog) go to TextDb in S8.
- Open: the map shop's per-visit heat-buy count (page C.offer.heatBuys) is not kept (DECISIONS S7b); a faster save
  (a state snapshot instead of the replay) if load time matters in play.

## Tools / probes
- `D:/rc_tmp/port_b/s7/fn.py NAME...` prints a page function; `D:/rc_tmp/port_b/s7b/def.py W NAME...` prints a const /
  arrow definition; `D:/rc_tmp/port_b/s7b/probe.js <golden> <from> <to> <expr>` evaluates an expression in the page
  around golden moves; `cr.py list` lists the campaign raid fixture.

## Open items carried
- S6b designer question (entry_on_other_path layouts); S8 readability strings to TextDb.
