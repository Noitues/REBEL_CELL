extends GutTest
## P2 / M11 package 2 (tier fast): the naming of the wild Safehouse card on the raid PLAN (flow), its saved plan, and the ghost / Core-raid
## warning (presentation only). A seeded Solace campaign opens the tide flow; one hand card is made wild as the v2 campaign does.

var _saved_slot: String


func before_each() -> void:
	AudioDirector.muted = true
	_saved_slot = RunManager.save_slot
	RunManager.save_slot = "gut_p2_wild"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()


func after_each() -> void:
	RaidModelFixture.restore()
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = _saved_slot
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


## A flow at PLAN with the first placeable hand card wild. Returns {flow, wild}.
func _plan_flow() -> Dictionary:
	RunManager.new_campaign(7)
	var c := RunManager.campaign
	var corp := RunManager.corporation
	var cfg := RunManager.config()
	c.schematics = 300
	var ring: Array[StringName] = []
	for l in corp.city_grid.get_site(corp.city_grid.home_site_id).links:
		ring.append(l)
	ring.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id in ring.slice(0, 3):
		var run := RunState.new()
		run.site_id = id
		CampaignRules.on_run_completed(c, corp, cfg, run)
		CampaignRules.claim(c, corp, cfg, RunManager.lookup(), id, &"relay")
	c.pending_raids.clear()
	c.pending_raids.append({"raid_id": "raid_claim", "source": RC.RaidTriggerSource.TERRITORY_CLAIM, "site_id": "", "corporation": "solace", "model": "tide"})
	var f := TideRaidFlow.open(c, corp, cfg, RunManager.pending_raid())
	f.advance()
	f.advance()
	var wild := ""
	for h in f.hand_cards():
		if h["verb"] == "GUARD":
			wild = h["id"]
			break
	f.raid.ctx.wild[wild] = true
	return {"flow": f, "wild": wild}


func test_placing_the_wild_card_asks_for_a_type_and_the_placed_card_carries_it() -> void:
	var env := _plan_flow()
	var f: TideRaidFlow = env["flow"]
	var wild: String = env["wild"]
	assert_ne(wild, "")
	var site: StringName = f.placeable_sites()[0]
	assert_true(f.pick_card(wild))
	assert_eq(f.place_on(site), "", "no error")
	assert_true(f.is_naming(), "the wild card waits for its type")
	assert_false((f.raid.place["sentries"] as Dictionary).has(site), "not placed before it is named")
	assert_ne(f.name_wild("X"), "", "only the printed types can be named")
	var t: String = f.name_choices()[1]
	assert_eq(f.name_wild(t), "")
	assert_false(f.is_naming())
	assert_eq((f.raid.place["sentries"] as Dictionary)[site], wild)
	assert_eq((f.raid.place["names"] as Dictionary)[wild], t, "the named type is part of the placement")
	assert_true(f.place_is_legal(), "SolaceTideRules.placements lists the named plan")
	for h in f.hand_cards():
		if h["id"] == wild:
			assert_eq(h["type"], t, "the placed card shows its named type")
	# Forecast == result with the named plan.
	for row in f.forecast():
		var played := SolaceTideRules.play(f.raid.ctx, f.raid.st, f.raid.place, ["HOLD"], int(row["a"]), int(row["hunter"]))
		assert_eq(row["tier"], played["tier"])
		assert_eq((row["result"]["state"] as SolaceTideState).home, (played["state"] as SolaceTideState).home)
	# Taking it back drops the name; the ghost toggle keeps it.
	assert_true(f.toggle_ghost())
	assert_eq((f.raid.place["names"] as Dictionary)[wild], t, "the ghost toggle keeps the name")
	f.unplace(site)
	assert_false(f.raid.place.has("names"), "taking the card back drops its name")


func test_the_named_plan_is_what_the_resolve_plays() -> void:
	var env := _plan_flow()
	var f: TideRaidFlow = env["flow"]
	var wild: String = env["wild"]
	var site: StringName = f.placeable_sites()[0]
	f.pick_card(wild)
	f.place_on(site)
	f.name_wild(f.name_choices()[0])
	var place: Dictionary = f.raid.place.duplicate(true)
	var before := SolaceTideRules.play(f.raid.ctx, f.raid.st, place, ["HOLD"], int(f.raid.ctx.draw["real_a"]), int(f.raid.ctx.draw["hunter_real"]))
	f.raid.resolve()
	var after := SolaceTideCampaign.load_state(f.campaign, f.corp, f.cfg)
	assert_eq(after.home, (before["state"] as SolaceTideState).home, "the saved plan with its name plays as forecast")


func test_the_ghost_warning_shows_while_home_falls_and_clears_when_the_ghost_is_placed() -> void:
	var env := _plan_flow()
	var f: TideRaidFlow = env["flow"]
	assert_gt(f.raid.st.ghost, 0, "the kit has a charge")
	f.raid.st.home = 1  # V1e: the warning needs a BREACHED outcome (HOME 0), so HOME stands at 1
	f._fc_key = ""
	assert_lte(f.min_home(f.forecast()), 0, "no guard: HOME is breached on some outcome")
	var w := f.ghost_warning()
	assert_false(w.is_empty(), "the warning appears")
	assert_eq(int(w["heat"]), f.cfg.solace_tide_ghost_heat)
	assert_true(f.toggle_ghost())
	assert_true(f.ghost_warning().is_empty(), "the ghost is placed: the warning clears")
	assert_true(f.toggle_ghost())
	assert_false(f.ghost_warning().is_empty(), "taking the ghost off brings it back")
	f.raid.st.ghost = 0
	assert_true(f.ghost_warning().is_empty(), "no charge, no warning")
