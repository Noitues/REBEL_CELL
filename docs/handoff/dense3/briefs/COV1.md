# COV1 — coverage-first city build (designer 2026-11-23)

Read first: docs/DECISIONS.md, the last three 2026-11-23 entries (look target, "Its a metropolis", coverage-first + plinth pad).
Look target: D:/rc_art/art-pass/docs/concepts/round33_ui_chrome/title_screen.png (title plate city). Layout and density
reference: golden_plates/city_a2_night.png via content/city/city_A2.json (fixed HQs, highways, rivers, terrain).

## The ruling, as a target state
1. Every land lot inside the outer ring is built. The build starts from full coverage.
2. Only these carve it: corp HQ lots and their compounds, the Solace HQ round park (CitySolaceParkKit / CitySolaceDistrict;
   the ONLY park), streets, highway decks + ramps, rail, rivers, sea/water, hills outside the ring (default kept as
   terrain, designer to confirm). Nothing else leaves a lot empty: no plan parks, cemeteries, monuments / landmark
   clearings (except corp HQs), waterfront promenades, aprons, corridors, open lots, bare steep lots, lawn dressing.
3. A coverage test: every land lot inside the ring is either built or names its carve reason from the list in 2
   (tool: a per-lot reason tally for seeds 1, 2, 3, 7; the designer's capture shows flat empty lots along the highway
   beside the Solace park on seed 7 — find which rule leaves them).
4. Then re-tune the building color randomness over the full city (city_config r6_families / r6_saturation / ramps,
   city_look.tres), matching the title plate: muted violets, cyan/pink only on roof trim and fast traffic.
5. Keep: the plinth pad (city_sol_pad), the Solace park trees (CityParkKit.solace_trees), the title camera (B panned).

## Tests failing on the WIP base (the density ruling overturns most; rewrite them to the new rule, DECISIONS reason each)
test_b_city_map (rc4b raids, road raids last stretch: GAMEPLAY — raid paths must stay legal: no_paths / entry_in_camp
are real bugs, fix the city, not the test), test_city_a2 open_land, test_city_lawn_ground x2, test_city_layout_p1 x2,
test_city_open_lots, test_city_parcels digests + NO TWO PARCELS OVERLAP (real bug), test_city_pg2 x2, test_city_plate_parity
x2, test_city_scale_pg0, test_city_scale_pg5 (footprint median 0.30 vs 0.11-0.18), test_city_streets x2, test_sol_layout
blocks (Solace blocks are gone by ruling: rewrite to "the park holds no blocks, only HQ + Site buildings").
