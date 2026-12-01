# STATE — rules (SY28, part 2) — 2026-12-01

| | |
|---|---|
| Session | SY28b rules agent (Opus) |
| Branch / commit | port-b/sy28b (from 8c358445f; launch base f3ab69765) (pushed: no) |
| Context at handoff | ~60 % of the window |
| Reason | threshold (brief stop rule) |

## Current goal
SY28 (docs/handoff/playtest/briefs/SY28.md): sync prototype G1 + G1b (wheel2) rules, no view. Done when `check.py pre --base f3ab69765`
is green and test_pv1_golden_parity, test_import_b, test_raid_golden, test_campaign_golden, test_takeover_golden_fights,
test_b_campaign_save, test_sy21_talents_both, test_sy26_autoclave, test_no_bare_id_sort and the new tests pass (one --select each).

## Done
Part 1 (8c358445f): merge game-v2 a6b979404, import (w2_talents / w2_id_map / ring_kinds / major_slots / minor_slots / sheet_majors),
smoke `_sy28_wheel2`, levers re-pinned, LEGACY_V56 wheel2 0, TalentWheel2 pure rules + test_sy28_wheel2, DECISIONS SY28.
Part 2 (this branch):
- Session: `BCampaignState.w2` (page C.w2 = wheel_on() AND cc.wheel2, set in sync_talent_levers at creation / apply_levers);
  `sync_w2()`: with w2 the C2 netrun + bench faces are off (tal_net 0); `c2_raid && !w2` (b_campaign_raid ~791); raid_cfg lv gets
  `wheel2: 1`; `wheel_of` adopts TalentWheel2.adopt in a w2 campaign; BRaidState.sticker_fixed (set beside sheet_full at the 3 sites).
- Moves: RaidRolls.roll_offer adopts a wheel2 wheel when lv.wheel2 and routes to TalentWheel2.roll; RaidPlan.pick_talent /
  skip_talent route to TalentWheel2.why_pick / pick / why_skip (new: TalentWheel2.adopt, full, why_skip); `tal:` already refused.
  TalentWheel._wheel_fx returns TalentWheel2.fx for a w2 wheel (raid effect ids, the G_* ids are inert in the engine).
- Save: BCampaignSave VERSION 8 (`wheel2` in the save); MIGRATE_FROM 7: a format 7 save loads and replays at wheel2 0.
- HAGGLER (AD 9): PriceRules.hag(c, p) wraps every core price call in street_session / b_campaign_session (not patch-up).
- Bench majors after a raid (AD 10): BCellDoctrine.bench_pay() (shared with after_netrun); after_raid adds `bench` when c.w2.
- Tests: test_b_campaign_save (format 7 migration, w2 wheel digest round trip), test_sy28_wheel2 (HAGGLER prices, raid level-up
  adopt + roll + pick + fx at wheel2 1 / 0).

## Open items (page = tools/proto_web/campaign_auto.html, spec ENGINE_ORDER AC + AD)
1. Raid form (AC 5, page g1RaidFix ~3068, called at the end of the action build `wCalc`): RaidActs has no cqb / cqbN / cqbR / sAdd /
   sR / farAdd / vsJamAdd / bandP / execAt consumers yet: add them to the action dict in raid_acts.gd (end of the action build, only
   when TalentWheel2.is_w2(o.wheel)) and to dmgOf in raid_round_resolver.gd. Also: BANKER interest (page imaxOf: `!(o.wheel.w2)`),
   FAST LEARNER double XP, TRAINER +1 XP off for a w2 operative; HAGGLER shop discount (RaidRolls.haggle ~218: largest sig_n raid
   over the crew); OVERSEER sr; FOREMAN wall hp.
2. Fight hooks (AD 1-8): TakeoverFightConfig gains `g1: Dictionary` (built in the street fight config when c.w2: TalentWheel2.net_cfg
   + cfg_adds -> fix_start / guard_hits / start PLATING; never in a preview build); TakeoverState gains g1ag g1sx g1ov g1cd g1edge
   g1sig g1card g1ign g1wrNow g1headDone g1cr (copied in the clone). Read points: new_fight (takeover_setup.gd ~263), can_target adj,
   cost0, play (g1PlayStart / g1PostPlay), hit / hit_mods / hit0 (takeover_hit.gd ~37/56/92), resolve0 SANDBAG (takeover_resolver.gd
   ~196), _own_acts QUICK (~657), counterattack GHOST, fire_charges FUSE + g1Bomb (takeover_hit.gd ~352), END TURN g1Wear / FORT /
   g1Carry, flip HEADHUNTER (takeover_hit.gd ~195), finishFight TILL + g1cr, PACK RAT. Test: forecast == result over a seeded subset of
   tools/proto_web/export/g1b_fight_checks.js.
3. View NEEDS (PTT2, unchanged plus): views that show a price call PriceRules.hag(gs.c, <price>) (b_offer_view, b_reward_screen);
   the fight list = TalentWheel2.fight_list(op record).
4. Parity: fights 65/65, raids 40/40, campaigns 7/7, layout 7/7, golden_port; each listed test with its own --select. DECISIONS SY28
   entry: add part 2 lines (save format 8, HAGGLER wrapper, bench pay after raid).

## Checks
- see the commit message of the part 2 commit for the QUICK precommit verdict.
