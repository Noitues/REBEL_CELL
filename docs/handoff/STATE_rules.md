# STATE — rules (Campaign B port, slice S6 raid core) — 2026-11-15

| | |
|---|---|
| Session | S6 fix-rules agent, Opus (previous: SY2) |
| Branch / commit | port-b/s6 from port-campaign-b 90304cf7 (sha in the RESULT; not pushed) |
| Reason | end of slice with items left (HANDOFF): context used by the resolver parity |

## Goal
Brief `D:/rc_tmp/port_b/briefs/S6_raid_core.md`: raid state, layout + validator, round resolver, site raids, parity with
the 35 golden raids and the campaign raid rounds, every raid op and role tested. Raids are PROVISIONAL.

## Done
- Layout / grid / validator / real-city cut (`scripts/core/raid_layout*.gd`, `raid_grid.gd`, `raid_city_cut.gd`): 16
  library layouts legal (same verdict as the page), one counter-example per rule; Old City cut REFUSED with a reason,
  `old_city_b` (avoid_shared_entries) legal.
- State `scripts/state/b_raid_state.gd`; content index `scripts/core/raid_content.gd`; acts `raid_acts.gd`; resolver
  `raid_round_resolver.gd`; `raid_placement.gd`, `raid_rolls.gd`, `raid_digest.gd`.
- Engine tables exported (`roles.json engine_tables`), imported into `BRaidRulesData`, smoke check.
- Parity: golden raids 35 / 35 (450 digests, 960 tick frames, forecast == result); campaign raid rounds 37 / 37.
- test_raid_ops: every role and chain live; 54 / 65 act fields live; result is facts; HQ damage only on a breach.
- Docs: TECH_SPEC 5.10, GDD_v3_OUTLINE "7 draft: the raid round", DECISIONS "the raid core (slice S6)".

## Open items
1. Crafted-state unit tests for the act fields not live in any golden: chain_any, cross_splash, crowd, head_pay,
   jam_dmg, pierce_line, reflect, reson, splash_radius, tank_dmg, unpin; and the rules r_asset_* (5, raid setup, S7),
   r_keep_extra, r_shop_discount, r_xp_mul, r_xp_team. Lists: `NOT_YET_LIVE_*` in tests/unit/test_raid_ops.gd (shrink only).
2. `newState` / `makeRaid` port (waves via doctrineWave, lane plan, SPAWNER strike rank, turrets, signature devices):
   test against `tests/fixtures/b_raid/raids.json` `new_state.raw` (seed + opt already exported).
3. Layout generator (`genLayout` / `genPaths`): test against layouts.json generator samples; the fixtures now carry the
   generated layout as `gspec.generated`.
4. Site-raid builder (radius / pad / rounds / core / HQ lanes, roster with supporters within stnSupSpread, wave size
   and HP by threshold, evacuated end, outcome = lose the site): `site_raid` route facts are in the fixtures; build side
   is campaign code (with S7).
5. S8 readability data: frames carry calls / pops / fired / kills per tick; ev has walls, paths, dug, snipes; ranges per
   act (`rng`, shape) from RaidActs; the incoming waves are `d.waves`; result facts `RaidRoundResolver.make_result`.

## Probes
- `tools/proto_web/export/raid_fixture.js` rewrites tests/fixtures/b_raid/ (read-only on the page).
