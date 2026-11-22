extends RefCounted
## The schema smoke test's checks (every `scripts/data/` schema: validation, defaults, save
## round trips). Run by tools/schema_smoke_test.gd, which loads this file only after the
## content is loaded (ANIM-R5 P17: see that file). A schema change adds its check here.


## Runs every check; returns the number that failed (each prints what it saw).
func run() -> int:
	return _batch1() + _batch2() + _batch3() + _art1_glyphs() + _art5_city_motion() + _art8_hq_compound() + _s9_corp_identity() + _m14_letterhead() \
		+ _n1_amount_mode() + _n3_phases() + _n4_enrage() + _n13_undock() + _n11_pointer_ticks() + _n12_slot_sizes() + _n21_resistance() + _n14_sandbox_charges() + _n22_normal_pool() + _na21_netrun_art_config() + _n8_status_stacks() + _na22_city_shader_config() + _n20_slice_riders() + _na23_street_route_config() + _n6_listeners() + _na24_dressing_config() + _na12_city_gen() \
		+ _wh02_corp_theme_config() + _p2_street_r2_config() + _p2_street_r2_render_config() + _city_a2_config() + _raid_fix_a_config() + _ev01_event_schema() + _solace_tide_config() + _game_v2_c1_config() + _s5_netrun_config() + _s7_hq_loop_config() + _raid_model_switch() + _b082_tide_look() + _v2_waves_schemas() + _s2_waves_look() + _s1_campaign_b_schemas() + _rc1_city_config() + _pg2_city_configs() + _pg0_city_scale() + _pg8a_underground_config() + _e13_netrun_kit() + _n3d_netrun_kit3d() + _pg3_city_streets_config() + _pg4_city_parcels_config() + _pg4q_city_look_config() + _sy5_fight_plans() + _rv5_raid_holo_look() + _kit1_city_kit_config()


## Plan 2 WH-02: CampaignConfigData's "Corp theme" section ships the WH-01 tables' defaults
## (one key per corporation spot-checked, the shipped config reading them) and a save keeps a
## changed key.
func _wh02_corp_theme_config() -> int:
	var fails := 0
	var d := CampaignConfigData.new()
	print("WH-02 corp theme defaults (expect 3000 45 3 1 5 [ROOF, STREET, SEWER]): ", d.bloom_hq_start_gap_milli, " ", d.eye_step_deg,
		" ", d.hq_lanes_required, " ", d.street_dark_nodes, " ", d.meridian_capacity_base, " ", d.hq_lane_ids)
	if d.bloom_hq_start_gap_milli != 3000 or d.eye_step_deg != 45 or d.hq_lanes_required != 3 or d.street_dark_nodes != 1 or d.meridian_capacity_base != 5: fails += 1
	if d.hq_lane_ids != ([&"ROOF", &"STREET", &"SEWER"] as Array[StringName]) or d.lane_tag_default != &"STREET": fails += 1
	if d.raid_infection_lost_bp != 10000 or d.meridian_weigh_station_layers != PackedInt32Array([4, 7, 10]): fails += 1
	# Solace v2: Heat pace table, Exploit forms, decay keys; ExploitData flags default off.
	if d.bloom_pace_heat_pct_by_band != PackedInt32Array([100, 110, 125, 140, 160]) or d.bloom_breach_setback_milli != 1000 or d.bloom_intel_turn_pct != 50: fails += 1
	if d.raid_infection_decay_hold_bp != 1000 or d.raid_infection_decay_per_kill_bp != 100 or d.raid_infection_decay_cure_bp != 1500: fails += 1
	# Halcyon v2: the Eye keys, Blade level, Alert and Lockdown, HQ graph tables.
	if d.eye_move_per_turn != 1 or d.eye_fix_turns != 2 or d.blade_level_max != 2 or d.hq_lockdown_alert != 4 or d.hq_power_cut_steps != 2: fails += 1
	if d.hq_alert_gain_eye_fight != 1 or d.hq_alert_gain_stall != 1 or d.hq_alert_gain_power_cut != 2 or d.hq_gaze_step_per_stall != 1: fails += 1
	if d.halcyon_hq_layer_kinds.size() != 13 or d.halcyon_hq_layer_face_deg.size() != 13 or d.halcyon_hq_rest_heal_pct != 35: fails += 1
	var ex_flags := ExploitData.new()
	if ex_flags.bloom_pace_cut or ex_flags.bloom_setback or ex_flags.bloom_turn_cut: fails += 1
	var shipped: CampaignConfigData = load("res://content/config/campaign_config.tres")
	if shipped == null or shipped.bloom_max_gap_milli != d.bloom_max_gap_milli or shipped.hq_lead_limit != d.hq_lead_limit: fails += 1
	# RG-01: the run_graph v2 keys (shipped = default).
	if shipped == null or not shipped.map_v2_enabled or shipped.map_unique_allow != PackedStringArray(["orbital_uplink_dish"]): fails += 1
	# RG-02: the REST keys (shipped = default).
	if shipped == null or shipped.rest_heal_pct != 30 or shipped.rest_rewire_swaps != 1 or shipped.node_weight_rest != 100 or shipped.rest_guaranteed_layers != Vector2i(4, 5) or shipped.rest_extra_chance_pct_by_tier != PackedInt32Array([0, 15, 35, 35]) or shipped.rest_max_per_run != 2: fails += 1
	# RG-03: the Workshop keys (shipped = default).
	if shipped == null or shipped.workshop_offers_per_visit != 3 or shipped.workshop_buys_per_visit != 1 or shipped.workshop_slice_price != 60 or shipped.workshop_null_slice_price != 90 or shipped.node_weight_workshop != 90 or shipped.workshop_min_tier != 2 or shipped.workshop_layers != Vector2i(3, 6): fails += 1
	# RG-04: the Cache keys (shipped = default; the puzzle is off).
	if shipped == null or shipped.node_weight_cache != 60 or shipped.cache_layers != Vector2i(2, 6) or shipped.cache_cycles_range != Vector2i(30, 60) or shipped.cache_card_choices != 3 or shipped.cache_puzzle_enabled: fails += 1
	# SC4a: the B host's dev strip ships hidden (F2 shows it).
	if shipped == null or shipped.b_dev_strip or d.b_dev_strip: fails += 1
	# Solace vertical: campaign_focus_corp ships off ("" = all corporations).
	if shipped == null or shipped.campaign_focus_corp != &"" or d.campaign_focus_corp != &"": fails += 1
	# WH-10: the Solace HQ ladder keys.
	if d.solace_hq_rungs != 9 or d.solace_hq_mini_boss_rung != 9 or d.solace_hq_ward_rest_rungs != PackedInt32Array([5, 8]) or d.solace_hq_ward_weights.size() != 5 or d.solace_hq_billing_weights.size() != 5: fails += 1
	# EX-02 / EX-03: the exploit building keys.
	if d.exploit_building_kinds != {"solace/virus": "culture_garden"} or d.exploit_building_clearance_bu != 8.0 or d.exploit_building_lot_w_bu != 48.0 or d.exploit_building_lot_d_bu != 42.0 or d.exploit_building_outside_layers != 4 or d.exploit_building_inside_layers != 5 or d.exploit_building_max_width != 3: fails += 1
	d.bloom_dose_price = 21
	d.blade_classes_l1 = [&"ELITE"] as Array[StringName]
	var err := ResourceSaver.save(d, "user://smoke_wh02_config.tres")
	var back: CampaignConfigData = ResourceLoader.load("user://smoke_wh02_config.tres", "", ResourceLoader.CACHE_MODE_IGNORE)
	print("WH-02 corp theme save=", err, " dose price ", back.bloom_dose_price if back != null else -1)
	if err != OK or back == null or back.bloom_dose_price != 21 or back.blade_classes_l1 != ([&"ELITE"] as Array[StringName]): fails += 1
	return fails


## Plan 2 N6: ListenerData defaults (ON_PERFECT, unauthored caps, WEAK), the two appended
## triggers, a bad listener refused by code, a save keeps it on an EnemyData and a HubCoreData,
## the config default ships 1 and 0 is refused.
func _n6_listeners() -> int:
	var fails := 0
	var l := ListenerData.new()
	print("N6 listener defaults (expect 6 -1 -1 0; triggers 15 16): ", l.trigger, " ", l.max_per_turn, " ", l.max_per_combat, " ", l.min_tier,
		"; ", RC.Trigger.ON_RAM_SPENT, " ", RC.Trigger.ON_HIT_DEALT)
	if l.trigger != RC.Trigger.ON_PERFECT or l.max_per_turn != -1 or l.max_per_combat != -1 or l.min_tier != RC.PrecisionTier.WEAK: fails += 1
	if RC.Trigger.ON_RAM_SPENT != RC.Trigger.ON_SATELLITE_DESTROYED + 1 or RC.Trigger.ON_HIT_DEALT != RC.Trigger.ON_RAM_SPENT + 1: fails += 1
	l.trigger = RC.Trigger.ON_TURN_START
	l.max_per_turn = 0
	var codes := ",".join(l.validate())
	print("N6 bad listener: ", codes)
	if not (codes.contains("trigger_not_listenable") and codes.contains("no_effects") and codes.contains("cap_not_positive")): fails += 1
	var block := EffectData.new(); block.type = RC.EffectType.GAIN_BLOCK; block.target = RC.EffectTarget.SELF; block.amount = 2
	l.trigger = RC.Trigger.ON_HIT_DEALT; l.max_per_turn = 2; l.max_per_combat = 3
	var fx_list: Array[EffectData] = [block]
	l.effects = fx_list
	var ls: Array[ListenerData] = [l]
	var e := EnemyData.new(); e.id = &"smoke_listener_enemy"; e.listeners = ls
	var h := HubCoreData.new(); h.id = &"smoke_listener_hub"; h.listeners = ls
	var err := ResourceSaver.save(e, "user://smoke_listener_enemy.tres")
	var err2 := ResourceSaver.save(h, "user://smoke_listener_hub.tres")
	var back: EnemyData = ResourceLoader.load("user://smoke_listener_enemy.tres", "", ResourceLoader.CACHE_MODE_IGNORE)
	var back_h: HubCoreData = ResourceLoader.load("user://smoke_listener_hub.tres", "", ResourceLoader.CACHE_MODE_IGNORE)
	var ok := back != null and back_h != null and back.listeners.size() == 1 and back_h.listeners.size() == 1
	print("N6 listener save=", err, " ", err2, " back ", [back.listeners[0].trigger, back.listeners[0].max_per_turn, back.listeners[0].max_per_combat] if ok else [])
	if err != OK or err2 != OK or not ok or back.listeners[0].trigger != RC.Trigger.ON_HIT_DEALT or back.listeners[0].max_per_combat != 3 \
			or back.listeners[0].validate().size() != 0: fails += 1
	var d := CampaignConfigData.new()
	var cfg: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("N6 listener default cap (expect 1 1): ", d.listener_max_per_turn_default, " ", cfg.listener_max_per_turn_default)
	if d.listener_max_per_turn_default != 1 or cfg.listener_max_per_turn_default != 1: fails += 1
	d.listener_max_per_turn_default = 0
	if not ",".join(d.validate()).contains("listener_max_per_turn_default"): fails += 1
	return fails


## Plan 2 N20: SliceData riders default to a plain slice; a bad one is refused by code; a
## save keeps all four; riders on a non-damage slice are refused.
func _n20_slice_riders() -> int:
	var fails := 0
	var s := SliceData.new(); s.id = &"smoke_rider"; s.slice_type = RC.SliceType.SHIM; s.base_output = 2
	print("N20 rider defaults (expect 1 0 0 1 false false): ", s.hits, " ", s.hits_per_target_status, " ", s.hits_per_status_slice, " ", s.perfect_multiplier, " ", s.pierce, " ", s.has_riders())
	if s.hits != 1 or s.hits_per_target_status != RC.Status.NONE or s.hits_per_status_slice != 0 or s.perfect_multiplier != 1.0 or s.pierce or s.has_riders(): fails += 1
	s.hits = 0; s.perfect_multiplier = 0.0
	var codes := ",".join(s.validate())
	print("N20 bad riders: ", codes)
	if not (codes.contains("hits_lt_1") and codes.contains("perfect_multiplier_not_positive")): fails += 1
	s.hits = 3; s.perfect_multiplier = 4.0; s.pierce = true
	s.hits_per_target_status = RC.Status.CORRUPTED; s.hits_per_status_slice = 1
	var err := ResourceSaver.save(s, "user://smoke_riders.tres")
	var back: SliceData = ResourceLoader.load("user://smoke_riders.tres", "", ResourceLoader.CACHE_MODE_IGNORE)
	print("N20 rider save=", err, " back ", [back.hits, back.hits_per_target_status, back.hits_per_status_slice, back.perfect_multiplier, back.pierce] if back != null else [])
	if err != OK or back == null or back.hits != 3 or back.hits_per_target_status != RC.Status.CORRUPTED or back.hits_per_status_slice != 1 \
			or back.perfect_multiplier != 4.0 or not back.pierce or back.validate().size() != 0: fails += 1
	s.slice_type = RC.SliceType.DEFRAG
	if not ",".join(s.validate()).contains("riders_on_non_damage"): fails += 1
	return fails




## NA-24: DressingConfigData (the street dressing's reveal groups, palettes, districts, bands): the shipped one validates, an
## empty one reports its gaps, a district naming an unknown palette set is refused by name.
## CITY-A2 step 1: CampaignConfigData's planner-city fields (`city_a2_*`): the shipped ones match the defaults and
## validate, the vendored city_A2.json loads clean, a bad block range is refused. Step 2: the terrain numbers (shipped =
## defaults, a bad beach range and land step refused by name), the step 2 sections of city_A2.json (rails, stations,
## landmarks, interchanges, walls, checkpoints, the drowned quarter, the port, undercity tunnels) and the removed grid
## generator's fields gone.
func _city_a2_config() -> int:
	var fails := 0
	var d := CampaignConfigData.new()
	var cfg: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("CITY-A2 config (expect Vector2i(4, 7) 121.212): ", cfg.city_a2_block_lots, " ", cfg.city_a2_metres_per_lot)
	if d.city_a2_block_lots != cfg.city_a2_block_lots or d.city_a2_path != cfg.city_a2_path or d.city_a2_budget_s != cfg.city_a2_budget_s: fails += 1
	if ",".join(cfg.validate()).contains("city_a2"): fails += 1
	var a2 := CityPlanA2.load_path(cfg.city_a2_path)
	print("CITY-A2 file (expect 0 7 53): ", a2.errors.size(), " ", a2.districts.size(), " ", a2.roads.size())
	if not a2.errors.is_empty() or a2.districts.size() != 7: fails += 1
	var bad: CampaignConfigData = cfg.duplicate()
	bad.city_a2_block_lots = Vector2i(5, 3)
	var codes := ",".join(bad.validate())
	print("CITY-A2 bad: ", codes.contains("city_a2_block_lots"))
	if not codes.contains("city_a2_block_lots"): fails += 1
	print("CITY-A2 step 2 terrain (expect road_001 1.5 3 120 5101): ", cfg.city_a2_outer_ring, " ", cfg.city_a2_hill_exag, " ",
		cfg.city_a2_land_step, " ", cfg.city_a2_land_margin, " ", cfg.city_a2_terrain_seed)
	if d.city_a2_outer_ring != cfg.city_a2_outer_ring or d.city_a2_beach != cfg.city_a2_beach \
			or d.city_a2_land_step != cfg.city_a2_land_step or d.city_a2_noise_cells != cfg.city_a2_noise_cells: fails += 1
	var bad_t: CampaignConfigData = cfg.duplicate()
	bad_t.city_a2_beach = Vector2(3, 1)
	bad_t.city_a2_land_step = 0
	var t_codes := ",".join(bad_t.validate())
	print("CITY-A2 step 2 bad terrain: ", t_codes.contains("city_a2_beach"), " ", t_codes.contains("city_a2_land_step"))
	if not (t_codes.contains("city_a2_beach") and t_codes.contains("city_a2_land_step")): fails += 1
	# CITY-A2 r2: one land surface, open land, corridors.
	print("CITY-A2 r2 (expect 12 42 0.3 (4.0, 22.0) 0; DENSE1 A-223.7: no ring lot-reach): ", cfg.city_a2_land_blend, " ", cfg.city_a2_max_build_h, " ",
		cfg.city_a2_max_build_slope, " ", cfg.city_a2_sprawl_fade, " ", cfg.city_a2_corridor.get(&"ring", 0))
	if d.city_a2_land_blend != cfg.city_a2_land_blend or d.city_a2_max_build_h != cfg.city_a2_max_build_h \
			or d.city_a2_mountain_edge != cfg.city_a2_mountain_edge \
			or int(cfg.city_a2_corridor.get(&"ring", 0)) != 0 or d.city_a2_land_margin != cfg.city_a2_land_margin \
			or d.city_a2_hill_exag != cfg.city_a2_hill_exag: fails += 1
	var bad_r2: CampaignConfigData = cfg.duplicate()
	bad_r2.city_a2_sprawl_fade = Vector2(6, 1)
	print("CITY-A2 r2 bad: ", ",".join(bad_r2.validate()).contains("city_a2_sprawl_fade"))
	if not ",".join(bad_r2.validate()).contains("city_a2_sprawl_fade"): fails += 1
	print("CITY-A2 step 2 sections (expect 12 45 40 21 6 24 true true 5): ", a2.rails.size(), " ", a2.stations.size(), " ", a2.landmarks.size(),
		" ", a2.interchanges.size(), " ", a2.walls.size(), " ", a2.checkpoints.size(), " ", not a2.drowned.is_empty(), " ",
		not a2.port.is_empty(), " ", a2.undercity_tunnels.size())
	if a2.rails.size() != 12 or a2.stations.size() != 45 or a2.landmarks.size() != 40 or a2.interchanges.size() != 21 or a2.walls.size() != 6 \
			or a2.checkpoints.size() != 24 or a2.drowned.is_empty() or a2.port.is_empty() or a2.undercity_tunnels.size() != 5: fails += 1
	for gone: String in ["city_layout_source", "city_gen_ring_lots", "city_gen_bay_depth", "city_gen_budget_s"]:
		if gone in d:
			print("CITY-A2 step 2: removed field still there: ", gone)
			fails += 1
	# LOOK L5 (whole-city plate parity, designer 2026-10-20): the cliff, dwindle, height spread, drowned sink, coast setback,
	# street prune and coast smoothing default off (the old city), and the shipped config turns them on.
	print("CITY-A2 LOOK L5 (expect 14 0.7 2 1 2 (0.45, 0.5, 14) (0.06, 1.9)): ", cfg.city_a2_cliff, " ", cfg.city_a2_sink_share, " ",
		cfg.city_a2_coast_setback, " ", cfg.city_a2_prune_streets, " ", cfg.city_a2_coast_smooth, " ", cfg.city_a2_dwindle, " ",
		cfg.city_a2_height_spike)
	if d.city_a2_cliff != 0.0 or d.city_a2_sink_share != 0.0 or d.city_a2_coast_setback != 0 or d.city_a2_prune_streets != 0 \
			or d.city_a2_coast_smooth != 0.0 or d.city_a2_dwindle.z != 0.0 or d.city_a2_height_spike.x != 0.0: fails += 1
	if absf(cfg.city_a2_cliff - 14.0 * 10.101) > 0.5 or cfg.city_a2_coast_setback != 2 or cfg.city_a2_prune_streets != 1 or cfg.city_a2_coast_smooth != 2.0: fails += 1
	# Solace district layout (A-069 / A-070): off in the script default, on in the shipped config with the ruled numbers.
	print("Solace layout (expect false true (2, 3) 0.5 3 35): ", d.city_sol_layout, " ", cfg.city_sol_layout, " ", cfg.city_sol_block_lots, " ",
		cfg.city_sol_height_k, " ", cfg.city_sol_min_floors, " ", cfg.city_sol_plinth_r_m)
	if d.city_sol_layout or not cfg.city_sol_layout or cfg.city_sol_block_lots != Vector2i(2, 3) or cfg.city_sol_height_k != 0.5 \
			or cfg.city_sol_min_floors != 3 or absf(cfg.bu(cfg.city_sol_plinth_r_m) - 35.0 * CityScaleConfigData.new().retune_k()) > 0.5: fails += 1
	# ... and its shipped terrain numbers differ from the step 2 defaults: taller mountains nearer the ring, the sprawl fading
	# over 4..22 lots past it.
	print("CITY-A2 LOOK L5 terrain (expect 1262.5 (24, 78) (4, 22); PG0: metres, 10.1 m per pre-PG0 BU): ", cfg.city_a2_mountain_h, " ", cfg.city_a2_mountain, " ",
		cfg.city_a2_sprawl_fade)
	if absf(cfg.city_a2_mountain_h - 125.0 * 10.101) > 0.5 or cfg.city_a2_mountain != Vector2(24, 78) or cfg.city_a2_sprawl_fade != Vector2(12, 50): fails += 1
	# City layout P0: the corridor metres, street hygiene and strict Site numbers; off in the script default, on in the shipped config.
	print("City layout P0 (expect {} 0 true 21 64; DENSE2 A-223.7): ", d.city_a2_corridor_m, " ", d.city_a2_hygiene_sweeps, " ", cfg.city_a2_park_clear, " ",
		cfg.city_a2_corridor_m.get(&"highway", 0.0), " ", cfg.city_a2_hygiene_sweeps)
	# DENSE3 (designer 2026-11-20): the elevated roads' raster half width (plan m, the deck footprint; {} in the script default) and the narrowed rail / wall clearances.
	print("DENSE3 (expect {} 20 20 20 7 12): ", d.city_a2_road_half_m, " ", cfg.city_a2_road_half_m.get(&"ring", 0.0), " ", cfg.city_a2_road_half_m.get(&"motorway", 0.0), " ",
		cfg.city_a2_road_half_m.get(&"truck", 0.0), " ", cfg.city_a2_corridor_m.get(&"rail", 0.0), " ", cfg.city_a2_corridor_m.get(&"wall", 0.0))
	if not d.city_a2_road_half_m.is_empty() or float(cfg.city_a2_road_half_m.get(&"ring", 0.0)) != 20.0 or float(cfg.city_a2_road_half_m.get(&"motorway", 0.0)) != 20.0 			or float(cfg.city_a2_road_half_m.get(&"truck", 0.0)) != 20.0 or float(cfg.city_a2_corridor_m.get(&"rail", 0.0)) != 7.0 			or float(cfg.city_a2_corridor_m.get(&"wall", 0.0)) != 12.0: fails += 1
	# City layout P1: all off in the script default, on in the shipped config.
	print("City layout P1 (expect (0, 0) false 0 (8, 12) 8): ", d.city_a2_arterial_lots, " ", d.city_a2_frontage_merge, " ", d.city_a2_height_block, " ",
		cfg.city_a2_arterial_lots, " ", cfg.city_a2_height_block)
	if d.city_a2_arterial_lots != Vector2i.ZERO or d.city_a2_frontage_merge or d.city_a2_height_block != 0 or d.city_a2_low_target != Vector2.ZERO \
			or d.city_a2_waterfront_lots != 0 or d.city_a2_ramp_land or d.city_a2_park_sliver or cfg.city_a2_arterial_lots != Vector2i(8, 12) \
			or not cfg.city_a2_frontage_merge or cfg.city_a2_height_block != 8 or cfg.city_a2_low_target != Vector2(0.03, 0.04) \
			or cfg.city_a2_waterfront_lots != 2 or cfg.city_a2_river_reach != 3 or not cfg.city_a2_ramp_land or cfg.city_a2_apron_lots != 8: fails += 1
	if not d.city_a2_corridor_m.is_empty() or d.city_a2_hygiene_sweeps != 0 or d.city_a2_park_clear or d.city_a2_site_strict \
			or float(cfg.city_a2_corridor_m.get(&"highway", 0.0)) != 21.0 or cfg.city_a2_hygiene_sweeps != 64 or cfg.city_a2_connect_reach != 40 \
			or cfg.city_a2_site_street_reach != 12 or not cfg.city_a2_park_clear or not cfg.city_a2_site_strict \
			or d.city_a2_fill_depth != 0.0 or d.city_a2_cul_de_sac_max != 0 or cfg.city_a2_fill_depth != 2.0 or cfg.city_a2_cul_de_sac_max != 8: fails += 1
	return fails


## NA-12: CampaignState keeps its city seed through to_dict / from_dict as a u64 decimal string (CITY-A2 step 2: the
## grid generator's numbers are gone; the three the planner city keeps validate).
func _na12_city_gen() -> int:
	var fails := 0
	var cfg: CampaignConfigData = load("res://content/config/campaign_config.tres")
	if ",".join(cfg.validate()).contains("city_gen"): fails += 1
	var bad: CampaignConfigData = cfg.duplicate()
	bad.city_gen_aim_step_deg = 0.0
	var codes := ",".join(bad.validate())
	print("NA-12 bad city gen: ", codes.contains("city_gen_aim_step_deg"))
	if not codes.contains("city_gen_aim_step_deg"): fails += 1
	var c := CampaignState.new()
	c.city_seed = -2
	var back := CampaignState.from_dict(c.to_dict())
	print("NA-12 city_seed save (expect 18446744073709551614 -2): ", c.to_dict()["city_seed"], " ", back.city_seed)
	if c.to_dict()["city_seed"] != "18446744073709551614" or back.city_seed != -2: fails += 1
	return fails



func _na24_dressing_config() -> int:
	var fails := 0
	var cfg: DressingConfigData = load(DressingConfigData.CONFIG_PATH)
	var errs := cfg.validate() if cfg != null else PackedStringArray(["missing"])
	print("NA-24 shipped dressing config errors (expect 0): ", errs)
	if errs.size() != 0 or cfg == null: return fails + 1
	if DressingConfigData.new().validate().size() <= 5: fails += 1
	var bad: DressingConfigData = cfg.duplicate(true)
	bad.districts["halcyon"] = {"palette": "no_such_set"}
	if not ",".join(bad.validate()).contains("districts.halcyon"): fails += 1
	var no_acc: DressingConfigData = cfg.duplicate(true)
	(no_acc.palettes["solace_mint"] as Dictionary).erase("accent")
	if not ",".join(no_acc.validate()).contains("palettes.solace_mint.accent"): fails += 1
	return fails


## NA-23: StreetRouteConfigData (the street netrun view's tuning numbers): the shipped one validates, an empty one reports its
## gaps, a bad hover level is refused by name.
func _na23_street_route_config() -> int:
	var fails := 0
	var cfg: StreetRouteConfigData = load(StreetRouteConfigData.CONFIG_PATH)
	var errs := cfg.validate() if cfg != null else PackedStringArray(["missing"])
	print("NA-23 shipped street route config errors (expect 0): ", errs)
	if errs.size() != 0 or cfg == null: return fails + 1
	if StreetRouteConfigData.new().validate().size() <= 20: fails += 1
	var bad: StreetRouteConfigData = cfg.duplicate(true)
	bad.hover["cut_level"] = 2.0
	if not ",".join(bad.validate()).contains("hover.cut_level"): fails += 1
	return fails


## NA-22: CityShaderConfigData (the netrun city shaders' tuning numbers): the shipped one validates, an empty one reports
## its gaps, a bad loop is refused by name.
func _na22_city_shader_config() -> int:
	var fails := 0
	var cfg: CityShaderConfigData = load(CityShaderConfigData.CONFIG_PATH)
	var errs := cfg.validate() if cfg != null else PackedStringArray(["missing"])
	print("NA-22 shipped city shader config errors (expect 0): ", errs)
	if errs.size() != 0 or cfg == null: return fails + 1
	var empty := CityShaderConfigData.new()
	if empty.validate().size() <= 20: fails += 1
	var bad: CityShaderConfigData = cfg.duplicate(true)
	bad.streak["loop_s"] = 0.0
	if not ",".join(bad.validate()).contains("streak.loop_s"): fails += 1
	# A-022: the `aaa` block (the plates' street look) is required and each of its sections is named when missing.
	var no_post: CityShaderConfigData = cfg.duplicate(true)
	no_post.aaa.erase("post")
	if not ",".join(no_post.validate()).contains("aaa.post"): fails += 1
	return fails


## NA-21: NetrunArtConfigData (the netrun-art twins' tuning numbers): the shipped one validates, the timings are
## the frozen 0.9 s step and 1.0 s Z, an empty one reports its gaps, and a save keeps the rig.
func _na21_netrun_art_config() -> int:
	var fails := 0
	var cfg: NetrunArtConfigData = load(NetrunArtConfigData.CONFIG_PATH)
	var errs := cfg.validate() if cfg != null else PackedStringArray(["missing"])
	print("NA-21 shipped netrun art config errors (expect 0): ", errs)
	if errs.size() != 0 or cfg == null: return fails + 1
	print("NA-21 timings (expect 0.9 1.0): ", cfg.rig["t_step"], " ", cfg.rig["t_zoom"])
	if not is_equal_approx(float(cfg.rig["t_step"]), 0.9) or not is_equal_approx(float(cfg.rig["t_zoom"]), 1.0): fails += 1
	var empty := NetrunArtConfigData.new()
	var ee := empty.validate()
	print("NA-21 empty config errors (expect more than 10): ", ee.size())
	if ee.size() <= 10: fails += 1
	var t := NetrunArtConfigData.new()
	t.rig = {"t_step": 1.5}
	var err := ResourceSaver.save(t, "user://smoke_netrun_art.tres")
	var back: NetrunArtConfigData = load("user://smoke_netrun_art.tres")
	if err != OK or back == null or not is_equal_approx(float(back.rig["t_step"]), 1.5): fails += 1
	return fails


## Plan 2 N8 (×N status stacks): RC.Status.OUTPUT_DOWN = 5 (PARASITE stays 4 for v2 saves),
## EffectData.stacks (default 1) and cleanse_mode (default ALL) survive a save, the config's
## stack fields default 0.25 / 2 / 5 and ship so, and bad stack counts are refused.
func _n8_status_stacks() -> int:
	var fails := 0
	print("N8: OUTPUT_DOWN = ", RC.Status.OUTPUT_DOWN, " PARASITE = ", RC.Status.PARASITE, " CleanseMode = ", RC.CleanseMode.keys())
	if RC.Status.OUTPUT_DOWN != 5 or RC.Status.PARASITE != 4 or RC.CleanseMode.ONE_STACK != 1: fails += 1
	# N9: TIER_DOWN is appended, the RAM-cost numbers default 2 / 2 and ship so.
	if RC.Status.TIER_DOWN != 6 or CampaignConfigData.new().corrupted_ram_cost_multiplier != 2 or CampaignConfigData.new().corrupted_enemy_ram_divisor != 2: fails += 1
	var e := EffectData.new()
	e.type = RC.EffectType.APPLY_STATUS
	e.status = RC.Status.OUTPUT_DOWN
	print("N8: EffectData stacks default ", e.stacks, " cleanse_mode default ", e.cleanse_mode)
	if e.stacks != 1 or e.cleanse_mode != RC.CleanseMode.ALL: fails += 1
	e.stacks = 3
	e.cleanse_mode = RC.CleanseMode.ONE_STACK
	var err := ResourceSaver.save(e, "user://smoke_n8_effect.tres")
	var back: EffectData = load("user://smoke_n8_effect.tres")
	print("N8: effect save=", err, " stacks ", back.stacks if back != null else -1, " mode ", back.cleanse_mode if back != null else -1)
	if err != OK or back == null or back.stacks != 3 or back.cleanse_mode != RC.CleanseMode.ONE_STACK: fails += 1
	e.stacks = 0
	if not " ".join(e.validate()).contains("stack_amount_lt_1"): fails += 1
	e.stacks = 6
	if not " ".join(e.validate(5)).contains("stack_amount_gt_cap"): fails += 1
	var fresh := CampaignConfigData.new()
	var shipped: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("N8: config defaults ", [fresh.output_down_per_stack, fresh.parasite_output_down_stacks, fresh.status_stack_cap],
		" shipped ", [shipped.output_down_per_stack, shipped.parasite_output_down_stacks, shipped.status_stack_cap])
	if fresh.output_down_per_stack != 0.25 or fresh.parasite_output_down_stacks != 2 or fresh.status_stack_cap != 5: fails += 1
	if shipped.output_down_per_stack != 0.25 or shipped.parasite_output_down_stacks != 2 or shipped.status_stack_cap != 5: fails += 1
	return fails


## Plan 2 N14 (ruling Q39): the SANDBOX charge counts default 1 / 2, ship 1 / 2, and bad
## values are refused.
func _n14_sandbox_charges() -> int:
	var fails := 0
	var d := CampaignConfigData.new()
	var cfg: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("N14 sandbox charges default (expect 1 2): ", d.sandbox_charges, " ", d.sandbox_charges_perfect, " shipped ", cfg.sandbox_charges, " ", cfg.sandbox_charges_perfect)
	if d.sandbox_charges != 1 or d.sandbox_charges_perfect != 2 or cfg.sandbox_charges != 1 or cfg.sandbox_charges_perfect != 2: fails += 1
	d.sandbox_charges_perfect = 0
	if not ",".join(d.validate()).contains("sandbox_charges"): fails += 1
	return fails


## Plan 2 N11: pointers on any tick. WheelData / BossPhaseData refuse a tick outside 0-29 and
## two pointers on one tick by name; adjacent ticks are valid; the config carries the cap and
## the ICE extra-pointer offsets (legacy 15 / 10 / 20 / 5 / 25).
func _n11_pointer_ticks() -> int:
	var fails := 0
	var a := _slice(&"a", RC.SliceType.SHIM, 3)
	var adjacent := _wheel([a, a], PackedInt32Array([0, 1]))
	print("N11 adjacent pointers (expect []): ", adjacent.validate())
	if not adjacent.validate().is_empty(): fails += 1
	var dup := WheelData.pointer_errors(PackedInt32Array([7, 7, 30]))
	print("N11 duplicate + out of range: ", dup)
	if dup.size() != 2 or not dup[0].begins_with("pointer_ticks_duplicate") or not dup[1].begins_with("pointer_tick_out_of_range"): fails += 1
	var p := BossPhaseData.new(); p.pointer_behavior = RC.PointerBehavior.MULTIPLY; p.pointer_ticks = PackedInt32Array([3, 3])
	print("N11 phase duplicate: ", p.validate())
	if not "pointer_ticks_duplicate" in " ".join(p.validate()): fails += 1
	var cfg: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("N11 config cap: ", cfg.max_pointers)
	if cfg.max_pointers != 4: fails += 1
	return fails


## Plan 2 N12: WheelSlotData.size_ticks (AUTO default) and tick_quality, FirmwareData
## tick_quality_step, WheelData.slice_count up to 30, the config caps and the default reach.
func _n12_slot_sizes() -> int:
	var fails := 0
	var slot := WheelSlotData.new()
	print("N12 slot defaults (expect -1, []): ", slot.size_ticks, " ", slot.tick_quality)
	if slot.size_ticks != RC.SIZE_AUTO or not slot.tick_quality.is_empty(): fails += 1
	print("N12 firmware step default (expect 0): ", FirmwareData.new().tick_quality_step)
	if FirmwareData.new().tick_quality_step != 0: fails += 1
	var a := _slice(&"a", RC.SliceType.SHIM, 3)
	var legacy := _wheel([a, a, a, a, a, a])
	print("N12 legacy sizes (expect six 5s): ", legacy.slot_sizes(), " ", legacy.validate())
	if legacy.slot_sizes() != PackedInt32Array([5, 5, 5, 5, 5, 5]) or not legacy.validate().is_empty(): fails += 1
	var uneven := _wheel([a, a, a, a, a, a, a, a])
	var sizes := [5, 4, 3, 4, 4, 3, 4, 3]
	for i in 8:
		uneven.slots[i].size_ticks = sizes[i]
	print("N12 uneven 8-slot wheel (expect []): ", uneven.validate())
	if not uneven.validate().is_empty(): fails += 1
	uneven.slots[0].size_ticks = 6
	if not "size_sum" in " ".join(uneven.validate()): fails += 1
	var cfg: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("N12 config caps / min / reach: ", cfg.operative_slice_cap, " ", cfg.enemy_slice_cap, " ", cfg.slice_size_min, " ", cfg.tick_quality_good_reach)
	if cfg.operative_slice_cap != 6 or cfg.enemy_slice_cap != 30 or cfg.slice_size_min != 1 or cfg.tick_quality_good_reach != 1: fails += 1
	return fails


## Plan 2 N13: EffectData.undock (the Undock keyword) defaults false and survives a save; the
## shipped Undock card carries it; ON_SATELLITE_DESTROYED is appended after ON_RESOLVE.
func _n13_undock() -> int:
	var fails := 0
	var e := EffectData.new(); e.type = RC.EffectType.NUDGE
	print("N13 undock default (expect false): ", e.undock)
	if e.undock: fails += 1
	e.undock = true
	var err := ResourceSaver.save(e, "user://smoke_undock.tres")
	var back: EffectData = load("user://smoke_undock.tres")
	print("N13 undock save=", err, " back ", back.undock if back != null else null)
	if err != OK or back == null or not back.undock: fails += 1
	var card: CardData = load("res://content/cards/undock.tres")
	print("N13 Undock card keyword (expect true): ", card.effects[0].undock if card != null else null)
	if card == null or not card.effects[0].undock: fails += 1
	print("N13 ON_SATELLITE_DESTROYED (expect ON_RESOLVE + 1): ", RC.Trigger.ON_SATELLITE_DESTROYED)
	if RC.Trigger.ON_SATELLITE_DESTROYED != RC.Trigger.ON_RESOLVE + 1: fails += 1
	return fails


## Plan 2 N4: EnrageData defaults and save round trip; bad fields are refused by name; the
## config's per-class defaults (normal off); EnemyData.enrage on a normal is refused.
## Plan 2 N22 (ruling Q12): RC.NormalPool (EASY 0, HARD 1, appended); EnemyData.normal_pool
## defaults HARD and survives a save; EASY on an elite is refused by name; the config's
## easy_normal_fights ships 2; RunState.normal_fights_started round-trips and reads -1 when absent.
func _n22_normal_pool() -> int:
	var fails := 0
	print("N22 NormalPool (expect 0 1): ", RC.NormalPool.EASY, " ", RC.NormalPool.HARD)
	if RC.NormalPool.EASY != 0 or RC.NormalPool.HARD != 1: fails += 1
	var e := EnemyData.new(); e.id = &"smoke_pool"
	print("N22 normal_pool default (expect HARD=1): ", e.normal_pool)
	if e.normal_pool != RC.NormalPool.HARD: fails += 1
	e.normal_pool = RC.NormalPool.EASY
	var err := ResourceSaver.save(e, "user://smoke_pool.tres")
	var back: EnemyData = load("user://smoke_pool.tres")
	print("N22 normal_pool save=", err, " back ", back.normal_pool if back != null else -1)
	if err != OK or back == null or back.normal_pool != RC.NormalPool.EASY: fails += 1
	e.is_elite = true
	if not ",".join(e.validate(CampaignConfigData.new())).contains("pool_on_non_normal"): fails += 1
	var cfg: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("N22 easy_normal_fights (expect 2): ", cfg.easy_normal_fights)
	if cfg.easy_normal_fights != 2: fails += 1
	print("EW1 event_wheel_instant (expect true): ", cfg.event_wheel_instant, " default ", CampaignConfigData.new().event_wheel_instant)
	if not cfg.event_wheel_instant or not CampaignConfigData.new().event_wheel_instant: fails += 1
	var r := RunState.new(); r.normal_fights_started = 3
	var d := r.to_dict()
	var rb := RunState.from_dict(d)
	d.erase("normal_fights_started")
	print("N22 counter round trip (expect 3 -1): ", rb.normal_fights_started, " ", RunState.from_dict(d).normal_fights_started)
	if rb.normal_fights_started != 3 or RunState.from_dict(d).normal_fights_started != -1: fails += 1
	return fails


## Plan 2 N21 (rulings Q16, Q31): the config's per-class resistance ranges; a normal at 3 and
## a boss at 4 are refused by name (v2 port S10: the wheel's CombatantState round trip is gone).
func _n21_resistance() -> int:
	var fails := 0
	var cfg: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("N21 resistance ranges (expect [1, 3, 3, 5] [2, 4, 4, 6]): ", cfg.resistance_min_by_class, " ", cfg.resistance_max_by_class)
	if cfg.resistance_min_by_class != PackedInt32Array([1, 3, 3, 5]) or cfg.resistance_max_by_class != PackedInt32Array([2, 4, 4, 6]): fails += 1
	var n := EnemyData.new(); n.id = &"smoke_res"; n.wheel = WheelData.new(); n.wheel.passive_resistance = 3
	if not ",".join(n.validate(cfg)).contains("resistance_out_of_range"): fails += 1
	return fails

func _n4_enrage() -> int:
	var fails := 0
	var e := EnrageData.new()
	print("N4 enrage defaults (expect 10 5 25 0): ", e.start_turn, " ", e.every_n_turns, " ", e.damage_pct_step, " ", e.resistance_step)
	if e.start_turn != 10 or e.every_n_turns != 5 or e.damage_pct_step != 25 or e.resistance_step != 0: fails += 1
	e.resistance_step = 2
	var err := ResourceSaver.save(e, "user://smoke_enrage.tres")
	var back: EnrageData = load("user://smoke_enrage.tres")
	print("N4 enrage save=", err, " resistance_step ", back.resistance_step if back != null else -1)
	if err != OK or back == null or back.resistance_step != 2 or not back.validate().is_empty(): fails += 1
	e.start_turn = 0; e.every_n_turns = 0; e.damage_pct_step = -1; e.resistance_step = -1
	print("N4 bad enrage errors (expect 4): ", e.validate())
	if e.validate().size() != 4: fails += 1
	var cfg: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("N4 enrage start by class ", cfg.enrage_start_turn_by_class)
	if cfg.enrage_default(RC.EnemyClass.NORMAL) != null or cfg.enrage_default(RC.EnemyClass.BOSS) == null: fails += 1
	var n := EnemyData.new(); n.id = &"smoke_norm"; n.enrage = EnrageData.new()
	if not ",".join(n.validate(CampaignConfigData.new())).contains("normal_has_enrage"): fails += 1
	return fails

## Plan 2 N3: BossPhaseData.cleanse_on_enter defaults NONE and survives a save; an unknown
## scope and a threshold outside (0, 1) are refused; the config's per-class phase counts.
func _n3_phases() -> int:
	var fails := 0
	var p := BossPhaseData.new()
	print("N3 cleanse default (expect 0): ", p.cleanse_on_enter)
	if p.cleanse_on_enter != RC.CleanseScope.NONE: fails += 1
	p.hp_threshold_pct = 0.68
	if p.threshold_bp() != 6800 or BossPhaseData.floor_of(100, p.threshold_bp()) != 68: fails += 1
	p.cleanse_on_enter = RC.CleanseScope.BOTH
	var err := ResourceSaver.save(p, "user://smoke_phase.tres")
	var back: BossPhaseData = load("user://smoke_phase.tres")
	print("N3 phase save=", err, " cleanse ", back.cleanse_on_enter if back != null else -1)
	if err != OK or back == null or back.cleanse_on_enter != RC.CleanseScope.BOTH or not back.validate().is_empty(): fails += 1
	p.set("cleanse_on_enter", 9)
	p.hp_threshold_pct = 1.0
	print("N3 bad phase errors (expect 2): ", p.validate())
	if p.validate().size() != 2: fails += 1
	var cfg: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("N3 phase counts min ", cfg.phase_count_min_by_class, " max ", cfg.phase_count_max_by_class)
	if cfg.phase_count_min_by_class.size() != RC.EnemyClass.size() or cfg.phase_count_max_by_class.size() != RC.EnemyClass.size(): fails += 1
	return fails


## Plan 2 N1: EffectData / SliceData.amount_mode: FLAT by default; PERCENT out of 0..100 or on a
## type without a percent reading is refused; a save keeps PERCENT.
func _n1_amount_mode() -> int:
	var fails := 0
	var e := EffectData.new(); e.type = RC.EffectType.HEAL; e.amount = 5
	var s := SliceData.new(); s.id = &"smoke_pct"; s.slice_type = RC.SliceType.HOTFIX; s.base_output = 5
	print("N1 amount_mode defaults (expect 0 0): ", e.amount_mode, " ", s.amount_mode)
	if e.amount_mode != RC.AmountMode.FLAT or s.amount_mode != RC.AmountMode.FLAT: fails += 1
	e.amount_mode = RC.AmountMode.PERCENT; e.amount = 101
	s.amount_mode = RC.AmountMode.PERCENT; s.slice_type = RC.SliceType.SHIM
	print("N1 bad PERCENT effect / slice errors (expect 1 1): ", e.validate(), " ", s.validate())
	if e.validate().size() != 1 or s.validate().size() != 1: fails += 1
	s.slice_type = RC.SliceType.HOTFIX
	var err := ResourceSaver.save(s, "user://smoke_amount_mode.tres")
	var back: SliceData = load("user://smoke_amount_mode.tres")
	print("N1 slice save=", err, " mode ", back.amount_mode if back != null else -1)
	if err != OK or back == null or back.amount_mode != RC.AmountMode.PERCENT or back.validate().size() != 0: fails += 1
	return fails


## M14 FOLLOW-UP: CorporationData.letterhead_name: "" by default (no error: the letterhead letters
## the display name), saved and loaded, and when set in capitals, no longer than the display name.
func _m14_letterhead() -> int:
	var fails := 0
	var corp := CorporationData.new(); corp.id = &"smoke_corp"; corp.display_name = "Meridian Freight Systems"
	var e := corp.letterhead_errors(); print("M14 letterhead default '", corp.letterhead_name, "' errors (expect 0): ", e)
	if corp.letterhead_name != "" or e.size() != 0: fails += 1
	corp.letterhead_name = "MERIDIAN FREIGHT"
	var err := ResourceSaver.save(corp, "user://smoke_corp_letterhead.tres")
	var loaded: CorporationData = load("user://smoke_corp_letterhead.tres")
	print("M14 letterhead save=", err, " loaded='", loaded.letterhead_name, "' errors (expect 0): ", loaded.letterhead_errors())
	if err != OK or loaded.letterhead_name != "MERIDIAN FREIGHT" or loaded.letterhead_errors().size() != 0: fails += 1
	corp.letterhead_name = "Meridian Freight"
	e = corp.letterhead_errors(); print("M14 letterhead lower case (expect 1): ", e)
	if e.size() != 1: fails += 1
	corp.letterhead_name = "MERIDIAN FREIGHT SYSTEMS INTERNATIONAL"
	e = corp.letterhead_errors(); print("M14 letterhead longer than the name (expect 1): ", e)
	if e.size() != 1: fails += 1
	return fails


func _mk_effect(t, target, amount := 0, scope := RC.RingScope.OUTER, mult := 1.0) -> EffectData:
	var e := EffectData.new()
	e.type = t; e.target = target; e.amount = amount; e.ring_scope = scope; e.multiplier = mult
	return e

func _batch1() -> int:
	var fails := 0
	# Slices
	var atk := SliceData.new(); atk.id = &"attack"; atk.slice_type = RC.SliceType.SHIM; atk.base_output = 6
	var crit := SliceData.new(); crit.id = &"crit"; crit.slice_type = RC.SliceType.OVERFLOW; crit.base_output = 12
	var def := SliceData.new(); def.id = &"defend"; def.slice_type = RC.SliceType.DEFRAG; def.target_rule = RC.TargetRule.SELF; def.base_output = 5
	var null_slice := SliceData.new(); null_slice.id = &"null"; null_slice.slice_type = RC.SliceType.NULL
	# Mirror firmware
	var mirror := FirmwareData.new(); mirror.id = &"mirror"; mirror.neighbor_rule = RC.NeighborRule.MIRROR
	var leech := FirmwareData.new(); leech.id = &"leech"
	leech.allowed_slice_types = [RC.SliceType.SHIM]
	var t := TriggeredEffectData.new(); t.min_tier = RC.PrecisionTier.GOOD
	t.effects = [_mk_effect(RC.EffectType.GAIN_RAM, RC.EffectTarget.SELF, 1)]
	leech.triggered_effects = [t]
	# Breaker hub
	var hub := HubCoreData.new(); hub.id = &"breaker_core"
	var hook := TriggeredEffectData.new(); hook.trigger = RC.Trigger.ON_PERFECT
	hook.effects = [_mk_effect(RC.EffectType.RETRIGGER, RC.EffectTarget.SELF)]
	hub.perfect_hook = hook
	# Wheel
	var w := WheelData.new(); w.hub = hub
	var layout = [crit, atk, atk, atk, def, null_slice]
	var slots: Array[WheelSlotData] = []
	for s in layout:
		var sl := WheelSlotData.new(); sl.slice = s; slots.append(sl)
	slots[1].firmware = leech
	slots[4].firmware = leech   # should fail: leech only fits SHIM
	w.slots = slots
	var errs := w.validate()
	print("Breaker wheel errors (expect 1): ", errs)
	if errs.size() != 1: fails += 1
	# Satellite wheel with 3 slices
	var sat := WheelData.new(); sat.slice_count = 3
	var sslots: Array[WheelSlotData] = []
	for s in [atk, def, atk]:
		var sl := WheelSlotData.new(); sl.slice = s; sslots.append(sl)
	sat.slots = sslots
	print("Satellite errors (expect 0): ", sat.validate(), " ticks/slice=", sat.ticks_per_slice())
	if sat.validate().size() != 0: fails += 1
	# Boss with 3 pointers, bad 4-slice
	var bad := WheelData.new(); bad.slice_count = 4
	print("4-slice errors (expect >=1): ", bad.validate())
	# Clean Signal daemon
	var cs := DaemonData.new(); cs.id = &"clean_signal"
	var ct := TriggeredEffectData.new(); ct.trigger = RC.Trigger.ON_PERFECT; ct.consecutive_required = 3
	ct.effects = [_mk_effect(RC.EffectType.MODIFY_HEAT, RC.EffectTarget.CAMPAIGN, -2)]
	cs.triggered_effects = [ct]
	print("Clean Signal errors (expect 0): ", ct.validate())
	# Bad effects
	var spin_bad := _mk_effect(RC.EffectType.SPIN, RC.EffectTarget.TARGET_WHEEL, 4)
	print("Spin on outer ring (expect 1): ", spin_bad.validate())
	if spin_bad.validate().size() != 1: fails += 1
	# Card
	var nudge := CardData.new(); nudge.id = &"nudge"
	nudge.effects = [_mk_effect(RC.EffectType.NUDGE, RC.EffectTarget.TARGET_WHEEL, 1, RC.RingScope.INNER)]
	print("Card errors (expect 0): ", nudge.validate())
	# Site
	var site := SiteData.new(); site.id = &"t2_a"; site.objective = RC.SiteObjective.HEAT_REDUCTION; site.heat_change = 5
	print("Site errors (expect 1): ", site.validate())
	# Save round trip
	var err := ResourceSaver.save(w, "user://smoke_breaker_wheel.tres")
	var loaded: WheelData = load("user://smoke_breaker_wheel.tres")
	print("Save=", err, " reload slots=", loaded.slots.size(), " slot1 fw=", loaded.slots[1].firmware.id)
	# Instantiate every schema
	for c in [NetworkNodeData, DefenseAssetData, ThreatData, InfiltrationNodeData, AdjacencyBonusData, RingSegmentData, InnerRingData]:
		c.new()
	return fails


func _slice(id, t, out, rule := RC.TargetRule.POINTER) -> SliceData:
	var s := SliceData.new(); s.id = id; s.slice_type = t; s.base_output = out; s.target_rule = rule
	return s

func _wheel(slices: Array, ptrs := PackedInt32Array([0])) -> WheelData:
	var w := WheelData.new(); w.slice_count = slices.size(); w.pointer_ticks = ptrs
	var slots: Array[WheelSlotData] = []
	for s in slices:
		var sl := WheelSlotData.new(); sl.slice = s; slots.append(sl)
	w.slots = slots
	return w

func _site(id, tier, links: Array[StringName], obj := RC.SiteObjective.NONE, ex := RC.ExploitType.NONE) -> SiteData:
	var s := SiteData.new(); s.id = id; s.tier = tier; s.links = links; s.objective = obj; s.exploit_type = ex
	return s

func _batch2() -> int:
	var fails := 0
	var atk := _slice(&"atk", RC.SliceType.SHIM, 6)
	var def := _slice(&"def", RC.SliceType.DEFRAG, 5, RC.TargetRule.SELF)
	var null_slice := _slice(&"null", RC.SliceType.NULL, 0)
	var crit := _slice(&"crit", RC.SliceType.OVERFLOW, 12)

	# Class
	var hub := HubCoreData.new(); hub.id = &"breaker_core"
	var hook := TriggeredEffectData.new(); hook.trigger = RC.Trigger.ON_PERFECT
	var re := EffectData.new(); re.type = RC.EffectType.RETRIGGER; re.target = RC.EffectTarget.SELF
	hook.effects = [re]; hub.perfect_hook = hook
	var cls := ClassData.new(); cls.id = &"breaker"
	cls.starting_wheel = _wheel([crit, atk, atk, atk, def, null_slice]); cls.starting_wheel.hub = hub
	var card := CardData.new(); card.id = &"spin"; cls.starting_deck = [card]
	var r1 := RankRewardData.new(); r1.rank = 1
	var r1b := RankRewardData.new(); r1b.rank = 1
	cls.rank_rewards = [r1, r1b]
	var ce := cls.validate(); print("Class (expect 1 dup rank): ", ce)
	if ce.size() != 1: fails += 1

	# Boss with satellites + phases (cyclic EnemyData <-> SatelliteSpawnData)
	var sat := EnemyData.new(); sat.id = &"drone"; sat.wheel = _wheel([atk, def, atk])
	var sp := SatelliteSpawnData.new(); sp.satellite = sat
	var p1 := BossPhaseData.new(); p1.hp_threshold_pct = 0.66; p1.pointer_behavior = RC.PointerBehavior.MULTIPLY; p1.pointer_ticks = PackedInt32Array([0, 15])
	var p2 := BossPhaseData.new(); p2.hp_threshold_pct = 0.33; p2.pointer_behavior = RC.PointerBehavior.ORBIT; p2.orbit_ticks_per_turn = 2
	var boss := EnemyData.new(); boss.id = &"renewal_engine"; boss.is_boss = true
	boss.wheel = _wheel([atk, atk, def, def, crit, null_slice]); boss.wheel.passive_resistance = 5; boss.spawns = [sp]; boss.phases = [p1, p2]
	var be := boss.validate(); print("Boss (expect 0): ", be)
	if be.size() != 0: fails += 1
	boss.phases = [p2, p1]
	print("Boss wrong order (expect 1): ", boss.validate())

	# Grid: home, 3 chains, T3, boss. Also a bad T1 with two T2s.
	var sites: Array[SiteData] = [
		_site(&"home", 1, [&"a1", &"b1", &"c1"]),
		_site(&"a1", 1, [&"a2"]), _site(&"a2", 2, [&"t3"], RC.SiteObjective.EXPLOIT, RC.ExploitType.INTEL),
		_site(&"b1", 1, [&"b2"]), _site(&"b2", 2, [&"t3"], RC.SiteObjective.EXPLOIT, RC.ExploitType.BREACH),
		_site(&"c1", 1, [&"c2"]), _site(&"c2", 2, [&"t3"], RC.SiteObjective.EXPLOIT, RC.ExploitType.VIRUS),
		_site(&"t3", 3, [&"boss"]), _site(&"boss", 4, [], RC.SiteObjective.CENTRAL_SERVER),
	]
	var grid := CityGridData.new(); grid.sites = sites; grid.home_site_id = &"home"; grid.boss_site_id = &"boss"
	var ge := grid.validate(); print("Grid (expect 0): ", ge, " warnings: ", grid.size_warnings())
	if ge.size() != 0: fails += 1
	sites[1].links = [&"a2", &"b2"]
	print("Grid T1 double (expect 1): ", grid.validate())
	sites[1].links = [&"a2"]
	sites[7].links = []  # cut t3 -> boss
	print("Grid unreachable (expect 1): ", grid.validate())
	sites[7].links = [&"boss"]

	# Story + corp
	var beat := StoryBeatData.new(); beat.id = &"b"
	var paths: Array[StoryPathData] = []
	for i in 5:
		var p := StoryPathData.new(); p.id = StringName("p%d" % i); p.beats = [beat, beat, beat]; p.finale = beat
		paths.append(p)
	var corp := CorporationData.new(); corp.id = &"solace"; corp.city_grid = grid; corp.final_boss = boss; corp.story_paths = paths
	boss.phases = [p1, p2]
	var coe := corp.validate(); print("Corp (expect 0): ", coe)
	if coe.size() != 0: fails += 1

	# Config
	var cfg := CampaignConfigData.new()
	var h1 := HeatThresholdData.new(); h1.heat = 25; h1.kind = RC.ThresholdKind.MAJOR; h1.id = &"heat_25"
	var h2 := HeatThresholdData.new(); h2.heat = 10; h2.id = &"heat_10"
	cfg.heat_thresholds = [h1, h2]
	print("Config wrong order (expect 1): ", cfg.validate())
	# ANIM-R4 H5: a threshold's id keys its text for translation.
	var h3 := HeatThresholdData.new(); h3.heat = 50
	cfg.heat_thresholds = [h2, h1, h3]
	print("Config threshold without id (expect 1): ", cfg.validate())
	if cfg.validate().size() != 1: fails += 1

	# Home server
	var core := NetworkNodeData.new(); core.node_type = RC.NetworkNodeType.HOME_SERVER
	var hs := HomeServerVariantData.new(); hs.id = &"std"; hs.core = core; hs.internal_nodes = [NetworkNodeData.new()]
	hs.internal_links = [Vector2i(0, 1), Vector2i(0, 5)]
	print("Home server (expect 1 bad link): ", hs.validate())

	# Save/load the whole corp graph
	var err := ResourceSaver.save(corp, "user://smoke_solace.tres")
	var loaded: CorporationData = load("user://smoke_solace.tres")
	print("Save=", err, " boss phases=", loaded.final_boss.phases.size(), " sat=", loaded.final_boss.spawns[0].satellite.id, " sites=", loaded.city_grid.sites.size())
	for c in [ExploitData, TerminalEventData, EventChoiceData, RaidData, RaidWaveData, RuleModifierData, IceLevelData, ProfileUnlockData, HeatGatedEffectData]:
		c.new()
	return fails


## M0: CampaignConfigData carries the whole of GDD Section 11 (shop, costs, RAM ranges).
func _batch3() -> int:
	var fails := 0
	var cfg := CampaignConfigData.new()
	var ce := cfg.validate(); print("Config defaults (expect 0): ", ce)
	if ce.size() != 0: fails += 1
	cfg.card_price_range = Vector2i(75, 50)
	cfg.node_upgrade_costs = PackedInt32Array()
	ce = cfg.validate(); print("Config bad range + empty upgrades (expect 2): ", ce)
	if ce.size() != 2: fails += 1
	var err := ResourceSaver.save(cfg, "user://smoke_config.tres")
	var loaded: CampaignConfigData = load("user://smoke_config.tres")
	print("Save=", err, " reload card_price_range=", loaded.card_price_range)
	if loaded.card_price_range != Vector2i(75, 50): fails += 1
	return fails + _batch4()


## Vertical-slice fixes (2026-09-24): CardData.offered (Bug card), HubCoreData.drone
## (TROJAN template), RankRewardData.ring_segment_options, WheelState migrations.
func _batch4() -> int:
	var fails := 0
	var bug := CardData.new(); bug.id = &"bug"; bug.offered = false; bug.exhaust = true
	bug.effects = [_mk_effect(RC.EffectType.DRAIN_RAM, RC.EffectTarget.SELF, 1)]
	print("Bug card (expect 0 errors, offered=false): ", bug.validate(), " ", bug.offered)
	if bug.validate().size() != 0 or bug.offered: fails += 1
	var atk := _slice(&"atk", RC.SliceType.SHIM, 3)
	var def := _slice(&"def", RC.SliceType.DEFRAG, 3, RC.TargetRule.SELF)
	var drone := EnemyData.new(); drone.id = &"drone"; drone.hp = 5; drone.wheel = _wheel([atk, def])
	var hub := HubCoreData.new(); hub.id = &"botnet_core"; hub.max_drones = 3; hub.drone = drone
	var seg := RingSegmentData.new(); seg.id = &"seg_echo"
	var r3 := RankRewardData.new(); r3.rank = 3; r3.ring_segment_options = [seg]
	var err := ResourceSaver.save(hub, "user://smoke_hub.tres")
	var loaded: HubCoreData = load("user://smoke_hub.tres")
	print("Hub save=", err, " drone=", loaded.drone.id, " max=", loaded.max_drones, " rank3 options=", r3.ring_segment_options.size())
	if err != OK or loaded.drone == null or loaded.max_drones != 3: fails += 1
	return fails + _batch5()


## Vertical-slice fixes batch 2: NetrunBoostData, StoryBeatData.triggers_raid, GridState
## home-variant capacity and frozen links, CampaignState boosts/objectives/home variant.
func _batch5() -> int:
	var fails := 0
	var empty := NetrunBoostData.new(); empty.id = &"nothing"
	print("Empty boost (expect 1): ", empty.validate())
	if empty.validate().size() != 1: fails += 1
	var boost := NetrunBoostData.new(); boost.id = &"cache"; boost.cost = 10; boost.cycles = 40
	var cfg := CampaignConfigData.new(); cfg.netrun_boosts = [boost]
	print("Config with a 10-Schematic boost (expect 0): ", cfg.validate())
	if cfg.validate().size() != 0: fails += 1
	boost.cost = 99
	print("Config with a 99-Schematic boost (expect 1): ", cfg.validate())
	if cfg.validate().size() != 1: fails += 1
	var beat := StoryBeatData.new(); beat.id = &"b"; beat.triggers_raid = true
	var err := ResourceSaver.save(beat, "user://smoke_beat.tres")
	var loaded: StoryBeatData = load("user://smoke_beat.tres")
	print("Beat save=", err, " triggers_raid=", loaded.triggers_raid)
	if err != OK or not loaded.triggers_raid: fails += 1
	var g := GridState.new(); g.home_site_id = &"home"; g.home_asset_slots = 3; g.home_built_in = ["turret"]
	g.freeze_link(&"home", &"c1")
	var back := GridState.from_dict(g.to_dict())
	print("GridState round trip: slots=", back.home_asset_slots, " built_in=", back.home_built_in, " frozen=", back.is_link_frozen(&"c1", &"home"))
	if back.home_asset_slots != 3 or back.home_built_in != ["turret"] or not back.is_link_frozen(&"c1", &"home"): fails += 1
	var c := CampaignState.new(); c.pending_boosts = [&"cache"]; c.disabled_objectives = [&"scrub"]; c.home_variant_id = &"home_bunker"
	var cb := CampaignState.from_dict(c.to_dict())
	print("CampaignState round trip: ", cb.pending_boosts, cb.disabled_objectives, cb.home_variant_id)
	if cb.pending_boosts != [&"cache"] or cb.disabled_objectives != [&"scrub"] or cb.home_variant_id != &"home_bunker": fails += 1
	var cfg2 := CampaignConfigData.new()
	print("Config home repair / retaliation defaults: ", cfg2.home_repair_cost_per_point, " ", cfg2.retaliation_min_heat)
	if cfg2.home_repair_cost_per_point != 1.0 or cfg2.retaliation_min_heat != 50: fails += 1
	print("Config damage table default: ", cfg2.enemy_damage_by_tier)
	if cfg2.enemy_damage_by_tier != PackedFloat64Array([1.0, 1.3, 1.69, 2.2]): fails += 1
	# N2: tier tables, bands and the EnemyData HP table fields.
	print("Config N2 tables: ", cfg2.reference_dpt_by_tier, " ", cfg2.target_turns_per_phase, " ", cfg2.hp_band_normal)
	if cfg2.reference_dpt_by_tier != PackedInt32Array([9, 11, 14, 18]) or cfg2.target_turns_per_phase != 3.5: fails += 1
	if cfg2.hp_band(&"normal", 3) != Vector2i(44, 56) or cfg2.enemy_damage_factor(9) != 2.2: fails += 1
	var en := EnemyData.new()
	print("EnemyData N2 defaults: ", en.hp_by_tier, " ", en.hp_bands, " uses table: ", en.uses_hp_table())
	if not en.hp_by_tier.is_empty() or not en.hp_bands.is_empty() or en.uses_hp_table(): fails += 1
	return fails + _m6()


## M6 class roster: HubCoreData drones_persist / max_ram_bonus / free_resistance_nudges,
## Status.PARASITE, config parasite_output_down_stacks (N8, was parasite_multiplier) / station_deploy_asset, RunState.drones and
## WheelState.respin_skipped (freeze cooldown).
func _m6() -> int:
	var fails := 0
	var hub := HubCoreData.new(); hub.id = &"rig"; hub.drones_persist = true; hub.max_ram_bonus = 1; hub.free_resistance_nudges = 2
	var err := ResourceSaver.save(hub, "user://smoke_hub_m6.tres")
	var loaded: HubCoreData = load("user://smoke_hub_m6.tres")
	print("M6 hub save=", err, " persist=", loaded.drones_persist, " ram=", loaded.max_ram_bonus, " nudges=", loaded.free_resistance_nudges)
	if err != OK or not loaded.drones_persist or loaded.max_ram_bonus != 1 or loaded.free_resistance_nudges != 2: fails += 1
	print("Status.PARASITE = ", RC.Status.PARASITE)
	if RC.Status.PARASITE != 4: fails += 1
	var cfg := CampaignConfigData.new()
	print("Config parasite OUTPUT_DOWN stacks default (N8): ", cfg.parasite_output_down_stacks, " station asset: ", cfg.station_deploy_asset)
	if cfg.parasite_output_down_stacks != 2 or cfg.station_deploy_asset != null: fails += 1
	var r := RunState.new(); r.drones = [{"source_id": "botnet_drone", "hp": 4, "dock_slot": 1}]
	var rb := RunState.from_dict(r.to_dict())
	print("RunState drones round trip: ", rb.drones)
	if rb.drones.size() != 1 or int(rb.drones[0]["hp"]) != 4: fails += 1
	return fails + _m8()


## M8 corporations: RaidData.corporation_id / replaces (a corporation's raid standing in
## for a shared Heat-threshold raid).
func _m8() -> int:
	var fails := 0
	var raid := RaidData.new(); raid.id = &"raid_x"; raid.corporation_id = &"meridian"; raid.replaces = &"raid_heat_25"
	var err := ResourceSaver.save(raid, "user://smoke_raid_m8.tres")
	var loaded: RaidData = load("user://smoke_raid_m8.tres")
	print("M8 raid save=", err, " corp=", loaded.corporation_id, " replaces=", loaded.replaces)
	if err != OK or loaded.corporation_id != &"meridian" or loaded.replaces != &"raid_heat_25": fails += 1
	var plain := RaidData.new()
	print("Raid defaults: corp='", plain.corporation_id, "' replaces='", plain.replaces, "'")
	if plain.corporation_id != &"" or plain.replaces != &"": fails += 1
	return fails + _m11()


## M11 REBEL_CELL: CampaignState.generated (usage snapshot) and ProfileState usage stats.
func _m11() -> int:
	var fails := 0
	var c := CampaignState.new(); c.generated = {"classes": ["ghost"], "daemons": [], "nodes": ["relay"], "assets": ["turret"]}
	var back := CampaignState.from_dict(c.to_dict())
	print("CampaignState.generated round trip: ", back.generated)
	if back.generated.get("classes", []) != ["ghost"]: fails += 1
	var p := ProfileState.new(); p.record_usage("class", &"rigger", 3)
	var pb := ProfileState.from_dict(p.to_dict())
	print("Profile usage round trip: ", pb.top_used("class", 1))
	if pb.top_used("class", 1) != [&"rigger"]: fails += 1
	return fails + _m12()


## M12: config assist_free_nudges / assist_hp_multiplier, CampaignState.assist.
func _m12() -> int:
	var fails := 0
	var cfg := CampaignConfigData.new()
	print("Config assist defaults: ", cfg.assist_free_nudges, " ", cfg.assist_hp_multiplier)
	if cfg.assist_free_nudges != 1 or cfg.assist_hp_multiplier != 1.25: fails += 1
	var c := CampaignState.new(); c.enable_assist(1, 1.25)
	var back := CampaignState.from_dict(c.to_dict())
	print("CampaignState.assist round trip: ", back.assist)
	if not back.is_assisted(): fails += 1
	return fails + _h2()


## Horizontal pass 2: config mirror_* / final_final_ice / major_heat_levels(),
## CampaignState.start_class_id.
func _h2() -> int:
	var fails := 0
	var cfg := CampaignConfigData.new()
	print("Config mirror defaults: ", cfg.mirror_output_factor, " ", cfg.mirror_threat_integrity, " ", cfg.mirror_threat_damage_bonus, " final ", cfg.final_final_ice)
	if cfg.mirror_output_factor != 1.5 or cfg.mirror_threat_integrity != 1.5 or cfg.mirror_threat_damage_bonus != 2 or cfg.final_final_ice != 20: fails += 1
	var loaded: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("Major Heat levels: ", loaded.major_heat_levels())
	if loaded.major_heat_levels().is_empty(): fails += 1
	print("Mirror extras: ", cfg.mirror_resistance, " ", cfg.mirror_trojan_base, " ", cfg.mirror_threat_min_integrity, " ", cfg.mirror_threat_min_damage, " ", cfg.mirror_decoy_speed)
	if cfg.mirror_resistance != 1 or cfg.mirror_trojan_base != 6 or cfg.mirror_threat_min_integrity != 10 or cfg.mirror_threat_min_damage != 4 or cfg.mirror_decoy_speed != 2: fails += 1
	var c := CampaignState.new(); c.start_class_id = &"rigger"
	if CampaignState.from_dict(c.to_dict()).start_class_id != &"rigger": fails += 1
	return fails + _h11()


## Horizontal pass 11: config ICE caps, Mainframe stock, emergency rookie, max_ice_level().
func _h11() -> int:
	var fails := 0
	var cfg := CampaignConfigData.new()
	print("H11 config: ICE ", cfg.ice_base_cap, " +", cfg.ice_unlock_step, " shop ", cfg.shop_card_stock, "/", cfg.shop_firmware_stock, "/", cfg.shop_daemon_stock, " rookie ", cfg.emergency_rookie_cost)
	if cfg.ice_base_cap != 3 or cfg.ice_unlock_step != 3 or cfg.shop_card_stock != 3 or cfg.shop_firmware_stock != 2 or cfg.shop_daemon_stock != 1 or cfg.emergency_rookie_cost != 0: fails += 1
	var loaded: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("Top ICE level: ", loaded.max_ice_level())
	if loaded.max_ice_level() != 20: fails += 1
	return fails + _h12()


## Horizontal pass 12: DaemonData.amount, config raid pacing and drift stages,
## RunState.racks_captured / patrol.
func _h12() -> int:
	var fails := 0
	var d := DaemonData.new()
	var cfg := CampaignConfigData.new()
	print("H12: daemon amount ", d.amount, " raid ", cfg.raid_wave_interval, "/", cfg.raid_heat_scaling_step, " drift ", cfg.dispatch_drift_mid, "/", cfg.dispatch_drift_late)
	if d.amount != 0 or cfg.raid_wave_interval != 5 or cfg.raid_heat_scaling_step != 10 or cfg.dispatch_drift_mid != 3 or cfg.dispatch_drift_late != 6: fails += 1
	var cold: DaemonData = load("res://content/daemons/cold_exit.tres")
	if cold.amount != 3: fails += 1
	var r := RunState.new()
	r.racks_captured = 2
	r.patrol = true
	var back := RunState.from_dict(r.to_dict())
	if back.racks_captured != 2 or not back.patrol: fails += 1
	return fails + _h14()


## Horizontal pass 14: HeatGatedEffectData.offensive_slices_only, achievement thresholds.
func _h14() -> int:
	var fails := 0
	var hg := HeatGatedEffectData.new()
	var cfg := CampaignConfigData.new()
	print("H14: offensive_slices_only ", hg.offensive_slices_only, " achievements ", cfg.achievement_racks, "/", cfg.achievement_raids, "/", cfg.achievement_perfects)
	if hg.offensive_slices_only or cfg.achievement_racks != 10 or cfg.achievement_raids != 20 or cfg.achievement_perfects != 500: fails += 1
	var officer: EnemyData = load("res://content/enemies/compliance_officer.tres")
	if not officer.heat_effects[0].offensive_slices_only: fails += 1
	print("H15: achievement ICE ", cfg.achievement_ice_low, "/", cfg.achievement_ice_high)
	if cfg.achievement_ice_low != 5 or cfg.achievement_ice_high != 10: fails += 1
	return fails + _anim1()


## Animation pass ANIM-1: UiMotionData / UiMotionEntryData (the UI motion table) round-trip, and
## content/config/ui_motion.tres carries every required id.
func _anim1() -> int:
	var fails := 0
	var e := UiMotionEntryData.new()
	print("ANIM-1: entry defaults ", e.duration, "/", e.delay, "/", e.ease, "/", e.trans, "/", e.amplitude, "/", e.enabled, " errors ", e.validate())
	if e.validate().size() != 1 or not e.enabled: fails += 1  # no id
	e.id = &"smoke_pop"
	e.duration = 0.3
	e.ease = Tween.EASE_IN_OUT
	e.trans = Tween.TRANS_BACK
	e.amplitude = 1.2
	var table := UiMotionData.new()
	table.entries = [e]
	if table.validate().size() != 0 or e.validate().size() != 0: fails += 1
	var err := ResourceSaver.save(table, "user://smoke_motion.tres")
	var back: UiMotionData = load("user://smoke_motion.tres")
	var be := back.find(&"smoke_pop")
	print("Save=", err, " reload ", be.duration if be != null else -1.0, " ease ", be.ease if be != null else -1, " trans ", be.trans if be != null else -1)
	if be == null or be.ease != Tween.EASE_IN_OUT or be.trans != Tween.TRANS_BACK or not is_equal_approx(be.amplitude, 1.2): fails += 1
	table.entries = [e, e]
	if table.validate().size() != 1: fails += 1  # repeated id
	# ANIM-R5: a tuning of another entry (UiMotionData.ALWAYS_ON) is refused switched off.
	var tuning := UiMotionEntryData.new()
	tuning.id = UiMotionData.ALWAYS_ON[0]
	tuning.enabled = false
	table.entries = [tuning]
	print("ANIM-R5: ", tuning.id, " off -> ", table.validate())
	if table.validate().size() != 1: fails += 1
	var shipped: UiMotionData = load("res://content/config/ui_motion.tres")
	var missing := 0
	for id in UiMotionData.REQUIRED_IDS:
		if shipped == null or shipped.find(id) == null:
			missing += 1
	print("ANIM-1: ui_motion.tres entries ", shipped.entries.size() if shipped != null else -1, " missing ", missing)
	if shipped == null or missing != 0 or shipped.validate().size() != 0: fails += 1
	# FOCUS1 (A-219.2, no UI focus): the focus scale is gone from the table and from the required ids.
	var focus_scale_left: bool = UiMotionData.REQUIRED_IDS.has(&"focus_scale") or (shipped != null and shipped.find(&"focus_scale") != null)
	print("FOCUS1: focus_scale still in the motion table ", focus_scale_left)
	if focus_scale_left: fails += 1
	fails += _art0_tier(shipped)
	return fails + _art0()


## ART-0 E (ported from art-pass W6): every motion entry carries a VFX tier (T0..T4, default
## T1) that round-trips; an out-of-range tier is an error; every shipped entry names a valid one.
func _art0_tier(shipped: UiMotionData) -> int:
	var fails := 0
	var te := UiMotionEntryData.new()
	te.id = &"smoke_tier"
	var tier_default := te.tier
	te.tier = UiMotionEntryData.Tier.T3_MOMENT
	var tier_table := UiMotionData.new()
	tier_table.entries = [te]
	var tier_err := ResourceSaver.save(tier_table, "user://smoke_motion_tier.tres")
	var tier_back: UiMotionData = load("user://smoke_motion_tier.tres")
	var tb := tier_back.find(&"smoke_tier") if tier_back != null else null
	print("ART-0 E: tier default ", tier_default, " save=", tier_err, " reload ", tb.tier if tb != null else -1)
	if tier_default != UiMotionEntryData.Tier.T1_FEEDBACK or tb == null or tb.tier != UiMotionEntryData.Tier.T3_MOMENT: fails += 1
	te.set("tier", 7)
	if te.validate().size() != 1: fails += 1  # tier out of range
	# ART-0 audit E2: an entry's kind (ONE_SHOT default, HOLD, LOOP) round-trips; out of range is an error.
	var ke := UiMotionEntryData.new()
	ke.id = &"smoke_kind"
	var kind_default := ke.kind
	ke.kind = UiMotionEntryData.Kind.HOLD
	var kind_table := UiMotionData.new()
	kind_table.entries = [ke]
	var kind_err := ResourceSaver.save(kind_table, "user://smoke_motion_kind.tres")
	var kind_back: UiMotionData = load("user://smoke_motion_kind.tres")
	var kb := kind_back.find(&"smoke_kind") if kind_back != null else null
	print("ART-0 audit E2: kind default ", kind_default, " save=", kind_err, " reload ", kb.kind if kb != null else -1, " kinds ", UiMotionEntryData.Kind.keys())
	if kind_default != UiMotionEntryData.Kind.ONE_SHOT or kb == null or kb.kind != UiMotionEntryData.Kind.HOLD: fails += 1
	ke.set("kind", 5)
	if ke.validate().size() != 1: fails += 1  # kind out of range
	var bad_tier := 0
	if shipped != null:
		for se in shipped.entries:
			if se == null or se.validate().size() != 0:
				bad_tier += 1
	print("ART-0 E: ui_motion.tres entries with a bad tier ", bad_tier)
	if bad_tier != 0: fails += 1
	return fails


## ART-0 names pass (ruling 6.5): the shop node is the Mainframe, in the config field
## (CampaignConfigData.map_mainframe_layers) and the node-type enum; the old field is gone.
func _art0() -> int:
	var fails := 0
	var cfg := CampaignConfigData.new()
	var shipped: CampaignConfigData = load("res://content/config/campaign_config.tres")
	var names := {}
	for p in cfg.get_property_list():
		names[String(p["name"])] = true
	print("ART-0: map_mainframe_layers ", cfg.map_mainframe_layers, " shipped ", shipped.map_mainframe_layers if shipped != null else Vector2i(-1, -1),
		" MAINFRAME ", RC.InfilNodeType.MAINFRAME)
	if not names.has("map_mainframe_layers") or names.has("map_" + "mo" + "dem_layers"): fails += 1
	if shipped == null or shipped.map_mainframe_layers != Vector2i(3, 5): fails += 1
	if RC.InfilNodeType.keys().has("MO" + "DEM"): fails += 1
	# ART-0 D8: the precision tier is WEAK (was Partial); its multiplier follows.
	print("ART-0 D8: tiers ", RC.PrecisionTier.keys())
	if names.has("weak_multiplier") or names.has("par" + "tial_multiplier") or RC.PrecisionTier.keys() != ["WEAK", "GOOD", "PERFECT"]: fails += 1
	# ART-0 S0: the save locations (CampaignConfigData). v2 port S10: the wheel's replay keys are removed.
	print("ART-0 S0: saves ", cfg.save_dir_source, " / ", cfg.save_dir_export)
	if cfg.save_dir_source != "res://saves" or cfg.save_dir_export != "user://saves": fails += 1
	if shipped == null or shipped.save_dir_source != cfg.save_dir_source or shipped.save_dir_export != cfg.save_dir_export: fails += 1
	if names.has("replay_subdir") or names.has("write_replays") or names.has("max_replays"): fails += 1
	# ART-0 B3: the slice programs SANDBOX / TROJAN / NULL; the config fields follow the words.
	print("ART-0 B3: null_slice_overwrite_price ", cfg.null_slice_overwrite_price, " shipped ", shipped.null_slice_overwrite_price if shipped != null else -1,
		" mirror_trojan_base ", cfg.mirror_trojan_base, " slices ", RC.SliceType.keys())
	if not names.has("null_slice_overwrite_price") or names.has("mi" + "ss_slice_overwrite_price") or cfg.null_slice_overwrite_price != 150: fails += 1
	if not names.has("mirror_trojan_base") or names.has("mirror_" + "deploy_base") or cfg.mirror_trojan_base != 6: fails += 1
	if shipped == null or shipped.null_slice_overwrite_price != 150: fails += 1
	if RC.SliceType.keys() != ["SHIM", "OVERFLOW", "DEFRAG", "DETOUR", "SANDBOX", "TROJAN", "HOTFIX", "INFECT", "NULL"]: fails += 1
	# ART-0 B3: five Heat bands on the existing thresholds (MAJOR 25 / 50 / 75 and PURGE 100).
	print("ART-0 B3: heat_band_levels ", shipped.heat_band_levels() if shipped != null else [])
	if shipped == null or shipped.heat_band_levels() != ([25, 50, 75, 100] as Array[int]): fails += 1
	return fails + _art2c()


## ART-2 2C: CampaignConfigData's Combat FX group (shard severity, the Heat city's counts).
func _art2c() -> int:
	var fails := 0
	var cfg := CampaignConfigData.new()
	var shipped: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("ART-2 2C: shards ", cfg.fx_shard_base, " +", cfg.fx_shard_per_dmg, " max ", cfg.fx_shard_max, " glyph ", cfg.fx_glyph_px_base, " +", cfg.fx_glyph_px_per_dmg,
		" max ", cfg.fx_glyph_px_max, " heat city ", cfg.heat_city_side_beacons, cfg.heat_city_police_lights)
	if cfg.fx_shard_count(7) != 18 or cfg.fx_shard_count(0, true) != 40 or not is_equal_approx(cfg.fx_glyph_px(100), 38.0): fails += 1
	if cfg.heat_city_police_lights.size() != 5 or cfg.heat_city_police_lights[3] != 13 or cfg.heat_city_side_beacons[1] != 3: fails += 1
	if shipped == null or not shipped.validate().is_empty(): fails += 1
	var bad := CampaignConfigData.new()
	bad.heat_city_side_beacons = PackedInt32Array([1, 2])
	if bad.validate().is_empty(): fails += 1
	# ART-0 audit B1: the Heat glitch's per-band table (period, burst, tears, blocks).
	print("ART-0 audit B1: heat_glitch period ", cfg.heat_glitch_period, " burst ", cfg.heat_glitch_burst, " tears ", cfg.heat_glitch_tears, " blocks ", cfg.heat_glitch_blocks)
	if cfg.heat_glitch_period.size() != 5 or cfg.heat_glitch_burst.size() != 5 or cfg.heat_glitch_tears[3] != 18 or cfg.heat_glitch_blocks[2] != 48: fails += 1
	if shipped == null or shipped.heat_glitch_period.size() != 5: fails += 1
	var bad_glitch := CampaignConfigData.new()
	bad_glitch.heat_glitch_burst = PackedFloat32Array([0.08, 0.16, 0.26, 2.0, 0.32])
	if bad_glitch.validate().is_empty(): fails += 1
	return fails


## ART-1 1C: GlyphTableData (the glyph atlas and its id -> glyph table): an empty table reports
## its missing atlas and stand-in; the shipped one validates; a save keeps the ids and geometry.
func _art1_glyphs() -> int:
	var fails := 0
	var empty := GlyphTableData.new()
	var ee := empty.validate()
	print("ART-1 1C: empty glyph table errors (expect 2: no atlas, no stand-in): ", ee)
	if ee.size() != 2: fails += 1
	var shipped := GlyphTableData.shipped()
	var se := shipped.validate() if shipped != null else PackedStringArray(["missing"])
	print("ART-1 1C: shipped glyph table errors (expect 0): ", se, " glyphs ", shipped.glyph_names.size() if shipped != null else -1,
		" ids ", shipped.ids.size() if shipped != null else -1)
	if se.size() != 0: fails += 1
	if shipped == null or shipped.glyph_for(GlyphTableData.key_for_slice_type(RC.SliceType.SHIM)) != &"slice_shim": fails += 1
	var t := GlyphTableData.new()
	t.glyph_names = PackedStringArray(["slice_shim", "pending"])
	t.ids = {&"type_shim": &"slice_shim", &"effect_custom": &"pending"}
	t.box_px = 90
	var err := ResourceSaver.save(t, "user://smoke_glyph_table.tres")
	var back: GlyphTableData = load("user://smoke_glyph_table.tres")
	print("ART-1 1C: glyph table save=", err, " ids ", back.ids if back != null else {}, " box ", back.box_px if back != null else -1)
	if err != OK or back == null or back.glyph_for(&"type_shim") != &"slice_shim" or not back.is_pending(&"effect_custom") or back.box_px != 90: fails += 1
	if back == null or back.cell_region(&"pending") != Rect2(128, 0, 128, 128): fails += 1
	return fails


## ART-5 5c: CityMotionConfigData (the city's motion layers' counts, sizes and colours): the
## shipped one validates; a short palette, a short band array and an inverted LOD are each
## refused; a save keeps its values.
func _art5_city_motion() -> int:
	var fails := 0
	var shipped := CityMotionConfigData.shipped()
	var se := shipped.validate() if shipped != null else PackedStringArray(["missing"])
	print("ART-5 5c: shipped city motion config errors (expect 0): ", se)
	if se.size() != 0: fails += 1
	var bad := CityMotionConfigData.new()
	bad.lane_colors = [Color.RED]
	bad.band_drones = [0, 1]
	bad.car_close_below = 500.0
	var be := bad.validate()
	print("ART-5 5c: bad city motion config errors (expect 3): ", be)
	if be.size() != 3: fails += 1
	var t := CityMotionConfigData.new()
	t.car_gap = 21.0
	t.band_police = [0, 1, 2, 3]
	var err := ResourceSaver.save(t, "user://smoke_city_motion.tres")
	var back: CityMotionConfigData = load("user://smoke_city_motion.tres")
	print("ART-5 5c: city motion config save=", err, " gap ", back.car_gap if back != null else -1.0)
	if err != OK or back == null or back.car_gap != 21.0 or back.band_police != [0, 1, 2, 3] or back.validate().size() != 0: fails += 1
	# ART-5 5e: reduce_motion_street_rate (bible 5.4: 40 %) validated in [0, 1] and saved.
	var rm := CityMotionConfigData.new()
	rm.reduce_motion_street_rate = 1.5
	var rme := rm.validate()
	print("ART-5 5e: reduce_motion_street_rate 1.5 errors (expect 1): ", rme, " shipped ", shipped.reduce_motion_street_rate if shipped != null else -1.0)
	if rme.size() != 1 or shipped == null or not is_equal_approx(shipped.reduce_motion_street_rate, 0.4): fails += 1
	rm.reduce_motion_street_rate = 0.25
	var rerr := ResourceSaver.save(rm, "user://smoke_city_motion_rm.tres")
	var rback: CityMotionConfigData = load("user://smoke_city_motion_rm.tres")
	if rerr != OK or rback == null or not is_equal_approx(rback.reduce_motion_street_rate, 0.25): fails += 1
	# ART-5 5e: day_bloom / day_glow_threshold (the day look's post bloom) validated and saved.
	var db := CityMotionConfigData.new()
	db.day_glow_threshold = 1.5
	var dbe := db.validate()
	print("ART-5 5e: day_glow_threshold 1.5 errors (expect 1): ", dbe)
	if dbe.size() != 1: fails += 1
	db.day_glow_threshold = 0.8
	db.day_bloom = 0.3
	var derr := ResourceSaver.save(db, "user://smoke_city_motion_day.tres")
	var dback: CityMotionConfigData = load("user://smoke_city_motion_day.tres")
	if derr != OK or dback == null or not is_equal_approx(dback.day_bloom, 0.3) or not is_equal_approx(dback.day_glow_threshold, 0.8): fails += 1
	return fails


## PROCGEN S9.1: CorpIdentityData: the shipped Solace table validates, an empty one reports its gaps.
func _s9_corp_identity() -> int:
	var fails := 0
	var d := load("res://content/city/corp_identity/solace.tres") as CorpIdentityData
	if d == null or d.validate().size() != 0 or d.id != CorpIdentityData.id_for(&"solace"): fails += 1
	var ee := CorpIdentityData.new().validate()
	print("S9.1: empty corp identity errors: ", ee)
	if ee.size() != 5: fails += 1
	return fails


## ART-8 8p: HqCompoundLayoutData (the HQ-run node -> compound position table): an empty one
## reports its three gaps; every shipped one validates with one row per layer before the
## final one; a save keeps the slots, the Central Server and the entry.
func _art8_hq_compound() -> int:
	var fails := 0
	var empty := HqCompoundLayoutData.new()
	var ee := empty.validate()
	print("ART-8 8p: empty HQ compound layout errors (expect 3: corporation, asset_dir, slots): ", ee)
	if ee.size() != 3: fails += 1
	var cfg: CampaignConfigData = load("res://content/config/campaign_config.tres")
	for corp in [&"meridian", &"solace", &"halcyon", &"orbital", &"rebel_cell"]:
		var l := load("res://content/city/hq_compounds/%s.tres" % corp) as HqCompoundLayoutData
		var le := l.validate() if l != null else PackedStringArray(["missing"])
		print("ART-8 8p: %s layout errors %s rows %d slots %d" % [corp, le, l.layer_rows() if l != null else -1, l.slots_per_layer if l != null else -1])
		if le.size() != 0 or l.id != HqCompoundLayoutData.id_for(corp): fails += 1
		if l == null or l.layer_rows() != cfg.map_layers - 1 or l.slots_per_layer != cfg.map_nodes_max: fails += 1
	var t := HqCompoundLayoutData.new()
	t.corporation_id = &"smoke"
	t.id = HqCompoundLayoutData.id_for(&"smoke")
	t.asset_dir = "res://assets/city/hq_compounds/smoke"
	t.slots_per_layer = 2
	t.layer_slots = PackedVector3Array([Vector3(1, 2, 3), Vector3(4, 5, 6), Vector3(7, 8, 9), Vector3(10, 11, 12)])
	t.central_server = Vector3(0, 30, 0)
	t.entry = Vector3(40, 0, 0)
	var err := ResourceSaver.save(t, "user://smoke_hq_compound.tres")
	var back: HqCompoundLayoutData = load("user://smoke_hq_compound.tres")
	print("ART-8 8p: layout save=", err, " rows ", back.layer_rows() if back != null else -1, " L2S1 ", back.slot_position(2, 1) if back != null else Vector3.ZERO)
	if err != OK or back == null or back.validate().size() != 0 or back.layer_rows() != 2 or back.slot_position(2, 1) != Vector3(10, 11, 12): fails += 1
	if back == null or back.central_server != Vector3(0, 30, 0) or back.entry != Vector3(40, 0, 0): fails += 1
	return fails


## P2-P4 step 1: StreetR2ConfigData (the street look rules' numbers): the shipped one validates, the plate's constants are intact
## (art seed 1, 4 kits, the kinds in weight order), an empty one reports its gaps, a missing kit row and a save round trip are caught.
func _p2_street_r2_config() -> int:
	var fails := 0
	var cfg: StreetR2ConfigData = load(StreetR2ConfigData.CONFIG_PATH)
	var errs := cfg.validate() if cfg != null else PackedStringArray(["missing"])
	print("P2 shipped street r2 config errors (expect 0): ", errs)
	if errs.size() != 0 or cfg == null: return fails + 1
	print("P2 plate constants (expect 1, 4, [ac, pipe, awning, small_sign, lit_room]): ", cfg.seeds["s1"], " ", (cfg.materials_mix["kits"] as Array).size(), " ", cfg.props_facade["kinds"].keys())
	if int(cfg.seeds["s1"]) != 1 or (cfg.materials_mix["kits"] as Array).size() != 4: fails += 1
	if (cfg.props_facade["kinds"] as Dictionary).keys() != ["ac", "pipe", "awning", "small_sign", "lit_room"]: fails += 1
	if StreetR2ConfigData.new().validate().size() <= 20: fails += 1
	var bad: StreetR2ConfigData = cfg.duplicate(true)
	(bad.kits["kit_w"] as Dictionary).erase("lit_atrium")
	if not ",".join(bad.validate()).contains("kits.kit_w.lit_atrium"): fails += 1
	var t := StreetR2ConfigData.new()
	t.subs = ["A", "B"]
	var err := ResourceSaver.save(t, "user://smoke_street_r2.tres")
	var back: StreetR2ConfigData = load("user://smoke_street_r2.tres")
	if err != OK or back == null or back.subs != ["A", "B"]: fails += 1
	return fails


## P2 step 2: the street r2 renderer config ships every key its builder reads, and validation catches a missing material.
func _p2_street_r2_render_config() -> int:
	var fails := 0
	var cfg: StreetR2RenderConfigData = load(StreetR2RenderConfigData.CONFIG_PATH)
	var errs := cfg.validate() if cfg != null else PackedStringArray(["missing"])
	print("P2 street r2 render config errors (expect 0): ", errs)
	if errs.size() != 0: return fails + 1
	var bad: StreetR2RenderConfigData = cfg.duplicate(true)
	(bad.materials as Dictionary).erase("neon")
	if not ",".join(bad.validate()).contains("materials.neon"): fails += 1
	var no_car: StreetR2RenderConfigData = cfg.duplicate(true)
	(no_car.lamps as Dictionary).erase("car_tail_emit")
	if not ",".join(no_car.validate()).contains("car_tail_emit"): fails += 1
	return fails


## Plan 2 EV-01: the event schema extension (rule 8). Every new field has its default (an old event
## loads unchanged), the authored wheels fill 30 ticks, a bad wheel / mod / fight / edit is reported,
## and a save round trip keeps an event wheel, a map edit and a fight.
func _ev01_event_schema() -> int:
	var fails := 0
	var old := EventChoiceData.new()
	old.label = "x"
	if old.starts_combat != null or old.next_combat_overrides != null or old.next_raid_overrides != null or old.event_wheel != null \
			or not old.map_edits.is_empty() or old.common_firmware or not old.validate().is_empty():
		fails += 1
	var ev := TerminalEventData.new()
	if ev.venue != TerminalEventData.Venue.TERMINAL: fails += 1
	var a := EventWheelSliceData.new(); a.label = "a"; a.size_ticks = 12
	var b := EventWheelSliceData.new(); b.label = "b"; b.size_ticks = 12
	var wheel := EventWheelData.new(); wheel.slices = [a, b]
	print("EV-01 wheel of 24 ticks (expect 1): ", wheel.validate())
	if wheel.validate().size() != 1: fails += 1
	b.size_ticks = 18
	if not wheel.validate().is_empty(): fails += 1
	print("EV-01 empty mods / raid mods / fight / link to the next layer (expect 1 each): ", EventCombatModsData.new().validate().size(), " ",
		EventRaidModsData.new().validate().size(), " ", EventFightData.new().validate().size(), " ", MapEditData.new().validate().size())
	if EventCombatModsData.new().validate().size() != 1 or EventRaidModsData.new().validate().size() != 1 \
			or EventFightData.new().validate().size() != 1 or MapEditData.new().validate().size() != 1: fails += 1
	var fight := EventFightData.new(); fight.enemy_id = &"collections_agent"; fight.stake_min_hp_pct = 40; fight.win_cycles = 35
	var edit := MapEditData.new(); edit.op = MapEditData.Op.CLOSE_NODE
	var choice := EventChoiceData.new(); choice.label = "go"; choice.event_wheel = wheel; choice.map_edits = [edit]
	var out := TerminalEventData.new(); out.id = &"smoke_ev01"; out.venue = TerminalEventData.Venue.RAID_WIN; out.choices = [choice]
	var err := ResourceSaver.save(out, "user://smoke_ev01.tres")
	var back: TerminalEventData = load("user://smoke_ev01.tres")
	print("EV-01 save=", err, " venue=", back.venue if back != null else -1)
	if err != OK or back == null or back.venue != TerminalEventData.Venue.RAID_WIN: return fails + 1
	var bc := back.choices[0]
	if bc.event_wheel == null or bc.event_wheel.slices.size() != 2 or bc.event_wheel.slices[1].size_ticks != 18: fails += 1
	if bc.map_edits.size() != 1 or bc.map_edits[0].op != MapEditData.Op.CLOSE_NODE: fails += 1
	var fc := EventChoiceData.new(); fc.label = "fight"; fc.starts_combat = fight
	if not fc.validate().is_empty(): fails += 1
	# EV-02 hosts: win_daemon defaults off and counts as a payload; the host keys ship (RAID_WIN on every win, HQ every 3rd run).
	var dfight := EventFightData.new(); dfight.enemy_id = &"tariff_collector"; dfight.stake_min_hp_pct = 50
	var no_payload := dfight.validate().size()
	dfight.win_daemon = true
	var shipped_cfg: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("EV-02 hosts (expect 1 0 true 3 -1): ", no_payload, " ", dfight.validate().size(), " ", shipped_cfg.raid_win_event_enabled, " ", shipped_cfg.hq_event_every_runs, " ", CampaignState.new().venue_event_due)
	if EventFightData.new().win_daemon or no_payload != 1 or not dfight.validate().is_empty(): fails += 1
	if not shipped_cfg.raid_win_event_enabled or shipped_cfg.hq_event_every_runs != 3 or CampaignState.new().venue_event_due != -1: fails += 1
	if CampaignState.new().to_dict().has("venue_event_due") or CampaignState.new().to_dict().has("carried_combat_mods") or RunState.new().to_dict().has("purse_cycles"): fails += 1
	return fails


## RAID-RULES E (D27): a clean defense gains `clean_defense_heat` (default 5, shipped 5); the old lost-raid Heat and
## `raid_amber_home_loss_pct` are retired (damage gains no Heat; any Home loss is amber).
func _raid_fix_a_config() -> int:
	var cfg: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("RAID-RULES E clean defense Heat (expect 5): ", cfg.clean_defense_heat)
	return 0 if cfg.clean_defense_heat == CampaignConfigData.new().clean_defense_heat and cfg.clean_defense_heat > 0 else 1


## Solace tide (Phase 2a, SOLACE_RAID_SPEC section 7): the shipped keys equal the defaults, the config validates, and the
## HOME damage table equals its derivation from the raid content: the threat damage of raid_claim, raid_heat_25 / 50 / 75
## and raid_purge as if every threat reached HOME, plus the HUNTED band's raid strength from the 75 raid on.
func _solace_tide_config() -> int:
	var fails := 0
	var d := CampaignConfigData.new()
	var shipped: CampaignConfigData = load("res://content/config/campaign_config.tres")
	print("Solace tide defaults (expect 5 3 4 3 true 1 true 10): ", d.solace_tide_route_max_links, " ", d.solace_tide_candidates,
		" ", d.solace_tide_hand_base, " ", d.solace_tide_raid_every, " ", d.solace_tide_home_hit_infects,
		" ", d.solace_tide_breach_retries, " ", d.solace_tide_divert, " ", d.solace_tide_clean_price)
	if d.solace_tide_route_max_links != 5 or d.solace_tide_candidates != 3 or d.solace_tide_hand_base != 4 or d.solace_tide_raid_every != 3: fails += 1  # H7c cadence
	if d.solace_tide_home_hit_infects or d.solace_tide_breach_retries != 1 or not d.solace_tide_divert or d.solace_tide_clean_price != 10: fails += 1
	if d.solace_tide_boss_hp_pct_per_infected != 25 or shipped == null or shipped.solace_tide_boss_hp_pct_per_infected != 25: fails += 1  # R-F, calibrated in Phase 2b
	if d.solace_tide_story_band != 2 or d.solace_tide_retaliation_band != 0 or shipped == null or shipped.solace_tide_story_band != 2: fails += 1  # designer ruling 2026-10-25
	print("Solace tide H6 (expect true true / true true): ", d.solace_tide_city_lost_at_raid_end, " ", d.solace_tide_known_target,
		" / ", shipped.solace_tide_city_lost_at_raid_end if shipped != null else null, " ", shipped.solace_tide_known_target if shipped != null else null)
	if not d.solace_tide_city_lost_at_raid_end or not d.solace_tide_known_target or shipped == null \
			or not shipped.solace_tide_city_lost_at_raid_end or not shipped.solace_tide_known_target: fails += 1  # R-I, R-J (designer 2026-10-26)
	print("Solace tide H7 (expect true 0 0 firewall_relay true / true 3): ", d.solace_tide_retake_taken, " ", d.solace_tide_retake_heat,
		" ", d.solace_tide_retake_schematics, " ", d.solace_tide_retake_node, " ", d.solace_tide_sentry_shields,
		" / ", shipped.solace_tide_sentry_shields if shipped != null else null, " ", shipped.solace_tide_raid_every if shipped != null else null)
	if not d.solace_tide_retake_taken or d.solace_tide_retake_heat != 0 or d.solace_tide_retake_schematics != 0 \
			or d.solace_tide_retake_node != &"firewall_relay" or not d.solace_tide_sentry_shields or shipped == null \
			or not shipped.solace_tide_retake_taken or not shipped.solace_tide_sentry_shields or shipped.solace_tide_raid_every != 3 \
			or shipped.solace_tide_retake_node != d.solace_tide_retake_node: fails += 1  # R-K, R-L, H7c cadence (designer 2026-10-26)
	print("Solace tide H7c (expect 1 true / 1 true): ", d.solace_tide_sentry_shield_beams, " ", d.solace_tide_unguarded_fall,
		" / ", shipped.solace_tide_sentry_shield_beams if shipped != null else null, " ", shipped.solace_tide_unguarded_fall if shipped != null else null)
	if d.solace_tide_sentry_shield_beams != 1 or not d.solace_tide_unguarded_fall or shipped == null \
			or shipped.solace_tide_sentry_shield_beams != 1 or not shipped.solace_tide_unguarded_fall: fails += 1  # H7c (designer 2026-10-26)
	# RD1 (2026-11-01): the raid decision-depth levers ship off (today's rules); a Site takes 1 or 2 hits a raid, nothing else
	print("Solace tide RD1 levers (expect false 1 / false 1): ", d.solace_tide_ghost_takes_slot, " ", d.solace_tide_site_hits_per_raid,
		" / ", shipped.solace_tide_ghost_takes_slot if shipped != null else null, " ", shipped.solace_tide_site_hits_per_raid if shipped != null else null)
	if d.solace_tide_ghost_takes_slot or d.solace_tide_site_hits_per_raid != 1 or shipped == null \
			or shipped.solace_tide_ghost_takes_slot or shipped.solace_tide_site_hits_per_raid != 1: fails += 1
	var bad_hits := CampaignConfigData.new()
	bad_hits.solace_tide_site_hits_per_raid = 3
	if _tide_errors(bad_hits).is_empty(): fails += 1
	var bad_sb := CampaignConfigData.new()
	bad_sb.solace_tide_sentry_shield_beams = -1
	if _tide_errors(bad_sb).is_empty(): fails += 1  # a negative shield length is refused
	var bad := CampaignConfigData.new()
	bad.solace_tide_retake_heat = -1
	if _tide_errors(bad).is_empty(): fails += 1  # a negative retake price is refused
	if d.solace_tide_start_cards().size() != 8 or d.solace_tide_start_cards()[7] != ["s7", "N", "JAM"]: fails += 1
	if not _tide_errors(d).is_empty(): fails += 1
	# GDD v2 (C1): the shipped hand is 5 at every Heat (no hand_heat levels) and the home hit is 8 / 15 / 20 / 36 / 44 (monotone);
	# the beam levels and the start deck are the defaults. The story raid hits at least 15 (band 1).
	if shipped == null or shipped.solace_tide_hand_base != 5 or not shipped.solace_tide_hand_heat.is_empty() \
			or shipped.solace_tide_beam_heat != d.solace_tide_beam_heat or shipped.solace_tide_start_deck != d.solace_tide_start_deck:
		fails += 1
	print("Solace tide HOME damage table (expect 13 20 26 44 48): ", Array(shipped.solace_tide_home_hit_damage_by_band))
	if Array(shipped.solace_tide_home_hit_damage_by_band) != [13, 20, 26, 44, 48]: fails += 1
	if shipped.solace_tide_home_hit_damage_by_band[shipped.solace_tide_story_band] < 15: fails += 1
	return fails


## Phase 2b rule 8: CorporationData.raid_model defaults to resolver, only Solace ships tide, and a bad word is rejected.
func _raid_model_switch() -> int:
	var fails := 0
	var d := CorporationData.new()
	print("raid_model default (expect resolver false): ", d.raid_model, " ", d.uses_tide())
	if d.raid_model != &"resolver" or d.uses_tide(): fails += 1
	for id in ["solace", "meridian", "halcyon", "orbital", "rebel_cell"]:
		var c: CorporationData = load("res://content/corporations/%s.tres" % id)
		var want := &"tide" if id == "solace" else &"resolver"
		print("raid_model ", id, " (expect ", want, "): ", c.raid_model)
		if c.raid_model != want: fails += 1
	d.id = &"x"
	d.raid_model = &"bogus"
	var bad := false
	for e in d.validate():
		if String(e).contains("raid_model"):
			bad = true
	if not bad: fails += 1
	return fails


func _tide_errors(cfg: CampaignConfigData) -> Array:
	var out: Array = []
	for e in cfg.validate():
		if String(e).contains("solace_tide"):
			out.append(e)
	return out


## B-082: TideLookData (the tide raid screen's look numbers): the shipped one validates, the art hooks ship off, a bad value is refused by name.
func _b082_tide_look() -> int:
	var fails := 0
	var lk: TideLookData = load(TideLookData.CONFIG_PATH)
	var errs := lk.validate() if lk != null else PackedStringArray(["missing"])
	print("B-082 shipped tide look errors (expect 0): ", errs)
	if errs.size() != 0 or lk == null: return fails + 1
	if lk.home_hit_shake_strength != 0.0 or lk.city_lost_shake_strength != 0.0: fails += 1
	var bad: TideLookData = lk.duplicate(true)
	bad.pulse_tail = 2.0
	if not ",".join(bad.validate()).contains("pulse_tail"): fails += 1
	return fails


## v2 port S2: WavesLookData (the Waves fight screen's look): the shipped one validates, a bad radius is refused by name.
func _s2_waves_look() -> int:
	var lk: WavesLookData = load(WavesLookData.CONFIG_PATH)
	if lk == null or lk.validate().size() != 0:
		return 1
	var bad: WavesLookData = lk.duplicate(true)
	bad.tower_r = 0.0
	return 0 if ",".join(bad.validate()).contains("radii") else 1


## v2 port S1a: the Waves schemas (WavesConfigData, WavesUnitData, WavesSliceData, WavesCardData, WavesClassData).
## The shipped config and the Breaker v2 validate; broken copies report their codes; a unit survives a save.
func _v2_waves_schemas() -> int:
	var fails := 0
	var cfg: WavesConfigData = load("res://content/config/waves_config.tres")
	var cls: WavesClassData = load("res://content/classes/breaker_v2.tres")
	var errs := cfg.validate() if cfg != null else PackedStringArray(["missing config"])
	if cls == null: errs.append("missing class")
	else: errs.append_array(cls.validate_for(cfg))
	print("V2 waves shipped errors (expect 0): ", errs)
	if errs.size() != 0: return fails + 1
	print("V2 waves units ", cfg.units.size(), " deck ", cls.starting_deck.size(), " tower ", cls.tower.size(), " (expect 6 13 6)")
	if cfg.units.size() != 6 or cls.starting_deck.size() != 13 or cls.tower.size() != 6: fails += 1
	var bad_cfg: WavesConfigData = cfg.duplicate(true)
	bad_cfg.node_rack = PackedInt32Array([1, 2])
	bad_cfg.adjuster_depth_by_phase = PackedInt32Array([2])
	var codes := ",".join(bad_cfg.validate())
	if not (codes.contains("node_row_size rack") and codes.contains("adjuster_depth_by_phase_size")): fails += 1
	var u := WavesUnitData.new()
	if not ",".join(u.validate()).contains("no_id"): fails += 1
	u.kind = &"smoke_unit"; u.barrier = 1
	if not ",".join(u.validate()).contains("barrier_without_barrier_defense"): fails += 1
	u.defense = WavesUnitData.Defense.BARRIER; u.widths = PackedInt32Array([1, 2]); u.wear = 1; u.glitches = true
	var err := ResourceSaver.save(u, "user://smoke_waves_unit.tres")
	var back: WavesUnitData = ResourceLoader.load("user://smoke_waves_unit.tres", "", ResourceLoader.CACHE_MODE_IGNORE)
	if err != OK or back == null or back.kind != &"smoke_unit" or back.widths != PackedInt32Array([1, 2]) or not back.glitches \
			or back.validate().size() != 0: fails += 1
	var sl := WavesSliceData.new(); sl.kind = &"smoke_gun"
	if not ",".join(sl.validate()).contains("gun_without_shots"): fails += 1
	var bad_cls: WavesClassData = cls.duplicate()
	bad_cls.tower = bad_cls.tower.slice(0, 5)
	if not ",".join(bad_cls.validate_for(cfg)).contains("tower_size"): fails += 1
	# S1b: card effects and the Stars config group
	var effects := {}
	for c in cls.starting_deck:
		effects[c.effect] = true
	print("V2 waves card effects ", effects.size(), " star draws ", cfg.star_draws, " weights ", cfg.star_reward_weights, " (expect 8 3 [2, 2, 4])")
	if effects.size() != WavesCardData.Effect.size() - 1 or cfg.star_draws != 3: fails += 1   # the Bug (S4) is in no deck
	var turn := WavesCardData.new(); turn.kind = &"smoke_turn"; turn.effect = WavesCardData.Effect.TURN
	if not ",".join(turn.validate()).contains("turn_without_amount"): fails += 1
	var bad_star: WavesConfigData = cfg.duplicate(true)
	bad_star.star_reward_weights = PackedInt32Array([1])
	bad_star.star_draws = 9
	var star_codes := ",".join(bad_star.validate())
	if not (star_codes.contains("star_reward_weights_size") and star_codes.contains("star_challenges")): fails += 1
	# S4: tier rows, reward slices, the Bug card; S3: the bot group
	print("V2 waves tiers ", cfg.tiers.size(), " reward slices ", cfg.reward_slices.size(), " bug ", cfg.bug_kind, " (expect 5 3 bug)")
	if cfg.tiers.size() != WavesTierData.TIER_IDS.size() or cfg.reward_slices.size() != 3 or cfg.bug_kind != &"bug": fails += 1
	var bad_tier: WavesConfigData = cfg.duplicate(true)
	bad_tier.tiers = bad_tier.tiers.slice(0, 3)
	bad_tier.extra_cards = []
	bad_tier.bot_plan_cap = 0
	var tier_codes := ",".join(bad_tier.validate())
	if not (tier_codes.contains("missing_tier t4") and tier_codes.contains("bug_card") and tier_codes.contains("bot_counts")): fails += 1
	var tr := WavesTierData.new(); tr.id = &"t9"
	if not ",".join(tr.validate()).contains("unknown_id"): fails += 1
	var bug := WavesCardData.new(); bug.kind = &"smoke_bug"; bug.effect = WavesCardData.Effect.BUG
	if not ",".join(bug.validate()).contains("bug_shape"): fails += 1
	return fails


## GDD v2 (C1, 2026-10-29): the new keys ship their v2 values (= defaults), the re-valued old keys ship the GDD numbers, and the
## config still validates.
func _game_v2_c1_config() -> int:
	var fails := 0
	var d := CampaignConfigData.new()
	var c: CampaignConfigData = load("res://content/config/campaign_config.tres")
	if c == null:
		return 1
	print("Game v2 C1 keys (expect 13 5 10 2 2 [4,6] [12,9] 30 [1,1,2,3,3] 3 -5): ", c.tide_raid_heat_step, " ", c.tide_raid_backstop_netruns, " ",
		c.major_rearm_drop, " ", c.bug_cap, " ", c.raid_hand_infected_cap, " ", Array(c.jack_out_layers), " ", Array(c.jack_out_hp_thresholds), " ",
		c.run_hp, " ", Array(c.adjuster_router_share_by_band), " ", c.adjuster_router_cycle, " ", c.solace_tide_clean_heat)
	for cfg in [d, c]:
		if cfg.tide_raid_heat_step != 13 or cfg.tide_raid_backstop_netruns != 5 or cfg.major_rearm_drop != 10 or cfg.bug_cap != 2 \
				or cfg.raid_hand_infected_cap != 2 or cfg.jack_out_layers != PackedInt32Array([4, 6]) or cfg.jack_out_hp_thresholds != PackedInt32Array([12, 9]) \
				or cfg.run_hp != 30 or cfg.adjuster_router_share_by_band != PackedInt32Array([1, 1, 2, 3, 3]) \
				or cfg.adjuster_router_cycle != 3 or cfg.solace_tide_clean_heat != -5 or cfg.solace_tide_clean_max_down != 1:
			fails += 1
	# re-valued old keys (GDD v2 4.2-4.4, 7, 11)
	if c.rest_heal_pct != 30 or c.cycles_per_schematic != 40 or c.rack_schematics_by_tier != PackedInt32Array([16, 26, 42, 74]) \
			or c.rack_heat_by_tier != PackedInt32Array([2, 3, 5, 8]) or c.elite_heat != 2 \
			or c.raid_schematics_by_tier != PackedInt32Array([8, 8, 12, 18, 25]): fails += 1
	if c.bloom_start_gap_milli_by_tier != PackedInt32Array([5000, 4750, 4500, 3750]) or c.bloom_hq_start_gap_milli != 3000 \
			or c.bloom_pace_node_milli_by_tier != PackedInt32Array([400, 400, 400, 400]) or c.bloom_hq_pace_node_milli != 400 \
			or c.bloom_pace_turn_milli != 210 or c.bloom_pace_heat_pct_by_band != PackedInt32Array([100, 105, 110, 120, 130]) \
			or c.solace_tide_infected_front_step_pct != 0: fails += 1
	# the validator refuses a bad v2 key
	var bad := CampaignConfigData.new()
	bad.tide_raid_heat_step = 0
	if bad.validate().is_empty(): fails += 1
	var bad_cmd := CampaignConfigData.new()
	bad_cmd.solace_tide_clean_max_down = -1
	if bad_cmd.validate().is_empty(): fails += 1
	var bad2 := CampaignConfigData.new()
	bad2.adjuster_router_share_by_band = PackedInt32Array([0, 0, 4, 3, 3])
	if bad2.validate().is_empty(): fails += 1
	# R1: the gentle first fight keys (defaults 1 layer, tier 1) and the validator refuses a negative
	if d.adjuster_free_first_layers != 1 or d.adjuster_free_max_tier != 1 or c.adjuster_free_first_layers != 1 or c.adjuster_free_max_tier != 1: fails += 1
	# R1: the Genome Core fight mods (defaults 1 wave fewer, 1 HP wound) and the validator refuses a negative
	if d.genome_core_breach_waves_fewer != 1 or d.genome_core_virus_wound != 1 or c.genome_core_breach_waves_fewer != 1 or c.genome_core_virus_wound != 1: fails += 1
	var bad_gc := CampaignConfigData.new()
	bad_gc.genome_core_virus_wound = -1
	if bad_gc.validate().is_empty(): fails += 1
	var bad_free := CampaignConfigData.new()
	bad_free.adjuster_free_first_layers = -1
	if bad_free.validate().is_empty(): fails += 1
	var errs := c.validate()
	print("Game v2 C1 validate errors (expect none): ", errs)
	if not errs.is_empty(): fails += 1
	return fails


## v2 port S5 (2026-10-29): the netrun keys ship (fight model waves, the v2 class, MEND 2 once a fight, danger cuts, the
## defense-card choice assets), the v2 run / operative fields round-trip, and the validator refuses bad values.
## v2 port S7 (2026-10-29): the HQ loop keys ship (story raid after 1 netrun, rank picks at 2 and 3, SHIELD -> BULWARK refit,
## a 2-beam station card, 2 DOSEs carried), the validator refuses bad values, and the new campaign / operative fields
## round-trip and stay absent at their defaults (a v1 campaign hashes as before).
func _s7_hq_loop_config() -> int:
	var fails := 0
	var c: CampaignConfigData = load("res://content/config/campaign_config.tres")
	if c == null:
		return 1
	print("S7 HQ loop keys (expect 1 [2,3] shield bulwark 2 2): ", c.story_raid_after_netruns, " ", Array(c.rank_pick_ranks), " ",
		c.rank_refit_from, " ", c.rank_refit_to, " ", c.rank_guard_shield_beams, " ", c.dose_carry_max)
	if c.story_raid_after_netruns != 1 or c.rank_pick_ranks != PackedInt32Array([2, 3]) or c.rank_refit_from != &"shield" 			or c.rank_refit_to != &"bulwark" or c.rank_guard_shield_beams != 2 or c.dose_carry_max != 2:
		fails += 1
	if c.card_offer_max_copies != 2: fails += 1  # V1j (R11)
	var bad_copies := CampaignConfigData.new()
	bad_copies.card_offer_max_copies = -1
	if bad_copies.validate().is_empty(): fails += 1
	var bad := CampaignConfigData.new()
	bad.rank_guard_shield_beams = 0
	if bad.validate().is_empty(): fails += 1
	var bad2 := CampaignConfigData.new()
	bad2.story_raid_after_netruns = -1
	if bad2.validate().is_empty(): fails += 1
	# V1e: the story raid's teaching keys
	if c.story_raid_teach_tries != 24 or c.story_raid_teach_sentries != 2: fails += 1
	var v1e := CampaignConfigData.new()
	v1e.story_raid_teach_sentries = 0
	if v1e.validate().is_empty(): fails += 1
	# P1 / M10 Q5w_B keys: shipped values and validation
	print("P1 keys (expect 5 3 50): ", c.city_lost_infected_at, " ", c.city_lost_warn_at, " ", c.core_raid_home_hit)
	if c.city_lost_infected_at != 5 or c.city_lost_warn_at != 3 or c.core_raid_home_hit != 50: fails += 1
	var p1a := CampaignConfigData.new()
	p1a.city_lost_infected_at = 0
	if p1a.validate().is_empty(): fails += 1
	var p1b := CampaignConfigData.new()
	p1b.city_lost_warn_at = p1b.city_lost_infected_at + 1
	if p1b.validate().is_empty(): fails += 1
	var p1c := CampaignConfigData.new()
	p1c.core_raid_home_hit = 0
	if p1c.validate().is_empty(): fails += 1
	var camp := CampaignState.new()  # v2 port S10: every campaign saves the v2 marker; a dict without it is old
	if CampaignState.is_old_version(camp.to_dict()) or not CampaignState.is_old_version({}): fails += 1
	var o := OperativeState.new()
	var od := o.to_dict()
	if od.has("on_post") or od.has("wounded") or od.has("rank_picks"): fails += 1
	o.on_post = true
	o.wounded = true
	o.rank_picks = [&"refit"]
	var o2 := OperativeState.from_dict(o.to_dict())
	if not o2.on_post or not o2.wounded or o2.rank_picks != o.rank_picks: fails += 1
	return fails


func _s5_netrun_config() -> int:
	var fails := 0
	var c: CampaignConfigData = load("res://content/config/campaign_config.tres")
	if c == null:
		return 1
	print("S5 netrun keys (expect breaker_v2 2 1 [39,43] 3; S10: no netrun_combat_model): ", c.waves_class_path.get_file(), " ",
		c.star_mend_run_hp, " ", c.star_mend_per_fight, " ", Array(c.final_rack_danger_cuts), " ", c.defense_card_choice_assets.size())
	if "netrun_combat_model" in c or c.star_mend_run_hp != 2 or c.star_mend_per_fight != 1 \
			or c.final_rack_danger_cuts != PackedInt32Array([39, 43]) or c.defense_card_choice_assets.size() != 3 \
			or not (load(c.waves_class_path) is WavesClassData):
		fails += 1
	var bad := CampaignConfigData.new()
	bad.waves_class_path = ""
	if bad.validate().is_empty(): fails += 1
	# R3 (GDD 7.2): the Elite GUARD card cap ships as 8 and a negative cap is refused
	print("R3 elite_guard_cap (expect 8): ", c.elite_guard_cap)
	if c.elite_guard_cap != 8: fails += 1
	var neg: CampaignConfigData = c.duplicate()
	neg.elite_guard_cap = -1
	if neg.validate().is_empty(): fails += 1
	var bad2 := CampaignConfigData.new()
	bad2.final_rack_danger_cuts = PackedInt32Array([5])
	if bad2.validate().is_empty(): fails += 1
	var r := RunState.new()
	if r.to_dict().has("v2"): fails += 1  # a wheel run hashes as before
	r.v2 = {"model": "waves", "bugs": 2}
	if int(RunState.from_dict(r.to_dict()).v2.get("bugs", 0)) != 2: fails += 1
	var o := OperativeState.new()
	if o.to_dict().has("waves_deck"): fails += 1
	o.waves_deck = [&"nudge", &"trigger"]
	o.waves_tower = [&"burst"]
	var o2 := OperativeState.from_dict(o.to_dict())
	if o2.waves_deck != o.waves_deck or o2.waves_tower != o.waves_tower: fails += 1
	return fails


## Port S1 (Campaign B): every generated-content schema validates a well-formed row, refuses a malformed
## one, and the shipped lever configs carry one field per lever (PROTO_IDS), typed as the schema says.
func _s1_campaign_b_schemas() -> int:
	var fails := 0
	var kinds: Array = [
		[BCardData, "card"], [BImplantData, "implant"], [BUniqueData, "unique"], [BJunkData, "junk"], [BStatusData, "status"],
		[BBuildData, "build"], [BClassData, "class"], [BTalentData, "talent"], [BTraitData, "trait"],
		[BTraitSynergyData, "trait_synergy"], [BWheelData, "wheel"], [BPlanData, "plan"], [BPlanStepData, "plan_step"],
		[BProtocolData, "protocol"], [BStrengthRowData, "strength_row"], [BRefDeckData, "ref_deck"],
		[BStreetSampleData, "street_sample"], [BRelicData, "relic"], [BTakeoverRulesData, "takeover_rules"],
		[BStreetRulesData, "street_rules"], [BCampaignRulesData, "campaign_rules"], [BFightConfigData, "fight_config"],
		[BStreetConfigData, "street_config"], [BCampaignConfigData, "campaign_config"], [BOpVocabularyData, "op_vocabulary"],
		[BWeaponData, "weapon"], [BModData, "mod"], [BDeviceData, "device"], [BDeviceLinkData, "device_link"], [BUnitData, "unit"],
		[BDoctrineData, "doctrine"], [BRaidLevelData, "raid_level"], [BChainData, "chain"], [BRoleData, "role"], [BRBuildData, "rbuild"],
		[BLayoutData, "layout"], [BLayoutSampleData, "layout_sample"], [BRefCrewData, "ref_crew"], [BRaidRulesData, "raid_rules"],
		[BRaidConfigData, "raid_config"],
	]
	for pair in kinds:
		var r: BContentData = (pair[0] as GDScript).new()
		if r.kind_name() != pair[1]:
			print("S1 schema ", pair[1], ": kind_name is '", r.kind_name(), "'")
			fails += 1
		if r.validate().is_empty():
			print("S1 schema ", pair[1], ": a default row (no id, no proto id) validated")
			fails += 1
		r.id = StringName("b_%s_x" % pair[1])
		r.proto_id = "X"
		var base_errors: PackedStringArray = r.validate()
		for e in base_errors:
			if "id must start" in e or "proto_id" in e or "no kind_name" in e:
				print("S1 schema ", pair[1], ": ", e)
				fails += 1
		var wrong: BContentData = (pair[0] as GDScript).new()
		wrong.id = &"b_zzz_x"
		wrong.proto_id = "X"
		if wrong.validate().is_empty():
			print("S1 schema ", pair[1], ": a wrong-kind id validated")
			fails += 1
	# Specific refusals: one malformed row per rule-bearing schema.
	var card := BCardData.new()
	card.id = &"b_card_x"
	card.proto_id = "X"
	card.text_base = "t"
	if not card.validate().is_empty():
		print("S1 card: a minimal good card failed: ", card.validate())
		fails += 1
	card.rarity = "mythic"
	card.target = "everywhere"
	card.ops = {"base": [{"op": "teleport"}]}
	if card.validate().size() != 3:
		print("S1b card: expected 3 problems (rarity, target, unknown op), got ", card.validate())
		fails += 1
	# EG1: a POWER card's standing rows are checked like every ops list.
	card.rarity = "common"
	card.target = "none"
	card.ops = {"base": []}
	card.ops_power = [{"op": "teleport"}]
	if card.validate().size() != 1:
		print("EG1 card: expected 1 problem (unknown op in ops_power), got ", card.validate())
		fails += 1
	card.ops_power = []
	fails += _s1b_ops_checks()
	var wheel := BWheelData.new()
	wheel.id = &"b_wheel_x"
	wheel.proto_id = "x"
	wheel.layout_counts = {"TURRET": 11}
	if not wheel.validate().is_empty():
		print("S1 wheel: a good wheel failed: ", wheel.validate())
		fails += 1
	wheel.layout_counts = {"TURRET": 5}
	wheel.plan_id = "p"
	if wheel.validate().size() != 2:
		print("S1 wheel: expected 2 problems (size, plan without steps), got ", wheel.validate())
		fails += 1
	var step := BPlanStepData.new()
	step.id = &"b_plan_step_x"
	step.proto_id = "x"
	step.effects = [{"kind": "strike", "params": {"m": 1}}]
	if not step.validate().is_empty():
		print("S1 plan step: a good step failed: ", step.validate())
		fails += 1
	step.effects = [{"kind": "teleport", "params": {}}]
	if step.validate().is_empty():
		print("S1 plan step: an unknown operation validated")
		fails += 1
	var deck := BRefDeckData.new()
	deck.id = &"b_ref_deck_x"
	deck.proto_id = "x"
	deck.deck = PackedStringArray(["A", "B"])
	deck.deck_size = 3
	if deck.validate().is_empty():
		print("S1 ref deck: a deck_size mismatch validated")
		fails += 1
	var status := BStatusData.new()
	status.id = &"b_status_x"
	status.proto_id = "x"
	status.holder = "moon"
	if status.validate().is_empty():
		print("S1 status: an unknown holder validated")
		fails += 1
	# EG1: a start value belongs to a wheel status only, and is a lever or text, not both.
	status.holder = "seg"
	status.init_lever = "stHarden"
	if status.validate().size() != 1:
		print("EG1 status: expected 1 problem (start value on a segment status), got ", status.validate())
		fails += 1
	status.holder = "wheel"
	status.init_text = true
	if status.validate().size() != 1:
		print("EG1 status: expected 1 problem (lever and text start value), got ", status.validate())
		fails += 1
	status.init_text = false
	if not status.validate().is_empty():
		print("EG1 status: a wheel status with a lever start value failed: ", status.validate())
		fails += 1
	# S3b: a junk kind's exhaust rank (page JUNKPRI) is -1 (unranked) or a rank from 0.
	var junk := BJunkData.new()
	junk.id = &"b_junk_x"
	junk.proto_id = "x"
	junk.text = "t"
	junk.why = "w"
	junk.exhaust_rank = -2
	if junk.validate().size() != 1:
		print("S3b junk: expected 1 problem (exhaust_rank -2), got ", junk.validate())
		fails += 1
	junk.exhaust_rank = 0
	if not junk.validate().is_empty():
		print("S3b junk: rank 0 failed: ", junk.validate())
		fails += 1
	# S4: the imported wheels carry the END TURN wheel flags: one wheel spins back (page spin2Now), one broods
	# (page broodNow); a fresh wheel has neither.
	var spin_back_n: int = 0
	var brood_n: int = 0
	for f in DirAccess.get_files_at("res://content/b/wheel"):
		var fn: String = String(f).trim_suffix(".remap")
		if fn.get_extension() == "tres":
			var wd: BWheelData = load("res://content/b/wheel".path_join(fn))
			spin_back_n += 1 if wd.spins_back else 0
			brood_n += 1 if wd.brood else 0
	if spin_back_n != 1 or brood_n != 1 or BWheelData.new().spins_back or BWheelData.new().brood:
		print("S4 wheel flags: expected one spins_back and one brood wheel, got ", spin_back_n, " / ", brood_n)
		fails += 1
	# EG1: the corp spin table is required and the back spin range must be ordered.
	var spin_rules := BTakeoverRulesData.new()
	spin_rules.id = &"b_takeover_rules"
	spin_rules.proto_id = "takeover_rules"
	var spin_problems: int = 0
	for e in spin_rules.validate():
		if e.contains("spin table"):
			spin_problems += 1
	spin_rules.corp_spins = PackedInt32Array([1, -1])
	spin_rules.spin_back_min = 3
	spin_rules.spin_back_max = 1
	for e in spin_rules.validate():
		if e.contains("spin table"):
			spin_problems += 1
	if spin_problems != 2:
		print("EG1 takeover rules: an empty spin table and an inverted back range must both be refused")
		fails += 1
	# SY4b: the opening start table (sequence_check start_bonus): wheel:row keys, positive integer bonuses.
	var ok_t: PackedStringArray = BTakeoverRulesData.open_start_errors({"gyro:5": 10, "boss:boss": 3, "mimic:elite": 1})
	var bad_t: PackedStringArray = BTakeoverRulesData.open_start_errors({"gyro": 1, "gyro:7": 2, "gyro:2": 0, "gyro:3": "x"})
	if not ok_t.is_empty() or bad_t.size() != 4:
		print("SY4b opening start table: good keys must pass, a bad key / row / zero / text bonus must each fail: ", ok_t, bad_t)
		fails += 1
	# S5: the page key orders of cards and implants are required (rollImps / rollPowers / the unique list walk them).
	var order_problems: int = 0
	for e in spin_rules.validate():
		if e.contains("key order"):
			order_problems += 1
	if order_problems != 1:
		print("S5 takeover rules: a missing card / implant key order must be refused")
		fails += 1
	# SY2b: the runner debuff order (page DEBUFFS) is required: a clear of n debuffs walks it.
	if not Array(spin_rules.validate()).any(func(e: String) -> bool: return e.contains("debuff order")):
		print("SY2b takeover rules: a missing runner debuff order must be refused")
		fails += 1
	spin_rules.debuff_order = PackedStringArray(["TRACED"])
	if Array(spin_rules.validate()).any(func(e: String) -> bool: return e.contains("debuff order")):
		print("SY2b takeover rules: a given runner debuff order must pass")
		fails += 1
	var rules := BCampaignRulesData.new()
	rules.id = &"b_campaign_rules"
	rules.proto_id = "campaign_rules"
	rules.corps = PackedStringArray(["A"])
	rules.heat_mark_levers = PackedStringArray(["a", "b"])
	rules.heat_marks = PackedInt32Array([50, 25])
	rules.xp_thresholds = PackedInt32Array([1, 2, 3, 4])
	if rules.validate().is_empty():
		print("S1 campaign rules: falling Heat marks validated")
		fails += 1
	# SY1: the stationed-cells fields are checked (an empty set, an out-of-order pin rule, a flow reference without $fn:).
	var srules := BCampaignRulesData.new()
	srules.id = &"b_campaign_rules"
	srules.proto_id = "campaign_rules"
	srules.corps = PackedStringArray(["A"])
	srules.heat_mark_levers = PackedStringArray(["a", "b"])
	srules.heat_marks = PackedInt32Array([25, 50])
	srules.xp_thresholds = PackedInt32Array([1, 2, 3, 4])
	srules.callsigns = PackedStringArray(["A"])
	srules.op_classes = PackedStringArray(["X"])
	srules.class_order = PackedStringArray(["X"])
	srules.starter_core = PackedStringArray(["C"])
	srules.workshop_devices = PackedStringArray(["D"])
	srules.relic_order = PackedStringArray(["r"])
	srules.carry_relic = "r"
	srules.slot_kinds = PackedStringArray(["T"])
	srules.slot_default = "T"
	srules.raid_tiers = PackedStringArray(["easy"])
	srules.doctrine_shape = PackedStringArray(["A"])
	srules.rbuild_order = PackedStringArray(["B"])
	srules.station_pin_rules = [{"id": 0}, {"id": 2}, {"id": 1}, {"id": 3}]
	srules.station_flow_refs = {"stn": "campaign.stn"}
	srules.site_raid_rules = PackedStringArray(["target"])
	for key in ["siteRaidTarget", "siteRaidRoute", "siteRosterOf", "recallRosterOf", "smallTrim", "smallHp", "smallLv", "smallEvacEnd"]:
		srules.site_raid_flow_refs[key] = "$fn:campaign." + key
	if srules.validate().size() != 4:
		print("SY1 campaign rules: expected 4 station problems (order x2, no moves, bad ref), got ", srules.validate())
		fails += 1
	# SY2: the v38 site-raid fields are checked (no rules, a function without its $fn: reference).
	srules.site_raid_rules = PackedStringArray()
	srules.site_raid_flow_refs.erase("smallTrim")
	if srules.validate().size() != 6:
		print("SY2 campaign rules: expected 6 problems (4 station + no site raid rules + smallTrim unreferenced), got ", srules.validate())
		fails += 1
	# Slice S7: the crew roll lists are required (a new campaign rolls its crew from them).
	srules.callsigns = PackedStringArray()
	if not Array(srules.validate()).any(func(e: String) -> bool: return e.contains("crew roll")):
		print("S7 campaign rules: an empty callsign list must be refused")
		fails += 1
	# Slice S7 part 2: the raid side lists are required and hold the default slot kind (the brief builds its slots from them).
	srules.callsigns = PackedStringArray(["A"])
	srules.slot_default = "X"
	if not Array(srules.validate()).any(func(e: String) -> bool: return e.contains("raid side")):
		print("S7b campaign rules: a default slot kind outside the slot kinds must be refused")
		fails += 1
	srules.hack_effects = {"hackEsc": "NOT_A_HACK"}
	if not Array(srules.validate()).any(func(e: String) -> bool: return e.contains("hack effect")):
		print("S7b campaign rules: a hack effect naming no hack must be refused")
		fails += 1
	# Slice S6: the raid engine tables are checked (an empty key order, a unit tag listing no unit, no strike rank).
	var rr := BRaidRulesData.new()
	rr.id = &"b_raid_rules"
	rr.proto_id = "raid_rules"
	var rr_errs: String = " | ".join(rr.validate())
	for want in ["engine key order", "unit tag tank", "no strike rank"]:
		if not rr_errs.contains(want):
			print("S6 raid rules: an empty engine table is not reported (", want, "): ", rr_errs)
			fails += 1
	# Slice S1r: one malformed raid row per rule-bearing schema.
	var weapon := BWeaponData.new()
	weapon.id = &"b_weapon_x"
	weapon.proto_id = "X"
	weapon.display_name = "W"
	weapon.abbr = "W"
	weapon.text = "t"
	weapon.star4_rider_id = "r"
	weapon.star4_rider_text = "t"
	if not weapon.validate().is_empty():
		print("S1r weapon: a minimal good weapon failed: ", weapon.validate())
		fails += 1
	weapon.rarity = "mythic"
	weapon.shots = 2
	weapon.star4_rider_text = ""
	if weapon.validate().size() != 3:
		print("S1r weapon: expected 3 problems (rarity, shots without damage, rider text), got ", weapon.validate())
		fails += 1
	var layout := BLayoutData.new()
	layout.id = &"b_layout_x"
	layout.proto_id = "x"
	layout.width = 5
	layout.height = 3
	layout.hq_cell = PackedInt32Array([4, 1])
	layout.paths = [{"cells": [[0, 1], [1, 1], [4, 1]]}]
	layout.sites = [[1, 1]]
	if not layout.validate().is_empty():
		print("S1r layout: a good layout failed: ", layout.validate())
		fails += 1
	layout.hq_cell = PackedInt32Array([9, 9])
	layout.sites = [[2, 2]]
	if layout.validate().size() < 2:
		print("S1r layout: an HQ off the grid and a site off the path validated: ", layout.validate())
		fails += 1
	var chain := BChainData.new()
	chain.id = &"b_chain_x"
	chain.proto_id = "x"
	chain.need = [["A"], []]
	chain.text = "t"
	if chain.validate().size() != 1:
		print("S1r chain: expected 1 problem (empty role group), got ", chain.validate())
		fails += 1
	var crew := BRefCrewData.new()
	crew.id = &"b_ref_crew_x"
	crew.proto_id = "x"
	if crew.validate().size() < 3:
		print("S1r ref crew: an empty crew spec validated: ", crew.validate())
		fails += 1
	var raid_cfg: BRaidConfigData = load("res://content/config/b_raid_config.tres")
	print("S1r raid config (expect float 0.5): ", typeof(raid_cfg.bot_slot_tie) == TYPE_FLOAT, " ", raid_cfg.bot_slot_tie)
	if typeof(raid_cfg.bot_slot_tie) != TYPE_FLOAT or raid_cfg.bot_slot_tie != 0.5:
		fails += 1
	# Shipped configs: one field per lever, the float lever typed float, and a clean validate().
	for cfg in [["fight", BFightConfigData], ["street", BStreetConfigData], ["campaign", BCampaignConfigData], ["raid", BRaidConfigData]]:
		var shipped: BContentData = load("res://content/config/b_%s_config.tres" % cfg[0])
		if shipped == null or not is_instance_of(shipped, cfg[1]):
			print("S1 shipped config ", cfg[0], " missing or of the wrong class")
			fails += 1
			continue
		var protos: Dictionary = shipped.get_script().get_script_constant_map()["PROTO_IDS"]
		var fields := 0
		for p in shipped.get_property_list():
			if (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0 and p["name"] != "id" and p["name"] != "proto_id":
				fields += 1
				if not protos.has(p["name"]):
					print("S1 config ", cfg[0], ": field ", p["name"], " has no lever id")
					fails += 1
		if fields != protos.size() or not shipped.validate().is_empty():
			print("S1 config ", cfg[0], ": ", fields, " fields, ", protos.size(), " levers, problems ", shipped.validate())
			fails += 1
	var fight: BFightConfigData = load("res://content/config/b_fight_config.tres")
	print("S1 fight config (expect float 0.75): ", typeof(fight.brood_hp) == TYPE_FLOAT, " ", fight.brood_hp)
	if typeof(fight.brood_hp) != TYPE_FLOAT or fight.brood_hp != 0.75:
		fails += 1
	return fails


## Slice S1b: BOpData / BOpVocabularyData accept a good op, refuse an unknown op, an unknown or mistyped param, an
## unknown selector / enum, and the ops fields of the rule-bearing schemas use them.
func _s1b_ops_checks() -> int:
	var fails := 0
	var vocab: BOpVocabularyData = load("res://content/b/op_vocabulary/b_op_vocabulary.tres")
	if vocab == null or not vocab.validate().is_empty() or vocab.ops.size() != 65 or vocab.raid_fields.size() != 65:
		print("S1b vocabulary missing or invalid: ", vocab.validate() if vocab != null else "null")
		return fails + 1
	var good := BOpData.from_dict({"op": "status", "sel": "runner", "st": "PLATING", "n": 1})
	if not good.validate(vocab).is_empty():
		print("S1b op: a good op failed: ", good.validate(vocab))
		fails += 1
	for bad in [{"op": "teleport"}, {"op": "status", "sel": "runner", "st": "PLATING", "n": 1, "zzz": 1},
			{"op": "status", "sel": "runner", "st": "PLATING", "n": "one"}, {"op": "status", "sel": "moon", "st": "PLATING", "n": 1},
			{"op": "trigger", "on": "moon.rises", "then": []}]:
		if BOpData.from_dict(bad).validate(vocab).is_empty():
			print("S1b op: a bad op validated: ", bad)
			fails += 1
	# Slice S1x: the raid operation r_act (a good field, a bad field) and a raid weapon's ops slots
	var r_good := BOpData.from_dict({"op": "r_act", "field": "spikes", "mode": "max", "n": 4})
	if not r_good.validate(vocab).is_empty():
		print("S1x op: a good r_act failed: ", r_good.validate(vocab))
		fails += 1
	for r_bad in [{"op": "r_act", "field": "no_such_field", "mode": "max", "n": 4}, {"op": "r_act", "field": "spikes", "mode": "multiply", "n": 4}]:
		if BOpData.from_dict(r_bad).validate(vocab).is_empty():
			print("S1x op: a bad r_act validated: ", r_bad)
			fails += 1
	var rweapon := BWeaponData.new()
	rweapon.id = &"b_weapon_x"
	rweapon.proto_id = "X"
	rweapon.display_name = "W"
	rweapon.abbr = "W"
	rweapon.text = "t"
	rweapon.star4_rider_id = "r"
	rweapon.star4_rider_text = "t"
	rweapon.ops = {"base": [], "star4": [{"op": "r_act", "field": "reflect", "mode": "set", "n": 1}]}
	if not rweapon.validate().is_empty():
		print("S1x weapon: good ops failed: ", rweapon.validate())
		fails += 1
	rweapon.ops = {"star9": []}
	if rweapon.validate().size() != 1:
		print("S1x weapon: expected 1 problem (unknown slot), got ", rweapon.validate())
		fails += 1
	var status := BStatusData.new()
	status.id = &"b_status_x"
	status.proto_id = "x"
	status.ops = {"base": [{"op": "status", "sel": "runner", "st": "PLATING", "n": 1}]}
	if not status.validate().is_empty():
		print("S1b status: a good ops field failed: ", status.validate())
		fails += 1
	status.ops = {"base": [{"op": "status", "sel": "runner", "st": "PLATING", "n": 1, "zzz": 1}], "up9": []}
	if status.validate().size() != 2:
		print("S1b status: expected 2 problems (unknown param, unknown slot), got ", status.validate())
		fails += 1
	return fails


## PG0: the one metre (CityScaleConfigData): the shipped values load, derive the block / lot, and a bad one is refused; the city
## config reads it.
func _pg0_city_scale() -> int:
	var fails := 0
	var c: CityScaleConfigData = load(CityScaleConfigData.CONFIG_PATH)
	if c == null:
		print("PG0 city scale: missing")
		return 1
	print("PG0 city scale (expect 0 1.667 0.5 60.6 36.4 true): ", c.validate().size(), " ", c.m_per_bu, " ", c.plan_scale, " ",
		snappedf(c.block_m(), 0.1), " ", snappedf(c.lot_bu(), 0.1), " ", is_equal_approx(CityConfig.new().lot_bu, c.lot_bu()))
	if not c.validate().is_empty() or not is_equal_approx(CityConfig.new().lot_bu, c.lot_bu()) or absf(c.block_m() - 60.606) > 0.01: fails += 1
	var b := CityScaleConfigData.new()
	b.m_per_bu = 0.0
	if b.validate().is_empty(): fails += 1
	# PG5 / PG5b (plate target, zoned_a2.json): the stack's plot metre ships at 50 m (k 0.825, 0.727 BU per stack metre) and its
	# vertical scale at 3.2 (heights at 2.327 BU per metre); a plot wider than the block, or a flat vertical scale, is refused
	print("PG5 stack metre (expect 50 0.825 0.727 3.2 2.327): ", c.stack_m_per_lot(), " ", snappedf(c.stack_k(), 0.001), " ",
		snappedf(c.stack_bu_per_m(), 0.001), " ", c.stack_height_k, " ", snappedf(c.stack_height_bu_per_m(), 0.001))
	if absf(c.stack_m_per_lot() - 50.0) > 0.001 or absf(c.stack_k() - 0.825) > 0.001 or absf(c.stack_height_k - 3.2) > 0.001: fails += 1
	var h5 := CityScaleConfigData.new()
	h5.stack_height_k = 0.0
	if h5.validate().is_empty(): fails += 1
	var b5 := CityScaleConfigData.new()
	b5.stack_block_m = b5.block_m() + 1.0
	if b5.validate().is_empty(): fails += 1
	return fails


## PG2: the procgen zones and density configs (CityZonesConfigData, CityDensityConfigData): shipped values load, validate, and
## a bad one is refused; the render switch ships off.
func _pg2_city_configs() -> int:
	var fails := 0
	var z: CityZonesConfigData = load(CityZonesConfigData.CONFIG_PATH)
	var d: CityDensityConfigData = load(CityDensityConfigData.CONFIG_PATH)
	if z == null or d == null:
		print("PG2 city configs: missing")
		return 1
	print("PG2 city configs (expect 0 0 2 3 15 0.12 0.4 true): ", z.validate().size(), " ", d.validate().size(), " ", z.precinct_blocks_min, " ",
		z.precinct_blocks_max, " ", (d.far_band[&"cbd"] as Vector2).y, " ", d.centre_k, " ", d.transit_k - 1.0,
		" ", (load("res://content/config/campaign_config.tres") as CampaignConfigData).pg_heights_from_field)
	if not z.validate().is_empty() or not d.validate().is_empty() or z.precinct_blocks_min != 2 or z.precinct_blocks_max != 3:
		fails += 1
	if not (load("res://content/config/campaign_config.tres") as CampaignConfigData).pg_heights_from_field:
		fails += 1
	var bz := CityZonesConfigData.new()
	bz.use_mix = {}
	if bz.validate().is_empty(): fails += 1
	var bd := CityDensityConfigData.new()
	bd.transit_far_m = bd.transit_near_m
	if bd.validate().is_empty(): fails += 1
	# PG6 (dense lots): the open-lot fill ships on at the plate's share (0.02, capped at 0.05), the four dressing types weighted; a
	# share over the cap or an unknown type is refused.
	print("PG6 open lots (expect true 0.02 4): ", z.open_fill, " ", z.open_lot_share, " ", z.open_lot_weights.size())
	if not z.open_fill or not is_equal_approx(z.open_lot_share, 0.02) or z.open_lot_weights.size() != 4:
		fails += 1
	var bo := CityZonesConfigData.new()
	bo.open_lot_share = 0.2
	if bo.validate().is_empty(): fails += 1
	bo.open_lot_share = 0.02
	bo.open_lot_weights = {&"statue": 1.0}
	if bo.validate().is_empty(): fails += 1
	# S8U: the open-lot underground kinds / share ship as parking + plaza at 0.5; a park, a monument or a share over 1 is refused.
	print("S8U open underground (expect 2 0.5): ", z.open_underground_kinds.size(), " ", z.open_underground_share)
	if z.open_underground_kinds != [&"parking", &"plaza"] or not is_equal_approx(z.open_underground_share, 0.5):
		fails += 1
	var bu := CityZonesConfigData.new()
	bu.open_underground_kinds = [&"park"]
	if bu.validate().is_empty(): fails += 1
	bu.open_underground_kinds = [&"parking"]
	bu.open_underground_share = 1.5
	if bu.validate().is_empty(): fails += 1
	return fails


## PG8a: the underground planner's config (CityUndergroundConfigData): the shipped values load, validate, the planner is on, and
## a sewer main through the gallery or a vault above the basements is refused.
func _pg8a_underground_config() -> int:
	var fails := 0
	var u: CityUndergroundConfigData = load(CityUndergroundConfigData.CONFIG_PATH)
	if u == null:
		print("PG8a underground config: missing")
		return 1
	print("PG8a underground config (expect 0 true 0.6 2 4): ", u.validate().size(), " ", u.enabled, " ", u.carriageway_frac, " ", u.basement_min_levels, " ", u.basement_max_levels)
	if not u.validate().is_empty() or not u.enabled or u.basement_min_levels != 2:
		fails += 1
	var b1 := CityUndergroundConfigData.new()
	b1.sewer_d_m = 9.0
	if b1.validate().is_empty(): fails += 1
	var b2 := CityUndergroundConfigData.new()
	b2.vault_top_m = 5.0
	b2.vault_bottom_m = 8.0
	if b2.validate().is_empty(): fails += 1
	return fails


## RC1: the Campaign B city config (BCityConfigData): shipped values (Solace, city mode on) and validation.
func _rc1_city_config() -> int:
	var fails := 0
	var c: BCityConfigData = load(BCityConfigData.CONFIG_PATH)
	if c == null:
		print("RC1 city config: missing")
		return 1
	print("RC1 city config (expect true Solace solace rebel_cell 1 1 2; RC1 single lots): ", c.city_mode, " ", c.corp, " ", c.corp_territory, " ",
		c.home_territory, " ", c.raid_cell_lots_min, " ", c.site_raid_cell_lots, " ", c.room_pitch_lots)
	if not c.validate().is_empty() or not c.city_mode or c.corp != "Solace" or c.corp_territory != &"solace":
		fails += 1
	# RC1 "Return to single lots": a raid cell is one lot, in the shipped config and in the schema defaults.
	var dflt := BCityConfigData.new()
	if c.raid_cell_lots_min != 1 or c.site_raid_cell_lots != 1 or dflt.raid_cell_lots_min != 1 or dflt.site_raid_cell_lots != 1:
		fails += 1
	# RB2 (designer 2026-11-20, "Entry gap 3 to 4 lots"): two raid lane entries at least 4 cells apart.
	print("RB2 raid entry gap (expect 4 4): ", c.raid_entry_gap, " ", dflt.raid_entry_gap)
	if c.raid_entry_gap != 4 or dflt.raid_entry_gap != 4: fails += 1
	var bad := BCityConfigData.new()
	bad.corp = ""
	if bad.validate().is_empty(): fails += 1
	var bad2 := BCityConfigData.new()
	bad2.raid_cell_lots_min = 0
	if bad2.validate().is_empty(): fails += 1
	var bad3 := BCityConfigData.new()
	bad3.corp_territory = bad3.home_territory
	if bad3.validate().is_empty(): fails += 1
	# RC1b: the drawn-building floor for room buildings (art A-142).
	print("RC1b room building floor (expect 1 6): ", c.room_min_lots, " ", c.room_min_bu)
	if c.room_min_lots != 1 or not is_equal_approx(c.room_min_bu, 6.0): fails += 1
	var bad4 := BCityConfigData.new()
	bad4.room_min_lots = 0
	if bad4.validate().is_empty(): fails += 1
	# RC2: underground netrun rooms and the street frame's span cap (designer 2026-11-16).
	print("RC2 underground rooms (expect true 1 2 9 3.6 3.5 44; RC3 cap 40 -> 44): ", c.underground_rooms, " ", c.room_search_steps, " ", c.underground_lots, " ",
		c.underground_depth_bu, " ", c.underground_min_bu, " ", c.frame_layers, " ", c.frame_span_max_bu)
	if not c.underground_rooms or c.room_search_steps != 1 or c.underground_lots != 2 or not is_equal_approx(c.underground_depth_bu, 9.0) \
			or not is_equal_approx(c.underground_min_bu, 3.6) or not is_equal_approx(c.frame_layers, 3.5) or not is_equal_approx(c.frame_span_max_bu, 44.0):
		fails += 1
	var bad5 := BCityConfigData.new()
	bad5.underground_min_bu = 0.0
	if bad5.validate().is_empty(): fails += 1
	var bad6 := BCityConfigData.new()
	bad6.frame_span_max_bu = bad6.underground_min_bu
	if bad6.validate().is_empty(): fails += 1
	# RC2b: the step span (horizontal, along the street), apart from the frame's height cap.
	print("RC2b step span (expect 242, PG0: 40 BU x the 6.06 lot ratio): ", c.step_span_max_bu)
	if not is_equal_approx(c.step_span_max_bu, 242.0): fails += 1
	var bad7 := BCityConfigData.new()
	bad7.step_span_max_bu = -1.0
	if bad7.validate().is_empty(): fails += 1
	# SY6b: a raid route's city-mode stops (claimed sites near the real walk to our HQ).
	print("SY6b route pass lots (expect 4): ", c.route_pass_lots)
	if c.route_pass_lots != 4: fails += 1
	var bad_rp := BCityConfigData.new()
	bad_rp.route_pass_lots = -1
	if bad_rp.validate().is_empty(): fails += 1
	# RS1b: the compact raid graph (designer A-187 / A-188).
	print("RS1b compact raid (expect true 9; RC1 single lots, the old 18 over 2-lot cells): ", c.raid_compact, " ", c.raid_stop_spacing_lots)
	if not c.raid_compact or c.raid_stop_spacing_lots != 9: fails += 1
	var bad_sp := BCityConfigData.new()
	bad_sp.raid_stop_spacing_lots = 0
	if bad_sp.validate().is_empty(): fails += 1
	# RC3: the straight street run (designer 2026-11-16 "a single straight street"; about 40 % underground).
	print("RC3 straight run (expect true 6 3 false 0.35 1.8 7 3.6 2): ", c.straight_run, " ", c.run_door_reach_lots, " ", c.run_reach_steps, " ",
		c.run_own_first, " ", c.run_underground_share, " ", c.storey_bu, " ", c.storey_max, " ", c.under_street_depth_bu, " ", c.near_side_lots)
	if not c.straight_run or c.run_door_reach_lots != 6 or c.run_reach_steps != 3 or c.run_own_first or not is_equal_approx(c.run_underground_share, 0.35) \
			or not is_equal_approx(c.storey_bu, 1.8) or c.storey_max != 7 or not is_equal_approx(c.under_street_depth_bu, 3.6) or c.near_side_lots != 2:
		fails += 1
	var bad8 := BCityConfigData.new()
	bad8.run_underground_share = 1.5
	if bad8.validate().is_empty(): fails += 1
	var bad9 := BCityConfigData.new()
	bad9.under_street_depth_bu = bad9.underground_depth_bu + 1.0
	if bad9.validate().is_empty(): fails += 1
	# RC4: the run ends at the site (designer 2026-11-16 "End at or adjacent to the site"); tall buildings take rooms on
	# their bottom floors ("keep the room nodes to that tall buildings bottom floors").
	print("RC4 end at site (expect true 1 true 3 0 true): ", c.run_end_at_site, " ", c.run_end_adjacent_lots, " ", c.run_end_across, " ",
		c.run_end_across_lots, " ", c.run_end_extend_lots, " ", c.tall_rooms, " ", c.tall_room_max_storey)
	if not c.run_end_at_site or c.run_end_adjacent_lots != 1 or not c.run_end_across or c.run_end_across_lots != 3 or c.run_end_extend_lots != 0 \
			or not c.tall_rooms or c.tall_room_max_storey < 0:
		fails += 1
	var bad12 := BCityConfigData.new()
	bad12.run_end_adjacent_lots = 0
	if bad12.validate().is_empty(): fails += 1
	var bad13 := BCityConfigData.new()
	bad13.tall_room_max_storey = -1
	if bad13.validate().is_empty(): fails += 1
	# RC4b (designer 2026-11-16 "make that change, and do the extra floors to reach the last few"): sites on straight
	# runs, stacked floors on, the real-web seat check measured only
	print("RC4 HQ grounds and re-site lever, RC4b stacked floors (expect 10 true 8 1 true false): ", c.run_end_hq_lots, " ", c.site_on_straight_run, " ",
		c.site_run_layers, " ", c.run_stack_storeys, " ", c.run_stack_under, " ", c.run_seat_real_web)
	if c.run_end_hq_lots != 10 or not c.site_on_straight_run or c.site_run_layers != 8 or c.run_stack_storeys != 1 or not c.run_stack_under \
			or c.run_seat_real_web: fails += 1
	var bad14 := BCityConfigData.new()
	bad14.run_stack_storeys = -1
	if bad14.validate().is_empty(): fails += 1
	# NS1 look rule: the frontage side the run pick prefers (shipped -1 = the side camera reads left to right)
	print("NS1 run_prefer_side (expect -1 0): ", c.run_prefer_side, " ", BCityConfigData.new().run_prefer_side)
	if c.run_prefer_side != -1 or BCityConfigData.new().run_prefer_side != 0:
		fails += 1
	var bad15 := BCityConfigData.new()
	bad15.run_prefer_side = 2
	if bad15.validate().is_empty(): fails += 1
	var bad10 := BCityConfigData.new()
	bad10.run_reach_steps = 0
	if bad10.validate().is_empty(): fails += 1
	return fails


## SY5 (prototype v45, rule 8): BFightPlanData, one authored fight plan per wheel x strength row (generated from
## fight_plans.json): the shipped plans load and validate; a plan with a wrong key, a short wheel or an opening of the
## wrong length is rejected; the turn record indexing (opening, then the loop) holds; the opening check's v44 data is in
## the takeover rules.
func _sy5_fight_plans() -> int:
	var fails := 0
	var dir := "res://content/b/fight_plan"
	var n := 0
	var bad := 0
	var sample: BFightPlanData = null
	for f in DirAccess.get_files_at(dir):
		var fn: String = f.trim_suffix(".remap")
		if fn.get_extension() != "tres":
			continue
		var p: BFightPlanData = load(dir.path_join(fn))
		n += 1
		if p == null or not p.validate().is_empty():
			bad += 1
		elif p.proto_id == "berserk:1":
			sample = p
	print("SY5 fight plans (expect 337 0 true): ", n, " ", bad, " ", sample != null)
	if n != 337 or bad != 0 or sample == null:
		return 1
	var tl: Dictionary = sample.timeline(0)
	var ol: int = (tl["opening"] as Array).size()
	var ll: int = (tl["loop"] as Array).size()
	if BFightPlanData.record(tl, 1) != tl["opening"][0] or BFightPlanData.record(tl, ol + 1) != tl["loop"][0] \
			or BFightPlanData.record(tl, ol + ll + 1) != tl["loop"][0]:
		fails += 1
	var b1: BFightPlanData = sample.duplicate(true)
	b1.proto_id = "berserk:2"
	if b1.validate().is_empty(): fails += 1
	var b2: BFightPlanData = sample.duplicate(true)
	b2.types = PackedStringArray(["NODE"])
	if b2.validate().is_empty(): fails += 1
	var b3: BFightPlanData = sample.duplicate(true)
	b3.open_len = 4
	if b3.validate().is_empty(): fails += 1
	var rules: BTakeoverRulesData = load("res://content/b/takeover_rules/b_takeover_rules.tres")
	if rules == null or rules.open_check_rows_v44.is_empty() or rules.open_check_v44.is_empty() or rules.open_check_rows.size() != 337:
		fails += 1
	return fails


## Netrun E13: the 2D E7 kit's content (NetrunKitDef / NetrunKitPiece): the shipped kit loads and validates, its grid
## numbers are KIT_SPEC's, the families the placement stage needs are there; a bad piece is refused.
func _e13_netrun_kit() -> int:
	var fails := 0
	var k: NetrunKitDef = load(NetrunKitDef.CONTENT_PATH)
	if k == null:
		print("E13 netrun kit: missing")
		return 1
	print("E13 netrun kit (expect 0 360 240 260 80): ", k.validate().size(), " ", k.col_w, " ", k.storey_h, " ", k.band_h, " ", k.px_per_m)
	if not k.validate().is_empty() or k.col_w <= 0.0:
		fails += 1
	for fam: String in ["stratum_", "feature_", "room_", "facade_wall", "cut_frame", "stair_core", "sky_"]:
		if k.family(fam).is_empty():
			print("E13 netrun kit: no family ", fam)
			fails += 1
	# kit pass 1's fields: family, part, glow pad, 9-slice, nominal height; flat "key=value" tags
	var fam_n := 0
	var sliced := 0
	var flat := true
	for p in k.pieces:
		fam_n += 1 if p.family != "" else 0
		sliced += 1 if p.slice != Vector4.ZERO else 0
		for t in p.tags:
			flat = flat and t.contains("=")
	print("E13 netrun kit fields (expect all families, some sliced, flat tags): ", fam_n, "/", k.pieces.size(), " ", sliced, " ", flat)
	if fam_n != k.pieces.size() or sliced == 0 or not flat:
		fails += 1
	var bad := NetrunKitPiece.new()
	bad.piece_id = "x"
	bad.kind = "nope"
	if bad.validate().is_empty(): fails += 1
	var bad2 := NetrunKitPiece.new()
	bad2.piece_id = "y"
	bad2.kind = "room"
	bad2.size = Vector2.ONE
	bad2.part = "q"
	if bad2.validate().is_empty(): fails += 1
	# kit pass 4: a glow may be a shared sprite; its sharers agree on the glow size, and a path leaving the kit is refused
	var g1 := NetrunKitPiece.new()
	g1.piece_id = "g1"
	g1.kind = "room"
	g1.size = Vector2(480, 600)
	g1.glow_pad = 10.0
	g1.file = "g1.png"
	g1.glow = "glow/shared_room.png"
	var g2: NetrunKitPiece = g1.duplicate()
	g2.piece_id = "g2"
	g2.file = "g2.png"
	var sk := NetrunKitDef.new()
	sk.col_w = 1.0
	sk.storey_h = 1.0
	sk.band_h = 1.0
	sk.px_per_m = 1.0
	sk.pieces = [g1, g2]
	var share_ok: bool = sk.validate().is_empty()
	var g3: NetrunKitPiece = g1.duplicate()
	g3.piece_id = "g3"
	g3.file = "g3.png"
	g3.size = Vector2(240, 600)
	sk.pieces = [g1, g3]
	var size_caught: bool = ",".join(sk.validate()).contains("shared glow")
	var g4: NetrunKitPiece = g1.duplicate()
	g4.glow = "../elsewhere.png"
	var g5: NetrunKitPiece = g1.duplicate()
	g5.glow = g5.file
	var shared := 0
	var named: Dictionary = {}
	for p in k.pieces:
		if p.glow != "":
			named[p.glow] = int(named.get(p.glow, 0)) + 1
	for f: String in named:
		shared += 1 if int(named[f]) > 1 else 0
	print("E13 netrun kit shared glows (expect true true 2 2; the kit's shared glow files): ", share_ok, " ", size_caught, " ",
		g4.validate().size() + 1, " ", g5.validate().size() + 1, "; ", shared, " of ", named.size())
	if not share_ok or not size_caught or g4.validate().is_empty() or g5.validate().is_empty():
		fails += 1
	# kit passes 4-5: glow_scale (an int, default 1; half-size room glows are 2), the glow_shared / glow_from / palette_png
	# tags; sharers agree on the scale, a glow_from names a piece with the same glow, glow_shared needs a glow
	var h1: NetrunKitPiece = g1.duplicate()
	h1.glow_scale = 2
	h1.tags = PackedStringArray(["glow_shared=True", "palette_png=True"])
	var h2: NetrunKitPiece = h1.duplicate()
	h2.piece_id = "h2"
	h2.file = "h2.png"
	h2.tags = PackedStringArray(["glow_shared=True", "glow_from=g1"])
	sk.pieces = [h1, h2]
	var scale_ok: bool = sk.validate().is_empty() and h1.tag_true("palette_png") and h2.tag_value("glow_from") == "g1"
	sk.pieces = [h1, g2]  # g2 shares the glow at scale 1
	var scale_caught: bool = ",".join(sk.validate()).contains("shared glow")
	var h3: NetrunKitPiece = h2.duplicate()
	h3.glow = "glow/other.png"
	sk.pieces = [h1, h3]
	var from_caught: bool = ",".join(sk.validate()).contains("glow_from")
	var h4: NetrunKitPiece = h1.duplicate()
	h4.glow_scale = 0
	var h5: NetrunKitPiece = h1.duplicate()
	h5.glow = ""
	var scales: Dictionary = {}
	for p in k.pieces:
		scales[p.glow_scale] = int(scales.get(p.glow_scale, 0)) + 1
	print("E13 netrun kit glow_scale and pass-4 tags (expect true true true 2 2; the kit's scales): ", scale_ok, " ",
		scale_caught, " ", from_caught, " ", h4.validate().size() + 1, " ", h5.validate().size() + 1, "; ", scales,
		" default ", NetrunKitPiece.new().glow_scale)
	if not scale_ok or not scale_caught or not from_caught or h4.validate().is_empty() or h5.validate().is_empty() 			or NetrunKitPiece.new().glow_scale != 1:
		fails += 1
	return fails


## RV5 (A-211): the raid planning board's look (RaidHoloLook): the shipped values load and validate, the recipe's v5
## numbers are in (stop colours, ortho 188 / 6 lots, the falloff curve), and a bad one is refused.
func _rv5_raid_holo_look() -> int:
	var fails := 0
	var h: RaidHoloLook = load(RaidHoloLook.CONFIG_PATH)
	if h == null:
		print("RV5 raid holo look: missing")
		return 1
	print("RV5 raid holo look (expect 0 true 31.33 0.82 7 0.32 1.3 5): ", h.validate().size(), " ", h.on, " ", snappedf(h.frame_lots, 0.01), " ",
		h.target.g, " ", h.fall_lots, " ", h.fall_floor, " ", h.keep_stop_lots, " ", h.keep_max_n)
	if not h.validate().is_empty() or absf(h.frame_lots - 31.33) > 0.01 or not h.target.is_equal_approx(Color(1.0, 0.82, 0.35)) 			or absf(h.fade_at(0.0) - 1.0) > 0.0001 or absf(h.fade_at(1000.0) - h.fall_floor) > 0.0001: fails += 1
	var b := RaidHoloLook.new()
	b.ping_period_s = 0.0
	if b.validate().is_empty(): fails += 1
	# marks_style ships pencil (A-218, the user rules); anything but glow / pencil is invalid; the cells are faint
	if h.marks_style != "pencil" or not h.pencil() or h.cell_fill_a > RaidHoloLook.CELL_FILL_A_MAX or h.cell_inset < 1.0: fails += 1
	var c := RaidHoloLook.new()
	c.marks_style = "chalk"
	if c.validate().is_empty(): fails += 1
	# PG5c: the lit body's windows ship from the city's own render (bf_tex), and an empty luminance ramp is refused
	if not h.win_from_city: fails += 1
	var d := RaidHoloLook.new()
	d.win_city_hi = d.win_city_lo
	if d.validate().is_empty(): fails += 1
	return fails

## PG4: the parcel and building configs (CityParcelsConfigData, CityBuildingsConfigData): the shipped values load and validate, a bad one is
## refused, and the parcel switch ships on with the street and height switches (the stack lands together).
func _pg4_city_parcels_config() -> int:
	var fails := 0
	var p: CityParcelsConfigData = load(CityParcelsConfigData.CONFIG_PATH)
	var b: CityBuildingsConfigData = load(CityBuildingsConfigData.CONFIG_PATH)
	if p == null or b == null:
		print("PG4 city parcels: missing")
		return 1
	var on: bool = (load("res://content/config/campaign_config.tres") as CampaignConfigData).pg_parcels
	print("PG4 city parcels (expect 0 0 3 60 true): ", p.validate().size(), " ", b.validate().size(), " ", p.assembly_merge.y, " ", p.max_parcels_per_block, " ", on)
	if not p.validate().is_empty() or not b.validate().is_empty() or not on:
		fails += 1
	var bp := CityParcelsConfigData.new()
	bp.absorb_share = 1.5
	if bp.validate().is_empty():
		fails += 1
	var bb := CityBuildingsConfigData.new()
	bb.warehouse_h_m = bb.shed_h_m
	if bb.validate().is_empty():
		fails += 1
	return fails


## PG4q: the city look config (CityLookConfigData: art's wealth numbers and the plate-parity floors) and the tower height rows of the building
## config: the shipped values load and validate, a bad one is refused.
func _pg4q_city_look_config() -> int:
	var fails := 0
	var l: CityLookConfigData = load(CityLookConfigData.CONFIG_PATH)
	var b: CityBuildingsConfigData = load(CityBuildingsConfigData.CONFIG_PATH)
	if l == null or b == null:
		print("PG4q city look: missing")
		return 1
	print("PG4q city look (expect 0 0 0.9 1.0 127.273 (PG5b)): ", l.validate().size(), " ", b.validate().size(), " ", l.corp_floor, " ", l.land_rank[&"cbd"], " ", b.corp_ranges_m[&"orbital"].y)
	if not l.validate().is_empty() or not b.validate().is_empty() or not is_equal_approx(l.corp_floor, 0.9) or not absf(b.corp_ranges_m[&"orbital"].y - 127.273) < 0.001:
		fails += 1
	var bl := CityLookConfigData.new()
	bl.land_rank = {}
	if bl.validate().is_empty():
		fails += 1
	# A-208 (art): the facade / window look numbers (recipe values) load and validate; a type with no family is refused.
	print("A-208 city look (expect 3 7 0.55 0.2 0.1): ", l.glass_swatches.size(), " ", l.panel_swatches.size(), " ", l.glass_min_wealth, " ", l.crest_red_share, " ", l.albedo_glow)
	if l.glass_swatches.size() != 3 or l.panel_swatches.size() != 7 or not is_equal_approx(l.glass_min_wealth, 0.55) or not is_equal_approx(l.crest_red_share, 0.2):
		fails += 1
	# A-208 fill2 (art): the per-group window grid, dark office / corp glass, grime gain and the Cell district on the look's ramp.
	print("A-208 fill2 / fill4 (expect 3.3 1.4 2 1.6 rebel_cell): ", l.win_grid_m[&"res"].x, " ", l.win_grid_m[&"res"].z, " ", l.win_dark_groups.size(), " ", l.grime_gain, " ", l.landmark_ramp_corps)
	if not is_equal_approx(l.win_grid_m[&"res"].x, 3.3) or l.win_dark_groups.size() != 2 or not l.landmark_ramp_corps.has(&"rebel_cell"):
		fails += 1
	# A-208 fill3 (art): the kept body hue and the look's window factor.
	print("A-208 fill3 / fill4 (expect 0.6 0.5 0.3): ", l.body_keep, " ", l.win_emit_k, " ", l.glass_swatches[0].r)
	if not is_equal_approx(l.body_keep, 0.6) or not is_equal_approx(l.win_emit_k, 0.5) or not is_equal_approx(l.glass_swatches[0].r, 0.3):
		fails += 1
	var lf: CityLookConfigData = l.duplicate()
	lf.family_by_type = {}
	if lf.validate().is_empty():
		fails += 1
	var bb := CityBuildingsConfigData.new()
	bb.slender_by_type = {&"corp_tower": 1.0, &"office_tower": 1.0, &"res_tower": 1.0}
	if bb.validate().is_empty():
		fails += 1
	# PG4s: the underground building numbers (a Site's lot with no surface building) and the per-corp HQ stub flag.
	print("PG4s underground (expect 2 4 3.0): ", b.underground_levels.x, " ", b.underground_levels.y, " ", b.underground_entrance_h_m)
	if b.underground_levels != Vector2i(2, 4) or not is_equal_approx(b.underground_entrance_h_m, 3.0):
		fails += 1
	var ub := CityBuildingsConfigData.new()
	ub.underground_levels = Vector2i(0, 1)
	if ub.validate().is_empty():
		fails += 1
	var cc: CityConfig = load("res://content/config/city_config.tres")
	for corp_id: StringName in [&"halcyon", &"meridian", &"orbital", &"solace"]:
		if not bool(cc.hq_stub.get(corp_id, false)):
			fails += 1
	if cc.hq_stub_reason.is_empty():
		fails += 1
	return fails


## N3D spike: the lit 3D netrun kit's content (NetrunKit3dDef): it loads and validates, its slice has rooms, strata and the
## shaft, and a red sign colour or a non-positive dimension is refused; A-213: no figure swatches or placements.
func _n3d_netrun_kit3d() -> int:
	var fails := 0
	var k: NetrunKit3dDef = load(NetrunKit3dDef.CONTENT_PATH)
	if k == null:
		print("N3D kit: missing")
		return 1
	print("N3D kit (expect 0, rooms 3, strata 5, shaft): ", k.validate().size(), " ", (k.slice.get("rooms", []) as Array).size(), " ",
		(k.slice.get("strata", []) as Array).size(), " ", k.slice.has("shaft"))
	if not k.validate().is_empty() or (k.slice.get("rooms", []) as Array).is_empty() or not k.slice.has("shaft"):
		fails += 1
	if k.slice.has("figures") or k.materials.has("skin"):
		fails += 1
	var bad: NetrunKit3dDef = k.duplicate(true)
	bad.sign_cols = PackedColorArray([Color(1.0, 0.1, 0.1)])
	if bad.validate().is_empty(): fails += 1
	var bad2: NetrunKit3dDef = k.duplicate(true)
	var dd: Dictionary = k.dims.duplicate(true)
	dd["storey_m"] = 0.0
	bad2.dims = dd  # a copy: the loaded content is never changed
	if bad2.validate().is_empty(): fails += 1
	return fails


## PG3: the street graph / blocks config (CityStreetsConfigData): the shipped values load and validate, a bad one is refused, and the
## graph switch ships off.
func _pg3_city_streets_config() -> int:
	var fails := 0
	var c: CityStreetsConfigData = load(CityStreetsConfigData.CONFIG_PATH)
	if c == null:
		print("PG3 city streets: missing")
		return 1
	var on: bool = (load("res://content/config/campaign_config.tres") as CampaignConfigData).pg_streets_graph
	print("PG3 city streets (expect 0 0.12 0.25 true): ", c.validate().size(), " ", c.local_slope_max, " ", c.open_slope, " ", on)
	if not c.validate().is_empty() or not on:
		fails += 1
	var b := CityStreetsConfigData.new()
	if b.validate().is_empty():
		fails += 1
	# DENSE5: the deck frontage rule ships on, with a Site keep radius; a negative radius is refused.
	print("DENSE5 city streets (expect true 8): ", c.deck_frontage_clear, " ", c.deck_frontage_site_keep)
	if not c.deck_frontage_clear or c.deck_frontage_site_keep != 8:
		fails += 1
	var neg: CityStreetsConfigData = c.duplicate()
	neg.deck_frontage_site_keep = -1
	if neg.validate().is_empty():
		fails += 1
	# DENSE6: the side streets ship narrowed (half the skeleton collector lines a band); a share over 1 is refused.
	print("DENSE6 city streets (expect 0.5): ", c.collector_band_share)
	if not is_equal_approx(c.collector_band_share, 0.5):
		fails += 1
	var over: CityStreetsConfigData = c.duplicate()
	over.collector_band_share = 1.5
	if over.validate().is_empty():
		fails += 1
	return fails



## Art city kit 1 (CityKitConfigData, A-208 RECIPE 6, 7, 9, 10): the shipped kit config loads and validates with the recipe's palette and
## blade numbers; a red palette colour (A-214) and a zero cap are refused.
func _kit1_city_kit_config() -> int:
	var fails := 0
	var k: CityKitConfigData = load(CityKitConfigData.CONFIG_PATH)
	if k == null:
		print("kit1 city kit: missing")
		return 1
	print("kit1 city kit (expect 0 7 8.0 1.3 4): ", k.validate().size(), " ", k.palette.size(), " ", k.blade_every_m, " ", k.blade_w_m, " ", CityKitConfigData.AD_LAYOUTS.size())
	if not k.validate().is_empty() or k.palette.size() != 7 or not is_equal_approx(k.blade_every_m, 8.0) or not is_equal_approx(k.blade_w_m, 1.3):
		fails += 1
	var r: CityKitConfigData = k.duplicate()
	r.palette = [Color(1.0, 0.25, 0.25)]
	if r.validate().is_empty():
		fails += 1
	var c: CityKitConfigData = k.duplicate()
	c.cap_blades = 0
	if c.validate().is_empty():
		fails += 1
	# Art city kit 1: the street light group (ships off, a red pool refused) and the A-213 roof prop shapes (ship on).
	print("kit1 street light + roof shapes (expect false true 7.0 0.45): ", k.street_light_on, " ", k.roof_shapes_on, " ", k.pool_r_m, " ", k.antenna_light.x)
	if k.street_light_on or not k.roof_shapes_on or not is_equal_approx(k.pool_r_m, 7.0):
		fails += 1
	var p: CityKitConfigData = k.duplicate()
	p.pool_col = Color(1.0, 0.1, 0.1)
	if p.validate().is_empty():
		fails += 1
	# A-223.5: the red beacons ship on (red allowed in beacon_cols only), with a glow and a blink.
	print("kit1 beacons (expect true 1 1.8 8.0 0.22): ", k.beacon_on, " ", k.beacon_cols.size(), " ", k.beacon_flare, " ", k.beacon_glow_min_px, " ", k.beacon_halo_a)
	print("kit1 park canopy (expect true 4 0.45): ", k.park_canopy_on, " ", k.park_canopy_cols.size(), " ", k.park_canopy_rim)
	if not k.beacon_on or k.beacon_cols.size() != 1 or k.beacon_cols[0].h * 360.0 > 20.0 or k.beacon_blink_floor > 1.0:
		fails += 1
	# DENSE4B (A-213): shore and park canopies drawn larger so lone clumps read as shrubs, never people.
	print("kit1 canopy scale (expect 2.2 1.8): ", k.apron_canopy_k, " ", k.park_canopy_k)
	if k.apron_canopy_k <= 1.0 or k.park_canopy_k <= 1.0:
		fails += 1
	return fails
