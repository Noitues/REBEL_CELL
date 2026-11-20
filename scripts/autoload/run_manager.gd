extends Node
## RunManager autoload: owns the ProfileState, the CampaignState (with its corporation)
## and the active NetrunSession; saves and resumes them through SaveService; switches
## scenes (TECH_SPEC §3, §8).

signal campaign_changed(campaign: CampaignState)
signal run_changed(netrun: NetrunSession)
signal run_ended(netrun: NetrunSession)
signal campaign_ended(campaign: CampaignState)
## Abandon run (designer ruling 2026-10-05): the run was abandoned with these events; the netrun
## scene shows the run's end (the pause menu that asked may sit in the fight).
signal run_abandoned(events: Array[Dictionary])

const DEFAULT_SLOT := "current"
## Save slots whose name starts with this keep a private profile (the GUT tests use it).
const TEST_SLOT_PREFIX := "gut_"
## The `--demo-*` screenshot shortcuts' slots ("demo"): private profile too, so a capture
## never bumps the player's campaign count or unlocks (H20).
const DEMO_SLOT_PREFIX := "demo"
const HQ_SCENE := "res://scenes/hq/hq_scene.tscn"
const NETRUN_SCENE := "res://scenes/netrun_map/netrun_scene.tscn"
const TITLE_SCENE := "res://scenes/menu/title_scene.tscn"
const COMBAT_SCENE := "res://scenes/combat/combat_scene.tscn"
## v2 port S5: a Waves netrun's fights play here (it hosts the S2 views); back to NETRUN_SCENE when one is settled.
const WAVES_SCENE := "res://scenes/waves/waves_scene.tscn"
const DEFAULT_CORPORATION := &"solace"
const DEFAULT_CLASS := &"breaker"
const DEFAULT_HOME := &"home_standard"

var profile: ProfileState = ProfileState.new()
var campaign: CampaignState = null
var corporation: CorporationData = null
var netrun: NetrunSession = null
var resolver: GameContext = null  # v2 port S10: the content + config context (was the wheel CombatResolver)
## Save slot name; tests use their own so they never touch a player's save.
var save_slot: String = DEFAULT_SLOT
## Tests switch this off so scene changes never replace the test runner.
var scene_switching_enabled: bool = true
## The next combat scene opened runs the guided tutorial (title "Tutorial" button).
var pending_tutorial: bool = false
## Achievement ids earned since the last check (the HUD announces them).
var new_achievements: Array[StringName] = []

var profile_state: RefCounted:
	get:
		return profile


## Solace vertical: `--focus-corp=<id>` after `--` on the command line plays every new campaign against
## that corporation (CampaignRules.focus_corp), without changing the shipped config.
var focus_corp_override: StringName = &""


func _ready() -> void:
	focus_corp_override = focus_corp_arg(OS.get_cmdline_user_args())
	if resolver == null and ContentRegistry.config != null:
		resolver = _make_context()
	load_profile()


## The `--focus-corp=<id>` value in `args`, else "".
static func focus_corp_arg(args: PackedStringArray) -> StringName:
	for arg in args:
		if arg.begins_with("--focus-corp="):
			return StringName(arg.trim_prefix("--focus-corp="))
	return &""


func has_active_run() -> bool:
	return netrun != null and not netrun.run.is_over()


func has_campaign() -> bool:
	return campaign != null and not campaign.is_over()


func save_path() -> String:
	return SaveService.campaign_path(save_slot)


## The profile file: one for every campaign slot (GDD 3.4: unlocks carry across
## campaigns). Test and demo slots (is_private_slot) keep a private profile so tests and
## screenshot runs never touch the player's.
func profile_path() -> String:
	return _slot_profile_path(save_slot) if is_private_slot(save_slot) else SaveService.profile_path()


## Slots with their own profile file: the GUT tests' and the `--demo-*` shortcuts'.
static func is_private_slot(slot: String) -> bool:
	return slot.begins_with(TEST_SLOT_PREFIX) or slot.begins_with(DEMO_SLOT_PREFIX)


func _slot_profile_path(slot: String) -> String:
	return SaveService.save_dir.path_join("profile_%s.json" % slot)


func has_save() -> bool:
	return SaveService.has_save(save_path())


## Forgets the campaign and run in memory (files stay). The profile is reloaded.
func reset() -> void:
	StreetRouteData.drop_shared()  # PERF1: the last run's street geometry (view-side cache) goes with the state
	campaign = null
	netrun = null
	street_link = {}
	launch_doses = 0
	_restore_lookup()
	load_profile()


## ANIM-R5 (the coordinator's P18): a built REBEL_CELL corporation (build_generated) replaces
## its template in the lookup and adds its generated elites, threats and raids; that belongs
## to its campaign only. Forgetting the campaign (reset), starting another or resuming one
## gives the lookup back its shipped content: a test that built the mirror left the built
## corporation to every later test (its raids read differently: a node DOWN then TAKEN),
## and a second REBEL_CELL campaign found the first one's build instead of the template.
func _restore_lookup() -> void:
	if _generated_in_lookup:
		_generated_in_lookup = false
		resolver = _make_context()


## True while the lookup holds a built corporation (build_generated).
var _generated_in_lookup: bool = false


func config() -> CampaignConfigData:
	_ensure_resolver()
	return resolver.config


func lookup() -> ContentLookup:
	_ensure_resolver()
	return resolver.lookup


func class_data() -> ClassData:
	return lookup().get_content(DEFAULT_CLASS) as ClassData


# --- Campaign ----------------------------------------------------------------------------

## Highest ICE the profile allows for `corporation_id` (GDD 3.4).
func ice_cap(corporation_id: StringName = DEFAULT_CORPORATION) -> int:
	var cfg := config()
	return profile.ice_cap_for(corporation_id, cfg.new_corp_ice_offset, cfg.ice_base_cap, cfg.max_ice_level(), cfg.ice_unlock_step)


## Home-server variants the profile may start on (the standard one always).
func available_home_variants() -> Array[HomeServerVariantData]:
	var out: Array[HomeServerVariantData] = []
	for id in lookup().ids_of_class(&"HomeServerVariantData"):
		var v := lookup().get_content(id) as HomeServerVariantData
		var u := CampaignRules.unlock_for(lookup(), v)
		if v != null and (u == null or profile.has_unlock(u.id)):
			out.append(v)
	return out


## Starts a fresh campaign against `corporation_id` (GDD 5.4 opening) at `ice_level`
## (clamped to the profile's cap) on `home_variant_id`.
## Classes the profile may recruit now (the Breaker plus unlocked classes).
## REBEL_CELL (GDD 8.5): builds the corporation from the template and a usage snapshot
## and registers it (and its generated elites, threats and raids) in the lookup.
func build_generated(corporation_id: StringName, snap: Dictionary) -> CorporationData:
	var template := ContentRegistry.get_content(corporation_id) as CorporationData
	var built := RebelCellBuilder.build(template, snap, lookup(), config())
	lookup().add(built)
	_generated_in_lookup = true
	return built


## Corporations the profile may start a campaign against (GDD 3.4).
func available_corporations() -> Array[CorporationData]:
	return CampaignRules.available_corporations(profile, lookup(), config(), focus_corp_override)


## N1: whether the slice hides corporation `corp_id` (a focus corporation is set and it is another one).
func is_hibernated(corp_id: StringName) -> bool:
	return CampaignRules.is_hibernated(corp_id, config(), focus_corp_override)


func available_classes() -> Array[ClassData]:
	return CampaignRules.available_classes(profile, lookup())


## Recruits a rookie of `class_id` (refused when the class is locked).
func recruit(class_id: StringName = DEFAULT_CLASS) -> Array[Dictionary]:
	var cls := lookup().get_content(class_id) as ClassData
	if not CampaignRules.class_available(profile, lookup(), cls):
		var refused: Array[Dictionary] = [{"type": "refused", "text": "%s is locked: buy the Profile unlock first." % class_id}]
		return refused
	return CampaignRules.recruit(campaign, config(), cls)


func new_campaign(campaign_seed: int, corporation_id: StringName = DEFAULT_CORPORATION, ice_level: int = 0, home_variant_id: StringName = DEFAULT_HOME, class_id: StringName = DEFAULT_CLASS) -> CampaignState:
	# M14 LEAK: a new campaign never shows a line said in the one before (the campaign end's
	# DISPATCH line has no screen scope and played out over the next campaign).
	if has_node("/root/Dialogue"):
		get_node("/root/Dialogue").clear()
	_ensure_resolver()
	_restore_lookup()
	corporation_id = CampaignRules.focused_corporation_id(config(), lookup(), corporation_id, focus_corp_override)
	corporation = lookup().get_content(corporation_id) as CorporationData
	if not CampaignRules.corporation_available(profile, lookup(), corporation):
		corporation = lookup().get_content(DEFAULT_CORPORATION) as CorporationData
		corporation_id = DEFAULT_CORPORATION
	var home := lookup().get_content(home_variant_id) as HomeServerVariantData
	if home == null or not available_home_variants().has(home):
		home = lookup().get_content(DEFAULT_HOME) as HomeServerVariantData
	var snap := {}
	if corporation.generated_from_profile:
		snap = RebelCellBuilder.snapshot(profile, DEFAULT_CLASS)
		corporation = build_generated(corporation_id, snap)
	var ice := clampi(ice_level, 0, ice_cap(corporation_id))
	var start_class := lookup().get_content(class_id) as ClassData
	if not CampaignRules.class_available(profile, lookup(), start_class):
		start_class = class_data()
	campaign = CampaignRules.new_campaign(corporation, config(), lookup(), campaign_seed, start_class, home.core if home != null else null, ice, home)
	campaign.generated = snap
	if has_node("/root/Settings") and get_node("/root/Settings").assist_mode:
		campaign.enable_assist(config().assist_free_nudges, config().assist_hp_multiplier)
	netrun = null
	RngService.seed_campaign(campaign_seed)
	_reset_profile_sync()
	profile.campaigns_started += 1
	save_profile()
	SignalBus.run_started.emit(campaign_seed)
	campaign_changed.emit(campaign)
	autosave()
	return campaign


## Sites the player may target now.
func launchable_sites() -> Array[SiteData]:
	return CampaignRules.launchable_sites(campaign, corporation, config()) if campaign != null else []


## Cleared or claimed Sites that can be patrolled again (Rank without objectives).
func patrol_sites() -> Array[SiteData]:
	return CampaignRules.patrol_sites(campaign, corporation) if campaign != null else []


func launch_error(operative_id: StringName, site_id: StringName) -> String:
	if campaign == null:
		return "No campaign."
	var site := CampaignRules.site_data(corporation, site_id)
	if site == null:
		return "No such Site."
	var op := campaign.get_operative(operative_id)
	var cls := lookup().get_content(op.class_id) as ClassData if op != null else class_data()
	# ANIM-R1 M1: never a second run over one under way (a double JACK IN, a saved run).
	return CampaignRules.launch_error(campaign, corporation, config(), op, cls, site, has_active_run())


## Launches a run at `site_id` with `operative_id` (default: the first living operative).
## Full netruns, the final breach and Reclaim runs are all NetrunSessions.
func start_run(operative_id: StringName = &"", site_id: StringName = &"") -> NetrunSession:
	_ensure_resolver()
	if campaign == null:
		push_error("RunManager: no campaign.")
		return null
	if operative_id == &"":
		var living := CampaignRules.ready_operatives(campaign)  # v2: not on post, not wounded
		if living.is_empty():
			push_error("RunManager: no living operative.")
			return null
		operative_id = living[0].id
	if site_id == &"":
		var sites := launchable_sites()
		if sites.is_empty():
			push_error("RunManager: no launchable Site.")
			return null
		site_id = sites[0].id
	var err := launch_error(operative_id, site_id)
	if err != "":
		push_error("RunManager: " + err)
		return null
	var site := CampaignRules.site_data(corporation, site_id)
	var seed_rng := RngService.get_stream(&"map") if RngService.is_seeded() else RngStreams.make_stream(campaign.campaign_seed, &"map")
	var run_seed := seed_rng.randi()
	match CampaignRules.run_kind_for(campaign, site):
		"boss":
			if NetrunSession.uses_hq_ladder(corporation):
				netrun = NetrunSession.start_hq_ladder(resolver, campaign, operative_id, site_id, site.tier, run_seed, corporation)
			else:
				netrun = NetrunSession.start_special(resolver, campaign, operative_id, "boss", site_id, site.tier, run_seed,
					corporation.final_boss.id, CampaignRules.breach_overrides(campaign, corporation, config()), corporation)
			if has_node("/root/Dialogue"):
				get_node("/root/Dialogue").speak("boss", RC.Voice.DISPATCH, corporation.id, &"", campaign.campaign_seed)
		"reclaim":
			var pool: Array = []
			for e in corporation.enemies:
				if e != null:
					pool.append(e.id)
			var enemy: StringName = pool[seed_rng.randi_range(0, pool.size() - 1)] if not pool.is_empty() else &""
			netrun = NetrunSession.start_special(resolver, campaign, operative_id, "reclaim", site_id, site.tier, run_seed, enemy, {}, corporation)
		var kind_now:
			# EX-11: a netrun at an Exploit Site with a built exploit building plays that building's run.
			var building := CampaignRules.exploit_building_for(corporation, site, config()) if kind_now == "netrun" else &""
			netrun = NetrunSession.start(resolver, campaign, operative_id, site.tier, site_id, run_seed, corporation, building,
				launch_doses)
	launch_doses = 0
	_history_recorded = false
	run_changed.emit(netrun)
	autosave()
	return netrun


## ANIM-R3 B1: work to do at the jack in's scene switch, under its opaque cover (the HQ's
## JACK IN starts the run there: building it and its first save took ~45 ms of the cover's
## first frame, a 92 ms hitch).
var _before_switch: Callable = Callable()


## The jack in's scene switch (under the opaque cover): the waiting work, then the scene.
func _switch_to_netrun() -> void:
	var todo := _before_switch
	_before_switch = Callable()
	if todo.is_valid():
		todo.call()
	change_scene(NETRUN_SCENE)


## v2 port S7 (GDD 4.3): DOSEs the next `start_run` carries from the defense deck (the HQ launch sets it; reset after).
var launch_doses: int = 0
## v2 port S10: why the last `resume` refused the save ("" when it loaded or there was nothing to load): a save from the
## old wheel version (no v2 marker) cannot be loaded.
var resume_error: String = ""
const OLD_SAVE_ERROR := "This save is from the old version of REBEL_CELL and cannot be loaded. Start a new campaign."


## v2 port S5: routes a Waves netrun's live fight to its own scene (WAVES_SCENE); true when it did.
func go_to_waves_fight() -> bool:
	if netrun == null or not netrun.is_waves() or netrun.waves == null:
		return false
	# deferred: the caller sits inside the netrun scene's own tree (no remove_child mid-signal). MO2 M3: under a short dark cover
	# (`combat_enter`), not a hard cut; headless and reduce effects switch at once.
	if Fx.transitioning():
		# F2 B2: Continue from the title lands on the netrun page under the jack-in's cover, which refuses a second cover:
		# the fight scene is asked for on the next frame (one scene change per frame) under that same cover.
		_change_scene_next_frame(WAVES_SCENE)
		return true
	var switching := scene_switching_enabled
	Fx.cover_switch(func() -> void: _change_scene_as.call_deferred(WAVES_SCENE, switching), &"combat_enter")
	return true


func _change_scene_next_frame(scene_path: String) -> void:
	var switching := scene_switching_enabled
	await get_tree().process_frame
	_change_scene_as(scene_path, switching)


## PERF1 merge: a scene change asked for later (deferred, under a cover) keeps the switching flag it was asked with, so a
## headless test that turned switching off and back on never gets a fight scene mounted on the root after it ended.
func _change_scene_as(scene_path: String, switching: bool) -> void:
	if switching:
		change_scene(scene_path)
	else:
		SignalBus.scene_change_requested.emit(scene_path)


## v2 port S5: back from a settled Waves fight to the netrun page (the reward, the map or the run's end).
func leave_waves_fight() -> void:
	# MO2 M5: under the short cover that waits for the netrun page to be built (no near-empty dark screen between the two).
	var switching := scene_switching_enabled
	Fx.cover_switch(func() -> void: _change_scene_as.call_deferred(NETRUN_SCENE, switching), &"combat_enter")


## Called by the UI after any run step; saves, records outcomes, announces the end.
func after_step() -> void:
	if netrun != null and netrun.run.is_over():
		_record_run_outcome()
	else:
		sync_profile_with_campaign()
	autosave()
	if netrun != null and netrun.run.is_over():
		run_ended.emit(netrun)
	if campaign != null and campaign.is_over():
		campaign_ended.emit(campaign)
	run_changed.emit(netrun)


func _record_run_outcome() -> void:
	var r := netrun.run
	if r.kind == NetrunSession.EVENT_KIND:
		sync_profile_with_campaign()  # EV-02 hosts: a hub event is no netrun: no run stats, no history
		return
	if r.outcome == RunState.Outcome.COMPLETED:
		profile.runs_completed += 1
	elif r.outcome == RunState.Outcome.DIED:
		profile.operatives_lost += 1
	if not _history_recorded:
		_history_recorded = true
		profile.add_stat("cycles", r.cycles)
		profile.add_stat("racks", r.racks_captured)
		profile.add_stat("runs_t%d" % r.tier, 1)
		_record_usage(r)
		profile.record_run({"corporation": String(campaign.corporation_id), "tier": r.tier, "site": String(r.site_id),
			"outcome": RunState.Outcome.keys()[r.outcome].to_lower(), "cycles": r.cycles, "banked": r.banked_schematics})
	sync_profile_with_campaign()


var _history_recorded: bool = false


## What the Cell used this run, for REBEL_CELL (GDD 8.5): the class, its Daemons, and the
## node types and defense assets standing on the Grid.
func _record_usage(r: RunState) -> void:
	profile.record_usage("class", r.operative.class_id)
	for d in r.operative.daemon_ids:
		profile.record_usage("daemon", d)
	for site in campaign.grid.claimed_ids():
		if site != campaign.grid.home_site_id:
			profile.record_usage("node", campaign.grid.node_type_of(site))
		for a in campaign.grid.assets_on(site):
			profile.record_usage("asset", a)


## Marks an enemy as met, for the codex (GDD 8.1: the codex shows what the Cell knows).
func record_seen(enemy_id: StringName) -> void:
	if enemy_id != &"" and not profile.stats.has("use_seen:%s" % enemy_id):
		profile.record_usage("seen", enemy_id)


## Counts a Perfect landing for the stats (combat scenes report them).
func record_perfect() -> void:
	profile.add_stat("perfects", 1)


## Mirrors campaign raid counters and the campaign outcome into the profile exactly once
## (mid-run raid interludes and HQ raids both end up here).
var _profile_raids_won_seen: int = 0
var _profile_raids_lost_seen: int = 0
var _profile_outcome_seen: int = CampaignState.Outcome.NONE


func sync_profile_with_campaign() -> void:
	if campaign == null:
		return
	profile.raids_won += maxi(0, campaign.raids_won - _profile_raids_won_seen)
	profile.raids_lost += maxi(0, campaign.raids_lost - _profile_raids_lost_seen)
	_profile_raids_won_seen = campaign.raids_won
	_profile_raids_lost_seen = campaign.raids_lost
	if campaign.outcome != _profile_outcome_seen:
		_profile_outcome_seen = campaign.outcome
		if campaign.outcome == CampaignState.Outcome.WON:
			if campaign.is_assisted():
				profile.add_stat("assisted_wins", 1)  # no ICE records, no win-based achievements
			else:
				profile.record_win(campaign.corporation_id, campaign.ice_level)
		elif campaign.outcome == CampaignState.Outcome.LOST or campaign.outcome == CampaignState.Outcome.ABANDONED:
			profile.record_loss()  # designer ruling 2026-10-05: an abandoned campaign counts as lost
	var corp_ids := []
	for id in lookup().ids_of_class(&"CorporationData"):
		var c := lookup().get_content(id) as CorporationData
		if c != null and not c.generated_from_profile:
			corp_ids.append(id)
	for id in Achievements.check(profile, null if campaign.is_assisted() else campaign, corp_ids, config().final_final_ice, config()):
		profile.add_achievement(id)
		new_achievements.append(id)
		var d := Achievements.definition(id)
		if has_node("/root/Dialogue"):
			get_node("/root/Dialogue").say(RC.Voice.NARRATOR, "Achievement: %s. %s" % [d.get("title", id), d.get("text", "")])
	save_profile()


func _reset_profile_sync() -> void:
	_profile_raids_won_seen = campaign.raids_won if campaign != null else 0
	_profile_raids_lost_seen = campaign.raids_lost if campaign != null else 0
	_profile_outcome_seen = campaign.outcome if campaign != null else CampaignState.Outcome.NONE


# --- Raids ---------------------------------------------------------------------------------

func pending_raid() -> Dictionary:
	return CampaignRules.pending_raid(campaign) if campaign != null else {}


func project_raid() -> RaidResolver.RaidResult:
	var pending := pending_raid()
	return CampaignRules.project_raid(campaign, corporation, config(), lookup(), pending) if not pending.is_empty() else null


## Plays out the first pending raid and applies it. Returns the events.
func fight_raid() -> Array[Dictionary]:
	var pending := pending_raid()
	if pending.is_empty():
		return []
	var won_before := campaign.raids_won
	var events := CampaignRules.fight_raid(campaign, corporation, config(), lookup(), pending)
	_raid_fought(won_before)
	return events


## Phase 3: plays the Solace tide raid the player set up on the tide screen (`raid`: the SolaceTideRaid the screen opened and
## planned) and applies it, as `fight_raid` does for the automatic defense: the pending raid is consumed, the raid is resolved
## (or, when DECAY already ended the campaign, closed as CITY LOST), the profile and the save follow. Returns the events.
func fight_tide_raid(raid: SolaceTideRaid) -> Array[Dictionary]:
	var pending := pending_raid()
	if pending.is_empty() or raid == null:
		return []
	var won_before := campaign.raids_won
	campaign.pending_raids.erase(pending)
	campaign.next_raid_mods = {}
	var events: Array[Dictionary] = []
	if raid.over:
		events = raid.open_events.duplicate()
		events.append({"type": "raid_end", "won": false, "tier": "CITY LOST", "text": "Tide raid %d: CITY LOST in the DECAY." % (raid.raid_idx + 1)})
	else:
		events = raid.resolve()
	CampaignRules.name_pending_raids(campaign, lookup(), events)
	_raid_fought(won_before)
	return events


func _raid_fought(won_before: int) -> void:
	if campaign.raids_won > won_before and config().raid_win_event_enabled and campaign.venue_event_due < 0 and not campaign.is_over():
		campaign.venue_event_due = TerminalEventData.Venue.RAID_WIN  # EV-02 hosts (Q6): the hub opens the event after the result
	sync_profile_with_campaign()
	if campaign.outcome == CampaignState.Outcome.LOST:
		campaign_ended.emit(campaign)
	autosave()
	campaign_changed.emit(campaign)


# --- Hub events (EV-02 hosts: RAID_WIN after a raid fought at HQ, HQ_VIEW) ----------------------

## The venue whose event the hub owes the player now (-1 = none, or a run is under way).
func venue_event_due() -> int:
	return campaign.venue_event_due if campaign != null and not campaign.is_over() and not has_active_run() else -1


## Opens the owed hub event as a session (the netrun scene shows its page) and saves. The tier is the first
## launchable Site's (the one a plain run would take), else 1. Null when nothing is owed or no event can be drawn.
func start_venue_event() -> NetrunSession:
	var venue := venue_event_due()
	if venue < 0:
		return null
	_ensure_resolver()
	var living := campaign.living_operatives()
	if living.is_empty():
		campaign.venue_event_due = -1
		return null
	var sites := launchable_sites()
	var seed_rng := RngService.get_stream(&"map") if RngService.is_seeded() else RngStreams.make_stream(campaign.campaign_seed, &"map")
	netrun = NetrunSession.start_venue_event(resolver, campaign, living[0].id, venue, sites[0].tier if not sites.is_empty() else 1, seed_rng.randi(), corporation)
	run_changed.emit(netrun)
	autosave()
	return netrun


## The hub's call when it shows: opens the owed event (and goes to its page), else nothing. True when it did.
## Does nothing where scene switching is off (the tests call `start_venue_event` themselves).
func open_due_venue_event() -> bool:
	if not scene_switching_enabled or venue_event_due() < 0 or start_venue_event() == null:
		return false
	change_scene(NETRUN_SCENE)
	return true


# --- Save / load ------------------------------------------------------------------------------

func autosave() -> Error:
	if campaign == null:
		return ERR_UNCONFIGURED
	var data := {
		"corporation_id": String(campaign.corporation_id),
		"campaign": campaign.to_dict(),
		"run": netrun.to_dict() if netrun != null and not netrun.run.is_over() else {},
		"rng": RngService.to_dict(),
		"saved_at": Time.get_unix_time_from_system(),
	}
	return SaveService.save_dict(save_path(), data)


## Summary of a campaign slot for the title screen ({} when empty): corporation, heat,
## ice, runs, state, in_run, saved_at.
func slot_summary(slot: String) -> Dictionary:
	var path := SaveService.campaign_path(slot)
	if not SaveService.has_save(path):
		return {}
	var data := SaveService.load_dict(path)
	var c: Dictionary = data.get("campaign", {})
	if c.is_empty():
		return {}
	var outcome := int(c.get("outcome", 0))
	return {"corporation": String(data.get("corporation_id", "")), "heat": int(c.get("heat", 0)), "ice": int(c.get("ice_level", 0)),
		"runs": int(c.get("runs_completed", 0)), "started": int(c.get("runs_started", 0)), "state": state_word(outcome),
		"in_run": not data.get("run", {}).is_empty(), "saved_at": float(data.get("saved_at", 0.0)),
		"old_version": CampaignState.is_old_version(c)}


## A campaign outcome as a slot summary's "state" word (title_scene STATE_WORDS).
static func state_word(outcome: int) -> String:
	match outcome:
		CampaignState.Outcome.WON:
			return "won"
		CampaignState.Outcome.LOST:
			return "lost"
		CampaignState.Outcome.ABANDONED:
			return "abandoned"
	return "active"


## The slot saved most recently ("" when none), among the numbered slots.
func latest_slot() -> String:
	var best := ""
	var best_time := -1.0
	for slot in SaveService.list_campaign_slots():
		if slot == "gut_test" or slot == "demo":
			continue
		var s := slot_summary(slot)
		if not s.is_empty() and float(s["saved_at"]) > best_time:
			best_time = float(s["saved_at"])
			best = slot
	return best


func delete_slot(slot: String) -> void:
	SaveService.delete_save(SaveService.campaign_path(slot))
	if slot == save_slot:
		campaign = null
		netrun = null


## Closing the window (or Alt+F4) saves like the Quit button, so a fight in progress
## resumes where it was instead of at its first turn.
func _exit_tree() -> void:
	CityPrewarm.finish_all()  # jack-in prewarm: release the finished worker tasks before shutdown
	CityView3D.finish_jobs()  # QUIT1: and the city views' async model builds (exit crash 139)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_on_close()


func save_on_close() -> void:
	if campaign != null and not campaign.is_over():
		autosave()
	save_profile()


func quit_game() -> void:
	if campaign != null and not campaign.is_over():
		autosave()
	save_profile()
	if scene_switching_enabled:
		get_tree().quit()


# --- Leaving (designer ruling 2026-10-05, GDD 4.5) ---------------------------------------------

## Abandon run: the operative on the run is killed (NetrunSession.abandon, the death rule);
## the run ends, its outcome is recorded and saved like any death, and the campaign goes on at
## HQ. Returns the run's events ([] without a run in progress).
func abandon_run() -> Array[Dictionary]:
	if not has_active_run():
		return [] as Array[Dictionary]
	var events := netrun.abandon()
	after_step()
	run_abandoned.emit(events)
	return events


## What abandoning the run would cost (NetrunSession.abandon_preview; {} without a run).
func abandon_run_preview() -> Dictionary:
	return netrun.abandon_preview() if has_active_run() else {}


## Abandon campaign: it ends as ABANDONED (ExitRules) through the campaign's end: the profile
## counts a lost campaign, the slot is saved with its end (its case file reads ABANDONED) and
## HQ shows the end page. Refused while a run is in progress.
func abandon_campaign() -> Array[Dictionary]:
	var events := ExitRules.abandon_campaign(campaign, has_active_run())
	if campaign == null or not campaign.is_over():
		return events
	sync_profile_with_campaign()
	autosave()
	campaign_ended.emit(campaign)
	campaign_changed.emit(campaign)
	return events


## What abandoning the campaign would cost (ExitRules.abandon_campaign_preview).
func abandon_campaign_preview() -> Dictionary:
	return ExitRules.abandon_campaign_preview(campaign, has_active_run())


func resume() -> bool:
	_ensure_resolver()
	resume_error = ""
	if not has_save():
		return false
	var data := SaveService.load_dict(save_path())
	if data.is_empty() or not data.has("campaign"):
		return false
	if CampaignState.is_old_version(data["campaign"]):
		resume_error = OLD_SAVE_ERROR  # v2 port S10: a wheel-era save is refused, never half-loaded
		return false
	_restore_lookup()
	campaign = CampaignState.from_dict(data["campaign"])
	corporation = lookup().get_content(StringName(String(data.get("corporation_id", DEFAULT_CORPORATION)))) as CorporationData
	if corporation != null and corporation.generated_from_profile and not campaign.generated.is_empty():
		corporation = build_generated(corporation.id, campaign.generated)
	if data.has("rng") and not data["rng"].is_empty():
		RngService.from_dict(data["rng"])
	var run_data: Dictionary = data.get("run", {})
	netrun = NetrunSession.from_dict(resolver, campaign, run_data, corporation) if not run_data.is_empty() else null
	_history_recorded = false  # the resumed run's outcome is still to be recorded
	_reset_profile_sync()
	campaign_changed.emit(campaign)
	run_changed.emit(netrun)
	return true


func save_profile() -> Error:
	return SaveService.save_dict(profile_path(), {"profile": profile.to_dict()})


func load_profile() -> void:
	load_profile_from(profile_path(), _slot_profile_path(save_slot))


## Loads the profile at `path`, or `legacy` (a per-slot profile from before H12) when
## `path` is missing, or a fresh profile.
func load_profile_from(path: String, legacy: String) -> void:
	if not SaveService.has_save(path) and SaveService.has_save(legacy):
		path = legacy
	if SaveService.has_save(path):
		var data := SaveService.load_dict(path)
		profile = ProfileState.from_dict(data.get("profile", {}))
	else:
		profile = ProfileState.new()


func clear_run() -> void:
	netrun = null
	autosave()


## Deletes the slot's campaign (and a test slot's private profile; the shared profile stays).
func delete_save() -> void:
	SaveService.delete_save(save_path())
	if is_private_slot(save_slot):
		SaveService.delete_save(profile_path())


# --- Scenes ----------------------------------------------------------------------------------

func change_scene(scene_path: String) -> void:
	# ANIM-R1 M1: one scene change per frame (two presses in one frame ask once).
	if scene_switching_enabled and _changed_frame == Engine.get_process_frames():
		return
	_changed_frame = Engine.get_process_frames()
	SignalBus.scene_change_requested.emit(scene_path)
	if scene_switching_enabled:
		get_tree().change_scene_to_file(scene_path)


## The process frame the last scene change was asked on (ANIM-R1 M1).
var _changed_frame: int = -1


## ANIM-R1 M1: true while a scene change is under way (a jack in or out): every
## scene-changing action does nothing then, so a second press during the jack never
## starts a second run or asks for a second scene.
func scene_change_pending() -> bool:
	return Fx.transitioning()


func go_to_title() -> void:
	if scene_change_pending():
		return
	if has_node("/root/Dialogue"):
		get_node("/root/Dialogue").clear()
	change_scene(TITLE_SCENE)


## Jack out (STYLE_GUIDE 5): wireframe dissolves back to the deck CRT. NA-25b: `street` (the street dive has just played backwards to the
## HQ page) ends with the HQ side of the entry in reverse, the CRT coming back on over the jack-in's link.
func go_to_hq(street: bool = false) -> void:
	if scene_change_pending():
		return
	if scene_switching_enabled:
		if street and not street_link.is_empty():
			Fx.jack_out_link(func() -> void: change_scene(HQ_SCENE), street_link, tr("HQ"))
		else:
			Fx.jack_out(func() -> void: change_scene(HQ_SCENE), -1.0, tr("HQ"))
	else:
		change_scene(HQ_SCENE)


## Jack in: the camera pushes into the deck CRT and dissolves to wireframe. ANIM-R3 B1:
## `before_switch` (optional) runs at the switch, under the opaque cover (at once when no
## jack plays); `site_id` names the destination before the run exists.
func go_to_netrun(before_switch: Callable = Callable(), site_id: StringName = &"") -> void:
	if scene_change_pending():
		return
	AudioDirector.play_sfx("jack_in")
	# Jack-in prewarm: the netrun scene and the city's sea and land load during the cover's run-in if the HQ did not start them.
	ScenePrewarm.request(get_tree(), NETRUN_SCENE)
	if CityView3D.can_render():
		CityPrewarm.start(CityView3D.CONFIG, CityPlan.current_seed(), CityView3D.OUTER_GROUND_BU)
	_before_switch = before_switch
	if scene_switching_enabled:
		# ART-7 3B: along the link on the City Grid when the jack starts from one (4.6). NA-25: the
		# jack ends at the CRT collapse and the netrun scene plays the dive (`take_street_entry`).
		var link := jack_link(site_id)
		street_entry = true
		if not link.is_empty():
			link["street"] = true
			street_link = link.duplicate()
		Fx.jack_in_link(_switch_to_netrun, link, jack_destination(site_id), jack_note(), jack_tier(site_id))
	else:
		street_entry = false
		_switch_to_netrun()


## NA-25b: the street jack-in's link (screen px of the HQ's map), kept for the jack-out's CRT (`go_to_hq(true)`).
var street_link: Dictionary = {}

## NA-25: true from a jack in until the netrun scene takes it (it then plays the entry's dive).
var street_entry: bool = false


## NA-25: whether the jack that brought the netrun scene in was a street entry; clears it (the scene calls this once, on load).
func take_street_entry() -> bool:
	var was := street_entry
	street_entry = false
	return was


## ART-7 3B (4.6): the link a jack in runs along: {from, to: the ends' terminal names; points:
## the link on screen (from the City Grid's map in the current scene, empty when none shows);
## slices: the operative's wheel colours}; {} when no Site is named.
## The terminal's node number for a Site (`_terminal_name`).
const TERMINAL_NODE := "S-%02d"


func jack_link(site_id: StringName, operative_id: StringName = &"") -> Dictionary:
	if site_id == &"" or corporation == null or campaign == null:
		return {}
	var to_site := CampaignRules.site_data(corporation, site_id)
	if to_site == null:
		return {}
	# The owned end: home or a claimed Site linked to the target (lowest id first; S-MAPVIEW:
	# shared with the route page, whose nodes sit along this link).
	var from_id := CampaignRules.jack_from_site(corporation, campaign, site_id)
	var from_site := CampaignRules.site_data(corporation, from_id) if from_id != &"" else null
	var points := PackedVector2Array()
	var scene := get_tree().current_scene
	if scene != null:
		for o in scene.find_children("*", "CityMapOverlay", true, false):
			var ov := o as CityMapOverlay
			if ov.is_visible_in_tree() and ov.has_site(site_id):
				var xf := ov.get_global_transform_with_canvas()
				var a := ov.icon_at(from_id) if from_id != &"" else Vector2.INF
				var b := ov.icon_at(site_id)
				if b.x != INF:
					if a.x != INF:
						points.append(xf * a)
					points.append(xf * b)
				break
	var slices: Array[Color] = []
	var op: OperativeState = campaign.get_operative(operative_id) if operative_id != &"" else null
	if op == null and not campaign.living_operatives().is_empty():
		op = campaign.living_operatives()[0]
	if op != null:
		for id in op.slot_slice_ids:
			var sd := lookup().get_content(id) as SliceData
			if sd != null:
				slices.append(Palette.slice_color(sd.slice_type))
	# NA-25b r3: the operative (the jack's wheel is that class wheel) and the building the run builds (the hub hold's CRT line).
	return {"from": _terminal_name(from_site, "RELAY"), "to": _terminal_name(to_site, "SITE"), "points": points, "slices": slices,
		"operative": op, "build": String(site_id)}


## A Site as the Cell's terminal writes it ("S-07"): its node number on the corporation's grid.
## Site names are gone (W0 SITENAMES), some Site ids read as names, and two Sites can share a type
## word, so a number keeps `--from` / `--to` distinct (art-pass review 2026-10-18).
func _terminal_name(site: SiteData, fallback: String) -> String:
	if site == null or corporation == null:
		return fallback
	return TERMINAL_NODE % corporation.city_grid.sites.find(site)


## ANIM-R2 R5: where a jack in connects to, named on the cover: the run's Site (its
## translated name), else the net.
func jack_destination(site_id: StringName = &"") -> String:
	if site_id != &"" and corporation != null:
		var named := CampaignRules.site_data(corporation, site_id)
		if named != null:
			return SiteText.tiered(named)
	if netrun != null and corporation != null:
		var sd := CampaignRules.site_data(corporation, netrun.run.site_id)
		if sd != null:
			return SiteText.tiered(sd)
	return tr("the net")


## ANIM-R6 B13: the tier (1-4) of the Site a jack in connects to (its icon on the cover), 0
## when no Site is named.
func jack_tier(site_id: StringName = &"") -> int:
	if corporation == null:
		return 0
	var id := site_id if site_id != &"" else (netrun.run.site_id if netrun != null else &"")
	var sd := CampaignRules.site_data(corporation, id) if id != &"" else null
	return sd.tier if sd != null else 0


## ANIM-R3 B5: the jack cover's second line: a run that opens on a raid interlude says so
## ("CONNECTING TO SCRUB RECORDS" then the stamp); "" otherwise. ANIM-R4 H11a: the stamp names
## the corporation that raids ("RAID INCOMING" over "SOLACE BIOSYSTEMS").
func jack_note() -> String:
	# Before the run is built (ANIM-R3 B1) a queued raid tells: a run opens on it.
	if (netrun != null and netrun.in_raid()) or (_before_switch.is_valid() and campaign != null and not campaign.pending_raids.is_empty()):
		return tr("RAID INCOMING\n%s") % (TextDb.t(corporation, "display_name") if corporation != null else "")
	return ""


func _ensure_resolver() -> void:
	if resolver == null:
		resolver = _make_context()


## v2 port S10: the game context (the registry content and config) netruns and the campaign rules run on.
static func _make_context() -> GameContext:
	return GameContext.new(ContentRegistry.config, ContentLookup.new().add_registry(ContentRegistry))
