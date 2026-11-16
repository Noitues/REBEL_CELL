# STATE — rules (Campaign B port, slice S7 campaign, part 1) — 2026-11-15

| | |
|---|---|
| Session | S7 fix-rules agent, Opus (previous: S6b) |
| Branch / commit | port-b/s7 from port-campaign-b 12935a43 (sha in the RESULT; not pushed) |
| Reason | HANDOFF at the context limit: the campaign replays from move 0 to the first raid of every seed |

## Goal
Brief `D:/rc_tmp/port_b/briefs/S7_campaign.md` (reading lists in S5 / S6 briefs). G2 = the 3 campaign goldens
replay bit-exact from move 0 incl. raids, plus save / load. Raids are PROVISIONAL.

## Done (S7 part 1)
- `scripts/core/b_campaign_session.gd` BCampaignSession: new campaign, city, crew rolls, class pick, recruit, launch /
  reach / remote, pins + restation, advance, street hand-off (clear Heat, claim), toCity / maybeRaid (raidWaitStreet),
  workshop (no orders), digest. `maybe_raid` only sets screen `brief` (no rctx yet).
- Export `campaign.json crew_roll` + schema fields (DECISIONS S7 part 1).
- Tests: `test_campaign_golden` (replay from move 0; stops at the first `brief` / `bot:` move; seed 2 1016 moves 37
  checkpoints, seed 3 619 / 22, seed 4 481 / 17, 0 diffs), `test_b_campaign_rules` (7 rule tests).

## Next (S7 part 2), in order
1. beginRaid (page `beginRaid`, `routeFor`, `siteRaidRoute` = `RaidSiteBuilder.route`, `initSlots`, `terrRD`):
   build `rctx`; site raids feed RaidSiteBuilder a snapshot (`site_raids.json input` shape: heat, st, purge, raidNo,
   away, city {nCh, ourRow, sites}, launches, at, crew). Road raids (PURGE): `routeFor` one draw of the raid-source
   stream. Golden pseudo-move `bot:brief_slots` = page `botSlots(C)` (a bot): inject its slot kinds (say so).
2. `brief` moves: `slot:`, `evac:` (RaidSiteBuilder.evac_end), `deploy[:n]` -> makeRaid (RaidSetup.new_state +
   RaidSiteBuilder.apply). Compare with `tests/fixtures/b_raid/site_raids.json` / raids.json `new_state`.
3. `bot:raid_setup`: inject the raid state the page has after AMR_BOT. Proposal: extend
   `raid_fixture.js` campaign_rounds with the state BEFORE the bot, so the test proves the port equals the page right
   up to the bot, then injects `pre` (list the injected fields in the RESULT).
4. `round` (RaidRoundResolver), `continue` -> aftermath (page `aftermath`, `stnAfterRaid`, ENGINE_ORDER C4 / G5;
   r_keep_extra, `RaidSiteBuilder.hq_cap`), `after` moves (`relic:`, `talent:`, `continue` -> afterDone), recruit
   screen, nextStep / enterHQ (C.step), campaign end. Then the map `shop:` moves (page shopMove), `ws:order`.
5. Raid planning moves with why_not (item 2 of the brief), session log, save / load + version refusal, seeded restart,
   TECH_SPEC campaign + save section, GDD v3 campaign draft, PORT_SPEC 6 S7 row, full precommit `--base game-v2`.

## Tools / probes
- `D:/rc_tmp/port_b/s7/fn.py NAME...` prints a page function by brace matching (never read the page whole);
  `golden_moves.py <file> [n] [k]` lists a golden's moves / checkpoints; `keys.py <json> [path]`.
- Debug a checkpoint diff: write a node probe that loads the page like `street_fixture.js` and dumps `CMA.C` at a move.

## Open items carried
- S6b designer question (entry_on_other_path layouts); S8 readability strings to TextDb.
- The precommit 35 / 63 takeover_golden_fights note from S6b was not investigated (no full precommit run here).
