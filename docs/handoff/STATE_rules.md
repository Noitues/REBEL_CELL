# STATE — rules (Campaign B port, slice SY4a: sync to prototype v41, docked raid balance) — 2026-11-16

| | |
|---|---|
| Session | SY4a fix-rules agent, Opus (previous: SY3) |
| Branch / commit | port-b/sy4a from port-campaign-b 3cee90a6 + game-v2 427c6ecd (sha in the RESULT; not pushed) |
| Reason | see the RESULT block |

## Goal
Brief `D:/rc_tmp/port_b/briefs/SY4a_sync_v41.md`: the port carries page v41 (supporter levers, new site-raid tier
sizes, dockHit 1, the WEAK reference crews), every harness re-proven bit-exact. Raids PROVISIONAL; dockSupPct and
dockHit PROVISIONAL.

## Done (SY4a)
- Merge of game-v2 427c6ecd; page `v41-2` (hooks + pinRule text kept); hook proof 100 files / 15776 steps, 0 diffs;
  replay_golden 0 mismatches; export twice byte-identical (822 levers).
- Campaigns re-recorded (`--record-campaigns 2,3,4`; the bot changed: BOT_RETRY); port-only `33_siteraid_50_2`,
  `34_siteraid_75_0` regenerated; every fixture exporter re-run; GEN_REFUSED in test_raid_setup re-probed (the seed 4
  campaign's generated-layout moves are now 2232..2242).
- Rules: RaidDock.sup_kept / sup_pct_on / sup_tag, the dockSupSide socket branch and the dockSupMax refusal
  (`cover_limit`); RaidPlan.why_equip refuses `kept_by_supporter`; RaidActs marks `supPct` on a supporter's docked shot;
  RaidRoundResolver `_dmg_of` applies it last (floor, at least 1; tag "COVERING n%"); BCampaignRaid.DOCK_LEVERS + 5.
- Export: `raid_fixture.js` `sup` probe (12 cases: 1 golden raid, 11 campaign rounds).
- Tests: `test_raid_dock_sup` (new, fast tier).

## Re-export recipe (unchanged)
`node tools/proto_web/export/export_proto.js` (after a page change that moves the bot: `--record-campaigns 2,3,4`
first), `hook_proof.js <plain page>` (plain = `git show game-v2:tools/proto_web/campaign_auto.html` to a file),
`replay_golden.js`, then street_fixture, raid_fixture, raid_crafted, campaign_fixture, raid_plan_fixture,
`tools/import_b/golden_fight_inputs.js`; then `import_b.gd`, `check_import.gd`, and re-probe GEN_REFUSED with
`D:/rc_tmp/port_b/sy4a/genref.js`.

## Next
- SY4b: v42 (route slots, opening rule), same procedure.
- S8 screens: show `RaidDock.sup_tag` on a backup operative's card / chips / post; the refusal codes are the badges.

## Open items carried
- Designer: the word for a supporter's reduced share ("covering at 15%", NAME_MAP row SY4a; "cover" clashes).
- Designer: the player word for the fixed operative ("post" proposed); S6b entry_on_other_path layouts.
