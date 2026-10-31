extends GutTest
## T2 (tier fast; CLAUDE.md rule 6: save and seeded replays are rule-bearing): real saves through RunManager / SaveService for the
## v2 flows. (1) Save + resume mid-netrun (MAP), mid-fight (a Waves fight after a SET and plays) and at the rewards screen: the
## resumed state equals the saved one and playing on gives the same result. (2) A tide raid waiting during a netrun, and the V1g
## zoom-out raid flow (DECAY .. PLAN, FORECAST): a resume replays from DECAY with the same hand, forecast and playout. (3) An old
## save is refused with the OLD SAVE notice and nothing changes; a save without guard_cards_gained / entry_wound loads with 0.
## (4) Elite guard cards persist across a resume and the cap of 8 holds.

const D := preload("res://tests/helpers/waves_netrun_driver.gd")
const SLOT := "gut_t2_save"
const BOT_SEED := 4

var _saved_slot: String


func before_each() -> void:
	AudioDirector.muted = true
	_saved_slot = RunManager.save_slot
	RunManager.save_slot = SLOT
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.focus_corp_override = &"solace"


func after_each() -> void:
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.focus_corp_override = &""
	RunManager.save_slot = _saved_slot
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


# ------------------------------------------------------------------------------------------------ helpers
func _start(campaign_seed: int = 1) -> NetrunSession:
	RunManager.new_campaign(campaign_seed, &"solace")
	return RunManager.start_run()


## Saves the live state and loads it back through RunManager (a real file round trip).
func _save_resume() -> void:
	assert_eq(RunManager.autosave(), OK)
	RunManager.campaign = null
	RunManager.netrun = null
	assert_true(RunManager.resume(), "the save loads")


func _raw() -> String:
	return FileAccess.get_file_as_string(RunManager.save_path())


func _put(raw: String) -> void:
	var f := FileAccess.open(RunManager.save_path(), FileAccess.WRITE)
	f.store_string(raw)
	f.close()


func _sig() -> Array:
	var s: NetrunSession = RunManager.netrun
	return [RunManager.campaign.state_hash(), s.state_hash() if s != null else 0, JSON.stringify(s.to_dict()) if s != null else ""]


## Plays the live netrun on to its end with the driver's policy; the signature of where it ended.
func _play_on() -> Array:
	D.play_run(RunManager.netrun, WavesBot.Policy.GREEDY, BOT_SEED)
	return _sig()


## Steps the netrun until `phase` (or the run's end). True when it stands in `phase`.
func _until(s: NetrunSession, phase: int) -> bool:
	var n := 0
	while not s.run.is_over() and s.run.phase != phase and n < D.STEP_CAP:
		n += 1
		if not D.play_step(s, WavesBot.Policy.GREEDY, BOT_SEED):
			break
	return s.run.phase == phase and not s.run.is_over()


## Saved state, resumed, equals the saved one; playing on from the live run and from the resumed one ends the same.
func _check_resume_and_play_on() -> void:
	var before := _sig()
	var raw := _raw() if FileAccess.file_exists(RunManager.save_path()) else ""
	var live_end := _play_on()
	# the live run overwrote nothing yet (no autosave inside the driver), but restore the file to be exact
	assert_eq(RunManager.autosave(), OK)
	_put(raw if raw != "" else _raw())
	RunManager.campaign = null
	RunManager.netrun = null
	assert_true(RunManager.resume())
	assert_eq(_sig(), before, "the resumed state equals the saved one")
	assert_eq(_play_on(), live_end, "playing on from the resume gives the live result")


# ------------------------------------------------------------------------------------------------ 1. netrun phases
func test_resume_on_the_netrun_map_equals_the_saved_state_and_plays_on_the_same() -> void:
	var s := _start(1)
	assert_not_null(s)
	assert_eq(s.run.phase, RunState.Phase.MAP)
	assert_eq(RunManager.autosave(), OK)
	var before := _sig()
	var raw := _raw()
	var live_end := _play_on()
	_put(raw)
	RunManager.campaign = null
	RunManager.netrun = null
	assert_true(RunManager.resume())
	assert_eq(_sig(), before, "resumed on the MAP equals the saved state")
	assert_true(RunManager.has_active_run())
	assert_eq(_play_on(), live_end, "the same seeded result")


func test_resume_mid_fight_after_a_set_and_plays_equals_the_saved_state_and_plays_on_the_same() -> void:
	var s := _start(2)
	assert_true(_until(s, RunState.Phase.COMBAT), "a fight is entered")
	assert_not_null(s.waves)
	# one whole turn (its END TURN takes the SET step), then a play of the next turn
	D.play_turn(s, WavesBot.Policy.GREEDY, BOT_SEED)
	assert_not_null(s.waves, "the fight goes on")
	var plays := s.waves.legal_plays()
	if not plays.is_empty():
		assert_true(s.waves.act(plays[0]))
		s.waves_after_change()
	assert_gt(s.waves.record.size(), 1, "past the first turn")
	assert_eq(RunManager.autosave(), OK)
	var before := _sig()
	var turn_actions := s.waves.turn_actions().size()
	var hash_fight := s.waves.state.state_hash()
	var raw := _raw()
	var live_end := _play_on()
	_put(raw)
	RunManager.campaign = null
	RunManager.netrun = null
	assert_true(RunManager.resume())
	assert_eq(_sig(), before, "resumed mid-fight equals the saved state")
	assert_not_null(RunManager.netrun.waves)
	assert_eq(RunManager.netrun.waves.state.state_hash(), hash_fight, "the fight board is the same")
	assert_eq(RunManager.netrun.waves.turn_actions().size(), turn_actions, "this turn's plays are kept")
	assert_eq(_play_on(), live_end, "the same seeded result")


func test_resume_at_the_rewards_screen_equals_the_saved_state_and_plays_on_the_same() -> void:
	var found := false
	for seed in range(1, 8):
		RunManager.reset()
		var s := _start(seed)
		if _until(s, RunState.Phase.REWARD):
			found = true
			break
	assert_true(found, "a won fight reaches the rewards")
	var s2 := RunManager.netrun
	assert_eq(s2.run.phase, RunState.Phase.REWARD)
	assert_eq(RunManager.autosave(), OK)
	var before := _sig()
	var raw := _raw()
	var live_end := _play_on()
	_put(raw)
	RunManager.campaign = null
	RunManager.netrun = null
	assert_true(RunManager.resume())
	assert_eq(_sig(), before, "resumed at the rewards equals the saved state")
	assert_eq(RunManager.netrun.run.phase, RunState.Phase.REWARD)
	assert_eq(_play_on(), live_end, "the same seeded result")


# ------------------------------------------------------------------------------------------------ 2. tide raid
## A Solace campaign with three claimed Sites, a tide raid queued, and a netrun standing on its map.
func _raid_during_netrun() -> NetrunSession:
	RunManager.new_campaign(7, &"solace")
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
	return RunManager.start_run()


func _flow() -> TideRaidFlow:
	return TideRaidFlow.open(RunManager.campaign, RunManager.corporation, RunManager.config(), RunManager.pending_raid())


## The flow's reads at the PLAN: the dealt hand, the line draw and the automatic setup's 12 outcomes.
func _plan_reads(f: TideRaidFlow) -> Dictionary:
	f.advance()
	f.advance()
	f.raid.plan_auto()
	return {"phase": f.phase, "hand": JSON.stringify(f.hand_cards()), "draw": JSON.stringify(f.ctx().draw), "place": JSON.stringify(f.raid.place),
		"forecast": JSON.stringify(_rows(f.forecast())), "hud": JSON.stringify(f.hud_pre)}


## The forecast rows without their state objects (their addresses differ run to run): outcome, tier, damage and trace.
func _rows(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		var res: Dictionary = r["result"]
		out.append([r["a"], r["hunter"], r["b_slot"], r["tier"], res["tier"], res["home_dmg"], res["clean"], res["trace"]])
	return out


## Plays the opened flow from PLAN to the aftermath with the automatic setup (HOLD); the campaign signature after.
func _finish_flow(f: TideRaidFlow) -> Array:
	if f.phase == TideRaidFlow.Phase.DECAY:
		f.advance()
	if f.phase == TideRaidFlow.Phase.DRAW:
		f.advance()
	f.raid.plan_auto()
	assert_true(f.to_forecast())
	if f.launch() == "confirm":
		f.launch()
	f.reveal_done()
	assert_eq(f.commit([TideRaidFlow.HOLD], true), "committed")
	f.playout_done()
	return [RunManager.campaign.state_hash(), JSON.stringify(RunManager.campaign.last_raid), RunManager.campaign.pending_raids.size()]


func test_a_tide_raid_waiting_during_a_netrun_survives_a_resume() -> void:
	var s := _raid_during_netrun()
	assert_not_null(s)
	assert_true(s.tide_raid_waiting(), "the raid waits while the run stands on its map")
	var pending_before: Array = RunManager.campaign.pending_raids.duplicate(true)
	_save_resume()
	var r := RunManager.netrun
	assert_not_null(r)
	assert_true(r.tide_raid_waiting(), "still waiting after the resume")
	assert_eq(JSON.stringify(RunManager.campaign.pending_raids), JSON.stringify(pending_before), "the queued raid is the same")
	assert_eq(r.run.phase, RunState.Phase.MAP)
	# the raid opened after the resume equals the raid opened without it
	var raw := _raw()
	var live := _plan_reads(_flow())
	_put(raw)
	RunManager.campaign = null
	RunManager.netrun = null
	assert_true(RunManager.resume())
	var resumed := _plan_reads(_flow())
	for k in live:
		assert_eq(resumed[k], live[k], "the same %s" % k)


func test_a_resume_in_the_zoom_out_raid_replays_from_decay_with_the_same_forecast_and_playout() -> void:
	var s := _raid_during_netrun()
	assert_not_null(s)
	assert_eq(RunManager.autosave(), OK)
	var raw := _raw()
	# the no-save reference: the whole raid from DECAY
	var f0 := _flow()
	assert_eq(f0.phase, TideRaidFlow.Phase.DECAY)
	var ref_reads := _plan_reads(f0)
	var ref_end := _finish_flow(f0)
	# resume at each point of the screen (the flow itself is not saved: the save is the campaign with the raid queued)
	for stop in [TideRaidFlow.Phase.DECAY, TideRaidFlow.Phase.DRAW, TideRaidFlow.Phase.PLAN, TideRaidFlow.Phase.FORECAST]:
		_put(raw)
		RunManager.campaign = null
		RunManager.netrun = null
		assert_true(RunManager.resume())
		var f := _flow()
		if stop >= TideRaidFlow.Phase.DRAW:
			f.advance()
		if stop >= TideRaidFlow.Phase.PLAN:
			f.advance()
		if stop == TideRaidFlow.Phase.FORECAST:
			f.raid.plan_auto()
			assert_true(f.to_forecast())
			assert_eq(f.phase, TideRaidFlow.Phase.FORECAST)
		# the save taken here (the zoom-out raid in progress: nothing of it is committed) resumes at DECAY
		assert_eq(RunManager.autosave(), OK)
		RunManager.campaign = null
		RunManager.netrun = null
		assert_true(RunManager.resume())
		assert_true(RunManager.netrun.tide_raid_waiting())
		var g := _flow()
		assert_eq(g.phase, TideRaidFlow.Phase.DECAY, "resumed from DECAY (stop %d)" % stop)
		var reads := _plan_reads(g)
		for k in ref_reads:
			assert_eq(reads[k], ref_reads[k], "the same %s (stop %d)" % [k, stop])
		assert_eq(_finish_flow(g), ref_end, "the same playout (stop %d)" % stop)


# ------------------------------------------------------------------------------------------------ 3. old versions
func test_an_old_version_save_is_refused_with_the_notice_and_nothing_changes() -> void:
	_start(3)
	assert_eq(RunManager.autosave(), OK)
	RunManager.save_profile()
	var data := SaveService.load_dict(RunManager.save_path())
	(data["campaign"] as Dictionary).erase(CampaignState.VERSION_KEY)
	assert_eq(SaveService.save_dict(RunManager.save_path(), data), OK)
	var profile_before := FileAccess.get_file_as_string(RunManager.profile_path())
	var saved_before := _raw()
	RunManager.campaign = null
	RunManager.netrun = null
	assert_false(RunManager.resume(), "refused")
	assert_eq(RunManager.resume_error, RunManager.OLD_SAVE_ERROR)
	assert_null(RunManager.campaign, "nothing half-loaded")
	assert_null(RunManager.netrun)
	assert_eq(FileAccess.get_file_as_string(RunManager.profile_path()), profile_before, "the profile is untouched")
	assert_eq(_raw(), saved_before, "the save file is untouched")
	assert_true(bool(RunManager.slot_summary(SLOT)["old_version"]), "the slots page marks it")
	# the title screen shows the OLD SAVE notice
	var title: Control = load(RunManager.TITLE_SCENE).instantiate()
	add_child_autofree(title)
	await get_tree().process_frame
	title.load_slot(SLOT)
	await get_tree().process_frame
	var found := false
	for n in title.find_children("*", "Label", true, false):
		if (n as Label).text == RunManager.OLD_SAVE_ERROR:
			found = true
	assert_true(title.confirm_visible(), "the OLD SAVE notice is open")
	assert_true(found, "and says the save is from the old version")
	assert_eq(RunManager.resume_error, RunManager.OLD_SAVE_ERROR)
	assert_eq(FileAccess.get_file_as_string(RunManager.profile_path()), profile_before)


static func _erase_key(v: Variant, key: String) -> int:
	var n := 0
	if v is Dictionary:
		if (v as Dictionary).erase(key):
			n += 1
		for k in (v as Dictionary).keys():
			n += _erase_key(v[k], key)
	elif v is Array:
		for e in v:
			n += _erase_key(e, key)
	return n


func test_a_save_without_guard_cards_gained_loads_with_zero() -> void:
	_start(4)
	var tide := RunManager.campaign.corp_theme.solace.tide
	tide.guard_cards_gained = 3
	assert_eq(RunManager.autosave(), OK)
	var data := SaveService.load_dict(RunManager.save_path())
	assert_gt(_erase_key(data, "guard_cards_gained"), 0, "the key is in the save")
	assert_eq(SaveService.save_dict(RunManager.save_path(), data), OK)
	RunManager.campaign = null
	RunManager.netrun = null
	assert_true(RunManager.resume(), "loads")
	assert_eq(RunManager.campaign.corp_theme.solace.tide.guard_cards_gained, 0, "default 0")


func test_a_saved_fight_without_entry_wound_loads_with_zero_and_a_wound_round_trips() -> void:
	var s := _start(5)
	assert_true(_until(s, RunState.Phase.COMBAT))
	s.waves.checkpoint.entry_wound = 2  # the save is the turn's checkpoint plus its plays
	s.waves.state.entry_wound = 2
	assert_eq(RunManager.autosave(), OK)
	var raw := _raw()
	assert_true(raw.contains("entry_wound"), "a fight with an entry wound saves it")
	RunManager.campaign = null
	RunManager.netrun = null
	assert_true(RunManager.resume())
	assert_eq(RunManager.netrun.waves.state.entry_wound, 2, "the wound persists")
	var data := SaveService.load_dict(RunManager.save_path())
	assert_gt(_erase_key(data, "entry_wound"), 0)
	assert_eq(SaveService.save_dict(RunManager.save_path(), data), OK)
	RunManager.campaign = null
	RunManager.netrun = null
	assert_true(RunManager.resume(), "an older fight dict loads")
	assert_eq(RunManager.netrun.waves.state.entry_wound, 0, "default 0")


# ------------------------------------------------------------------------------------------------ 4. elite guard cards
func test_an_elite_win_adds_a_guard_card_that_persists_and_the_cap_holds_across_a_resume() -> void:
	var s := _start(6)
	var c := RunManager.campaign
	var cfg := RunManager.config()
	var tide := c.corp_theme.solace.tide
	var node_id := &""
	for n in s.run.map.all_nodes():
		if int(n["type"]) == RC.InfilNodeType.ROUTER and bool(n["elite"]) and not bool(n.get("mini_boss", false)):
			node_id = n["id"]
			break
	assert_ne(node_id, &"", "the map has an Elite fight")
	s.run.current_node_id = node_id
	s.run.visited.append(node_id)
	var before := tide.deck.size()
	s._start_combat(true)
	s.run.operative.hp = s.run.operative.max_hp
	D.play_fight(s, WavesBot.Policy.GREEDY, 6)
	if s.run.outcome == RunState.Outcome.DIED:
		pending("the operative died in this seed; the card rule is covered by test_r3_elite_guard")
		return
	assert_eq(tide.deck.size(), before + 1, "the Elite win adds one card")
	assert_eq(tide.guard_cards_gained, 1)
	var deck_json := JSON.stringify(tide.deck)
	_save_resume()
	var t2 := RunManager.campaign.corp_theme.solace.tide
	assert_eq(t2.guard_cards_gained, 1, "the counter persists")
	assert_eq(JSON.stringify(t2.deck), deck_json, "the card persists")
	# seven more reach the cap of 8; the ninth adds nothing, with a resume in between
	for i in 4:
		assert_false(SolaceTideCampaign.elite_won(RunManager.campaign, cfg).is_empty())
	_save_resume()
	var t3 := RunManager.campaign.corp_theme.solace.tide
	assert_eq(t3.guard_cards_gained, 5)
	for i in 3:
		assert_false(SolaceTideCampaign.elite_won(RunManager.campaign, cfg).is_empty())
	_save_resume()
	var t4 := RunManager.campaign.corp_theme.solace.tide
	assert_eq(t4.guard_cards_gained, cfg.elite_guard_cap)
	var size_at_cap := t4.deck.size()
	assert_eq(SolaceTideCampaign.elite_won(RunManager.campaign, cfg), [], "the cap holds across the resume")
	assert_eq(t4.deck.size(), size_at_cap)
