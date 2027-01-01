extends RefCounted
## The schema smoke test's checks (every `scripts/data/` schema: validation, defaults, save
## round trips). Run by tools/schema_smoke_test.gd, which loads this file only after the
## content is loaded (ANIM-R5 P17: see that file). A schema change adds its check here.


## Runs every check; returns the number that failed (each prints what it saw).
func run() -> int:
	return _wh02_corp_theme_config() + _anim1() + _art1_glyphs() + _art5_city_motion() + _art8_hq_compound() + _s9_corp_identity() + _m14_letterhead() 		+ _na21_netrun_art_config() + _na22_city_shader_config() + _na23_street_route_config() + _pnb1_street_branch_config() + _prp1_pointer_config() + _prs1_start_config() + _pcw1_cell_config() + _ptt2a_talent_wheel() +_na24_dressing_config() 		+ _p2_street_r2_config() + _p2_street_r2_render_config() + _city_a2_config() + _b082_tide_look() 		+ _s1_campaign_b_schemas() + _rc1_city_config() + _pg2_city_configs() + _pg0_city_scale() + _pg8a_underground_config() + _e13_netrun_kit() + _n3d_netrun_kit3d() 		+ _pg3_city_streets_config() + _pg4_city_parcels_config() + _pg4q_city_look_config() + _sy5_fight_plans() + _sy18_tag_schema() + _sy19_tag_v1_1() + _sy20_doctrine_faces() + _sy22_implant_halves() + _sy35_pga2_schema() + _sy23_unit_behaviors() + _sy24_weapon_c6() + _sy33_weapon_c6b() + _sy27_fast_tag() + _sy28_wheel2() + _sy30_assists() + _sy32_c8() + _rv5_raid_holo_look() + _kit1_city_kit_config() + _b_live_schemas() + _fwb1_fw_schemas() + _fwb9_seam_config() + _fwb12_campaign_map() + _fwb16_loot_config() \
		+ _raid_board_look() \
		+ _raid_end_look() \
		+ _levels_config() \
		+ _root_way_look() \
		+ _level_way_look() \
		+ _city_news_look() \
		+ _run_end_look() \
		+ _opening_look() \
		+ _edge_look() \
		+ _genome_core_look() \
		+ _city_view_look() \
		+ _hq_edge_look() \
		+ _raid_at_hand_look() \
		+ _raid_over_look() \
		+ _world() \
		+ _raid_b_ground() \
		+ _raid_b() \
		+ _raid_b_after() \
		+ _raid_to_posts_look() \
		+ _title_city_look() \
		+ _first_night_look() \
		+ _practice_look()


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
	# DENSITY (designer 2026-11-23, "Its a metropolis"): plan parks, steep ring ground and Solace park blocks default to the
	# old city (true / false / true); the shipped config builds over the parks and the steep ring ground and keeps the
	# Solace park open (false / true / false).
	print("CITY-A2 DENSITY (expect false true false): ", cfg.city_a2_plan_parks, " ", cfg.city_a2_ring_builds_steep, " ", cfg.city_sol_park_blocks)
	if not d.city_a2_plan_parks or d.city_a2_ring_builds_steep or not d.city_sol_park_blocks \
			or cfg.city_a2_plan_parks or not cfg.city_a2_ring_builds_steep or cfg.city_sol_park_blocks: fails += 1
	print("COV2 RIVER BED (expect false true): ", d.city_a2_river_bed, " ", cfg.city_a2_river_bed)
	if d.city_a2_river_bed or not cfg.city_a2_river_bed: fails += 1
	# COV1 (designer 2026-11-23, coverage-first city): corridors clear by their own footprint (default off = whole lots; shipped on).
	print("CITY-A2 COV1 corridor footprint (expect false true): ", d.city_a2_coverage_first, " ", cfg.city_a2_coverage_first)
	if d.city_a2_coverage_first or not cfg.city_a2_coverage_first: fails += 1
	if absf(cfg.city_a2_cliff - 14.0 * 10.101) > 0.5 or cfg.city_a2_coast_setback != 0 or cfg.city_a2_prune_streets != 0 or cfg.city_a2_coast_smooth != 2.0: fails += 1
	# Solace district layout (A-069 / A-070): off in the script default, on in the shipped config with the ruled numbers.
	print("Solace layout (expect false true (2, 3) 0.5 3 35): ", d.city_sol_layout, " ", cfg.city_sol_layout, " ", cfg.city_sol_block_lots, " ",
		cfg.city_sol_height_k, " ", cfg.city_sol_min_floors, " ", cfg.city_sol_plinth_r_m)
	if d.city_sol_layout or not cfg.city_sol_layout or cfg.city_sol_block_lots != Vector2i(2, 3) or cfg.city_sol_height_k != 0.5 \
			or cfg.city_sol_min_floors != 3 or absf(cfg.bu(cfg.city_sol_plinth_r_m) - 35.0 * CityScaleConfigData.new().retune_k()) > 0.5: fails += 1
	# ... and its shipped terrain numbers differ from the step 2 defaults: taller mountains nearer the ring, the sprawl fading
	# over 4..22 lots past it.
	print("CITY-A2 LOOK L5 terrain (expect 1262.5 (24, 78) (4, 22); PG0: metres, 10.1 m per pre-PG0 BU): ", cfg.city_a2_mountain_h, " ", cfg.city_a2_mountain, " ",
		cfg.city_a2_sprawl_fade)
	if absf(cfg.city_a2_mountain_h - 125.0 * 10.101) > 0.5 or cfg.city_a2_mountain != Vector2(24, 78) or cfg.city_a2_sprawl_fade != Vector2(1, 2): fails += 1  # PNB1: was (12, 50); the shipped DENSE fade is 1..2 lots
	# City layout P0: the corridor metres, street hygiene and strict Site numbers; off in the script default, on in the shipped config.
	print("City layout P0 (expect {} 0 true 21 64; DENSE2 A-223.7): ", d.city_a2_corridor_m, " ", d.city_a2_hygiene_sweeps, " ", cfg.city_a2_park_clear, " ",
		cfg.city_a2_corridor_m.get(&"highway", 0.0), " ", cfg.city_a2_hygiene_sweeps)
	# DENSE3 (designer 2026-11-20): the elevated roads' raster half width (plan m, the deck footprint; {} in the script default) and the narrowed rail / wall clearances.
	print("DENSE3 (expect {} 20 20 20 7 12): ", d.city_a2_road_half_m, " ", cfg.city_a2_road_half_m.get(&"ring", 0.0), " ", cfg.city_a2_road_half_m.get(&"motorway", 0.0), " ",
		cfg.city_a2_road_half_m.get(&"truck", 0.0), " ", cfg.city_a2_corridor_m.get(&"rail", 0.0), " ", cfg.city_a2_corridor_m.get(&"wall", 0.0))
	if not d.city_a2_road_half_m.is_empty() or float(cfg.city_a2_road_half_m.get(&"ring", 0.0)) != 20.0 or float(cfg.city_a2_road_half_m.get(&"motorway", 0.0)) != 20.0 			or float(cfg.city_a2_road_half_m.get(&"truck", 0.0)) != 20.0 or float(cfg.city_a2_corridor_m.get(&"rail", 0.0)) != 7.0 			or float(cfg.city_a2_corridor_m.get(&"wall", 0.0)) != 12.0: fails += 1
	# City layout P1: all off in the script default, on in the shipped config; DENSITY (designer 2026-11-23, a metropolis):
	# the waterfront, river-reach, apron, coast setback, street prune and fill depth open ground ship off (0).
	print("City layout P1 (expect (0, 0) false 0 (8, 12) 8): ", d.city_a2_arterial_lots, " ", d.city_a2_frontage_merge, " ", d.city_a2_height_block, " ",
		cfg.city_a2_arterial_lots, " ", cfg.city_a2_height_block)
	if d.city_a2_arterial_lots != Vector2i.ZERO or d.city_a2_frontage_merge or d.city_a2_height_block != 0 or d.city_a2_low_target != Vector2.ZERO \
			or d.city_a2_waterfront_lots != 0 or d.city_a2_ramp_land or d.city_a2_park_sliver or cfg.city_a2_arterial_lots != Vector2i(8, 12) \
			or not cfg.city_a2_frontage_merge or cfg.city_a2_height_block != 8 or cfg.city_a2_low_target != Vector2(0.03, 0.04) \
			or cfg.city_a2_waterfront_lots != 0 or cfg.city_a2_river_reach != 0 or not cfg.city_a2_ramp_land or cfg.city_a2_apron_lots != 0: fails += 1
	if not d.city_a2_corridor_m.is_empty() or d.city_a2_hygiene_sweeps != 0 or d.city_a2_park_clear or d.city_a2_site_strict \
			or float(cfg.city_a2_corridor_m.get(&"highway", 0.0)) != 21.0 or cfg.city_a2_hygiene_sweeps != 64 or cfg.city_a2_connect_reach != 40 \
			or cfg.city_a2_site_street_reach != 12 or not cfg.city_a2_park_clear or not cfg.city_a2_site_strict \
			or d.city_a2_fill_depth != 0.0 or d.city_a2_cul_de_sac_max != 0 or cfg.city_a2_fill_depth != 0.0 or cfg.city_a2_cul_de_sac_max != 8: fails += 1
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


## PNB1: StreetBranchConfigData (start rooms, links per room): the shipped one validates, a bad count is refused by name.
func _pnb1_street_branch_config() -> int:
	var fails := 0
	var cfg: StreetBranchConfigData = load(StreetBranchConfigData.CONFIG_PATH)
	print("PNB1 shipped street branch config errors (expect 0): ", cfg.validate() if cfg != null else "missing")
	if cfg == null or cfg.validate().size() != 0: return fails + 1
	var bad: StreetBranchConfigData = cfg.duplicate(true)
	bad.starts = 9
	if not ",".join(bad.validate()).contains("starts"): fails += 1
	bad = cfg.duplicate(true)
	bad.max_links = 3
	if not ",".join(bad.validate()).contains("max_links"): fails += 1
	return fails


## PRP2: BPointerConfigData (the activations of a pointed wedge) validates, a bad one is refused by name; a protocol
## still refuses an unknown ops slot.
func _prp1_pointer_config() -> int:
	var fails := 0
	var cfg: BPointerConfigData = load(BPointerConfigData.CONFIG_PATH)
	print("PRP1 shipped pointer config errors (expect 0): ", cfg.validate() if cfg != null else "missing")
	if cfg == null or cfg.validate().size() != 0: return fails + 1
	var bad: BPointerConfigData = cfg.duplicate(true)
	bad.pointed_acts = 0
	if not ",".join(bad.validate()).contains("pointed_acts"): fails += 1
	var p: BProtocolData = (load("res://content/b/protocol/b_protocol_turret.tres") as BProtocolData).duplicate(true)
	p.ops["bogus"] = []
	if not ",".join(p.validate()).contains("bogus"): fails += 1
	return fails


## PRS1: BStartConfigData (start pairs, reward offer, raid bots) validates; a bad one is refused by field name.
func _prs1_start_config() -> int:
	var fails := 0
	var cfg: BStartConfigData = load(BStartConfigData.CONFIG_PATH)
	print("PRS1 shipped start config errors (expect 0): ", cfg.validate() if cfg != null else "missing")
	if cfg == null or cfg.validate().size() != 0: return fails + 1
	var bad: BStartConfigData = cfg.duplicate(true)
	bad.bot_count = 9
	if not ",".join(bad.validate()).contains("bot_count"): fails += 1
	bad = cfg.duplicate(true)
	bad.start_pick_n = bad.start_offer_n + 1
	if not ",".join(bad.validate()).contains("start_pick_n"): fails += 1
	bad = cfg.duplicate(true)
	bad.reward_pools = PackedStringArray(["bogus"])
	if not ",".join(bad.validate()).contains("bogus"): fails += 1
	return fails


## PCW1: BCellConfigData (doctrine slots, milestones, BENCH talents) and the BCellDoctrineData stickers validate; a bad milestone,
## a bad bench entry and an unknown doctrine effect are refused by name (check_all also checks every combo shares a tag).
func _pcw1_cell_config() -> int:
	var fails := 0
	var cfg: BCellConfigData = load(BCellConfigData.CONFIG_PATH)
	print("PCW1 shipped cell config errors (expect 0): ", cfg.validate() if cfg != null else "missing", " doctrine: ", BCellDoctrine.check_all())
	if cfg == null or cfg.validate().size() != 0 or BCellDoctrine.check_all().size() != 0: return fails + 1
	var bad: BCellConfigData = cfg.duplicate(true)
	bad.milestones = PackedStringArray(["bogus:1"])
	if not ",".join(bad.validate()).contains("bogus"): fails += 1
	bad = cfg.duplicate(true)
	bad.bench_talents = {"LEARN": {"effect": "nap", "n": 1}}
	if not ",".join(bad.validate()).contains("LEARN"): fails += 1
	var d := BCellDoctrineData.new()
	d.id = &"b_cell_doctrine_x"
	d.proto_id = "X"
	d.effect = "nope"
	if not ",".join(d.validate()).contains("nope"): fails += 1
	return fails


## PTT2a: BTalentWheelConfigData (the talent sticker wheel) and BTalentData's tier / tag validate; a bad pool entry, a ring that does not
## fit a sheet and an unknown tier are refused by name.
func _ptt2a_talent_wheel() -> int:
	var fails := 0
	var cfg: BTalentWheelConfigData = load(BTalentWheelConfigData.CONFIG_PATH)
	print("PTT2a shipped talent wheel config errors (expect 0): ", cfg.validate() if cfg != null else "missing")
	if cfg == null or cfg.validate().size() != 0: return fails + 1
	for id in TalentWheel.own_talents():
		if (TalentWheel.own_talents()[id] as BTalentData).validate().size() != 0: fails += 1
	var bad: BTalentWheelConfigData = cfg.duplicate(true)
	bad.pool = {"DMG": {"tier": "HUGE", "tag": "DAMAGE"}}
	if not ",".join(bad.validate()).contains("DMG"): fails += 1
	bad = cfg.duplicate(true)
	bad.ring_counts = PackedInt32Array([4, 3, 3])
	if not ",".join(bad.validate()).contains("4 segments"): fails += 1
	# PTT8: every tag has a colour, a missing one and an unknown token are refused, an untagged talent is black
	if cfg.color_of("DAMAGE") != Palette.CELL_PINK or cfg.color_of("SLOW") != Palette.TALENT_TEAL or cfg.color_of("") != Palette.INK: fails += 1
	bad = cfg.duplicate(true)
	bad.tag_colors = {"DAMAGE": "NOPE"}
	if not ",".join(bad.validate()).contains("NOPE") or not ",".join(bad.validate()).contains("has no entry"): fails += 1
	var t := BTalentData.new()
	t.id = &"b_talent_x"
	t.proto_id = "X"
	t.display_name = "X"
	t.text = "X"
	t.tier = "ULTRA"
	if not ",".join(t.validate()).contains("ULTRA"): fails += 1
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


## Plan 2 WH-02 (G5B2b: the kept keys only): the Bloom pace / exploit-building defaults, the shipped
## config reading them, the B dev strip off, and a save keeping a changed key.
func _wh02_corp_theme_config() -> int:
	var fails := 0
	var d := CampaignConfigData.new()
	if d.bloom_hq_start_gap_milli != 3000: fails += 1
	if d.bloom_pace_heat_pct_by_band != PackedInt32Array([100, 110, 125, 140, 160]) or d.bloom_breach_setback_milli != 1000 or d.bloom_intel_turn_pct != 50: fails += 1
	var shipped: CampaignConfigData = load("res://content/config/campaign_config.tres")
	if shipped == null or shipped.bloom_max_gap_milli != d.bloom_max_gap_milli: fails += 1
	# SC4a: the B host's dev strip ships hidden (F2 shows it).
	if shipped == null or shipped.b_dev_strip or d.b_dev_strip: fails += 1
	# EX-02 / EX-03: the exploit building keys.
	if d.exploit_building_kinds != {"solace/virus": "culture_garden"} or d.exploit_building_clearance_bu != 8.0 or d.exploit_building_lot_w_bu != 48.0 or d.exploit_building_lot_d_bu != 42.0 or d.exploit_building_outside_layers != 4 or d.exploit_building_inside_layers != 5 or d.exploit_building_max_width != 3: fails += 1
	d.bloom_dose_price = 21
	var err := ResourceSaver.save(d, "user://smoke_wh02_config.tres")
	var back: CampaignConfigData = ResourceLoader.load("user://smoke_wh02_config.tres", "", ResourceLoader.CACHE_MODE_IGNORE)
	print("WH-02 corp theme save=", err, " dose price ", back.bloom_dose_price if back != null else -1)
	if err != OK or back == null or back.bloom_dose_price != 21: fails += 1
	if shipped == null or not shipped.validate().is_empty(): fails += 1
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
## node-type enum; the old field is gone (G5B2b: the Mainframe layers key left the config).
func _art0() -> int:
	var fails := 0
	var cfg := CampaignConfigData.new()
	var shipped: CampaignConfigData = load("res://content/config/campaign_config.tres")
	var names := {}
	for p in cfg.get_property_list():
		names[String(p["name"])] = true
	if names.has("map_" + "mo" + "dem_layers"): fails += 1
	if RC.InfilNodeType.keys().has("MO" + "DEM"): fails += 1
	# ART-0 D8: the precision tier is WEAK (was Partial); its multiplier follows.
	print("ART-0 D8: tiers ", RC.PrecisionTier.keys())
	if names.has("weak_multiplier") or names.has("par" + "tial_multiplier") or RC.PrecisionTier.keys() != ["WEAK", "GOOD", "PERFECT"]: fails += 1
	# ART-0 S0: the save locations (CampaignConfigData). v2 port S10: the wheel's replay keys are removed.
	print("ART-0 S0: saves ", cfg.save_dir_source, " / ", cfg.save_dir_export)
	if cfg.save_dir_source != "res://saves" or cfg.save_dir_export != "user://saves": fails += 1
	if shipped == null or shipped.save_dir_source != cfg.save_dir_source or shipped.save_dir_export != cfg.save_dir_export: fails += 1
	if names.has("replay_subdir") or names.has("write_replays") or names.has("max_replays"): fails += 1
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
		[BRaidConfigData, "raid_config"], [BRaidMixSetData, "raid_mix_set"], [BRaidCounterData, "raid_counter"],
		[BEnemyData, "enemy"], [BTagVocabData, "tag_vocab"], [BOfferRowData, "offer_row"], [BEventData, "event"],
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
	var mix := BRaidMixSetData.new()
	mix.id = &"b_raid_mix_set_x"
	mix.proto_id = "x"
	if mix.validate().size() != 1:
		print("SY15 raid mix set: expected 1 problem (no units), got ", mix.validate())
		fails += 1
	var pilot := BImplantData.new()
	pilot.id = &"b_implant_x"
	pilot.proto_id = "X"
	pilot.text = "t"
	if not ", ".join(pilot.validate()).contains("no build"):
		print("SY16 implant: a build-less implant must be refused unless new_1130, got ", pilot.validate())
		fails += 1
	pilot.new_1130 = true
	if ", ".join(pilot.validate()).contains("no build"):
		print("SY16 implant: a new_1130 implant needs no build, got ", pilot.validate())
		fails += 1
	pilot.new_1130 = false
	pilot.fw_only = true  # FWB34: a four-wedge-only implant needs no build either
	if ", ".join(pilot.validate()).contains("no build"):
		print("FWB34 implant: an fw_only implant needs no build, got ", pilot.validate())
		fails += 1
	var counter := BRaidCounterData.new()
	counter.id = &"b_raid_counter_x"
	counter.proto_id = "x"
	if counter.validate().size() != 1:
		print("SY15 raid counter: expected 1 problem (no unit or role), got ", counter.validate())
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
	if vocab == null or not vocab.validate().is_empty() or vocab.ops.size() != 65 or vocab.raid_fields.size() != 86:  # SY33: +3 (split_missiles, orbit_delay, orbit_radius)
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
	print("PG6 open lots (expect true 0 4; DENSITY 2026-11-23, a metropolis: no open lots): ", z.open_fill, " ", z.open_lot_share, " ", z.open_lot_weights.size())
	if not z.open_fill or not is_equal_approx(z.open_lot_share, 0.0) or z.open_lot_weights.size() != 4:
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
	# PZ2D: the final stretch's rows band (designer 2026-11-28, 1A).
	print("PZ2D rows band (expect 3 1): ", c.final_band_storeys, " ", c.final_under_rooms)
	if c.final_band_storeys != 3 or c.final_under_rooms != 1: fails += 1
	var bad_fb := BCityConfigData.new()
	bad_fb.final_band_storeys = 0
	if bad_fb.validate().is_empty(): fails += 1
	# PZ2E: the final stretch's sub-columns (designer 2026-11-28, shorter stretch, no shared columns).
	print("PZ2E lot sub-columns (expect 4 0.25): ", c.final_lot_slots, " ", c.final_slot_step_lots)
	if c.final_lot_slots != 4 or not is_equal_approx(c.final_slot_step_lots, 0.25): fails += 1
	var bad_ls := BCityConfigData.new()
	bad_ls.final_slot_step_lots = 0.5
	if bad_ls.validate().is_empty(): fails += 1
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
	print("A-208 fill3 / fill4 (expect 0.65 0.3 0.3; title plate look 2026-11-23, COV1 colour pass: the family hue over the swatches): ", l.body_keep, " ", l.win_emit_k, " ", l.glass_swatches[0].r)
	if not is_equal_approx(l.body_keep, 0.65) or not is_equal_approx(l.win_emit_k, 0.3) or not is_equal_approx(l.glass_swatches[0].r, 0.3):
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
	# COV1 (2026-11-23): back on (the corridors clip parcels to their footprint, so the opened cells beside a deck are built), and the
	# parallel local lines are dropped (default off).
	print("DENSE5 city streets (expect true 8 false true): ", c.deck_frontage_clear, " ", c.deck_frontage_site_keep, " ",
		CityStreetsConfigData.new().parallel_local_clear, " ", c.parallel_local_clear)
	if not c.deck_frontage_clear or c.deck_frontage_site_keep != 8 or CityStreetsConfigData.new().parallel_local_clear or not c.parallel_local_clear:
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



## G5B2c b_live_schemas: the live parts of the checks G5B and G5B2b dropped with the old content (na12 city gen, n22 normal
## pool, batch5, m6, m11, m12, h2, h12, ev01, s7 hq loop, s5 netrun config). Only the schemas that still exist: the city gen
## keys and their refusal, the assist / drift / parasite defaults CampaignConfigData still carries, the major Heat levels,
## the GridState home keys and frozen links, and the ProfileState usage stats.
func _b_live_schemas() -> int:
	var fails := 0
	var cfg: CampaignConfigData = load("res://content/config/campaign_config.tres")
	if cfg == null:
		print("b_live_schemas: campaign config missing")
		return 1
	# na12: the shipped city gen keys validate, a zero aim step is refused by name.
	if ",".join(cfg.validate()).contains("city_gen"):
		fails += 1
	var bad: CampaignConfigData = cfg.duplicate()
	bad.city_gen_aim_step_deg = 0.0
	if not ",".join(bad.validate()).contains("city_gen_aim_step_deg"):
		fails += 1
	# m6 / m12 / h2 / h12: the keys the live code still reads keep their defaults and the shipped file keeps them.
	var d := CampaignConfigData.new()
	print("b_live_schemas config defaults (expect 2 1 1.25 3 6): ", d.parasite_output_down_stacks, " ", d.assist_free_nudges, " ", d.assist_hp_multiplier, " ", d.dispatch_drift_mid, " ", d.dispatch_drift_late)
	if d.parasite_output_down_stacks != 2 or d.assist_free_nudges != 1 or d.assist_hp_multiplier != 1.25 or d.dispatch_drift_mid != 3 or d.dispatch_drift_late != 6:
		fails += 1
	if cfg.parasite_output_down_stacks != 2 or cfg.assist_free_nudges != 1 or cfg.dispatch_drift_mid != 3 or cfg.dispatch_drift_late != 6:
		fails += 1
	if cfg.major_heat_levels().is_empty():
		fails += 1
	# batch5: GridState keeps its home keys and frozen links through a save.
	var g := GridState.new()
	g.home_site_id = &"home"
	g.home_asset_slots = 3
	g.home_built_in = ["turret"]
	g.freeze_link(&"home", &"c1")
	var gb := GridState.from_dict(g.to_dict())
	if gb.home_asset_slots != 3 or gb.home_built_in != ["turret"] or not gb.is_link_frozen(&"c1", &"home"):
		fails += 1
	# m11: the profile's usage stats round-trip.
	var p := ProfileState.new()
	p.record_usage("class", &"rigger", 3)
	if ProfileState.from_dict(p.to_dict()).top_used("class", 1) != [&"rigger"]:
		fails += 1
	return fails


## SY18 (prototype TS-A tag schema): the shipped vocabulary validates, every shipped row is inside it, and the closed-vocabulary check
## refuses an unknown word, a hook word outside hooks.json, a scope the carries matrix does not give the object type, and a bad enemy.
func _sy18_tag_schema() -> int:
	var fails := 0
	TagVocab.reset()
	var v: BTagVocabData = TagVocab.vocab()
	if v == null or not v.validate().is_empty():
		print("SY18 tag vocabulary missing or invalid: ", v.validate() if v != null else "missing")
		return fails + 1
	var all_errors: PackedStringArray = TagVocab.check_all()
	if not all_errors.is_empty():
		print("SY18 shipped rows outside the vocabulary (expect 0): ", all_errors.size(), " first ", all_errors[0])
		fails += 1
	var good: Dictionary = {"object_type": "CARD", "scope": "NETRUN", "family": ["REFLECT"], "rarity5": "COMMON", "tag_class": "NEUTRAL",
		"card_kind": "ATTACK", "keywords": [], "card_target": "NONE", "lifetime": "DECK", "origin": "REWARD", "enters": "DRAW",
		"tag_hook": {"trigger": "ON_PLAY", "filters": [], "verb": "DAMAGE", "scaler": null}}
	if not TagVocab.check_row(v, "good", good).is_empty():
		print("SY18 a good card row was refused: ", TagVocab.check_row(v, "good", good))
		fails += 1
	for bad in [["family", ["NOPE"]], ["scope", "RAID"], ["rarity5", "LEGENDARY"], ["card_kind", "SPELL"],
			["tag_hook", {"trigger": "ON_NOPE", "filters": [], "verb": "DAMAGE", "scaler": null}],
			["tag_hook", {"trigger": "ON_PLAY", "filters": [], "verb": "NOPE", "scaler": null}],
			["tag_hook", {"trigger": "ON_PLAY", "filters": ["IF_NOPE"], "verb": "DAMAGE", "scaler": null}],
			["family", ["REFLECT", "JAM", "MARK", "HUNT"]],
			["family", ["GUARD"]], ["family", ["CORRODE"]], ["family", ["FUSE"]], ["family", ["STEER"]], ["family", ["SURGE"]],
			["family", ["MOMENTUM"]], ["family", ["RIG"]], ["family", ["FLOW"]], ["family", ["INTEL"]]]:
		var row: Dictionary = good.duplicate(true)
		row[bad[0]] = bad[1]
		if TagVocab.check_row(v, "bad", row).is_empty():
			print("SY18 a bad ", bad[0], " was accepted: ", bad[1])
			fails += 1
	var enemy: Dictionary = {"body": "INFANTRY", "speed": "NORMAL", "layer": "GROUND", "reach": "MELEE", "approach": "DIRECT", "entry": "FRONT",
		"focus": "OBJECTIVE", "group": "SOLO"}
	if not TagVocab.check_enemy(v, "enemy", enemy).is_empty():
		print("SY18 a good enemy was refused")
		fails += 1
	enemy["speed"] = "WARP"
	if TagVocab.check_enemy(v, "enemy", enemy).is_empty():
		print("SY18 an enemy with an unknown speed was accepted")
		fails += 1
	var e := BEnemyData.new()
	e.id = &"b_enemy_x"
	e.proto_id = "X"
	if e.validate().size() != 2:
		print("SY18 enemy: expected 2 problems (no body, no hp), got ", e.validate())
		fails += 1
	return fails


## SY32 (prototype C8): an offer row whose percents do not sum to 100 is refused; an event with a verb outside the closed set, an unknown
## need, a bad n or an option without effect is refused; the shipped rows (20 offer rows, 4 events) validate.
func _sy32_c8() -> int:
	var fails := 0
	var r := BOfferRowData.new()
	r.id = &"b_offer_row_x"
	r.proto_id = "x"
	r.type = "normal"
	r.tier = "1"
	r.common = 60
	if r.validate().size() != 1:
		print("SY32 offer row summing to 60: expected 1 problem, got ", r.validate())
		fails += 1
	r.common = 100
	if not r.validate().is_empty():
		print("SY32 a good offer row was refused: ", r.validate())
		fails += 1
	var e := BEventData.new()
	e.id = &"b_event_x"
	e.proto_id = "X"
	e.label = "x"
	e.weight = 1
	e.tiers = [1]
	e.options = [{"id": "a", "cost": {"verb": "NONE"}, "loss": [], "gain": [{"verb": "CREDITS", "n": 1}], "needs": []}]
	if not e.validate().is_empty():
		print("SY32 a good event was refused: ", e.validate())
		fails += 1
	for bad in [{"cost": {"verb": "HEALTH"}}, {"loss": [{"verb": "HEALTH_DOWN", "n": 1}]}, {"gain": [{"verb": "TELEPORT", "n": 1}]},
			{"gain": [{"verb": "CREDITS", "n": -1}]}, {"needs": ["MAGIC"]}]:
		var o: Dictionary = (e.options[0] as Dictionary).duplicate(true)
		o.merge(bad, true)
		e.options = [o]
		if e.validate().is_empty():
			print("SY32 an event with ", bad, " was accepted")
			fails += 1
	e.options = [{"id": "a", "cost": {"verb": "NONE"}, "needs": []}]
	if e.validate().is_empty():
		print("SY32 an option without a gain was accepted")
		fails += 1
	var K := TakeoverContent.shared()
	if K.offer_rows.size() != 20 or K.events.size() != 4:
		print("SY32 shipped content: ", K.offer_rows.size(), " offer rows, ", K.events.size(), " events (expect 20, 4)")
		fails += 1
	for rr in K.offer_rows.values() + K.events.values():
		if not (rr as BContentData).validate().is_empty():
			print("SY32 shipped row invalid: ", (rr as BContentData).validate())
			fails += 1
	return fails


## SY19 (prototype A2, template v1.1, data only): the vocabulary carries the `counts` list and the `holder` axis, the new hook words
## are accepted, and a status row's state_holder is checked against the holder axis.
func _sy19_tag_v1_1() -> int:
	var fails := 0
	TagVocab.reset()
	var v: BTagVocabData = TagVocab.vocab()
	if v == null or v.counts.is_empty() or not v.words("holder").has("THEIRS") or not v.words("state_id").has("HASTED"):
		print("SY19 the vocabulary lacks the v1.1 counts / holder axis / state words")
		return fails + 1
	for w in [["verbs", "CAPTURE"], ["triggers", "ON_TICK"], ["triggers", "ON_FIGHT_END"]]:
		if not v.hook_ids(String(w[0])).has(String(w[1])):
			print("SY19 v1.1 hook word missing: ", w)
			fails += 1
	var row: Dictionary = {"state_id": "EMPOWERED", "state_holder": "YOU"}
	if not TagVocab.check_row(v, "status", row).is_empty():
		print("SY19 a good status row was refused: ", TagVocab.check_row(v, "status", row))
		fails += 1
	row["state_holder"] = "NOBODY"
	if TagVocab.check_row(v, "status", row).is_empty():
		print("SY19 a status with an unknown state_holder was accepted")
		fails += 1
	return fails


## SY20 (C1 + C3): every cell doctrine states both faces, an opening face names a build the port can open with, SCORCHED EARTH is the held proposal.
## SY20 (C1 + C3) as G2 and PGA2 left it (SY29, SY35): the seven stickers that existed before G2 keep `text_old` (the v53 text; `effects_old` is gone);
## every row states ONE campaign face (scope CAMPAIGN) and the page rule.
func _sy20_doctrine_faces() -> int:
	var fails := 0
	for id in BCellDoctrine.ids():
		var d: BCellDoctrineData = BCellDoctrine.doc_of(String(id))
		if d.scope != "CAMPAIGN" or d.effects.size() != 1 or String(d.effects[0].get("face", "")) != "CAMPAIGN" or String(d.effects[0].get("effect", "")) != d.effect:
			print("SY29 doctrine %s lacks its one CAMPAIGN face (scope CAMPAIGN, effects = [the effect])" % id)
			fails += 1
		if d.page_rule == "" or d.combo_of.size() != 0:
			print("SY29 doctrine %s lacks its page rule or is a combo in the data" % id)
			fails += 1
		if BCellDoctrine.s2_only(d):
			continue
		if d.text_old == "":
			print("SY20 doctrine %s lacks text_old (the v53 text; the five G2 stickers have none)" % id)
			fails += 1
	if BCellDoctrine.ids().size() != 12:
		print("SY29: %d doctrines, want 12" % BCellDoctrine.ids().size())
		fails += 1
	return fails


## SY22 (prototype C4): the 18 implants with a raid half state scope BOTH, applies_to NETRUN + RAID, a raid hook, the old price, the
## full text and a half whose effect the raid engine reads (an existing raid talent id, or the percent-damage token); every other
## implant carries none of it.
## SY23 (prototype C5, rule 8): the unit fields of the four new raid units (A shield, Z stealth, K slow, N swarm) and the C5 mix sets.
func _sy23_unit_behaviors() -> int:
	var fails := 0
	var K: RaidContent = RaidContent.shared()
	var want: Dictionary = {"A": "shield", "Z": "stealth", "K": "slow_n", "N": "swarm"}
	for uid in want:
		var u: BUnitData = K.units.get(uid) as BUnitData
		if u == null:
			print("SY23: unit %s missing" % uid)
			fails += 1
			continue
		if int(u.get(String(want[uid]))) == 0 and String(u.get(String(want[uid]))) == "":
			print("SY23 unit %s: field %s is empty" % [uid, want[uid]])
			fails += 1
		if not K.enemies.has(uid):
			print("SY23 unit %s: no enemies.json row (body)" % uid)
			fails += 1
	var a: BUnitData = K.units["A"] as BUnitData
	if a != null and (a.shield != a.shield_lever or K.lever(K.cfg, a.shield) != a.shield_value):
		print("SY23 unit A: shield lever and value disagree with the raid config")
		fails += 1
	var n5: int = 0
	for tier in K.mix_sets_c5:
		for si in K.mix_sets_c5[tier]:
			n5 += 1
			if not (K.mix_sets.get(tier, []) as Array).size() > int(si):
				print("SY23: C5 set %s/%s has no base set" % [tier, si])
				fails += 1
			elif (K.mix_sets_c5[tier][si] as Array).size() != (K.mix_sets[tier][si] as Array).size():
				print("SY23: C5 set %s/%s differs in length from its base set" % [tier, si])
				fails += 1
	if n5 != 8:
		print("SY23: %d C5 mix sets, want 8" % n5)
		fails += 1
	return fails


## SY27 (FX2, rule 8): `fast` on the unit schema (only the Bike is FAST) and the skeet_tags list of the raid rules.
## SY28 (prototype G1, rule 8): the wheel2 config fields (3 MAJOR cells 0-2, 6 MINOR cells 3-8, sheets of 1 + 2), the 58 wheel2
## stickers (12 signatures, 3 per class; 28 MAJORs with 12 CROSS-TRAINED flavors; 18 MINORs), and the two retired talents.
func _sy28_wheel2() -> int:
	var fails := 0
	var cfg: BTalentWheelConfigData = BTalentWheelConfigData.shipped()
	if cfg.major_slots != PackedInt32Array([0, 1, 2]) or cfg.minor_slots != PackedInt32Array([3, 4, 5, 6, 7, 8]) or cfg.sheet_majors != 1 			or cfg.sheet_minors != 2 or cfg.ring_kinds != PackedStringArray(["MAJOR", "MINOR", "MINOR"]):
		print("SY28: wheel2 slots / sheet shape differ")
		fails += 1
	var n: Dictionary = {"SIGNATURE": 0, "MAJOR": 0, "MINOR": 0}  # FWB34: counts include the 8 MAJOR + 7 MINOR fw_only rows
	var per_class: Dictionary = {}
	var cross: int = 0
	for id in cfg.w2_talents:
		var r: Dictionary = cfg.w2_talents[id]
		n[String(r["kind"])] = int(n.get(String(r["kind"]), 0)) + 1
		if String(r["kind"]) == "SIGNATURE":
			per_class[String(r["class_id"])] = int(per_class.get(String(r["class_id"]), 0)) + 1
		if r.has("cross_of"):
			cross += 1
	if n != {"SIGNATURE": 12, "MAJOR": 36, "MINOR": 25} or cross != 12 or per_class.values() != [3, 3, 3, 3]:
		print("SY28: wheel2 sticker counts %s, cross %d, per class %s" % [n, cross, per_class])
		fails += 1
	var retired: Array = []
	for d in [BTalentWheelConfigData.TALENT_DIR, "res://content/b/talent"]:
		for f in DirAccess.get_files_at(d):
			if f.get_extension() == "tres":
				var t: BTalentData = load(d.path_join(f)) as BTalentData
				if t != null and t.retired_wheel2:
					retired.append(String(t.proto_id))
	IdSort.sort_ids(retired)
	if retired != ["CROSS", "W_CHAIN"]:
		print("SY28: retired_wheel2 talents %s, want CROSS and W_CHAIN" % [retired])
		fails += 1
	# SY28d (G1c, ENGINE_ORDER AE): the eight raid levers of the wheel2 raid lines, shipped at the page defaults
	var rc: BRaidConfigData = load("res://content/config/b_raid_config.tres") as BRaidConfigData
	var g1c: Array = [rc.g1_ovr_dmg, rc.g1_fort_floor, rc.g1_fort_rounds, rc.g1_edge_dmg, rc.g1_relay_reach, rc.g1_trainer_extra,
		rc.g1_acid_shred, rc.g1_mark_dmg]
	if g1c != [3, 1, 1, 1, 1, 1, 1, 1]:
		print("SY28d: G1c raid levers %s, want [3, 1, 1, 1, 1, 1, 1, 1]" % [g1c])
		fails += 1
	if Array((cfg.w2_talents.get("QUICK", {}) as Dictionary).get("raid_effect_ids", [])) != ["G_QUICK"]:
		print("SY28d: QUICK DRAW raid effect is not G_QUICK")
		fails += 1
	print("SY28 wheel2 schema fails (expect 0): ", fails)
	return fails


func _sy27_fast_tag() -> int:
	var fails := 0
	var K: RaidContent = RaidContent.shared()
	for uid in K.units:
		var u: BUnitData = K.units[uid] as BUnitData
		if u.fast != (uid == "B"):
			print("SY27: unit %s fast=%s, only B is FAST" % [uid, u.fast])
			fails += 1
	if K.raid_rules().unit_tags.get("skeet_tags", []) != ["FLYING", "FAST"]:
		print("SY27: unit_tags.skeet_tags is not [FLYING, FAST]")
		fails += 1
	return fails


## SY33 (prototype C6b, rule 8): the pod (split) and the marker (orbit) are offered only with the lever (n6b), each with exactly its one effect flag.
func _sy33_weapon_c6b() -> int:
	var fails := 0
	var K: RaidContent = RaidContent.shared()
	var want: Dictionary = {"POD": "split", "ORBIT": "orbit"}
	for wid in want:
		var w: BWeaponData = K.weapons.get(wid) as BWeaponData
		if w == null:
			print("SY33: weapon %s missing" % wid)
			fails += 1
			continue
		var other: String = "orbit" if wid == "POD" else "split"
		if not w.n6b or w.n6 or not bool(w.get(String(want[wid]))) or bool(w.get(other)):
			print("SY33 weapon %s: n6b / its one effect flag %s wrong" % [wid, want[wid]])
			fails += 1
	return fails


## SY24 (prototype C6, rule 8): the eight weapons offered only with the lever (n6), each with exactly one effect flag; the class roles at the lever.
func _sy24_weapon_c6() -> int:
	var fails := 0
	var K: RaidContent = RaidContent.shared()
	var want: Dictionary = {"EMP": "disrupt", "WORMP": "corrupt", "GAUSS": "pline", "SONIC": "aura", "CRYO": "cryo", "THERM": "trap", "TESLA": "jump", "PRISM": "ramp"}
	var flags: Array = ["disrupt", "corrupt", "pline", "aura", "cryo", "trap", "jump", "ramp"]
	for wid in want:
		var w: BWeaponData = K.weapons.get(wid) as BWeaponData
		if w == null:
			print("SY24: weapon %s missing" % wid)
			fails += 1
			continue
		var n: int = 0
		for f in flags:
			if bool(w.get(f)):
				n += 1
		if not w.n6 or n != 1 or not bool(w.get(String(want[wid]))):
			print("SY24 weapon %s: n6 / its one effect flag %s wrong" % [wid, want[wid]])
			fails += 1
	var th: BWeaponData = K.weapons.get("THERM") as BWeaponData
	if th != null and th.tdmg <= 0:
		print("SY24: THERM has no trap damage")
		fails += 1
	var cc: Dictionary = {"SAPPER": "TRAP", "HACKER": "RATE"}
	for cid in cc:
		var c: BClassData = TakeoverContent.shared().classes.get(cid) as BClassData
		if c == null or not c.class_roles_c6.has(String(cc[cid])):
			print("SY24 class %s: class_roles_c6 lacks %s" % [cid, cc[cid]])
			fails += 1
	return fails


## SY22 (C4) as G2 left it (SY29): no implant row carries a raid half; every row is scope NETRUN, applies_to NETRUN, carrier ONE_OPERATIVE,
## with the pre-G2 price (`price_credits_old`), the base price the G2 table sorts by (`price_base`) and a G2 price 32..45 at the shipped levers.
func _sy22_implant_halves() -> int:
	var fails := 0
	var K: TakeoverContent = TakeoverContent.shared()
	var lo: int = 1000
	var hi: int = 0
	var fw_only: int = 0
	for id in K.implants:
		var d: BImplantData = K.implants[id] as BImplantData
		if d.fw_only:  # FWB34: the nine four-wedge implants have no carrier / pre-G2 price (placeholder price 32, designer to confirm)
			fw_only += 1
			continue
		if d.scope != "NETRUN" or d.applies_to != PackedStringArray(["NETRUN"]) or d.carrier != "ONE_OPERATIVE":
			print("SY29 implant %s is not scope NETRUN, applies_to NETRUN, carrier ONE_OPERATIVE" % id)
			fails += 1
		if d.price_credits_old <= 0 or d.price_base <= 0 or d.price_base > d.price_credits_old:
			print("SY29 implant %s lacks its pre-G2 price or its base price" % id)
			fails += 1
		lo = mini(lo, d.price_credits)
		hi = maxi(hi, d.price_credits)
	if K.implants.size() != 54 + fw_only or fw_only != 9 or lo != K.lv("implPriceLo") or hi != K.lv("implPriceHi"):
		print("SY29: %d implants priced %d..%d, want 54 (+ 9 fw_only) priced implPriceLo..implPriceHi" % [K.implants.size(), lo, hi])
		fails += 1
	return fails


## SY35 (PGA2 Q5 / Q3, CORPACT): BCardData.tags (the card tags the engine reads, equal to ops_tags without the ops-only `answer` marker), BImplantData
## trigger + text_old (exactly the six trigger implants carry a trigger and an old text), the levers implTrig2 / corpAllAct, and the removed fields
## (BImplantData raid_half / raid_hook / text_full, BTalentData faces / grows, BCellDoctrineData effects_old) are gone.
func _sy35_pga2_schema() -> int:
	var fails := 0
	var K: TakeoverContent = TakeoverContent.shared()
	var six: Array = []
	for id in K.implants:
		var d: BImplantData = K.implants[id] as BImplantData
		if d.trigger != "":
			six.append(String(id))
			if d.text_old == "":
				print("SY35 implant %s states a trigger but keeps no old text" % id)
				fails += 1
	IdSort.sort_ids(six)
	if six != ["CORTEX", "DEEPWELL", "DOSSIERCHIP", "EMITTER", "PLATED", "THORNCOAT"]:
		print("SY35: the trigger implants are %s, want the six of PGA2 Q3" % str(six))
		fails += 1
	for id in K.cards:
		var c: BCardData = K.cards[id] as BCardData
		for t in c.ops_tags:
			if t != TakeoverEffects.TAG_ANSWER and not c.tags.has(t):
				print("SY35 card %s: ops tag %s is not in its tags" % [id, t])
				fails += 1
	for pair in [[BImplantData, ["raid_half", "raid_hook", "text_full"]], [BTalentData, ["faces", "grows"]], [BCellDoctrineData, ["effects_old"]]]:
		var names: Array = []
		for p in (pair[0] as GDScript).get_script_property_list():
			names.append(String(p["name"]))
		for gone in pair[1]:
			if names.has(gone):
				print("SY35: %s still has the removed field %s" % [(pair[0] as GDScript).get_global_name(), gone])
				fails += 1
	if K.lv("implTrig2") != 1 and K.lv("implTrig2") != 0 or K.lv("corpAllAct") < 0:
		print("SY35: implTrig2 / corpAllAct are not on/off levers")
		fails += 1
	return fails


## SY30 (G3, ENGINE_ORDER AG): the class bench assists (4 rows + the TRAINER row, tag vocabulary) and the lever numbers.
func _sy30_assists() -> int:
	var fails := 0
	var v: BTagVocabData = load("res://content/b/tag_vocab/b_tag_vocab.tres") as BTagVocabData
	var classes: Array = []
	for r in v.assist_rows:
		classes.append(String((r as Dictionary)["class"]))
		if (r as Dictionary)["object_type"] != "ASSIST" or (r as Dictionary)["lever"] != "assist2" or (r as Dictionary)["riders"].size() != 3:
			print("SY30: assist row %s is not an ASSIST on lever assist2 with 3 riders" % [(r as Dictionary)["id"]])
			fails += 1
	IdSort.sort_ids(classes)
	if classes != ["FIXER", "GUNNER", "HACKER", "SAPPER"]:
		print("SY30: assist classes %s" % [classes])
		fails += 1
	if String(v.assist_trainer.get("major", "")) != "TRAINER":
		print("SY30: assist_trainer row missing")
		fails += 1
	var cc: BCampaignConfigData = load("res://content/config/b_campaign_config.tres") as BCampaignConfigData
	var rc: BRaidConfigData = load("res://content/config/b_raid_config.tres") as BRaidConfigData
	var got: Array = [cc.assist2, cc.assist_uses, cc.assist_trainer, cc.assist_hit, cc.assist_guard, cc.assist_mend, cc.assist_draw, cc.assist_jam,
		cc.assist_raid_hit, cc.assist_bank_off, cc.assist_act, rc.as_jam, rc.as_shot, rc.as_bank, rc.as_mend, rc.as_act]
	if got != [1, 1, 2, 4, 4, 2, 1, 2, 4, 2, 1, 2, 4, 2, 2, 1]:
		print("SY30: assist levers %s" % [got])
		fails += 1
	print("SY30 assists schema fails (expect 0): ", fails)
	return fails


## FWB1: the four-wedge schemas (fw_*): the shipped config and every generated resource validate; a bad config, enemy and card are refused by name.
func _fwb1_fw_schemas() -> int:
	var fails := 0
	var c: FwContent = FwContent.load_dir("res://content/fourwedge/")
	print("FWB1 shipped four-wedge config errors (expect 0): ", c.cfg.validate() if c.cfg != null else "missing")
	if c.cfg == null or c.cfg.validate().size() != 0 or c.enemies.size() != 18 or c.cards.size() != 87 or c.boss == null or c.boss.validate().size() != 0: return fails + 1   # FWB37: AUTOCLAVE and fw_boss.tres; FWB38: the five racks (18 enemies)
	var bad: FwConfigData = c.cfg.duplicate(true)
	bad.rar_c += 1
	if not ",".join(bad.validate()).contains("rarity"): fails += 1
	for lever in ["paint", "bootstrap", "overdrive", "battery", "haywire", "haywire_needle", "firestorm", "blackout", "counter", "short_circuit", "feedback", "deadline", "amplifier", "spoils", "lifeline", "focus", "follow", "momentum", "hot", "probe", "cascade", "sterile", "boot_jam", "boot_jam_needle", "exposed", "weakened", "exploit", "side_effect", "dead_hand", "dead_air", "suite", "uq_pay", "first_strike", "first_strike_cut", "fragile_hp", "fragile_turns", "wildfire", "corp_hp", "echo_hp", "strike_hp", "harden", "double_tap_enr", "nexus_cost", "brand", "brand_weak", "twin_hand", "thorns"]:
		if int(c.cfg.get(lever)) <= 0:
			print("FWB3 lever not imported: ", lever)
			fails += 1
	var e: FwEnemyData = (c.enemies["intake"] as FwEnemyData).duplicate(true)
	e.walls = PackedInt32Array([99])
	if not ",".join(e.validate()).contains("wall slot"): fails += 1
	var k: FwCardData = (c.cards["AMP"] as FwCardData).duplicate(true)
	k.plays_as = "bogus"
	if not ",".join(k.validate()).contains("plays_as"): fails += 1
	for card in c.cards.values():
		fails += (card as FwCardData).validate().size()
	# FWB11: perk rows (talents, implants, signatures, uniques): all 151 validate, 105 are FIGHT rules (v24), a bad kind is refused by name
	var fight_rows: int = 0
	for pk in c.perks.values():
		fails += (pk as FwPerkData).validate().size()
		if (pk as FwPerkData).state == FwPerkData.STATE_FIGHT:
			fight_rows += 1
	if c.perks.size() != 151 or fight_rows != 105 or c.families.size() != 12: fails += 1
	var bp: FwPerkData = (c.perks["EXEC"] as FwPerkData).duplicate(true)
	bp.kind = "bogus"
	if not ",".join(bp.validate()).contains("kind"): fails += 1
	# FWB13: a unique row names its card and the cost's timing; the 14 uniques are CARD rows whose card exists (rarity Q), GLITCH is rarity J
	var up: FwPerkData = (c.perks["U_BLOCK"] as FwPerkData).duplicate(true)
	up.cost_when = "never"
	if not ",".join(up.validate()).contains("cost applies"): fails += 1
	var uq_rows: int = 0
	for pk in c.perks.values():
		if (pk as FwPerkData).kind == "UNIQUE":
			uq_rows += 1
			if not c.cards.has((pk as FwPerkData).card) or (c.cards[(pk as FwPerkData).card] as FwCardData).rarity != "Q": fails += 1
	if uq_rows != 14 or not c.cards.has("GLITCH") or (c.cards["GLITCH"] as FwCardData).rarity != "J": fails += 1
	# FWB36 (v25): one `guide` enemy; the guide row validates and names it; a play step with no card is refused by name
	var guides: int = 0
	for en in c.enemies.values():
		guides += 1 if (en as FwEnemyData).guide else 0
	if guides != 1 or c.guide == null or c.guide.validate().size() != 0 or not c.enemies.has(c.guide.enemy) or not (c.enemies[c.guide.enemy] as FwEnemyData).guide: return fails + 1
	var gd: FwGuideData = c.guide.duplicate(true)
	gd.steps = [{"do": "play", "at": "card", "line": "x", "pre": []}]
	if not ",".join(gd.validate()).contains("needs a card"): fails += 1
	return fails


## FWB9: the street / four-wedge seam config (FwSeamConfigData): the shipped one validates against the shipped content and ships OFF;
## an unknown switch value, enemy, integrity scale below 1 or starter card is refused by name (FWB14: the integrity scale is a lever, 15).
func _fwb9_seam_config() -> int:
	var fails := 0
	var c: FwContent = FwContent.load_dir("res://content/fourwedge/")
	var cfg: FwSeamConfigData = load(FwSeamConfigData.CONFIG_PATH) as FwSeamConfigData
	print("FWB9 shipped seam config errors (expect 0): ", cfg.check(c) if cfg != null else "missing")
	if cfg == null or cfg.check(c).size() != 0 or cfg.netrun_fight != FwSeamConfigData.FIGHT_FOUR_WEDGE or not cfg.shop_goods:
		return fails + 1
	var changes := FwCardChangesData.shipped()
	print("four-wedge card changes errors (expect 0): ", changes.check(c) if changes != null else "missing")
	if changes == null or changes.check(c).size() != 0:
		return fails + 1
	var wrong := changes.duplicate(true) as FwCardChangesData
	wrong.quick_powers.append("SPIKE")
	if not ",".join(wrong.check(c)).contains("SPIKE"):
		print("four-wedge card changes did not refuse SPIKE")
		fails += 1
	var bad: FwSeamConfigData = cfg.duplicate(true)
	bad.netrun_fight = "waves"
	bad.enemy_default = "nobody"
	bad.elite_integrity_malus = 15
	bad.integrity_scale = 0
	bad.win_credits = -1
	bad.health_step = 0
	bad.starter_deck = PackedStringArray(["NOCARD"])
	var why: String = ",".join(bad.check(c))
	for w in ["netrun_fight", "nobody", "integrity_scale", "NOCARD", "elite_integrity_malus", "win_credits", "health_step"]:
		if not why.contains(w):
			print("FWB9 seam config did not refuse: ", w)
			fails += 1
	return fails


## FWB16: FwLootConfigData (hand-made, content/config/fw_loot_config.tres): the shipped one checks clean against the four-wedge content, has a
## row per enemy and pays 60 / 30 / 10 and 30 / 45 / 25; a breakdown that does not sum to 100, an unknown enemy, a status card, a negative weight
## and a table that empties an enemy are refused by name.
func _fwb16_loot_config() -> int:
	var fails := 0
	var c: FwContent = FwContent.load_dir("res://content/fourwedge/")
	var cfg: FwLootConfigData = load(FwLootConfigData.CONFIG_PATH) as FwLootConfigData
	print("FWB16 shipped loot config errors (expect 0): ", cfg.check(c) if cfg != null else "missing")
	if cfg == null or cfg.check(c).size() != 0 or cfg.tables.size() != c.enemies.size() - 2:   # FWB36: the guided wheel pays no loot; FWB37: nor does the HQ boss
		return fails + 1
	if int(cfg.rarity_normal["C"]) != 60 or int(cfg.rarity_elite["R"]) != 25:
		fails += 1
	var bad: FwLootConfigData = cfg.duplicate(true)
	bad.rarity_normal = {"C": 50, "U": 30, "R": 10}
	bad.tables["nobody"] = {}
	bad.tables["purge"] = {"TOXIN": 2, "AMP": -1}
	var why: String = ",".join(bad.check(c))
	for w in ["rarity_normal sums", "nobody", "TOXIN", "AMP"]:
		if not why.contains(w):
			print("FWB16 loot config did not refuse: ", w)
			fails += 1
	var none: FwLootConfigData = cfg.duplicate(true)
	none.default_weight = 0
	if not ",".join(none.check(c)).contains("has no card"):
		fails += 1
	return fails


## FWB12: FwCampaignMapData (generated by tools/import_fw): the shipped table checks clean against the four-wedge content and covers
## every wheel2 sticker and the 54 Campaign B implants; an empty table and a target that is no perk row are refused.
func _fwb12_campaign_map() -> int:
	var fails := 0
	var c: FwContent = FwContent.load_dir("res://content/fourwedge/")
	var m: FwCampaignMapData = load(FwCampaignMapData.MAP_PATH) as FwCampaignMapData
	print("FWB12 campaign map errors (expect 0): ", m.check(c) if m != null else "missing")
	if m == null or m.check(c).size() != 0:
		return fails + 1
	if m.talents.size() != BTalentWheelConfigData.shipped().w2_talents.size() or m.implants.size() != TakeoverContent.shared().implants.size():
		fails += 1
	if not ",".join(FwCampaignMapData.new().validate()).contains("both needed"):
		fails += 1
	var bad: FwCampaignMapData = m.duplicate(true)
	bad.talents["EXEC"] = "NO_ROW"
	if not ",".join(bad.check(c)).contains("NO_ROW"):
		fails += 1
	return fails


func _raid_board_look() -> int:
	var fails := 0
	var lk: RaidBoardLookData = load(RaidBoardLookData.CONFIG_PATH)
	if lk == null or not lk.validate().is_empty():
		fails += 1
	if lk != null and (not lk.has_list(&"STEP") or lk.list(&"FLASHOVER").is_empty()):  # the lists are in content/config/raid_shots
		fails += 1
	var bad := RaidBoardLookData.new()
	bad.ground = PackedColorArray()
	bad.metre = 0.0
	print("Raid board look, bad values (expect 2): ", bad.validate().size())
	if bad.validate().size() != 2:
		fails += 1
	return fails


func _level_way_look() -> int:
	var fails := 0
	var lk := LevelWayLookData.shipped()
	if lk == null or not lk.validate().is_empty():
		fails += 1
	var bad := LevelWayLookData.new()
	bad.home = 0.0
	bad.print_over = Vector2.ONE
	print("Level way look, bad values (expect 2): ", bad.validate().size())
	if bad.validate().size() != 2:
		fails += 1
	return fails


func _root_way_look() -> int:
	var fails := 0
	var lk := RootWayLookData.shipped()
	if lk == null or not lk.validate().is_empty():
		fails += 1
	var bad := RootWayLookData.new()
	bad.slam = 0.0
	bad.house = Vector2.ONE
	print("Root way look, bad values (expect 2): ", bad.validate().size())
	if bad.validate().size() != 2:
		fails += 1
	return fails


func _levels_config() -> int:
	var fails := 0
	var cfg: BLevelsConfigData = load(BLevelsConfigData.CONFIG_PATH)
	if cfg == null or not cfg.validate().is_empty():
		fails += 1
	var bad := BLevelsConfigData.new()
	bad.levels_won = -1
	bad.level_max = 0
	print("Levels config, bad values (expect 2): ", bad.validate().size())
	if bad.validate().size() != 2:
		fails += 1
	return fails


func _raid_end_look() -> int:
	var fails := 0
	var lk: RaidEndLookData = load("res://content/config/raid_end_look.tres")
	if lk == null or not lk.validate().is_empty():
		fails += 1
	var bad := RaidEndLookData.new()
	bad.site_size = Vector2.ZERO
	bad.bay = 0.0
	print("Raid end look, bad values (expect 2): ", bad.validate().size())
	if bad.validate().size() != 2:
		fails += 1
	return fails


func _city_news_look() -> int:
	var lk: CityNewsLookData = load(CityNewsLookData.CONFIG_PATH)
	var bad := CityNewsLookData.new()
	bad.heat = 0.0
	print("City news look, bad values (expect 1): ", bad.validate().size())
	return (0 if lk != null and lk.validate().is_empty() else 1) + (0 if bad.validate().size() == 1 else 1)


## OpeningLookData (a new tier, their HQ opens): the shipped one validates, a beat that ends before it begins is refused.
func _opening_look() -> int:
	var lk: OpeningLookData = load(OpeningLookData.CONFIG_PATH)
	var bad := OpeningLookData.new()
	bad.back = Vector2(1.0, 0.5)
	print("Opening look, bad values (expect 1): ", bad.validate().size())
	return (0 if lk != null and lk.validate().is_empty() else 1) + (0 if bad.validate().size() == 1 else 1)


## RunEndLookData (how a run ends): the shipped one validates, bad values are refused by name.
func _run_end_look() -> int:
	var fails := 0
	var lk := load(RunEndLookData.PATH) as RunEndLookData
	if lk == null or not lk.validate().is_empty():
		fails += 1
	var bad := RunEndLookData.new()
	bad.times = {"taken": {"photo": [1.0, 0.5]}}
	bad.core_low = Vector2(1.5, 60.0)
	bad.core_lens = 0.0
	print("Run end look, bad values (expect 5): ", bad.validate().size())
	if bad.validate().size() != 5:
		fails += 1
	return fails


func _edge_look() -> int:
	var fails := 0
	var lk: EdgeLook = load("res://content/config/edge_look.tres")
	if lk == null or not lk.validate().is_empty():
		fails += 1
	var bad := EdgeLook.new()
	bad.haze = PackedColorArray()
	bad.longest_step = 0.0
	print("Edge look, bad values (expect 2): ", bad.validate().size())
	if bad.validate().size() != 2:
		fails += 1
	return fails


func _genome_core_look() -> int:
	var fails := 0
	var lk: GenomeCoreLookData = load(GenomeCoreLookData.CONFIG_PATH)
	if lk == null or not lk.validate().is_empty():
		fails += 1
	var bad := GenomeCoreLookData.new()  # no light
	bad.reach = 0.0
	print("Genome Core look, bad values (expect 2): ", bad.validate().size())
	if bad.validate().size() != 2:
		fails += 1
	return fails


func _city_view_look() -> int:
	var fails := 0
	var lk: CityViewLookData = load(CityViewLookData.CONFIG_PATH)
	if lk == null or not lk.validate().is_empty():
		fails += 1
	var bad := CityViewLookData.new()
	bad.fly_seconds = 0.0
	bad.heat_bar = Rect2(340, 22, 700, 20)
	print("City view look, bad values (expect 2): ", bad.validate().size())
	if bad.validate().size() != 2:
		fails += 1
	return fails


func _hq_edge_look() -> int:
	var fails := 0
	var lk: HqEdgeLookData = load("res://content/config/hq_edge_look.tres")
	if lk == null or not lk.validate().is_empty():
		fails += 1
	var bad := HqEdgeLookData.new()
	bad.way_in = Vector2(2.0, 1.0)
	bad.knock_px = 0.0
	print("HQ edge look, bad values (expect 2): ", bad.validate().size())
	if bad.validate().size() != 2:
		fails += 1
	return fails


func _raid_at_hand_look() -> int:
	var fails := 0
	var lk: RaidAtHandLook = load("res://content/config/raid_at_hand_look.tres")
	if lk == null or not lk.validate().is_empty():
		fails += 1
	var bad := RaidAtHandLook.new()
	bad.line = Vector2(1.0, 1.0)
	bad.ends = 1.0
	print("Raid at hand look, bad values (expect 2): ", bad.validate().size())
	if bad.validate().size() != 2:
		fails += 1
	return fails


func _raid_over_look() -> int:
	var fails := 0
	var lk: RaidOverLook = load("res://content/config/raid_over_look.tres")
	if lk == null or not lk.validate().is_empty():
		fails += 1
	var bad := RaidOverLook.new()
	bad.home = Vector2(1.0, 1.0)
	bad.dies = Vector2(0.2, 1.0)
	bad.pace_again = 0.5
	bad.scar = Vector2(0.5, 1.9)
	print("Raid over look, bad values (expect 4): ", bad.validate().size())
	if bad.validate().size() != 4:
		fails += 1
	return fails


func _world() -> int:
	var fails := 0
	var lk: WorldLookData = load(WorldLookData.CONFIG_PATH)
	var layer: WorldCityLayerData = load(WorldCityLayerData.CONFIG_PATH)
	if lk == null or not lk.validate().is_empty() or layer == null or not layer.validate().is_empty():
		fails += 1
	var bad := WorldLookData.new()
	bad.houses = Vector2(100, 200)
	bad.build_ms = 0.0
	var bad_layer := WorldCityLayerData.new()
	bad_layer.gone = PackedInt32Array([5])
	print("World, bad values (expect 3): ", bad.validate().size() + bad_layer.validate().size())
	if bad.validate().size() + bad_layer.validate().size() != 3:
		fails += 1
	return fails


func _raid_to_posts_look() -> int:
	var fails := 0
	var lk: RaidToPostsLook = load("res://content/config/raid_to_posts_look.tres")
	if lk == null or not lk.validate().is_empty():
		fails += 1
	var bad := RaidToPostsLook.new()
	bad.light = Vector2(0.5, 0.5)
	bad.tilt = 9.0
	print("To the posts look, bad values (expect 2): ", bad.validate().size())
	if bad.validate().size() != 2:
		fails += 1
	return fails


func _title_city_look() -> int:
	var fails := 0
	var lk: TitleCityLook = load(TitleCityLook.CONFIG_PATH)
	if lk == null or not lk.validate().is_empty():
		fails += 1
	var bad := TitleCityLook.new()  # an eye in the Core, no lens
	bad.core_eye = bad.core
	bad.lens = 0.0
	print("Title city look, bad values (expect 2): ", bad.validate().size())
	if bad.validate().size() != 2:
		fails += 1
	return fails


func _first_night_look() -> int:
	var fails := 0
	var lk: FirstNightLookData = load(FirstNightLookData.CONFIG_PATH)
	if lk == null or not lk.validate().is_empty():
		fails += 1
	var bad := FirstNightLookData.new()
	bad.up_seconds = 0.0
	bad.house = PackedFloat32Array()
	print("First night look, bad values (expect 2): ", bad.validate().size())
	if bad.validate().size() != 2:
		fails += 1
	return fails


func _practice_look() -> int:
	var fails := 0
	var lk: PracticeLookData = load(PracticeLookData.CONFIG_PATH)
	if lk == null or not lk.validate().is_empty():
		fails += 1
	var bad := PracticeLookData.new()
	bad.in_seconds = 0.0
	bad.eye_back = bad.deep
	print("Practice look, bad values (expect 2): ", bad.validate().size())
	return fails + (0 if bad.validate().size() == 2 else 1)


## RaidBGroundData (the ground of the slow-burn raid): the shipped numbers validate, bad ones are refused by name.
func _raid_b_ground() -> int:
	var fails := 0
	var d: RaidBGroundData = load(RaidBGroundData.CONFIG_PATH)
	if d == null or not d.validate().is_empty():
		fails += 1
	var bad := RaidBGroundData.new()
	bad.way = Vector2i(18, 12)
	bad.nearest = 0
	print("Ground of the raid, bad values (expect 2): ", bad.validate().size())
	if bad.validate().size() != 2:
		fails += 1
	return fails


## RaidBAfterData (what stays after a raid, what is bought for one): the shipped numbers validate, bad ones are refused by name.
func _raid_b_after() -> int:
	var fails := 0
	var d: RaidBAfterData = load(RaidBAfterData.CONFIG_PATH)
	if d == null or not d.validate().is_empty():
		fails += 1
	var bad: RaidBAfterData = d.duplicate()
	bad.plays = 0
	bad.trap = Vector3i(0, 10, 2)
	bad.on_corner = PackedStringArray(["TOWER"])
	bad.carried = 0
	bad.site_picks = PackedInt32Array()
	bad.upgrade_class = {"NOTHING": "FIXER"}
	print("After the raid, bad values (expect 6): ", bad.validate().size())
	if bad.validate().size() != 6:
		fails += 1
	return fails


## RaidBData (the numbers of the slow-burn raid), its classes, combos and talents: what is shipped validates, bad values are refused.
func _raid_b() -> int:
	var fails := 0
	var d: RaidBData = load(RaidBData.CONFIG_PATH)
	if d == null or not d.validate().is_empty():
		fails += 1
	var bad: RaidBData = d.duplicate()
	bad.smash = 0
	bad.haggle = -1
	bad.wall_worth = 0
	bad.troopers = PackedInt32Array([3])
	bad.trap_reach = {"JAM": 0}
	bad.crew_texts = {"PACK": ""}
	var nobody := RaidBClassData.new()
	var nothing := RaidBComboData.new()
	nothing.n = PackedInt32Array([1, 2])
	var idle := RaidBTalentData.new()
	idle.kind = "TRUCK"
	print("The slow-burn raid, bad values (expect 9, 2, 2, 2): ", bad.validate().size(), ", ", nobody.validate().size(), ", ", nothing.validate().size(), ", ", idle.validate().size())
	if bad.validate().size() != 9 or nobody.validate().size() != 2 or nothing.validate().size() != 2 or idle.validate().size() != 2:
		fails += 1
	return fails
