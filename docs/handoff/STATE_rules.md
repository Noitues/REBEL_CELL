# STATE — rules (Campaign B port, slice SY4c: sync to prototype v43, weapon lockers) — 2026-11-16

| | |
|---|---|
| Session | SY4c fix-rules agent, Opus (previous: SY4b) |
| Branch / commit | port-b/sy4c from port-campaign-b 6a99f5c0 + game-v2 6c30f3ea (sha in the RESULT; not pushed) |
| Reason | see the RESULT block |

## Goal
Brief `D:/rc_tmp/port_b/briefs/SY4c_sync_v43.md` + the prototype's change list `SY4c_v43_change_list.md`: the port
carries page v43 (raid weapons kept per operative: the weapon locker, a shared carry inventory, PACK RAT and the
Quartermaster reworked, a save format bump), every harness re-proven bit-exact. Raids PROVISIONAL.

## Done (SY4c)
- Merge of game-v2 6c30f3ea; page `v43-2` (hooks + pinRule text kept); hook proof 101 files / 15865 steps, 0 diffs;
  export twice byte-identical (834 levers); replay_golden 101 files / 15865 steps, 0 mismatches. The port's golden selection kept (the merge's
  v43 selection.json replaced by the port's plus `raid50-locker`, appended as `raids/35_raid50_locker.json`).
- Campaigns re-recorded (`--record-campaigns 2,3,4`: 2934 / 3725 / 5094 moves, all won; seeds 2 / 3 same moves as
  v42); every fixture exporter re-run; strings.csv re-exported (PACK RAT / Quartermaster texts).
- Rules: `RaidSetup._roster` (locker first, then the starter, spares in the inventory with `lk`);
  `BCampaignRaid.locker_of` + aftermath (lockerRule branch, the shared carry with `cy`) + deploy (carry arrives with
  `cy` under lockerRule); `StreetSession.lose_locker` (a lost operative's locker to `C.carry`; `StreetSession.RK` set
  by the session); `RaidDock.sup_kept` and `RaidPlan.why_equip` read `w.lk` when `own` is null; `BCampaignSave.VERSION`
  2 (format 1 refused as old_save).
- Levers (generated): `locker_rule`, `locker_pack_spare` in BCampaignConfigData (groups "v43 weapon lockers (0/1)",
  "v43 (with lockerRule 1)").
- Tests: `test_raid_locker` (new, fast tier); `test_b_campaign_save` (format 1 refused); count asserts in
  test_import_b (550 non-raid, 834 levers).
- Views: none edited (b_hq_screen / b_raid_facts read only k / st / the count of keep).

## Re-export recipe (unchanged)
`node tools/proto_web/export/export_proto.js` (after a page change that moves the bot: `--record-campaigns 2,3,4`
first), `hook_proof.js <plain page>`, `replay_golden.js`, then street_fixture, raid_fixture, raid_crafted,
campaign_fixture, raid_plan_fixture, `tools/import_b/golden_fight_inputs.js`; then `import_b.gd`, `check_import.gd`,
`tools/export_text.gd` when a content text moved, and re-probe GEN_REFUSED with `D:/rc_tmp/port_b/sy4b/genref.js`.
Locker carries in the campaigns: `D:/rc_tmp/port_b/sy4c/detail.py` over tests/fixtures/b_campaign/campaign_raids.json.
**Selection:** never take game-v2's `golden/selection.json` in a merge; keep the port's and append the new ids.

## Next
- Screens (not mine): the page's locker chip on the city screen and "locker ... (spare)" in the crew panel; the HQ
  screen still says "(kept)".
- game-v2 b468d3de (v44: armory before the raid, resupply between rounds) re-synced the same way.

## Open items carried
- Designer: the word for a supporter's reduced share ("covering at 15%"); the player word for the fixed operative
  ("post"); "street slot" for the route slot; "locker" / "shared inventory" (NAME_MAP SY4c).
- Prototype: `slotShare` has no description group; raid records' `cBefore` / `wHeld` / `wStars` (bench-only) not ported.
