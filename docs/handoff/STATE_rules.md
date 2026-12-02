# STATE — rules (SY28, part 4) — 2026-12-01

| | |
|---|---|
| Session | SY28d rules agent (Opus) |
| Branch / commit | port-b/sy28d (from f695da0c2; merge game-v2 4d3724632; launch base f3ab69765) (pushed: no) |
| Reason | SY28 rules done (parts 1-4); the wheel VIEW is PTT2 |

## Current goal
SY28 finished on the rules side: prototype G1 + G1b + G1c (wheel2) in the port. Done when `check.py pre --base f3ab69765` is green and
test_pv1_golden_parity, test_import_b, test_raid_golden, test_campaign_golden, test_takeover_golden_fights, test_b_campaign_save,
test_sy28_wheel2, test_sy26_autoclave, test_no_bare_id_sort, test_sy28_g1_fight, test_sy28d_raid_lines, test_sy28d_moves pass (one --select each).

## Done (part 4, see DECISIONS "2026-12-01 SY28" Part 4)
- Merge 4d3724632 + import (8 G1c raid levers, wheel2 texts, QUICK -> G_QUICK), counts re-pinned.
- Raid form AC 5 + AE lines in RaidActs._g1_raid_fix and RaidRoundResolver (tick 0, CHAIN RUNNER, OVERRIDE, MARKED / EDGE, core tags,
  FORTIFIER floor, RELAY), TRAINER, HAGGLER max, crew rules off for wheel2, raid active list RaidActs.g1_raid_list.
- Moves holster:OPID:KEY and mend:W (+ K.mq as BCampaignState.mend_q), bench pay with `took`.
- Part 3 extras: fight play order (late hooks after g1PostPlay), SHAPED counts talent hits of an area payload.

## Open items
1. Not built in the prototype either: bench assists (`needs: "assists"`), the netrun side of TRAINER, PACK RAT / SECOND HOLSTER raid.
2. No port campaign bot plays cell moves: a bot that runs wheel2 campaigns must take mend:<lowest cracked wedge> at once (page runOne0).
3. Parity of the wheel2 raid against the page is by A / B tests only (no wheel2 golden exists in the export; goldens stay wheel2 0).

## View NEEDS (PTT2)
- Prices on screens: PriceRules.hag(gs.c, <price>) (b_offer_view, b_reward_screen); the fight list = TalentWheel2.fight_list(op record).
- Raid operative page: the active list RaidActs.make(s, K).g1_raid_list(o) ({id, n, line = raid line, other = netrun line}), one panel per
  stationed operative at the top of the raid info; sticker text shows the RAID line first on the raid operative page, the netrun line first
  everywhere else (rows text_raid / text_netrun in BTalentWheelConfigData.w2_talents).
- SECOND HOLSTER picker (map, safe, brief, after, recruit): gs.holster_keys(op), gs.holster_why("OPID:KEY"), move "holster:OPID:KEY";
  current = op.holster or the default (first non-junk, non-answer payload by id); one entry per other payload.
- MENDER picker (map, brief, after, nreward; cell doctrine + wheel2): when c.mend_q > 0, one "mend:W" per cracked wedge (c.root_dmg),
  gs.cell.mend_why(W); text "MENDER repairs 1 /root integrity on wedge W (N repairs waiting)".
- Raid HUD: kills at tick 0 (QUICK DRAW) land in the tick-1 frame; new proc ids "CHAIN RUNNER", "<label> (OVERRIDE)" hits (how
  "override"); FORTIFIER walls carry `floor`.

## Checks
- see the part 4 commit message for the QUICK precommit verdict.
