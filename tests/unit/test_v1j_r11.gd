extends GutTest
## V1j (critic round 11, tier fast): the death page (no developer lobby, no stale HP), the first raid waits for a live Site and then has a
## decision, the story raid hits at the GDD band, a lethal END TURN asks twice with a banner and the target list clears the soak rows,
## card offers skip kinds the deck already holds twice, a hub event says why it is there.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const HQ := "res://scenes/hq/hq_scene.tscn"
const SCREEN := Vector2(1280, 720)
const SEEDS := 30

var _win_size: Vector2i
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_v1j_r11"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	_win_size = get_window().size
	get_window().size = Vector2i(SCREEN)
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer != null:
		_gut_layer_was = _gut_layer.visible
		_gut_layer.visible = false


func after_each() -> void:
	get_window().size = _win_size
	if _gut_layer != null and is_instance_valid(_gut_layer):
		_gut_layer.visible = _gut_layer_was
	RunManager.focus_corp_override = &""
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _mount(path: String) -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var scene: Control = load(path).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(2)
	return scene


func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _click(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	_send(m)
	await _frames(2)
	for down in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = at
		b.global_position = at
		b.button_mask = 1 if down else 0
		_send(b)
		await _frames(2)
	await _frames(2)


## Every word on screen under `n` (labels, buttons, rich text, stickers), one string.
func _words(n: Node) -> String:
	var out := PackedStringArray()
	if n is Label:
		out.append((n as Label).text)
	elif n is BaseButton:
		out.append((n as BaseButton).text)
		out.append((n as Control).tooltip_text)
	elif n is RichTextLabel:
		out.append((n as RichTextLabel).text)
	elif n is VinylSticker:
		out.append((n as VinylSticker).text)
	for c in n.get_children():
		out.append(_words(c))
	return "\n".join(out)


## A Router fight on the Waves page of a Solace v2 campaign (seed `seed`).
func _fight_page(seed_n: int) -> WavesScene:
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(seed_n, &"solace")
	var netrun_page: Control = await _mount(NETRUN)
	netrun_page.start_run(1)
	await get_tree().process_frame
	var s := RunManager.netrun
	for id in s.available_nodes():
		if int(s.run.map.get_node(id)["type"]) == RC.InfilNodeType.ROUTER:
			netrun_page.enter_node(id)
			break
	assert_true(s.in_combat(), "a fight is on")
	netrun_page.get_parent().queue_free()
	await get_tree().process_frame
	return await _mount(WAVES) as WavesScene


# ------------------------------------------------------------------------------------------------ 1: the death page
func test_after_a_lost_fight_continue_shows_the_death_page_and_no_stale_lobby() -> void:
	var page := await _fight_page(3)
	var f := page.fight
	var s := RunManager.netrun
	var guard := 0
	while s.waves != null and not s.waves.is_over() and guard < 80:
		f.end_turn()
		f.end_turn()  # a lethal END TURN asks twice
		guard += 1
	f.acted.emit()
	await _frames(2)
	assert_eq(s.run.outcome, RunState.Outcome.DIED, "the spammed END TURNs lose the fight")
	var who := s.run.operative.name
	page.continue_run()
	page.get_parent().queue_free()
	await _frames(2)
	var end_page: Control = await _mount(NETRUN)
	await _frames(3)
	var words := _words(end_page)
	assert_not_null(end_page.find_child("RunEndPage", true, false), "the run-end page shows")
	for dev in ["Campaign seed", "Resume saved game", "Start a netrun at the first open Site", "60/60", "HP 60"]:
		assert_eq(words.find(dev), -1, "no developer or stale string: %s" % dev)
	assert_gt(words.find(who), -1, "it names the operative lost")
	assert_not_null(end_page.find_child("HeatReasonText", true, false), "it says where the Heat came from")
	# BACK TO HQ is a real click and leaves no run behind.
	var back := end_page.find_child("BackToHq", true, false) as Control
	assert_not_null(back, "BACK TO HQ")
	await _click(back.get_global_rect().get_center())
	await _frames(3)
	assert_null(RunManager.netrun, "the run is cleared")
	# The HQ afterwards carries no stale HP pair of the old v1 stat.
	var hq: Control = await _mount(HQ)
	await _frames(4)
	assert_eq(_words(hq).find("HP 60/60"), -1, "the HQ shows no campaign HP of 60")


func test_the_queued_raid_is_named_on_the_death_page() -> void:
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(4, &"solace")
	var page: Control = await _mount(NETRUN)
	page.start_run(1)
	await get_tree().process_frame
	var s := RunManager.netrun
	s.abandon()
	s.campaign.pending_raids.append({"raid_id": "raid_claim", "source": RC.RaidTriggerSource.HEAT_THRESHOLD, "site_id": "", "corporation": "solace", "model": "tide", "cadence": "HEAT"})
	page.get_parent().queue_free()
	await _frames(2)
	var end_page: Control = await _mount(NETRUN)
	await _frames(3)
	assert_not_null(end_page.find_child("RaidQueued", true, false), "a queued raid is named")


# ------------------------------------------------------------------------------------------------ 2: the first raid
func _claim(c: CampaignState, n: int) -> void:
	var corp := RunManager.corporation
	var cfg := RunManager.config()
	var ring: Array[StringName] = []
	for l in corp.city_grid.get_site(corp.city_grid.home_site_id).links:
		ring.append(l)
	IdSort.sort_ids(ring)
	for id in ring.slice(0, n):
		var run := RunState.new()
		run.site_id = id
		CampaignRules.on_run_completed(c, corp, cfg, run)
		CampaignRules.claim(c, corp, cfg, RunManager.lookup(), id, &"relay")


func test_the_story_raid_queues_at_the_first_close_with_or_without_a_site() -> void:
	RunManager.new_campaign(5)
	var c := RunManager.campaign
	var corp := RunManager.corporation
	var cfg := RunManager.config()
	SolaceTideCampaign.netrun_closed(c, corp, cfg, false)
	assert_eq(c.pending_raids.size(), 1, "RA1: no Site owned and the story raid still queues at the first close")
	assert_eq(int(c.pending_raids[0]["source"]), RC.RaidTriggerSource.STORY)
	RunManager.reset()
	RunManager.new_campaign(5)
	c = RunManager.campaign
	_claim(c, 1)
	SolaceTideCampaign.netrun_closed(c, corp, cfg, false)
	assert_eq(c.pending_raids.size(), 1, "a Site stands: the same raid")
	assert_eq(int(c.pending_raids[0]["source"]), RC.RaidTriggerSource.STORY)


func test_raid_one_with_a_single_site_offers_two_tiers_and_forecast_equals_playout() -> void:
	var offered := 0
	var checked := 0
	for seed_n in range(1, SEEDS + 1):
		RunManager.reset()
		RunManager.new_campaign(seed_n)
		var c := RunManager.campaign
		_claim(c, 1)
		SolaceTideCampaign.netrun_closed(c, RunManager.corporation, RunManager.config(), false)
		assert_eq(c.pending_raids.size(), 1, "seed %d: a raid is queued" % seed_n)
		var r := SolaceTideRaid.open(c, RunManager.corporation, RunManager.config(), c.pending_raids[0])
		var b := SolaceTideTally.best_sentry_plan(r.ctx, r.st, RunManager.config().story_raid_teach_sentries)
		if int(b["best"]) < int(b["base"]):
			offered += 1
			var place: Dictionary = b["plan"]
			var a := int(r.ctx.draw["real_a"])
			var h := int(r.ctx.draw["hunter_real"])
			var res := SolaceTideRules.play(r.ctx, r.st, place, ["HOLD"], a, h)
			for row in SolaceTideRules.forecast(r.ctx, r.st, place, ["HOLD"]):
				if int(row["a"]) == a and int(row["hunter"]) == h:
					assert_eq(String(row["tier"]), String(res["tier"]), "seed %d: forecast tier == playout tier" % seed_n)
					checked += 1
	gut.p("V1j raid 1 with one Site: a placement changes the tier in %d of %d seeds" % [offered, SEEDS])
	assert_gte(offered * 100, 80 * SEEDS, "PLAN at raid 1 shows at least two outcome tiers in 80 % of seeds")
	assert_gt(checked, 0, "the real draw was compared")


func test_the_story_raid_hits_at_the_gdd_band() -> void:
	var cfg := RunManager.config()
	var t := cfg.solace_tide_home_hit_damage_by_band
	assert_eq(t[cfg.solace_tide_story_band], 26, "GDD 7.3: a story raid hits for at least the band-2 value (26)")


# ------------------------------------------------------------------------------------------------ 5: the fight's guard rails
func test_a_lethal_end_turn_shows_its_banner_and_asks_twice() -> void:
	var page := await _fight_page(6)
	var f := page.fight
	var s := RunManager.netrun
	f.session.state.run_hp = 1
	var lethal := false
	for i in 8:
		if f._end_loses(f.session.preview(f._chosen_end())):
			lethal = true
			break
		f.end_turn()
		if s.waves == null or f.session.is_over():
			break
		f.session.state.run_hp = 1
		f.refresh()
	assert_true(lethal, "a turn whose END TURN loses the fight was reached")
	f.refresh()
	assert_true(f._lethal_label.visible, "the banner shows")
	assert_gt(f._lethal_label.text.find("loses the fight"), -1)
	var hp_before := f.session.state.run_hp
	await _click(f._end_btn.get_global_rect().get_center())
	assert_false(f.session.is_over(), "the first press only asks")
	assert_eq(f.session.state.run_hp, hp_before)
	assert_gt(f._lethal_label.text.find("again to confirm"), -1, "and says so")
	await _click(f._end_btn.get_global_rect().get_center())
	assert_true(f.session.is_over(), "the second press ends the turn and the fight is lost")


func test_the_target_list_takes_the_soak_slot_and_never_overlaps_it() -> void:
	var page := await _fight_page(8)
	var f := page.fight
	assert_true(f._end_scroll.visible and not f._targets_scroll.visible, "unarmed: the soak rows")
	var armed_ok := false
	for i in f.slot_kinds().size():
		f.arm_card(i)
		if f.armed >= 0 and f.armed_actions.size() > 1:
			armed_ok = true
			break
		f.disarm()
	assert_true(armed_ok, "a card with several targets was armed")
	assert_true(f._targets_scroll.visible and not f._end_scroll.visible, "armed: the target list replaces the soak rows")
	assert_gte(f._targets_scroll.get_global_rect().position.y, f.get_global_rect().position.y + 380.0, "it sits under the CHALLENGES block")
	f.disarm()
	assert_true(f._end_scroll.visible, "put down: the soak rows return")


func test_hover_names_every_ring_unit() -> void:
	var page := await _fight_page(9)
	var f := page.fight
	var st := f.session.state
	var named := 0
	var seen := 0
	for ring in st.rings:
		for u in ring.units:
			seen += 1
			var info := f._unit_info(u.id)
			if info.find(WavesHand.card_name(u.kind)) >= 0 and info.find(String(u.kind).left(3).to_upper()) >= 0:
				named += 1
	gut.p("hover names %d of %d ring units" % [named, seen])
	assert_eq(named, seen, "every ring unit is named by name and code")


# ------------------------------------------------------------------------------------------------ 6: card offers
func test_card_offers_skip_kinds_the_deck_holds_twice() -> void:
	var bad: Array[String] = []
	for seed_n in range(1, SEEDS + 1):
		RunManager.reset()
		RunManager.focus_corp_override = &"solace"
		RunManager.new_campaign(seed_n, &"solace")
		var s := RunManager.start_run()
		assert_not_null(s)
		var rng := s.streams.get_stream(&"rewards")
		for r in 3:
			s.run.pending_rewards.clear()
			s._offer(&"card", s._card_pool(), 3, rng)
			var offer: Array = s.run.pending_rewards[0]["options"]
			var held := {}
			for k in s.run.operative.waves_deck:
				held[k] = int(held.get(k, 0)) + 1
			for k in offer:
				if int(held.get(StringName(k), 0)) >= RunManager.config().card_offer_max_copies:
					bad.append("seed %d reward %d offered %s held %d" % [seed_n, r, k, held.get(StringName(k), 0)])
			assert_eq(offer.size(), 3, "three cards are offered")
			s.run.operative.waves_deck.append(StringName(offer[0]))  # take the first
	assert_eq(bad, [] as Array[String], "no offer holds a kind the deck has twice")


func test_card_offers_are_the_plain_draw_with_the_rule_off() -> void:
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(2, &"solace")
	var s := RunManager.start_run()
	var cfg := s.config.duplicate() as CampaignConfigData
	cfg.card_offer_max_copies = 0
	s.config = cfg
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	s._offer(&"card", s._card_pool(), 3, rng)
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 7
	var pool: Array = s._card_pool().duplicate()
	var expect := []
	for i in 3:
		var idx := rng2.randi_range(0, pool.size() - 1)
		expect.append(String(pool[idx]))
		pool.remove_at(idx)
	assert_eq(s.run.pending_rewards[0]["options"], expect, "off: the plain draw")


# ------------------------------------------------------------------------------------------------ 7: the hub event
func test_a_hub_event_page_says_why_it_is_there() -> void:
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(3, &"solace")
	RunManager.campaign.schematics = 8
	RunManager.campaign.venue_event_due = TerminalEventData.Venue.RAID_WIN
	var s := RunManager.start_venue_event()
	assert_not_null(s, "the owed event opens")
	var page: Control = await _mount(NETRUN)
	await _frames(3)
	assert_not_null(page.find_child("HubEventNote", true, false), "the page names the HQ event and the Cycles' source")
