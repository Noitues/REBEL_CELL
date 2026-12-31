# LIFE1 — the city behind a fight / reward board: held picture + live motion on top

Designer 2026-11-24: "Ok if it doesnt update. Best case it a static capture that we animate the city ontop of it." Then
"Yes, animate it". Today (ef487e6ce): under the board the street city draws once and holds (CityConfig
under_room_render_step = 0, RenderStep.FROZEN; BGame -> BStreetView.set_under_room -> CityView3D.set_render_step).

Target: while the board shows, the held city picture stays as it is, and the city's moving lights keep moving over it:
street and sky-lane cars, holo billboards, aviation lights, the Heat rig (the motion groups the title uses:
tools/b_capture/bake_backdrop_city.gd life_nodes / life_scene; drawn by scripts/ui/kit/blurred_city_backdrop.gd `life`,
additive over the picture). Here they come from the LIVE street city, not a bake: a second SubViewport sharing the street
city's World3D and camera, its camera culling only the motion groups (a render layer bit set on those nodes; numbers and
the bit in config), transparent / black background, composited additively over the held picture under the same blur.
Kit stage layers stay frozen. Back on the street (set_under_room false) everything returns to the full live city, with no
pop in what is on screen.

Items
1. The motion overlay as above. A cheaper frame than the full city (only the motion nodes draw).
2. Occlusion: cars behind buildings will show through (no depth). Check under the blur at the fight and reward screens;
   if it reads wrong, try the simplest fix (e.g. draw the overlay dimmer / only the sky lanes + billboards), say which.
3. A rule test for what can be tested headless (which nodes carry the layer bit, set_under_room toggles the overlay).
4. Captures: fight and reward screens, held-only (today) vs with motion, two frames apart to show movement, sheet
   D:/rc_tmp/port_b/life1/life1_sheet.png, labelled.
5. Timing A/B (ruling 2A): the PERF4 commit at D:/rc_tmp/wt_perf4_base vs your branch, back to back,
   tools/b_capture/perf_flow_probe.tscn --seed=7; fight_idle / reward_idle / fight_moves within PERF4 + 10 %.

Done when: items 1-5 hold, commit on your branch with the hook green, a DECISIONS entry "LIFE1".
