# PTN1: city lighter + mountains + ROSTER notebook, netrun map pen (designer review 2026-11-25, build step B)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md and screens.md
Record: docs/handoff/playtest/DESIGNER_PT_2026-11-24.md section "Designer review 2026-11-25" (CY6, CY7, CY8, NR16, NR17, NR18,
NR19, NR20). Base: port-campaign-b (sha in the prompt). Builds on PTC1 (map grade, hover pens). Reuse the kit (grease pen, stickers,
composition notebook from the reward / Slap Stack pages, PageFlip). City stays alive everywhere (STANDING_RULES Look).

Owns: the map grade + terrain dressing (city3d / map view), the city screen's runner-deck entry, the netrun street's room stickers +
      pen overlay, the road puddle material, flow tests, player text
Not: scripts/core rules (read only; NR1 branching comes later; draw the map the rules give you); cinematics; raid screens

Items
1. CY6: the city view lighter still (PTC1 lifted the grade only a little; the buildings stay dark). Before / after; keep the plate look.
2. CY7: the hills at the left and top-left of the city are mountains: no city elements on them (towers, roads, lights, props).
3. CY8: the white "Slap Stack" scrap on the city screen becomes a closed composition notebook titled "ROSTER" in graffiti; click
   opens it to the runner's deck pages (as PTC1's page), back dog-ear closes it.
4. NR16: netrun room stickers: no number, the room word only, black on yellow.
5. NR19: netrun map pen: every room outlined as a rectangle (its room's bounds); pen paths between every pair of connected rooms,
   ALL paths drawn. Paths: behind us / unreachable gray, next orange, future reachable white. Room outlines: visited yellow, past
   unvisited / unreachable gray, next reachable orange, future reachable white. The boss server rack is not circled.
6. NR17 + NR20: hovering a room writes its type + an arrow in pen, removed on unhover; no hover words on rooms that already carry a
   sticker; every pen word on the map about 50 % bigger.
7. NR18: the jack-in zoom's black splotches are road puddles reflecting the dark sky: puddles become glossy clear (the road shows
   through), with reflection only at grazing angles (Fresnel; as seen at the netrun street camera).
Colors, widths, sizes, grade values in config / look resources; no magic numbers.

Checks: QUICK=1 commits + run_tests --select (repeat the flag): test_js1_jump_starts, test_ptc1_hover_zoom, test_b_city_map,
test_b_street_run, test_street_motion, test_netrun_b4_street, test_b_screens_flow, test_b_campaign_mouse,
test_b_city_campaign_mouse, test_city_motion, test_life4_traffic; replay tests set TakeoverFightConfig.proto_replay; no check.py
pre. Jump starts help captures: `-- --jump=hq_ready` (map), `-- --jump=netrun_boss` (street). One windowed Godot at a time. Before
handing back: godot_procs --kill-mine AND no run_tests.py / precommit.sh of yours left.
Done when: 1-7 hold with flow tests where testable; sheet D:/rc_tmp/port_b/ptn1/ptn1_sheet.png (city before/after with mountains,
ROSTER closed + open, street with room stickers + pen outlines/paths in their colors, a room hover, a puddle at zoom angle vs
street angle); commit on port-b/ptn1; DECISIONS entry "PTN1".
Stop when: 2.5 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
