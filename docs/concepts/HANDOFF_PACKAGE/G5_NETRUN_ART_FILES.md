# G5 swap: netrun_art files (art lane, 2026-11-20, mapped read-only at port-campaign-b 2061e5cf0)

Designer rulings: RET1 "Retire it" and "With the switch" (DECISIONS ~15586-15588). Spot-checked couplings: id_capture.gd:14,22,
run_manager.gd:103, jack_sequence.gd:308, city_zoom_occlude.gd:85, city_a2_builder.gd:1567.

## Order
Build's G5 code side lands first (BGame main scene, netrun_scene's street page and the ~30 tests gone, couplings below fixed).
Art then deletes the art-owned RETIRE files on a branch cut from that G5 head, so no commit has a dangling class reference.

## Art removes (art-owned; keep out of the build agent's brief)
scripts/netrun_art/: netrun_art_deriver, netrun_street_deriver, netrun_hq_slots, netrun_hq_orbit, netrun_pose_builder,
netrun_pose, netrun_section, netrun_frustum, netrun_camera_rig, occlusion_helper, reveal_tiers, netrun_art_dress,
dress_reader, street_r2_adapter, street_r2_builder and the 13 street_r2_* parts (facade, faces, geometry, kits, materials,
onecity, props, rng, rules, sign_boards, sign_canvas, signs, util).
Cascade (scripts/city3d, art): dress_frontage.gd, street_dressing.gd, street_light_rig.gd.
Config: content/config/street_r2.tres, street_r2_render.tres, scripts/data/street_r2_config_data.gd,
street_r2_render_config_data.gd (schema change: smoke test + DECISIONS); the rig / ov_dist keys in netrun_art.tres.
tools/netrun_art/: rig.py, derive/, r2/ (whole), gen_street_r2_config.py, dump_game_worlds.gd/.tscn, and the Python tests
for the street twin, r2 and the street fixtures (test_street_cam, test_na23b_street, test_w1_street_retry,
test_w1_occ_outline, test_na03_rules, test_na03_modules, test_r2_*, r2_cases, r2_oracle, gen_r2_*, gen_fixtures,
gen_game_fixtures, gen_inputs, producer, fixtures/inputs, fixtures/expected, fixtures/r2, hashes.json).
Art decides later (Python mirror of the legacy page, not named in RET1): gen_twin_config.py, poses.py, contract.py, hq/*,
layout.py parity tests, checks/*, io/seeds tests, parity_sheet.py, post_parity_lab. Untouched by build either way.

## Build removes or fixes (build-owned)
- Delete: scripts/ui/street_route_view.gd, route_rig.gd, street_route_overlay.gd, street_route_rules.gd,
  street_route_data.gd, entry_cover.gd, kit/entry_beats.gd, kit/netrun_map_overview.gd, netrun_scene's street page,
  the legacy GDScript tests (~30, RET1), tests/netrun_art na21 / na23b / na24 / street_r2 tests, legacy labs and tools
  (tools/city/na22_lab, na23_lab, na23_probe, na25_lab, na25_e2e_lab; tools/design_lab/motion_lab, entry_timeline_demo,
  nodes_capture; tools/playtest/click_probe; tools/screens/hq_ladder_capture) or rewire them.
- Fix live couplings first: run_manager.gd:103 `StreetRouteData.drop_shared()`; jack_sequence.gd:308 reads
  `EntryCover.HINT_GROUP` (move the const, JackSequence is on b_jack_run); id_capture.gd:14,22 types `RouteRig`.

## Leave alone (live on the B path)
scripts/netrun_art/: netrun_art_layout_rules (CityLayoutRuler), netrun_art_layout, netrun_art_units (city_a2_builder),
netrun_instance_pack (city_zoom_occlude); content/config/netrun_art.tres + NetrunArtConfigData;
scripts/ui/kit/route_overlay.gd (RouteOverlay: netrun_b4_marks, hq_run_view, route_legend);
tools/netrun_art/: schemas/*.json, schema_check.gd, export_contract.gd, export_runner.gd, city_a2_parity_lab,
hq_export_lab, id_capture_lab, conftest.py, synth.py; tests/netrun_art/test_na11_layout_rules.gd.
