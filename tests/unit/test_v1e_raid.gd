extends GutTest
## V1e (raid fixes from critic r10, tier fast): the story raid teaches the sentry (a re-rolled draw from its own stream, forecast == playout),
## the CITY LOST header reads config, the ghost warning needs a BREACHED outcome or a forced Core raid, the RESPONSE step is always offered on the
## story raid, the useless-sentry reason is true, a LOCKED plan names its lever, the aftermath lists the Heat by cause.

const SEEDS := 50
const HQ := "res://scenes/hq/hq_scene.tscn"

var _saved_slot: String


func before_each() -> void:
	AudioDirector.muted = true
	_saved_slot = RunManager.save_slot
	RunManager.save_slot = "gut_v1e_raid"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()


func after_each() -> void:
	RunManager.next_campaign_model = &""
	Dialogue.clear()
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = _saved_slot
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


## A fresh v2 Solace campaign with three claimed districts around home and the story raid pending (the demo's setup).
func _story_campaign(seed_n: int, source: int = RC.RaidTriggerSource.STORY) -> CampaignState:
	RunManager.next_campaign_model = &"waves"
	RunManager.new_campaign(seed_n)
	var c := RunManager.campaign
	var corp := RunManager.corporation
	var cfg := RunManager.config()
	var ring: Array[StringName] = []
	for l in corp.city_grid.get_site(corp.city_grid.home_site_id).links:
		ring.append(l)
	IdSort.sort_ids(ring)
	for id in ring.slice(0, 3):
		var run := RunState.new()
		run.site_id = id
		CampaignRules.on_run_completed(c, corp, cfg, run)
		CampaignRules.claim(c, corp, cfg, RunManager.lookup(), id, &"relay")
	c.pending_raids.clear()
	c.pending_raids.append({"raid_id": "raid_claim", "source": source, "site_id": "", "corporation": "solace", "model": "tide", "cadence": SolaceTideCampaign.REASON_STORY})
	return c


func _flow_at_plan(c: CampaignState, cfg: CampaignConfigData = null) -> TideRaidFlow:
	var f := TideRaidFlow.open(c, RunManager.corporation, cfg if cfg != null else RunManager.config(), RunManager.pending_raid())
	f.advance()
	f.advance()
	return f


# --------------------------------------------------------------------------------------------- 3: the story raid teaches sentries
func test_the_story_raid_is_dealt_so_two_sentries_change_the_tier_and_forecast_equals_playout() -> void:
	var changed := 0
	var ghost_needed := 0
	var played := 0
	for seed_n in range(1, SEEDS + 1):
		var c := _story_campaign(seed_n)
		var r := SolaceTideRaid.open(c, RunManager.corporation, RunManager.config(), c.pending_raids[0])
		var b := SolaceTideTally.best_sentry_plan(r.ctx, r.st, RunManager.config().story_raid_teach_sentries)
		if int(b["best"]) < int(b["base"]):
			changed += 1
			# forecast == playout for that plan on the raid's real draw
			var place: Dictionary = b["plan"]
			var a := int(r.ctx.draw["real_a"])
			var h := int(r.ctx.draw["hunter_real"])
			var res := SolaceTideRules.play(r.ctx, r.st, place, ["HOLD"], a, h)
			for row in SolaceTideRules.forecast(r.ctx, r.st, place, ["HOLD"]):
				if int(row["a"]) == a and int(row["hunter"]) == h:
					assert_eq(String(row["tier"]), String(res["tier"]), "seed %d: forecast tier == playout tier" % seed_n)
					assert_eq((row["result"]["state"] as SolaceTideState).home, (res["state"] as SolaceTideState).home, "seed %d: forecast HOME == playout HOME" % seed_n)
					played += 1
		if bool(b["breached"]) or r.st.forced_home > 0:
			ghost_needed += 1
	gut.p("V1e story raid over %d seeds: a 2-sentry plan changes the tier in %d (%d %%), the ghost is required in %d (%d %%)" % [SEEDS, changed, changed * 100 / SEEDS, ghost_needed, ghost_needed * 100 / SEEDS])
	assert_gte(changed * 100, 80 * SEEDS, "a 2-sentry plan changes the forecast tier in at least 80 % of seeds")
	assert_lte(ghost_needed * 100, 20 * SEEDS, "the ghost is required in at most 20 % of seeds")
	assert_gt(played, 0, "the real draw was checked")


func test_the_story_draw_is_deterministic_and_only_the_story_raid_is_rerolled() -> void:
	var c := _story_campaign(5)
	var a := SolaceTideRaid.open(c, RunManager.corporation, RunManager.config(), c.pending_raids[0])
	var b := SolaceTideRaid.open(c, RunManager.corporation, RunManager.config(), c.pending_raids[0])
	assert_eq(str(a.ctx.draw), str(b.ctx.draw), "the same story raid draws the same lines")
	assert_eq(a.ctx.hand, b.ctx.hand, "and the same hand")
	# A claim-triggered raid keeps the plain first draw from the raid stream.
	for seed_n in [3, 7, 11]:
		var c2 := _story_campaign(seed_n, RC.RaidTriggerSource.TERRITORY_CLAIM)
		var r := SolaceTideRaid.open(c2, RunManager.corporation, RunManager.config(), c2.pending_raids[0])
		var rng := SolaceTideCampaign.raid_streams(c2.campaign_seed, 0)
		var board := SolaceTideCampaign.board_for(RunManager.corporation, RunManager.config())
		var plain := SolaceTideRules.draw_lines(board, r.st, RunManager.config(), rng)
		assert_eq(str(r.ctx.draw), str(plain), "seed %d: a non-story raid is never re-rolled" % seed_n)
	# With the re-roll off the story raid is the plain draw too.
	var off := RunManager.config().duplicate() as CampaignConfigData
	off.story_raid_teach_tries = 0
	var c3 := _story_campaign(5)
	var r0 := SolaceTideRaid.open(c3, RunManager.corporation, off, c3.pending_raids[0])
	var plain0 := SolaceTideRules.draw_lines(SolaceTideCampaign.board_for(RunManager.corporation, off), r0.st, off, SolaceTideCampaign.raid_streams(c3.campaign_seed, 0))
	assert_eq(str(r0.ctx.draw), str(plain0), "tries 0: the first draw stands")


func test_the_story_raid_always_offers_its_response_step() -> void:
	for seed_n in [1, 2, 3, 4]:
		var c := _story_campaign(seed_n)
		var f := _flow_at_plan(c)
		assert_true(f.is_story())
		assert_true(f.to_forecast())
		var go := f.launch()
		if go == "confirm":
			go = f.launch()
		assert_eq(go, "launched")
		assert_false(f.fast, "seed %d: the story raid never skips the RESPONSE" % seed_n)
		f.reveal_done()
		assert_eq(f.phase, TideRaidFlow.Phase.RESPONSE)
		var holds := false
		for g in f.groups:
			holds = holds or String(g["members"][0]["head"]) == TideRaidFlow.HOLD
		assert_true(holds, "seed %d: HOLD is offered" % seed_n)


# --------------------------------------------------------------------------------------------- 1: the CITY LOST header
func test_the_city_lost_header_reads_the_config_count_and_ignores_doses() -> void:
	var c := _story_campaign(1)
	var cfg := RunManager.config()
	var f := _flow_at_plan(c)
	assert_eq(int(f.hud()["lost_at"]), cfg.city_lost_infected_at, "the HUD carries the v2 line")
	var hq: Control = load(HQ).instantiate()
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	holder.add_child(hq)
	hq.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames()
	hq.show_raid()
	await _frames()
	var screen: TideRaidScreen = hq.tide_screen
	assert_not_null(screen)
	for _i in 4:
		if screen.flow.phase == TideRaidFlow.Phase.PLAN:
			break
		screen.cont()
		await _frames()
	assert_eq(screen.flow.phase, TideRaidFlow.Phase.PLAN)
	var found := ""
	var stack: Array = [screen]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label and String((n as Label).text).begins_with("CITY LOST at"):
			found = (n as Label).text
		stack.append_array(n.get_children())
	if found == "":  # the header folds into a warning when one INFECTED card from the line
		assert_true(screen.flow.loss_margin() <= 1)
	else:
		assert_eq(found, "CITY LOST at %d" % cfg.city_lost_infected_at, "the header equals config, not healthy + 1")
	assert_ne(int(screen.flow.hud()["healthy"]) + 1, cfg.city_lost_infected_at, "the old rule would have shown another number")


# --------------------------------------------------------------------------------------------- 2: the ghost warning
func test_the_ghost_warning_needs_a_breached_outcome_or_a_forced_core_raid() -> void:
	var c := _story_campaign(1)
	var f := _flow_at_plan(c)
	assert_gt(f.raid.st.ghost, 0, "the kit has a charge")
	f.raid.st.forced_home = 0
	f.raid.st.home = f.raid.st.home_max
	f._fc_key = ""
	assert_gt(f.min_home(f.forecast()), 0, "HOME stands on every outcome")
	assert_lt(f.min_home(f.forecast()), f.raid.st.home, "but takes damage on some")
	assert_true(f.ghost_warning().is_empty(), "DAMAGED is not a fall: no warning")
	f.raid.st.home = 1
	f._fc_key = ""
	assert_lte(f.min_home(f.forecast()), 0, "HOME is breached on some outcome")
	assert_false(f.ghost_warning().is_empty(), "BREACHED: the warning shows")
	assert_false(bool(f.ghost_warning()["core"]))
	f.raid.st.home = f.raid.st.home_max
	f.raid.st.forced_home = 10
	f._fc_key = ""
	var w := f.ghost_warning()
	assert_false(w.is_empty(), "a forced Core raid whose hit lands warns")
	assert_true(bool(w["core"]), "with the Core wording")


# --------------------------------------------------------------------------------------------- 4: reasons
func test_the_same_reason_is_only_true_when_another_guard_stands() -> void:
	var c := _story_campaign(2)
	var f := _flow_at_plan(c)
	var chk := {"useless": true, "why": "same", "card_type": "D", "beam_types": ["D"]}
	f.raid.place["sentries"] = {}
	assert_false(f.useless_reason(chk, &"s1").contains("another guard"), "no guard placed: not 'another guard'")
	assert_ne(f.useless_reason(chk, &"s1"), "")
	f.raid.place["sentries"] = {&"s2": "c1"}
	assert_true(f.useless_reason(chk, &"s1").contains("another guard"), "a guard on another Site: the old words are true")
	f.raid.place["sentries"] = {&"s1": "c1"}
	assert_false(f.useless_reason(chk, &"s1").contains("another guard"), "the card's own Site is not another guard")


func test_a_locked_plan_names_the_ghost_lever_when_the_ghost_changes_it() -> void:
	var off := RunManager.config().duplicate() as CampaignConfigData
	off.story_raid_teach_tries = 0
	var seen := 0
	for seed_n in range(1, 21):
		var c := _story_campaign(seed_n)
		var f := _flow_at_plan(c, off)
		var locked := bool(f.plan_summary()["locked"])
		var lever := f.unlock_lever()
		if not locked:
			assert_eq(lever, "", "seed %d: an unlocked plan has no lever" % seed_n)
			continue
		var b := SolaceTideTally.best_sentry_plan(f.raid.ctx, f.raid.st, off.solace_tide_max_placed)
		assert_eq(lever == "sentry", int(b["best"]) < int(b["base"]), "seed %d: a guard lever exactly when a guard plan changes the tier" % seed_n)
		if lever == "ghost":
			seen += 1
			assert_true(f.toggle_ghost())
			assert_eq(f.unlock_lever(), "", "with the ghost placed there is no lever left")
		elif lever == "sentry":
			seen += 1
	var c1 := _story_campaign(1)
	var taught := _flow_at_plan(c1)
	assert_true(bool(taught.plan_summary()["locked"]), "no guard placed: every outcome is one tier")
	assert_eq(taught.unlock_lever(), "sentry", "the taught story raid points at the guard, not the ghost")
	gut.p("V1e: %d of 20 plain story draws are LOCKED with a ghost lever" % seen)


# --------------------------------------------------------------------------------------------- 5: the Heat breakdown
func test_the_aftermath_lists_the_heat_by_cause_and_it_adds_up() -> void:
	var c := _story_campaign(1)
	var f := _flow_at_plan(c)
	assert_true(f.toggle_ghost())
	assert_true(f.to_forecast())
	var go := f.launch()
	if go == "confirm":
		go = f.launch()
	f.reveal_done()
	assert_eq(f.heat_parts(), [], "nothing before the raid is played")
	assert_eq(f.commit([TideRaidFlow.HOLD], true), "committed")
	var parts := f.heat_parts()
	var causes := []
	var sum := 0
	for p in parts:
		causes.append(p["cause"])
		sum += int(p["delta"])
	assert_true(causes.has("ghost"), "the ghost's Heat is listed")
	assert_eq(sum, int(f.last_raid["heat_delta"]), "the parts add up to the Heat change")
	for p in parts:
		if p["cause"] == "ghost":
			assert_eq(int(p["delta"]), RunManager.config().solace_tide_ghost_heat)
	f.playout_done()
	assert_eq(f.aftermath()["heat_parts"], parts)
