# STATE — rules (Campaign B port, slice S6b raid setup) — 2026-11-15

| | |
|---|---|
| Session | S6b fix-rules agent, Opus (previous: S6) |
| Branch / commit | port-b/s6b from port-campaign-b f3fe021c (sha in the RESULT; not pushed) |
| Reason | end of slice (DONE): the raid core is complete on the raid side; S7 builds the campaign side on it |

## Goal
Briefs `D:/rc_tmp/port_b/briefs/S6b_raid_setup.md` and `S6_raid_core.md`: newState / makeRaid, the layout generator,
the site-raid builder, crafted tests for the act fields and rules no golden exercises. Raids are PROVISIONAL.

## Done (S6 + S6b)
- Layout / grid / validator / real-city cut; state `state/b_raid_state.gd`; acts, round resolver, placement, rolls,
  digest (S6).
- `core/raid_setup.gd` `new_state(seed, opt, content)`: equal to the page's raw state on 35 / 35 golden raids; the
  goldens replay from the built setup (test_raid_golden).
- `core/raid_layout_gen.gd`: genLayout / genPaths bit-exact on 40 layouts (fixtures' `gspec.generated` + samples).
- `core/raid_site_builder.gd`: target, route + layout, roster, levers, trim, unit health by Heat, auto-place, evacuated
  end, outcome facts, flat HQ damage (`hq_hit_raw`, `hq_cap`); 12 site raids from campaign snapshots
  (`tests/fixtures/b_raid/site_raids.json`).
- Crafted states (`tools/proto_web/export/raid_crafted.js` -> `tests/fixtures/b_raid/crafted.json`, 17 cases): every act
  field live (65 / 65), r_asset_*, r_xp_mul, r_xp_team, r_shop_discount live; only r_keep_extra open (S7 aftermath).
- Shop prices with HAGGLE (`RaidRolls.weapon_cost / device_cost / haggle`).

## Open items (for S7 / S8)
1. Campaign side of a raid (S7): thresholds, the street wait, raidCfg (assets, slots, kit, roster, doctrine, tier),
   the PURGE recall, deploy (credits brought, campaign device stars, inventory), the aftermath (keep incl. PACK RAT
   r_keep_extra, HQ damage applied with `RaidSiteBuilder.hq_cap`, Heat, relics, XP carry). Snapshot shape for the site
   builder: see `RaidSiteBuilder` doc comment and `site_raids.json` `input`.
2. Planning moves not ported (the AMR_BOT setup is injected in the goldens): buy / reroll / sell / merge / mods /
   devices bought, talent picks, the round-3 rare buy. Prices exist; the moves do not.
3. Designer question (DECISIONS S6b): the generator's entry_on_other_path layouts (the page's own validator refuses them).
4. S8 readability: record strings (src, startLog, moveNote, lane names) are page text; map them to TextDb.

## Probes
- `tools/proto_web/export/raid_fixture.js` rewrites raids.json, campaign_rounds.json, site_raids.json;
  `raid_crafted.js` rewrites crafted.json (both read-only on the page). Generator verdict probe: `D:/rc_tmp/port_b/s6b/probe_gen.js`.
