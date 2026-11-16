# STATE — rules (Campaign B port, slice SY4b: sync to prototype v42, route slots + the opening rule) — 2026-11-16

| | |
|---|---|
| Session | SY4b fix-rules agent, Opus (previous: SY4a) |
| Branch / commit | port-b/sy4b from port-campaign-b a2c7c0e8 + game-v2 9a3ae5af, then port-campaign-b 96199895 (incl. S8c 86d56f2b) merged (sha in the RESULT; not pushed) |
| Reason | see the RESULT block |

## Goal
Brief `D:/rc_tmp/port_b/briefs/SY4b_sync_v42.md` + the prototype's change list `SY4b_v42_change_list.md`: the port
carries page v42 (route slots, the opening rule, remoteReach, Deflect heat, new defaults), every harness re-proven
bit-exact. Raids PROVISIONAL; dockSupPct, dockHit, purgePct and the site hp levers PROVISIONAL.

## Done (SY4b)
- Merge of game-v2 9a3ae5af; page `v42-2` (hooks + pinRule text kept); hook proof 100 files / 15851 steps, 0 diffs;
  replay_golden 100 files / 15851 steps, 0 mismatches; export twice byte-identical (832 levers).
- Campaigns re-recorded (`--record-campaigns 2,3,4`: 2934 / 3725 / 5094 moves, all won); every fixture exporter re-run;
  GEN_REFUSED re-probed (`D:/rc_tmp/port_b/sy4b/genref.js`: only the three road raids now).
- Rules: route slots (RaidDock.sockets_of slotRule branch, dockMax 0 = no cap, slot_piece / wall_piece / slot_dev_at /
  slot_wpn_at / weapon_on, why_dock `slot_piece`; RaidPlacement.why_dev; RaidRoundResolver.wall_cell_for); the opening
  guard (TakeoverSetup.open_guard / opening_loss, TakeoverState.spin_off / open_shift / open_hp, the start table in
  fight_config); StreetSession.street_request (= page streetCfg); TakeoverOpening (= openingRows / openingCheck);
  validate_content `_opening_errors`; remoteReach in BCampaignSession.reach_info; BCampaignRaid.slot_why / brief_preview.
- Data: sequence_check.json imported into BTakeoverRulesData (`open_start`, `open_check_rows`, `open_check`).
- Tests: `test_raid_slots`, `test_takeover_opening` (new, fast tier); count / default asserts in test_import_b.

## API for the raid screen (added, nothing renamed)
- `RaidDock.WHY_SLOT_PIECE` ("slot_piece"; short "<device> here"), `RaidDock.slot_piece(s, k, dk)`,
  `wall_piece(s)`, `slot_dev_at(s, k, c)`, `slot_wpn_at(s, k, c, dk)`, `weapon_on(s, c)`.
- `BCampaignRaid.slot_why(id, kind)` (the `slot:ID@KIND` refusal before the press, pure) and
  `BCampaignRaid.brief_preview()` (the raid the briefing would deploy, pure; the view still calls make_raid until S8d
  switches).
- The adapter `scripts/ui/raid/b_raid_place_model.gd`: a street device held lights the route slots (legal ones plus
  the weapon-held ones), a device refused by a weapon's slot reports `slot_piece`.

## Re-export recipe (unchanged)
`node tools/proto_web/export/export_proto.js` (after a page change that moves the bot: `--record-campaigns 2,3,4`
first), `hook_proof.js <plain page>`, `replay_golden.js`, then street_fixture, raid_fixture, raid_crafted,
campaign_fixture, raid_plan_fixture, `tools/import_b/golden_fight_inputs.js`; then `import_b.gd`, `check_import.gd`, and
re-probe GEN_REFUSED with `D:/rc_tmp/port_b/sy4b/genref.js`.

## Next
- S8c / S8d: shop buttons "LIE LOW" -> "DEFLECT HEAT" (scripts/ui, not mine); the view's make_raid call ->
  brief_preview; slot_why for the brief's slot buttons.
- Later prototype shas (raid weapons per operative, pre-raid buying) re-synced the same way.

## Open items carried
- Designer: the word for a supporter's reduced share ("covering at 15%"); the player word for the fixed operative
  ("post"); "street slot" for the route slot (NAME_MAP SY4b).
- Prototype: `slotShare` has no description group (levers.json group null; imported under "(no group)").
