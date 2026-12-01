# STATE — rules (SY28) — 2026-12-01

| | |
|---|---|
| Session | SY28 rules agent (Opus) |
| Branch / commit | port-b/sy28 (base f3ab69765; merge of game-v2 a6b979404 + part 1) (pushed: no) |
| Context at handoff | ~60 % of the window |
| Reason | threshold (brief stop rule: 150k context) |

## Current goal
SY28 (docs/handoff/playtest/briefs/SY28.md): sync prototype G1 + G1b (wheel2) rules, no view. Done when `check.py pre --base f3ab69765`
is green and test_pv1_golden_parity, test_import_b, test_raid_golden, test_campaign_golden, test_takeover_golden_fights,
test_b_campaign_save, test_sy21_talents_both, test_sy26_autoclave, test_no_bare_id_sort and the new tests pass (one --select each).

## Done (DECISIONS "2026-12-01 SY28")
- Merge game-v2 a6b979404 exactly; README env line keeps SY27 + `wheel2:0`.
- Import: talent_wheel2.json -> `BTalentWheelConfigData.w2_talents` / `w2_id_map`; config `ring_kinds`, `major_slots`,
  `minor_slots`, `sheet_majors`; `BTalentData.retired_wheel2`; smoke `_sy28_wheel2`; levers 1000 (675 / 325) re-pinned in
  test_import_b; LEGACY_V56 `wheel2` 0.
- `scripts/core/talent_wheel2.gd` (TalentWheel2): wheel, roll, placement, places, why_pick, pick, sig_n, sig_r, has, fx, net_cfg
  (cfg.g1), cfg_adds (TRIGGER / PATCH / RIG), fight_list, hag_off. Test `tests/unit/test_sy28_wheel2.gd` (fast tier).

## Open items (per read point; page = tools/proto_web/campaign_auto.html, spec ENGINE_ORDER AC + AD)
1. Session + save: `C.w2 = wheelRule && wheel2` at campaign creation (BCampaignSession; also pass `wheel2` to the raid lv like
   tagReads2 at b_campaign_session.gd ~185); raid `wRoll` adopts a wheel2 wheel (TalentWheel2.empty) and RaidRolls.level_up calls
   TalentWheel2.roll; moves `talent:OID@I` / `@I@P` / `@skip` route to TalentWheel2 when `is_w2(o.wheel)`; `tal:` refused; bot
   placement by opPower over TalentWheel2.places. Save: the `w2` flag rides in the wheel dict; old saves have no w2 = wheel2 0 path.
   Test in test_b_campaign_save (round trip of a w2 wheel).
2. Raid form (page g1RaidFix line ~3068, AC 4-5): RaidActs / raid fx read TalentWheel2.fx when w2; the G_* ids are inert; add the
   signature numbers (CQB cqbN/cqbR in dmgOf, SHRAPNEL splash, WRECKER, STATIC, SWARMTAC, GHOST, RANGEFINDER, VETHANDS, DEADSHOT +
   EXEC execAt, HAGGLER shop, OVERSEER sr, FOREMAN wall hp); BANKER / FAST LEARNER / TRAINER crew rules off for a w2 operative.
3. Fight hooks (AD 1-8): TakeoverFightConfig gains `g1: Dictionary` (built by the street session from TalentWheel2.net_cfg +
   cfg_adds when C.w2, never in a preview build); TakeoverState gains g1ag g1sx g1ov g1cd g1edge g1sig g1card g1ign g1wrNow
   g1headDone g1cr (copied in the clone). Read points: new_fight (takeover_setup.gd:263: g1Init + holster, then RELAY draws);
   can_target adj (g1Adj); cost0 (g1Cost); play (g1PlayStart / g1PostPlay incl. WRECKER, RESONANCE, STATIC, SIGNAL, FOREMAN,
   CHAIN); hit / hit_mods / hit0 (takeover_hit.gd:37/56/92: g1Mods, AP in hit0 shield + ADAPT + damp, g1After incl. tags, SWARM,
   PIERCE g1Back, thr flip); resolve0 start SANDBAG (takeover_resolver.gd:196); _own_acts QUICK (:657); counterattack GHOST;
   fire_charges FUSE + g1Bomb (takeover_hit.gd:352); END TURN g1Wear, FORT keeps guard[0], scram = g1Carry; flip HEADHUNTER
   (takeover_hit.gd:195); finishFight TILL + g1cr credits, PACK RAT packN + rewardDone second offer. Test: forecast == result over
   a seeded subset of tools/proto_web/export/g1b_fight_checks.js.
4. Street prices (AD 9): hag_off on remP, upgPriceOf, transformP, rerollPrice, impP, impUpPrice, upgPrice, cardP while a street run is
   open. 5. Bench majors after a raid (AD 10: cellAfterRaid -> cellBenchPay when C.w2).
6. Parity: fights 65/65, raids 40/40, campaigns 7/7, layout 7/7, golden_port; run each listed test with its own --select.

## Checks
- import_b PASS, smoke `_sy28_wheel2` 0, test_import_b green @ the merge commit; test_sy28_wheel2 per the commit after it.
