# PTC1: city view + netrun map hover/zoom (designer playtest 2026-11-24, build step 6a) + PTR1 leftovers

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md and screens.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md (CY1, CY2, CY4, NR2, NR3, NR9, NR12, RW13, IM1). Base: port-campaign-b
(sha in the prompt). Reuse first: scripts/ui/kit (grease pen strokes + written words, stickers, Slap Stack page from PTH1,
implant chip + post-it + tape tags from PTR1, BCostPen), the life overlay (city stays alive behind boards: STANDING_RULES Look).

Owns: the city map view (BMapView / city screen), runner select, the netrun street view's hover marks + scroll zoom, the boss
      room's look, shop + HQ price display, flow tests, player text
Not: scripts/core rules (read only); street generation / branching (NR1 is step 6b, a rules agent, later); cinematics (CY5,
     NR13, NR14 are step 7: keep the existing camera moves, just faster for NR9); raid screens

Items
1. CY1: the city view much brighter ("way too dark"). Lift the grade / exposure of the map city (not the netrun street), keep
   the plate look (docs/APPROVED_PLATES.md, round33 title city); show before / after.
2. CY2: choosing the runner for a netrun, the player can open that operative's deck: the "Slap Stack" dog-ear (PTH1 page) on
   the runner choice, back dog-ear returns to the choice.
3. CY4: no JACK IN sticker. Clicking a raid node selects it and starts the netrun. Hovering a node: grease pen circle around it,
   "Jack in" written beside it, a pen arrow from the words to the circle. Unhover removes that pen only.
4. NR2 + NR3: hovering a room on the netrun street: grease pen arrow + the room type written (Elite, Normal, Event, Shop,
   Server, Boss ...). Unhover removes only that hover pen; every other mark stays.
5. NR9: no CITY button. Mouse wheel out = an abbreviated (2-3x faster) zoom to the city; wheel in = back to the active netrun.
   Only between combats (not in a fight, reward or event).
6. NR12: the final (boss) room has its own distinct room design on the street (built from the existing room / module kit;
   no new art assets beyond kit pieces); it reads as the end at a glance.
7. RW13 left by PTR1: HQ price pills and the shop's kraft price tags show prices as circled grease pen (BCostPen), no
   "BUY n cr" / "n CR" printed on pills or tags. IM1 left by PTR1: the shop implant sample card / upgrade rows show the
   chip with its post-it + tape tags.
8. PTR1 sheet fixes: the implant post-it repeats the name ("Gyro stabilizer: Gyro stabilizer: ..."): name once, then the
   description; the stash post-it text runs past the note; the elite page's "IMPLANT - TAKE 1 OF 2" label must stay clear of a
   hovered / lifted sticker.
Colors, sizes, offsets, speeds in config / look resources; no magic numbers; player text through the text db.

Checks: QUICK=1 commits + flow tests via run_tests --select (include test_b_screens_flow, test_b_campaign_mouse,
test_b_city_campaign_mouse, test_b_city_map, test_b_street_run, test_sc3_reward_screens, test_ptr1_reward_stash,
test_sc1_hq_screens, test_pth1_sticker_handling); replay tests set TakeoverFightConfig.proto_replay; no check.py pre.
Perf: map_steady / map_to_street / back_to_map stay within PERF4 + 10 % (tools perf_pack; base D:/rc_tmp/wt_perf4_base) if
you touch the map grade or zoom. One windowed Godot at a time; kill a hung capture by PID. Before handing back: godot_procs
--kill-mine AND no run_tests.py / precommit.sh of yours left (check with Get-CimInstance; last agent left a precommit running).
Done when: 1-8 hold with a flow test each; sheet D:/rc_tmp/port_b/ptc1/ptc1_sheet.png (city before/after, runner select +
deck page, node hover jack-in pen, room hover pen, boss room, shop + HQ pen prices, shop implant post-it, fixed post-it);
commit on port-b/ptc1; DECISIONS entry "PTC1".
Stop when: 2.5 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
