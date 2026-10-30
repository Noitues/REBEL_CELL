class_name NetrunSession
extends RefCounted
## One netrun from launch to completion or death (GDD 4.2, 6.3, 11): map movement,
## node contents, combats, rewards, Mainframe shops, Terminal events, banking and the
## campaign write-back. Pure data + rules; RunManager (autoload) wraps it.
##
## Randomness: the run's own RngStreams derived from the run seed. Stream use:
##   map     - map generation
##   combat  - enemy pick and each combat's seed
##   rewards - Cycles rolled, asset drops, reward offers, shop stock and prices
##   events  - Terminal event pick
## Every public method appends to `last_events` (plain dictionaries with "text").

const CYCLES_PER_SCHEMATIC_FALLBACK := 10
const BUG_CARD_ID := &"bug"
## RunState.kind of the Solace HQ ladder run.
const HQ_LADDER_KIND := "hq"
## RunState.kind of a hub event session (EV-02 hosts): one event of a venue (RAID_WIN after a raid fought
## at HQ, HQ_VIEW), played out of a netrun. No map, no Rank, no netrun count; Cycles are bought from Schematics.
const EVENT_KIND := "event"

var config: CampaignConfigData
var lookup: ContentLookup
var resolver: CombatResolver
var campaign: CampaignState
## The corporation being run against (null in bare rule tests: no Grid effects then).
var corporation: CorporationData = null
var run: RunState
var streams: RngStreams
var combat: CombatSession = null
## v2 port S5 (the combat_model seam): the live Shifting Waves fight of a Waves netrun (null outside one), the rules
## it runs on (made from the operative's build at the run's tier) and its own fight stream (saved with the fight).
var waves: WavesSession = null
var waves_rules: WavesRules = null
var _waves_stream: RandomNumberGenerator = null
var _waves_class: WavesClassData = null
var last_events: Array[Dictionary] = []
## Tooling hook (tools/balance): called with (action, result, combat state) after every accepted combat
## action, before a finished fight is settled. Empty in the game; it observes and never changes state.
var combat_observer: Callable = Callable()
var _pools: Dictionary = {}


# --- Lifecycle -------------------------------------------------------------------

## Launches a netrun for the roster operative `operative_id` at `tier`. MINOR Heat
## complications queued on the campaign are consumed here (shop stock, elite frequency).
## EX-11: `building` (a kind from `CampaignRules.exploit_building_for`) plays the exploit building's graph instead of the
## generated map (stream `exploit_graph`; the `map` stream is not drawn).
## v2 port S5: `model` is the fight seam (NetrunWaves.MODEL_*): &"waves" plays Shifting Waves fights on run HP
## (config run_hp), marks the map (Adjuster flags, the final Rack's fixed lineup) and deals the INFECTED Bug cards;
## the default &"wheel" is the v1 wheel, kept for the old tests until S10 deletes it.
## v2 port S7: `doses` = DOSE cards the operative carries from the defense deck (GDD 4.3; Waves runs only, at most
## config dose_carry_max).
static func start(p_resolver: CombatResolver, p_campaign: CampaignState, operative_id: StringName, tier: int, site_id: StringName, run_seed: int, corp: CorporationData = null, building: StringName = &"", model: StringName = NetrunWaves.MODEL_WHEEL, doses: int = 0) -> NetrunSession:
	var s := NetrunSession.new()
	s._bind(p_resolver, p_campaign)
	s.corporation = corp
	s._build_pools()  # a built REBEL_CELL picks its own elites
	var op := p_campaign.get_operative(operative_id)
	if op == null or not op.alive:
		push_error("NetrunSession: no living operative '%s'." % operative_id)
		return null
	s.run = RunState.new()
	s.run.run_seed = run_seed
	s.run.tier = tier
	s.run.site_id = site_id
	s.run.operative = op.duplicate_state()
	s.streams = RngStreams.seeded(run_seed)
	var left_post := s._leave_post(operative_id)
	s._take_carried_mods()
	if corp != null and corp.city_grid != null and p_campaign.grid != null:
		var site := CampaignRules.site_data(corp, site_id)
		s.run.patrol = site != null and CampaignRules.is_patrol(p_campaign, site)
	var elite_pct := p_campaign.elite_frequency_pct(s.config)
	var shop_delta := 0
	for m in p_campaign.pending_complications:
		match int(m["type"]):
			RC.RuleModifierType.ELITE_FREQUENCY_PCT:
				elite_pct += float(m["value"])
			RC.RuleModifierType.SHOP_STOCK:
				shop_delta += int(m["value"])
	s.run.combat_overrides["shop_stock_delta"] = shop_delta
	p_campaign.pending_complications.clear()
	if building != &"":
		var bsite := CampaignRules.site_data(corp, site_id) if corp != null else null
		var exploit: String = KeyLots.NAMES.get(bsite.exploit_type, "") if bsite != null else ""
		s.run.exploit_building = building
		s.run.map = ExploitBuildingGraph.generate(s.config, RngStreams.make_stream(run_seed, RngStreams.EXPLOIT_GRAPH_STREAM), exploit, tier)
	else:
		s.run.map = MapGenerator.generate(tier, s.config, s.streams.get_stream(&"map"), elite_pct, s.config.map_v2_enabled)
	var fa := SolaceTideCampaign.front_args(p_campaign, corp, s.config)
	BloomRules.begin(s.run.corp_theme.solace, s.config, corp, tier, false, fa["infected"], fa["band"], fa["virus"])
	s._bloom_load_keys(corp)
	s._halcyon_begin_street(corp, site_id)
	p_campaign.runs_started += 1
	s.last_events = [{"type": "run_start", "text": "Netrun started: %s, tier %d, seed %d." % [op.name, tier, run_seed]}]
	s.last_events.append_array(left_post)
	if model == NetrunWaves.MODEL_WAVES:
		s._waves_begin()
		s._carry_doses(doses)
	else:
		s._apply_bug_cards()
	s._apply_boosts()
	s._compiler_rack_bonus()
	s._maybe_raid_interlude()
	s._sync()
	NetrunArtExport.on_run_start(s)  # NA-02 tooling hook: observes only, empty in the game
	return s


## A stationed operative leaves its Safehouse to run (GDD 5.4: stationed instead of running).
func _leave_post(operative_id: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var post := CampaignRules.stationed_site(campaign, operative_id)
	if post != &"":
		CampaignRules.recall(campaign, operative_id)
		out.append({"type": "recalled", "operative": operative_id, "site": post, "text": "%s leaves the post on %s to run." % [run.operative.name, post]})
	return out


## Heat entering `node_id` adds, as it will be applied (ICE scaling included).
func node_heat(node_id: StringName) -> int:
	var node := run.map.get_node(node_id)
	if node.is_empty():
		return 0
	var heat := int(node.get("heat", 0))
	if int(node["type"]) == RC.InfilNodeType.SERVER_RACK:
		if is_waves() and node_id != run.map.final_node_id():
			return 0  # GDD 4.2: Rack Heat at the final Rack only
		heat = _rack_heat_override(heat)
	return HeatRules.scaled_delta(campaign, heat, config)


## The Rack capture Heat after a Daemon's override (Scrubber), without running the hooks.
func _rack_heat_override(heat: int) -> int:
	for id in run.operative.daemon_ids:
		var d := lookup.get_content(id) as DaemonData
		if d == null or d.custom_handler == null:
			continue
		for e in d.custom_handler.new().handle({"trigger": RC.Trigger.ON_SERVER_RACK_CAPTURE, "source_id": d.id, "daemon": d, "run": run}, run, null):
			if e.get("type", "") == "heat_override":
				heat = int(e["amount"])
	return heat


## node_heat for every node of the map (what the map labels show).
func map_heat() -> Dictionary:
	var out := {}
	for node in run.map.all_nodes():
		out[node["id"]] = node_heat(node["id"])
	return out


## Netrun boosts bought at HQ (GDD 11.4): starting Cycles, run-only cards, extra max RAM.
func _apply_boosts() -> void:
	for id in campaign.pending_boosts:
		var boost: NetrunBoostData = null
		for b in config.netrun_boosts:
			if b != null and b.id == id:
				boost = b
		if boost == null:
			continue
		run.cycles += boost.cycles
		for card in boost.temp_cards:
			if card != null:
				run.operative.deck.append(card.id)
				run.temp_cards.append(card.id)
		if boost.max_ram_bonus != 0:
			run.combat_overrides["max_ram"] = int(run.combat_overrides.get("max_ram", (lookup.get_content(run.operative.class_id) as ClassData).max_ram)) + boost.max_ram_bonus
		last_events.append({"type": "boost", "boost": boost.id, "text": "Boost: %s." % boost.display_name})
	campaign.pending_boosts.clear()


## Compiler Rack (GDD 3.2): a run launched next to an active one starts with a bonus card
## offer (one per adjacent Rack).
func _compiler_rack_bonus() -> void:
	if corporation == null:
		return
	var racks := CampaignRules.compiler_racks_next_to(campaign, corporation, lookup, run.site_id)
	for i in racks:
		_offer(&"card", _card_pool(), config.card_reward_choices, streams.get_stream(&"rewards"))
	if racks > 0:
		run.phase = RunState.Phase.REWARD
		last_events.append({"type": "compiler_rack", "count": racks, "text": "Compiler Rack: %d bonus card offer(s) before jacking in." % racks})


## A single-combat run (GDD 3.3 Reclaim, 11.7 final breach): one node, one fight.
static func start_special(p_resolver: CombatResolver, p_campaign: CampaignState, operative_id: StringName, kind: String, site_id: StringName, tier: int, run_seed: int, enemy_id: StringName, overrides: Dictionary, corp: CorporationData = null) -> NetrunSession:
	var s := NetrunSession.new()
	s._bind(p_resolver, p_campaign)
	s.corporation = corp
	s._build_pools()  # a built REBEL_CELL picks its own elites
	var op := p_campaign.get_operative(operative_id)
	if op == null or not op.alive:
		push_error("NetrunSession: no living operative '%s'." % operative_id)
		return null
	s.run = RunState.new()
	s.run.run_seed = run_seed
	s.run.tier = tier
	s.run.site_id = site_id
	s.run.kind = kind
	s.run.forced_enemy_id = enemy_id
	s.run.combat_overrides = overrides.duplicate(true)
	s.run.operative = op.duplicate_state()
	s.streams = RngStreams.seeded(run_seed)
	var left_post := s._leave_post(operative_id)
	s._take_carried_mods()
	var graph := MapGraph.new()
	graph.layers.append([{"id": MapGraph.make_id(1, 0), "layer": 1, "index": 0, "type": RC.InfilNodeType.SERVER_RACK,
		"elite": true, "next": [] as Array[StringName], "heat": 0}])
	s.run.map = graph
	if kind == "boss":
		var fa := SolaceTideCampaign.front_args(p_campaign, corp, s.config)
		BloomRules.begin(s.run.corp_theme.solace, s.config, corp, tier, true, fa["infected"], fa["band"], fa["virus"])
		s._bloom_load_keys(corp)
	p_campaign.runs_started += 1
	s.last_events = [{"type": "run_start", "text": "%s run started: %s vs %s." % [kind.capitalize(), op.name, enemy_id]}]
	s.last_events.append_array(left_post)
	s._apply_bug_cards()
	s._apply_boosts()  # HQ boosts apply to the final breach and Reclaim runs too
	s._sync()
	return s


## EV-02 hosts: the hub event session for the living operative `operative_id`: draws one event of
## `venue` (RAID_WIN / HQ_VIEW) from the `events` stream of `run_seed`, opens it, and clears the campaign's
## `venue_event_due`. The session starts with Cycles bought from Schematics at the config ratio (its purse);
## the Cycles left at the end convert back (whole Schematics, rounded down). Null (and the due mark cleared)
## when no event of the venue can be drawn.
static func start_venue_event(p_resolver: CombatResolver, p_campaign: CampaignState, operative_id: StringName, venue: int, tier: int, run_seed: int, corp: CorporationData = null) -> NetrunSession:
	var s := NetrunSession.new()
	s._bind(p_resolver, p_campaign)
	s.corporation = corp
	s._build_pools()
	var op := p_campaign.get_operative(operative_id)
	if op == null or not op.alive:
		push_error("NetrunSession: no living operative '%s'." % operative_id)
		return null
	p_campaign.venue_event_due = -1
	s.run = RunState.new()
	s.run.run_seed = run_seed
	s.run.tier = tier
	s.run.kind = EVENT_KIND
	s.run.operative = op.duplicate_state()
	s.streams = RngStreams.seeded(run_seed)
	var pool := EventRules.venue_pool(s.lookup, venue, p_campaign.corporation_id, tier)
	var chosen := EventRules.venue_pick(s.lookup, pool, s.streams.get_stream(EventRules.STREAM))
	if chosen == &"":
		return null
	var graph := MapGraph.new()
	graph.layers.append([{"id": MapGraph.make_id(1, 0), "layer": 1, "index": 0, "type": RC.InfilNodeType.TERMINAL,
		"elite": false, "next": [] as Array[StringName], "heat": 0}])
	s.run.map = graph
	s.run.purse_cycles = EventRules.purse_for(p_campaign.schematics, s.config.cycles_per_schematic)
	s.run.cycles = s.run.purse_cycles
	s._take_carried_mods()
	s.run.event_id = chosen
	s.run.phase = RunState.Phase.EVENT
	var ev := s.lookup.get_content(chosen) as TerminalEventData
	s.last_events = [{"type": "event", "event_id": chosen, "venue": venue, "text": "%s: %s" % [TerminalEventData.Venue.keys()[venue], ev.title]}]
	s._sync()
	return s


## EV-02 hosts: a hub event session (kind "event")?
func is_event_session() -> bool:
	return run != null and run.kind == EVENT_KIND


## EV-02 hosts: next_combat_overrides an HQ event left on the campaign join this run's pending modifiers.
func _take_carried_mods() -> void:
	for m in campaign.carried_combat_mods:
		run.combat_mods.append(m.duplicate(true))
	campaign.carried_combat_mods.clear()


## WH-HQ-LAUNCH: the Solace HQ breach as the GENOME CORE ladder (run kind "hq"): a map from
## SolaceHqGraph.generate (stream `hq_graph` of the run seed), the crown fight is the final boss,
## winning it completes the HQ run (campaign WON). A mid-ladder won fight continues the run.
static func start_hq_ladder(p_resolver: CombatResolver, p_campaign: CampaignState, operative_id: StringName, site_id: StringName, tier: int, run_seed: int, corp: CorporationData) -> NetrunSession:
	var s := NetrunSession.new()
	s._bind(p_resolver, p_campaign)
	s.corporation = corp
	s._build_pools()
	var op := p_campaign.get_operative(operative_id)
	if op == null or not op.alive:
		push_error("NetrunSession: no living operative '%s'." % operative_id)
		return null
	s.run = RunState.new()
	s.run.run_seed = run_seed
	s.run.tier = tier
	s.run.site_id = site_id
	s.run.kind = HQ_LADDER_KIND
	s.run.operative = op.duplicate_state()
	s.streams = RngStreams.seeded(run_seed)
	var left_post := s._leave_post(operative_id)
	s._take_carried_mods()
	var graph_stream := RngStreams.make_stream(run_seed, RngStreams.HQ_GRAPH_STREAM)
	if EyeRules.applies(corp):
		s._halcyon_begin_hq(corp, site_id, graph_stream)
	else:
		s.run.map = SolaceHqGraph.generate(s.config, graph_stream)
	var fa := SolaceTideCampaign.front_args(p_campaign, corp, s.config)
	BloomRules.begin(s.run.corp_theme.solace, s.config, corp, tier, true, fa["infected"], fa["band"], fa["virus"])
	s._bloom_load_keys(corp)
	p_campaign.runs_started += 1
	s.last_events = [{"type": "run_start", "text": "HQ ladder started: %s, tier %d, seed %d." % [op.name, tier, run_seed]}]
	s.last_events.append_array(left_post)
	s._apply_bug_cards()
	s._apply_boosts()
	s._sync()
	return s


## Halcyon v2 (WH-21): the street launch snapshot (rule 6): Spotted level 0 / 1 / 2, taken once and
## never changed mid-run.
func _halcyon_begin_street(corp: CorporationData, site_id: StringName) -> void:
	if not EyeRules.applies(corp):
		return
	run.corp_theme.halcyon.spotted_level = EyeRules.spotted_level(campaign.corp_theme.halcyon, EyeRules.bearing_deg(corp.city_grid, site_id), config)


# --- Halcyon HQ: the gaze (WH-22) ------------------------------------------------------------

## The extra gaze steps a climb edge `from_id` -> `node` takes over a normal one.
func hq_climb_extra(node: Dictionary, from_id: StringName) -> int:
	return config.hq_gaze_step_per_climb - config.hq_gaze_step_per_node if HalcyonHqGraph.is_climb(node, from_id) else 0


## Whether the Eye is asleep now (Cut the Power).
func hq_asleep() -> bool:
	return run.corp_theme.halcyon.hq_asleep_left > 0


## The state of option `node_id` as it would be on arrival: the gaze at (eye_step + the climb
## extra) for this run's launch phase, with the beam at the current Alert. Pure; nothing changes.
func hq_option_state(node_id: StringName) -> EyeRules.NodeState:
	var h := run.corp_theme.halcyon
	var node := run.map.get_node(node_id)
	var step := h.eye_step + hq_climb_extra(node, run.current_node_id)
	return EyeRules.node_state(node, h.eye_phase, step, h.hq_alert, hq_asleep(), config)


## Every option's state: {node id: EyeRules.NodeState} over `available_nodes()` (also the closed ones).
func hq_option_states() -> Dictionary:
	var out := {}
	if not run.corp_theme.halcyon.hq:
		return out
	for id in available_nodes():
		out[id] = hq_option_state(id)
	return out


## The options that can be entered now (OPEN or SPOTTED).
func hq_enterable_nodes() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in available_nodes():
		if not run.corp_theme.halcyon.hq or EyeRules.enterable(hq_option_state(id)):
			out.append(id)
	return out


## The eye dial: the gaze centre now and for the next `hq_dial_steps - 1` steps, [{step, centre, asleep}].
func hq_dial() -> Array[Dictionary]:
	var h := run.corp_theme.halcyon
	var out: Array[Dictionary] = []
	for i in config.hq_dial_steps:
		out.append({"step": h.eye_step + i, "centre": EyeRules.gaze_centre(h.eye_phase, h.eye_step + i, config), "asleep": i < h.hq_asleep_left})
	return out


## Hover on an edge: the gaze at arrival, {state, centre, step}.
func hq_edge_preview(node_id: StringName) -> Dictionary:
	var h := run.corp_theme.halcyon
	var step := h.eye_step + hq_climb_extra(run.map.get_node(node_id), run.current_node_id)
	return {"state": hq_option_state(node_id), "centre": EyeRules.gaze_centre(h.eye_phase, step, config), "step": step}


## Entering a node takes a gaze step (a climb takes more), spends one asleep step and clears the
## Stall mark; the entered state is kept for the fight's Blade.
func _hq_after_enter(state: EyeRules.NodeState, extra: int) -> void:
	var h := run.corp_theme.halcyon
	h.entered_state = state
	_hq_step(config.hq_gaze_step_per_node + extra)
	h.stalled_this_layer = false


func _hq_step(steps: int) -> void:
	var h := run.corp_theme.halcyon
	h.eye_step += steps
	h.hq_asleep_left = maxi(0, h.hq_asleep_left - steps)


## Whether Stall is allowed: one per layer, unless every option is closed (then the Eye must pass).
func can_stall() -> bool:
	var h := run.corp_theme.halcyon
	if not h.hq or run.phase != RunState.Phase.MAP or run.is_over():
		return false
	return not h.stalled_this_layer or hq_enterable_nodes().is_empty()


## Stall (rule 18): advance the gaze one step, complete nothing, add Alert.
func stall() -> Array[Dictionary]:
	last_events = []
	if not can_stall():
		return _refuse("Stall is not available here.")
	var h := run.corp_theme.halcyon
	_hq_step(config.hq_gaze_step_per_stall)
	h.hq_alert += config.hq_alert_gain_stall
	h.stalled_this_layer = true
	last_events.append({"type": "stall", "step": h.eye_step, "alert": h.hq_alert, "text": "Stall: the Eye passes (step %d, Alert %d)." % [h.eye_step, h.hq_alert]})
	_sync()
	return last_events


## What Stall would do: {step, alert, centre, states} (the options as they would read after it).
func stall_preview() -> Dictionary:
	if not can_stall():
		return {}
	var copy := NetrunSession.from_dict(resolver, campaign.duplicate_state(), to_dict(), corporation)
	copy.stall()
	var h := copy.run.corp_theme.halcyon
	return {"step": h.eye_step, "alert": h.hq_alert, "centre": EyeRules.gaze_centre(h.eye_phase, h.eye_step, config), "states": copy.hq_option_states()}


## Whether the operative stands in the Power Room with the action unused.
func can_cut_power() -> bool:
	var h := run.corp_theme.halcyon
	if not h.hq or h.power_cut_used or run.phase != RunState.Phase.MAP or run.is_over() or run.current_node_id == &"":
		return false
	return bool(run.current_node().get("power", false))


## Cut the Power (rule 20): once per run, in the Power Room. The Eye sleeps for N gaze steps.
func cut_the_power() -> Array[Dictionary]:
	last_events = []
	if not can_cut_power():
		return _refuse("The Power Room action is not available.")
	var h := run.corp_theme.halcyon
	h.power_cut_used = true
	h.hq_asleep_left = config.hq_power_cut_steps
	h.hq_alert += config.hq_alert_gain_power_cut
	last_events.append({"type": "power_cut", "asleep": h.hq_asleep_left, "alert": h.hq_alert, "text": "The Eye sleeps for %d steps (Alert %d)." % [h.hq_asleep_left, h.hq_alert]})
	_sync()
	return last_events


## Cut the Power's preview: {asleep, alert}, or {} when it isn't available.
func cut_power_preview() -> Dictionary:
	if not can_cut_power():
		return {}
	return {"asleep": config.hq_power_cut_steps, "alert": run.corp_theme.halcyon.hq_alert + config.hq_alert_gain_power_cut}


## Halcyon v2 (rules 7-9): the Blade level on the fight at the current node: the launch level on the
## street; in the HQ, 0 off the Eye, else the launch level raised by Lockdown (capped).
func eye_blade_level() -> int:
	var h := run.corp_theme.halcyon
	if h.hq:
		if h.entered_state != EyeRules.NodeState.SPOTTED:
			return 0
		return EyeRules.hq_blade_level(h.spotted_level, h.hq_alert, config)
	return h.spotted_level


func _eye_fight_class(final_rack: bool) -> StringName:
	return EyeRules.fight_class(run.current_node(), final_rack and run.kind == "netrun")


## The combat override the Blade adds to the fight at the current node ({} when it is off).
func _blade_overrides(final_rack: bool) -> Dictionary:
	if run.map == null or run.current_node_id == &"":
		return {}
	var h := run.corp_theme.halcyon
	if not h.hq and h.spotted_level <= 0:
		return {}
	return {"blade": true} if EyeRules.blade_applies(eye_blade_level(), _eye_fight_class(final_rack), config) else {}


## Halcyon v2 (rule 3-4): a campaign turn ends with the run (won, died or abandoned). The Eye
## ticks, then an Exploit extracted this turn (`events` holds an "exploit" event) fixes it on that
## Site's octant. Logs the move.
func _eye_turn_end(events: Array[Dictionary]) -> void:
	if not EyeRules.applies(corporation):
		return
	var fix_bearing := -1
	for e in events:
		if e.get("type", "") == "exploit":
			fix_bearing = EyeRules.bearing_deg(corporation.city_grid, run.site_id)
	var h := campaign.corp_theme.halcyon
	var r := EyeRules.campaign_turn(h, config, fix_bearing)
	var text := "The Eye moves to octant %d." % h.eye_index if r["moved"] else "The Eye holds (%d turn(s) left fixed)." % h.eye_fixed_left
	if r["fixed"]:
		text = "The Eye is FIXED on octant %d for %d turns." % [h.eye_index, h.eye_fixed_left]
	last_events.append({"type": "eye_turn", "index": h.eye_index, "fixed_left": h.eye_fixed_left, "moved": r["moved"], "fixed": r["fixed"], "text": text})


## Halcyon v2 (WH-22): the HQ run's Eye state and graph. The launch snapshot (`spotted_level`)
## is taken once from the campaign's Eye and the HQ site's bearing; Alert starts at it; the graph is
## rebuilt from stream `hq_graph` until it is reachable for the launch phase.
func _halcyon_begin_hq(corp: CorporationData, site_id: StringName, graph_stream: RandomNumberGenerator) -> void:
	var h := run.corp_theme.halcyon
	h.hq = true
	h.eye_phase = campaign.corp_theme.halcyon.eye_index
	h.eye_step = 0
	h.spotted_level = EyeRules.spotted_level(campaign.corp_theme.halcyon, EyeRules.bearing_deg(corp.city_grid, site_id), config)
	h.hq_alert = h.spotted_level
	run.map = HalcyonHqGraph.generate(config, graph_stream, h.eye_phase)


## Halcyon HQ non-fight rooms: a rest bay heals, an Evidence Locker offers a Daemon, the Power Room
## waits for Cut the Power. Returns the events, or [] when `node` is a fight / event / shop.
func _halcyon_room(node: Dictionary) -> Array[Dictionary]:
	if bool(node.get("rest", false)):
		var healed := mini(run.operative.max_hp - run.operative.hp, run.operative.max_hp * config.halcyon_hq_rest_heal_pct / 100)
		run.operative.hp += healed
		last_events.append({"type": "hq_rest", "amount": healed, "text": "Maintenance Bay: +%d HP (%d/%d)." % [healed, run.operative.hp, run.operative.max_hp]})
		_sync()
		return last_events
	if bool(node.get("cache", false)):
		var daemons: Array = []
		for d in _pools["daemons"]:
			if not run.operative.daemon_ids.has(d):
				daemons.append(d)
		_offer(&"daemon", daemons, config.halcyon_hq_cache_choices, streams.get_stream(&"rewards"))
		if not run.pending_rewards.is_empty():
			run.phase = RunState.Phase.REWARD
		_sync()
		return last_events
	if bool(node.get("power", false)):
		last_events.append({"type": "power_room", "text": "The Power Room: the Eye's feed can be cut once."})
		_sync()
		return last_events
	return [] as Array[Dictionary]


## Whether the HQ breach of `corp` runs through the ladder (Solace and Halcyon so far; the other
## corporations keep the single-node "boss" run until their HQ slices).
static func uses_hq_ladder(corp: CorporationData) -> bool:
	return corp != null and (corp.id == BloomRules.SOLACE_ID or corp.id == EyeRules.HALCYON_ID)


static func from_dict(p_resolver: CombatResolver, p_campaign: CampaignState, d: Dictionary, corp: CorporationData = null) -> NetrunSession:
	var s := NetrunSession.new()
	s._bind(p_resolver, p_campaign)
	s.corporation = corp
	s._build_pools()  # a built REBEL_CELL picks its own elites
	s.run = RunState.from_dict(d.get("run", {}))
	if s.run.normal_fights_started < 0:
		s.run.normal_fights_started = legacy_normal_fights(s.run, s.config)
	s.streams = RngStreams.from_dict(s.run.streams)
	if not s.run.combat.is_empty():
		s.combat = CombatSession.from_dict(p_resolver, s.run.combat)
	s._waves_load()
	return s


## N22 (designer call 2026-10-18): a save from before the normal-fight counter counts as no
## normal fight started while the run's current node is in layers 1..config.easy_normal_fights
## (or the run has not entered a node), and as config.easy_normal_fights (EASY exhausted) once
## its current node lies past that layer.
static func legacy_normal_fights(r: RunState, cfg: CampaignConfigData) -> int:
	var node := r.current_node()
	if node.is_empty() or int(node.get("layer", 1)) <= cfg.easy_normal_fights:
		return 0
	return cfg.easy_normal_fights


func to_dict() -> Dictionary:
	_sync()
	return {"run": run.to_dict()}


func state_hash() -> int:
	_sync()
	return run.state_hash()


## Plan 2 WH-02: the HUD theme chip a corporation theme rule fills from the run's corp_theme
## block: {"key": text key for the words (tr, may hold % placeholders), "args": Array for them,
## "value": the live number as a String (drawn in Anton apart from the words; optional), "kind":
## RunThemeState.ChipKind}; {} hides the chip. No theme rule fills it yet (WH-11 and the
## later corp slices add theirs here); like every preview it reads state and changes nothing.
func theme_chip() -> Dictionary:
	var h := run.corp_theme.halcyon
	if not run.is_over() and (h.hq or h.spotted_level > 0):
		if h.hq:
			var warn := EyeRules.lockdown(h.hq_alert, config)
			return {"key": TextDb.mark("EYE ALERT"), "args": [], "value": "%d/%d" % [h.hq_alert, config.hq_lockdown_alert],
				"kind": RunThemeState.ChipKind.DANGER if warn else (RunThemeState.ChipKind.WARN if h.spotted_level > 0 else RunThemeState.ChipKind.INFO)}
		return {"key": TextDb.mark("SPOTTED"), "args": [], "value": "%d/2" % h.spotted_level,
			"kind": RunThemeState.ChipKind.DANGER if h.spotted_level >= 2 else RunThemeState.ChipKind.WARN}
	var b := run.corp_theme.solace
	if not b.enabled or run.is_over():
		return {}
	var band := bloom_band()
	var kind := RunThemeState.ChipKind.INFO
	if band == BloomRules.Band.CLOSE:
		kind = RunThemeState.ChipKind.WARN
	elif band >= BloomRules.Band.CATCHING:
		kind = RunThemeState.ChipKind.DANGER
	return {"key": TextDb.mark("FRONT"), "args": [], "value": bloom_gap_text(BloomRules.gap_milli(b)), "kind": kind}


## WH-11: a gap in thousandths as "n.n" layers (truncated toward zero to the shown tenth).
static func bloom_gap_text(gap_milli: int) -> String:
	var tenths: int = absi(gap_milli) / 100
	return "%s%d.%d" % ["-" if gap_milli < 0 and tenths > 0 else "", tenths / 10, tenths % 10]


## WH-11: the Bloom's band now (DORMANT before the first node is entered).
func bloom_band() -> BloomRules.Band:
	return BloomRules.band(run.corp_theme.solace, config, run.current_node_id != &"" and not bool(run.current_node().get("start", false)))


## WH-11: Exploit keys held this run (EX-03 sets them): Intel, Virus.
func bloom_set_keys(intel: bool, virus: bool, breach: bool = false) -> void:
	run.corp_theme.solace.key_intel = intel
	run.corp_theme.solace.key_virus = virus
	run.corp_theme.solace.key_breach = breach
	_sync()


## Solace v2: the Exploits held this campaign (and in the corporation's ExploitData) set the
## Bloom keys at netrun start: each flag on the ExploitData is one form of slowdown.
func _bloom_load_keys(corp: CorporationData) -> void:
	var b := run.corp_theme.solace
	if not b.enabled or corp == null:
		return
	for ex in corp.exploits:
		if ex == null or not campaign.has_exploit(ex.exploit_type):
			continue
		b.key_virus = b.key_virus or ex.bloom_pace_cut
		b.key_breach = b.key_breach or ex.bloom_setback
		b.key_intel = b.key_intel or ex.bloom_turn_cut


## Reads the campaign's Heat band into the Bloom's pace multiplier (before each entry, fight end
## and preview, so the preview and the result read the same Heat).
func _bloom_refresh_heat() -> void:
	var b := run.corp_theme.solace
	if b.enabled:
		BloomRules.set_heat_band(b, config, SolaceRaidRules.heat_band_index(campaign, config))


## WH-11 preview, nothing random: for each node `available_nodes()` offers (every unvisited
## node of the ladder with the Intel key), {node: {"gap_milli": exact gap after entering,
## "caught": bool, "fight": bool, "turn_cost_milli": front cost per fight turn}}. A node
## entered by ACROSS (node["across"]) includes `pace_cross`. The gap equals the real
## `enter_node` result (fight turns come after the fight, at `turn_cost_milli` each).
func bloom_preview() -> Dictionary:
	var b := run.corp_theme.solace
	var out := {}
	if not b.enabled or run.map == null or run.phase != RunState.Phase.MAP:
		return out
	_bloom_refresh_heat()
	var ids: Array = available_nodes()
	if b.key_intel:
		ids = []
		for n in run.map.all_nodes():
			if int(n["layer"]) > b.layer_milli / 1000:
				ids.append(n["id"])
		IdSort.sort_ids(ids)
	for id in ids:
		var node := run.map.get_node(id)
		var across := entered_across(node, run.current_node_id)
		var steps := 1
		if b.key_intel:
			steps = maxi(1, int(node["layer"]) - b.layer_milli / 1000)
		var gap := int(node["layer"]) * 1000 - (b.front_milli + (steps - 1) * BloomRules.entry_pace(b, config, run.tier) + BloomRules.entry_pace(b, config, run.tier, across) - BloomRules.pending_setback(b, config))
		if bool(node.get("start", false)):
			gap = int(node["layer"]) * 1000 - b.front_milli  # EX-11: the free start moves no front
		var fight := (int(node["type"]) == RC.InfilNodeType.ROUTER or int(node["type"]) == RC.InfilNodeType.SERVER_RACK) and not bool(node.get("start", false))
		out[id] = {"gap_milli": gap, "caught": gap <= 0, "fight": fight,
			"turn_cost_milli": BloomRules.fight_pace(b, config, 1) if fight else 0,
			"across_milli": BloomRules.entry_pace(b, config, run.tier, true) - BloomRules.entry_pace(b, config, run.tier) if across else 0}
		if bool(node.get("ward_dose", false)):  # EX-11: the gap after the rest's dose (none held: the gap stays)
			out[id]["ward_gap_milli"] = mini(gap + config.bloom_dose_push_milli, config.bloom_max_gap_milli) if b.doses_held > 0 and gap > 0 else gap
	return out


## EX-11: the exploit key an exploit-building run is for, previewed (the Virus key: Bloom pace). {} outside such a run.
## {"exploit": name, "held": the Exploit is held now, "pct": the pace percent the key gives, "pace_node_now" /
## "pace_node_after" (front per node entry) and "pace_turn_now" / "pace_turn_after" (per fight turn), thousandths of a
## layer}. "after" is exactly what the next Solace netrun applies once the Exploit is taken, and equals "now" when held.
func exploit_key_preview() -> Dictionary:
	var b := run.corp_theme.solace
	if run.exploit_building == &"" or not b.enabled:
		return {}
	var site := CampaignRules.site_data(corporation, run.site_id) if corporation != null else null
	if site == null or site.exploit_type != RC.ExploitType.VIRUS:
		return {}
	_bloom_refresh_heat()
	var base_node := BloomRules.base_pace_node(b, config, run.tier)
	return {"exploit": "virus", "held": campaign.has_exploit(site.exploit_type), "pct": config.bloom_virus_pace_pct,
		"pace_node_now": BloomRules.scaled(b, config, base_node), "pace_turn_now": BloomRules.scaled(b, config, config.bloom_pace_turn_milli, true),
		"pace_node_after": BloomRules.scaled_with_virus(b, config, base_node, false, true),
		"pace_turn_after": BloomRules.scaled_with_virus(b, config, config.bloom_pace_turn_milli, true, true)}


## EX-11: the key chip of an exploit-building run (shaped as `theme_chip`): "VIRUS KEY" and the pace percent it gives.
func exploit_key_chip() -> Dictionary:
	var p := exploit_key_preview()
	if p.is_empty() or run.is_over():
		return {}
	return {"key": TextDb.mark("VIRUS KEY"), "args": [], "value": "%d%%" % int(p["pct"]), "kind": RunThemeState.ChipKind.INFO}


## CAUGHT's consequence: the operative is lost and the netrun abandoned (Q24.1), the same
## path as 0 HP. The raid is untouched.
func _bloom_caught() -> void:
	combat = null
	last_events.append({"type": "bloom_caught", "text": "THE BLOOM CAUGHT %s." % run.operative.name})
	_die()
	_sync()


## Buys a dose at a Mainframe (price from config); it is held until used.
func buy_dose() -> Array[Dictionary]:
	last_events = []
	var b := run.corp_theme.solace
	if not b.enabled or run.phase != RunState.Phase.SHOP:
		return _refuse("No antiviral for sale here.")
	if run.cycles < config.bloom_dose_price:
		return _refuse("Not enough Cycles for a dose (%d)." % config.bloom_dose_price)
	run.cycles -= config.bloom_dose_price
	b.doses_held += 1
	last_events.append({"type": "purchase", "kind": "dose", "price": config.bloom_dose_price, "text": "Bought an antiviral dose."})
	_sync()
	return last_events


## Uses a held dose: the front goes back by dose_push, the gap clamped to max_gap.
func use_dose() -> Array[Dictionary]:
	last_events = []
	var b := run.corp_theme.solace
	if run.is_over() or in_combat() or not BloomRules.use_dose(b, config):
		return _refuse("No dose to use.")
	last_events.append({"type": "dose", "gap_milli": BloomRules.gap_milli(b), "text": "Antiviral dose taken."})
	_sync()
	return last_events


## The gap after using a dose now (exact); -1 with none to use.
func dose_preview() -> int:
	var b := run.corp_theme.solace
	if not b.enabled or b.caught or b.doses_held <= 0:
		return -1
	var c := b.copy() as BloomState
	BloomRules.push(c, config)
	return BloomRules.gap_milli(c)


## HQ ward rest (the existing HQ rest node binds here): pushes the front back by dose_push.
func bloom_ward_rest() -> void:
	BloomRules.ward_rest(run.corp_theme.solace, config)
	_sync()


func _bind(p_resolver: CombatResolver, p_campaign: CampaignState) -> void:
	resolver = p_resolver
	lookup = p_resolver.lookup
	config = p_resolver.config
	campaign = p_campaign
	_build_pools()


func _sync() -> void:
	run.streams = streams.to_dict()
	run.combat = combat.to_dict() if combat != null else {}
	if waves != null:
		run.v2["fight"]["session"] = waves.to_dict()
		run.v2["fight"]["stream_state"] = str(_waves_stream.state)


# --- Map -------------------------------------------------------------------------

## Node ids the operative may enter now (none during a raid interlude).
func available_nodes() -> Array[StringName]:
	if run.phase != RunState.Phase.MAP or run.is_over():
		return []
	var out: Array[StringName] = []
	var from: Array = run.map.first_layer_ids() if run.current_node_id == &"" else run.current_node().get("next", [])
	for n in from:
		if not run.closed_nodes.has(n):  # EV-01: a node an event closed cannot be entered
			out.append(n)
	return out


## WH-10: whether entering `node` from `from_id` is an HQ ACROSS move: the node is flagged
## `across`, or `from_id` is one of its `across_from` sources (the ladder's bridge edges).
static func entered_across(node: Dictionary, from_id: StringName) -> bool:
	if bool(node.get("across", false)):
		return true
	return from_id != &"" and (node.get("across_from", []) as Array).has(from_id)


## Moves to `node_id` and opens whatever it holds. Returns the events.
func enter_node(node_id: StringName) -> Array[Dictionary]:
	last_events = []
	if not available_nodes().has(node_id):
		return _refuse("Node %s is not reachable from here." % node_id)
	var node := run.map.get_node(node_id)
	var across := entered_across(node, run.current_node_id)
	var eye_state := EyeRules.NodeState.OPEN
	var eye_extra := 0
	if run.corp_theme.halcyon.hq:
		eye_state = hq_option_state(node_id)
		if not EyeRules.enterable(eye_state):
			return _refuse("%s is %s: it can't be entered." % [node_id, EyeRules.NodeState.keys()[eye_state]])
		eye_extra = hq_climb_extra(node, run.current_node_id)
	run.current_node_id = node_id
	if run.corp_theme.halcyon.hq:
		_hq_after_enter(eye_state, eye_extra)
	run.visited.append(node_id)
	var bloom := run.corp_theme.solace
	_bloom_refresh_heat()
	var free_start := bool(node.get("start", false))  # EX-11: O0 of an exploit building, entered free (no fight, the front stays)
	if free_start:
		BloomRules.enter_free(bloom, int(node["layer"]))
	elif bloom.enabled and BloomRules.enter(bloom, config, run.tier, int(node["layer"]), across):
		_bloom_caught()
		return last_events
	last_events.append({"type": "enter_node", "node": node_id, "node_type": node["type"],
		"text": "Entered %s (%s%s)." % [node_id, RC.InfilNodeType.keys()[node["type"]], ", elite" if node["elite"] and node["type"] != RC.InfilNodeType.SERVER_RACK else ""]})
	if free_start:
		_sync()
		return last_events
	if bool(node.get("ward_dose", false)) and BloomRules.use_dose(bloom, config):  # EX-11: the garden's ward rest takes a dose
		last_events.append({"type": "ward_dose", "gap_milli": BloomRules.gap_milli(bloom), "text": "Ward rest: a dose pushes the front back."})
	if node["elite"] and node["type"] != RC.InfilNodeType.SERVER_RACK and node["heat"] != 0:
		_add_heat(node["heat"], "elite node")
	if run.corp_theme.halcyon.hq:
		var room := _halcyon_room(node)
		if not room.is_empty():
			return room
	elif bool(node.get("rest", false)):
		# WH-10: the Solace HQ rest room is the ward rest (the front goes back by dose_push).
		bloom_ward_rest()
		last_events.append({"type": "ward_rest", "gap_milli": BloomRules.gap_milli(bloom), "text": "Ward rest: the front falls back."})
		return last_events
	match int(node["type"]):
		RC.InfilNodeType.ROUTER:
			_start_combat(node["elite"])
		RC.InfilNodeType.SERVER_RACK:
			_start_combat(true)
		RC.InfilNodeType.TERMINAL:
			_open_event()
		RC.InfilNodeType.MAINFRAME:
			_open_shop()
		RC.InfilNodeType.REST:
			_open_rest()
		RC.InfilNodeType.WORKSHOP:
			_open_workshop()
		RC.InfilNodeType.CACHE:
			_open_cache()
	_sync()
	return last_events


# --- Combat ------------------------------------------------------------------------

func in_combat() -> bool:
	return run.phase == RunState.Phase.COMBAT and (combat != null or waves != null)


## Forwards a player action to the live combat; settles the fight when it ends.
func combat_action(action: CombatAction) -> CombatResult:
	if not in_combat() or combat == null:
		var r := CombatResult.new()
		r.error = "Not in combat."
		return r
	var result := combat.apply(action)
	if result.ok():
		if combat_observer.is_valid():
			combat_observer.call(action, result, combat.state)
		_apply_campaign_effects(result.events)
		if combat.state.is_over():
			last_events = []
			_finish_combat()
		_sync()
	return result


func combat_rewind() -> CombatResult:
	if not in_combat() or combat == null:
		var r := CombatResult.new()
		r.error = "Not in combat."
		return r
	var result := combat.rewind()
	_sync()
	return result


## Picks the enemy: the final Rack gets a mini-boss (designer ruling 2026-09-24), other
## elite nodes an elite, Routers a normal enemy; special runs force theirs.
func _start_combat(elite: bool) -> void:
	var final_rack := (run.kind == "netrun" and run.current_node_id == run.map.final_node_id()) or bool(run.current_node().get("mini_boss", false))
	if is_waves():
		_start_waves(NetrunWaves.fight_kind(run.current_node(), final_rack))
		return
	var setup := _combat_setup(elite, final_rack, streams.get_stream(&"combat"))
	var enemy_id: StringName = setup["enemy_id"]
	if not elite and not final_rack:
		run.normal_fights_started += 1
	combat = _combat_from(setup)
	run.phase = RunState.Phase.COMBAT
	if run.corp_theme.halcyon.hq or run.corp_theme.halcyon.spotted_level > 0:
		_add_heat(EyeRules.spotted_heat(eye_blade_level(), _eye_fight_class(final_rack), config), "the Eye's Blade")
	last_events.append({"type": "combat_start", "enemy_id": enemy_id, "elite": elite, "mini_boss": final_rack,
		"text": "Combat: %s%s." % [enemy_id, " (mini-boss)" if final_rack else (" (elite)" if elite else "")]})
	_apply_campaign_effects(combat.last_events)


## The fight a node would start: the foe and the fight seed drawn from `combat_rng` (the
## run's combat stream, or a copy of it for a preview), and the operative's overrides.
func _combat_setup(elite: bool, final_rack: bool, combat_rng: RandomNumberGenerator, fight: EventFightData = null) -> Dictionary:
	var boss_exploits := {}
	var pool: Array = _pools["elites"] if elite else normal_pool()
	if final_rack and not _pools["mini_bosses"].is_empty():
		pool = _pools["mini_bosses"]
	if pool.is_empty():
		pool = _pools["enemies"] if elite else _pools["elites"]
	var enemy_id: StringName = pool[combat_rng.randi_range(0, pool.size() - 1)]
	if fight != null:
		enemy_id = fight.enemy_id  # EV-01: the fight an event opens (the pool draw above is still made)
	elif run.forced_enemy_id != &"":
		enemy_id = run.forced_enemy_id
	elif bool(run.current_node().get("boss", false)) and corporation != null and corporation.final_boss != null:
		enemy_id = corporation.final_boss.id  # WH-10: the HQ ladder's crown is the final boss
		if run.kind == HQ_LADDER_KIND:
			boss_exploits = CampaignRules.breach_overrides(campaign, corporation, config)  # the Exploits bite the crown only
	var seed := combat_rng.randi()
	var op := run.operative
	var cls := lookup.get_content(op.class_id) as ClassData
	var overrides := boss_exploits.duplicate(true)
	overrides.merge(_blade_overrides(final_rack))
	overrides.merge({
		"slot_slice_ids": _strings(op.slot_slice_ids), "slot_firmware_ids": _strings(op.slot_firmware_ids),
		"ring_segment_ids": _strings(op.ring_segment_ids),
		"deck": _strings(op.deck), "daemon_ids": _strings(op.daemon_ids),
		"hp": op.hp, "max_hp": op.max_hp, "enemy_scale": enemy_scale(), "enemy_output_scale": enemy_output_scale(), "tier": run.tier, "hub_id": String(op.hub_id(cls)),
	}, true)
	for k in rule_overrides():
		overrides[k] = rule_overrides()[k]
	if campaign.is_assisted():
		overrides["extra_free_nudges"] = int(campaign.assist.get("free_nudges", 0))
	if not run.drones.is_empty():
		overrides["drones"] = run.drones.duplicate(true)
	for k in run.combat_overrides:
		if k != "shop_stock_delta":
			overrides[k] = run.combat_overrides[k]
	# EV-01: pending next_combat_overrides and the opened fight's own modifiers.
	var folded := EventRules.fold(run.combat_mods, fight.combat_overrides if fight != null else null)
	if not EventRules.fold_is_empty(folded):
		var event_overrides := EventRules.combat_overrides(folded, run.tier, config.event_fight_tier_cap)
		for k in event_overrides:
			overrides[k] = event_overrides[k]
		if int(folded["nudges"]) != 0:
			overrides["extra_free_nudges"] = int(overrides.get("extra_free_nudges", 0)) + int(folded["nudges"])
	return {"enemy_id": enemy_id, "seed": seed, "overrides": overrides, "class_id": op.class_id, "ring_id": op.ring_id(cls),
		"extra_enemy_ids": _strings(folded["extras"])}


func _combat_from(setup: Dictionary) -> CombatSession:
	var enemy_ids: Array[StringName] = [setup["enemy_id"]]
	for extra in setup.get("extra_enemy_ids", []):
		enemy_ids.append(StringName(String(extra)))
	return CombatSession.start(resolver, setup["class_id"], enemy_ids, int(setup["seed"]), setup["ring_id"],
		campaign.heat_majors_crossed(config), setup["overrides"])


## ART-8 8w (bible 4.9 "the gate preview equals the fight start"): the fight the Central
## Server's breach would start, without starting it: the same setup drawn from a COPY of the
## combat stream, so the run, its streams and the campaign stay as they were. Null outside
## an HQ breach run or when its node is not open.
func breach_preview() -> CombatSession:
	if run.kind != "boss" or run.phase != RunState.Phase.MAP or available_nodes().is_empty():
		return null
	var copy := RngStreams.from_dict(streams.to_dict())
	return _combat_from(_combat_setup(true, false, copy.get_stream(&"combat")))


## N22 (ruling Q12): the normal enemies the next Router fight draws from: the EASY pool while
## fewer than config.easy_normal_fights normal fights have started this run, else HARD; an
## empty pool falls back to the other one (both sorted by content id).
func normal_pool() -> Array:
	var easy: Array = _pools["easy_enemies"]
	var hard: Array = _pools["hard_enemies"]
	var want_easy := run.normal_fights_started < config.easy_normal_fights
	var first := easy if want_easy else hard
	return first if not first.is_empty() else (hard if want_easy else easy)


## N2 (R2): the legacy HP multiplier at this run's tier (config enemy_hp_scale_by_tier),
## used only by enemies without hp_by_tier / hp_bands; those read their own table in
## CombatResolver.create_combat.
func enemy_scale() -> float:
	return config.enemy_hp_scale(run.tier)


## N2 (R2): the enemy output factor at this run's tier (config enemy_damage_by_tier), for
## every enemy including mini-bosses and the final boss. Flat enemy amounts read it (N1).
func enemy_output_scale() -> float:
	return config.enemy_damage_factor(run.tier)


## Combat-side ICE and Heat rule modifiers (GDD 11.9, 4.3) as CombatResolver overrides:
## enemy resistance (Heat 50 / ICE 7), boss strength (ICE 9), the extra boss pointer
## (ICE 18), no free nudge on turn 1 (ICE 12) and the campaign Heat for gated behaviour.
func rule_overrides() -> Dictionary:
	return {
		"enemy_resistance": int(campaign.rule_modifier(config, RC.RuleModifierType.ENEMY_RESISTANCE)),
		"boss_strength_pct": campaign.rule_modifier(config, RC.RuleModifierType.BOSS_STRENGTH_PCT),
		"boss_extra_pointer": int(campaign.rule_modifier(config, RC.RuleModifierType.BOSS_EXTRA_POINTER)),
		"no_first_turn_free_nudge": campaign.rule_modifier(config, RC.RuleModifierType.NO_FIRST_TURN_FREE_NUDGE) > 0.0,
		"heat": campaign.heat,
	}


## ICE 11 STARTING_BUG_CARD: the working deck carries at least N Bug cards (a Mainframe can
## remove them; removal is the counterplay). Applied at run start.
func _apply_bug_cards() -> void:
	var wanted := int(campaign.rule_modifier(config, RC.RuleModifierType.STARTING_BUG_CARD))
	if wanted <= 0 or not lookup.has(BUG_CARD_ID):
		return
	var have := run.operative.deck.count(BUG_CARD_ID)
	for i in wanted - have:
		run.operative.deck.append(BUG_CARD_ID)
	if wanted > have:
		last_events.append({"type": "bug_cards", "amount": wanted - have, "text": "ICE: %d Bug card(s) infest the deck." % (wanted - have)})


func reward_scale() -> float:
	return pow(config.reward_scale_per_tier, run.tier - 1)


func _finish_combat() -> void:
	var cs := combat.state
	var node := run.current_node()
	if cs.outcome == CombatState.Outcome.DEFEAT:
		combat = null
		run.event_fight = {}
		if run.kind == EVENT_KIND:
			# EV-02 hosts: a hub fight is never lethal; the operative walks away at 1 HP and the payout is lost.
			run.operative.hp = 1
			last_events.append({"type": "event_fight_lost", "text": "%s loses the fight and walks away at 1 HP." % run.operative.name})
			_after_event_step()
			return
		_die()
		return
	run.operative.hp = cs.player.hp
	_bloom_refresh_heat()
	if run.corp_theme.solace.enabled and BloomRules.end_fight(run.corp_theme.solace, config, cs.turn):
		_bloom_caught()
		return
	run.null_resolved = run.null_resolved or cs.null_resolved
	# Daemons with ON_COMBAT_END effects (salvage, field repairs) after a won fight.
	_apply_hook_effects(_run_daemon_hooks(RC.Trigger.ON_COMBAT_END))
	# Botnet (GDD 5.2): surviving drones ride along to the next fight of the run.
	run.drones.clear()
	var hub := lookup.get_content(cs.player.wheel.hub_id) as HubCoreData if cs.player.wheel.hub_id != &"" else null
	if hub != null and hub.drones_persist:
		for d in cs.living_drones():
			run.drones.append({"source_id": String(d.source_id), "hp": d.hp, "dock_slot": d.dock_slot})
	run.combats_won += 1
	if run.corp_theme.halcyon.hq and run.corp_theme.halcyon.entered_state == EyeRules.NodeState.SPOTTED:
		run.corp_theme.halcyon.hq_alert += config.hq_alert_gain_eye_fight  # rule 16: a fight completed IN THE EYE
	run.combat_mods = EventRules.spend(run.combat_mods)  # EV-01: a completed fight spends one charge
	var elite: bool = node.get("elite", false)  # a hub event session stands on no node
	var ladder := run.kind == HQ_LADDER_KIND
	var is_rack: bool = node.get("type", -1) == RC.InfilNodeType.SERVER_RACK and not ladder  # the ladder has no Rack captures
	if elite:
		run.elites_defeated += 1
	var rewards := streams.get_stream(&"rewards")
	# EV-01: an event fight with normal_rewards false pays only its own payload.
	var normal := run.event_fight.is_empty() or bool(run.event_fight.get("normal", true))
	if normal:
		var range_: Vector2i = config.cycles_elite_range if elite else config.cycles_router_range
		if run.kind == "reclaim":
			range_ = config.cycles_combat_range  # tiny rewards (GDD 3.3)
		var cycles := roundi(rewards.randi_range(range_.x, range_.y) * reward_scale())
		run.cycles += cycles
		last_events.append({"type": "cycles", "amount": cycles, "text": "Won the fight: +%d Cycles (%d)." % [cycles, run.cycles]})
		if rewards.randf() < config.asset_drop_chance and not _pools["assets"].is_empty():
			var asset: StringName = _pools["assets"][rewards.randi_range(0, _pools["assets"].size() - 1)]
			run.unbanked_assets.append(asset)
			last_events.append({"type": "asset_drop", "asset": asset, "text": "Found a defense asset: %s (unbanked until a Server Rack)." % asset})
	_event_fight_payout()
	if run.kind == EVENT_KIND:
		combat = null  # EV-02 hosts: no card offers or Rack rules at HQ; only what the fight's payload queued
		_after_event_step()
		return
	if run.kind != "netrun" and not ladder:
		combat = null
		_complete_run()
		return
	if ladder and bool(node.get("boss", false)):
		combat = null  # the crown is down: the HQ run completes (campaign WON)
		_complete_run()
		return
	if normal:
		_offer(&"card", _card_pool(), config.card_reward_choices, rewards)
		if elite and not is_rack:
			_offer(&"firmware", _pools["firmware"], config.elite_firmware_choices, rewards)
		elif not elite and rewards.randf() < config.router_firmware_chance:
			_offer(&"firmware", _pools["common_firmware"], config.router_firmware_choices, rewards)
	if is_rack:
		_capture_rack()
		# The layer-4 Rack offers a Daemon; the final Rack's prize is the Site's objective
		# (GDD 4.2) plus the fight's card offer (decision 2026-09-24, H12).
		if not _at_final_rack():
			var daemons: Array = []
			for d in _pools["daemons"]:
				if not run.operative.daemon_ids.has(d):
					daemons.append(d)
			_offer(&"daemon", daemons, config.rack_daemon_choices, rewards)
	combat = null
	if is_rack and _at_final_rack():
		if run.pending_rewards.is_empty():
			_complete_run()
		else:
			run.phase = RunState.Phase.REWARD  # the run completes once the Rack's offers are resolved
		return
	run.phase = RunState.Phase.REWARD if not run.pending_rewards.is_empty() else RunState.Phase.MAP
	_maybe_raid_interlude()


## Whether the operative stands on the captured final Server Rack of a netrun.
func _at_final_rack() -> bool:
	return run.kind == "netrun" and run.map != null and run.current_node_id == run.map.final_node_id() and run.racks_captured > 0


## Server Rack capture (GDD 4.2, 11.5): bank Schematics and assets, add Heat (or what a
## Daemon says instead), fire ON_SERVER_RACK_CAPTURE hooks.
func _capture_rack() -> void:
	var tier_index := clampi(run.tier - 1, 0, mini(config.rack_schematics_by_tier.size(), config.rack_heat_by_tier.size()) - 1)
	var schematics := config.rack_schematics_by_tier[tier_index]
	run.banked_schematics += schematics
	run.racks_captured += 1
	run.banked_assets.append_array(run.unbanked_assets)
	run.unbanked_assets.clear()
	if is_waves():
		run.v2["banked_doses"] = int(run.v2.get("banked_doses", 0)) + int(run.v2.get("doses", 0))
		run.v2["doses"] = 0
	last_events.append({"type": "rack_captured", "schematics": schematics,
		"text": "Server Rack captured: %d Schematics banked (%d total), assets banked." % [schematics, run.banked_schematics]})
	var heat := config.rack_heat_by_tier[tier_index]
	if is_waves() and run.current_node_id != run.map.final_node_id():
		heat = 0  # GDD 4.2: the layer-4 Rack adds no Heat
	var hooks := _run_daemon_hooks(RC.Trigger.ON_SERVER_RACK_CAPTURE)
	for e in hooks:
		if e.get("type", "") == "heat_override":
			heat = int(e["amount"])
	_add_heat(heat, "Server Rack")
	_apply_hook_effects(hooks)


func _offer(kind: StringName, pool: Array, count: int, rng: RandomNumberGenerator) -> void:
	if pool.is_empty() or count <= 0:
		return
	var remaining: Array = pool.duplicate()
	var options := []
	for i in mini(count, remaining.size()):
		var idx := rng.randi_range(0, remaining.size() - 1)
		options.append(String(remaining[idx]))
		remaining.remove_at(idx)
	run.pending_rewards.append({"kind": String(kind), "options": options})
	last_events.append({"type": "reward_offer", "kind": kind, "options": options,
		"text": "Choose a %s: %s (or skip)." % [kind, ", ".join(options)]})


# --- Rewards -----------------------------------------------------------------------

func current_reward() -> Dictionary:
	return reward_at(0)


## W4-REWARDS: offer `index` of the payout (the rewards screen lists them all); empty when none.
func reward_at(index: int) -> Dictionary:
	return run.pending_rewards[index] if index >= 0 and index < run.pending_rewards.size() else {}


## Takes option `index` of the current offer (or of offer `offer_index` of the payout: the
## rewards screen picks from any row). Firmware needs the wheel `slot` to socket.
func choose_reward(index: int, slot: int = -1, offer_index: int = 0) -> Array[Dictionary]:
	last_events = []
	if run.phase != RunState.Phase.REWARD or run.pending_rewards.is_empty():
		return _refuse("No reward to choose.")
	if offer_index < 0 or offer_index >= run.pending_rewards.size():
		return _refuse("No such reward.")
	var offer := run.pending_rewards[offer_index]
	var options: Array = offer["options"]
	if index < 0 or index >= options.size():
		return _refuse("No such option.")
	var id := StringName(String(options[index]))
	var err := _grant(String(offer["kind"]), id, slot)
	if err != "":
		return _refuse(err)
	run.pending_rewards.remove_at(offer_index)
	_after_reward()
	_sync()
	return last_events


## Skips offer `offer_index` only (F12: a SKIP on one pick leaves the others).
func skip_reward(offer_index: int = 0) -> Array[Dictionary]:
	last_events = []
	if run.phase != RunState.Phase.REWARD or run.pending_rewards.is_empty():
		return _refuse("No reward to skip.")
	if offer_index < 0 or offer_index >= run.pending_rewards.size():
		return _refuse("No such reward.")
	run.pending_rewards.remove_at(offer_index)
	last_events.append({"type": "reward_skipped", "text": "Reward skipped."})
	_after_reward()
	_sync()
	return last_events


## W4-REWARDS: PROCEED. Leaves the rewards screen, skipping every offer still untaken (the
## same state as skipping each in turn).
func proceed_rewards() -> Array[Dictionary]:
	last_events = []
	if run.phase != RunState.Phase.REWARD:
		return _refuse("No reward to proceed from.")
	while not run.pending_rewards.is_empty():
		run.pending_rewards.pop_front()
		last_events.append({"type": "reward_skipped", "text": "Reward skipped."})
	_after_reward()
	_sync()
	return last_events


func _after_reward() -> void:
	if run.pending_rewards.is_empty():
		if run.kind == EVENT_KIND:
			_complete_event_run()  # EV-02 hosts: the picks were the last of the hub event
			return
		if _at_final_rack():
			_complete_run()
			return
		run.phase = RunState.Phase.MAP
		_maybe_raid_interlude()


## Gives `id` of `kind` to the operative. Returns an error string when it cannot.
func _grant(kind: String, id: StringName, slot: int) -> String:
	match kind:
		"card":
			if is_waves():
				run.operative.waves_deck.append(id)
			else:
				run.operative.deck.append(id)
			last_events.append({"type": "card_gained", "card": id, "text": "Added %s to the deck." % id})
		"defense_card":
			# GDD 4.2: the Elite / layer-4 Rack choice; the card is the campaign's at once (P1 / M10: it is no longer dealt
			# first, asset_banked ignores `guaranteed` on a v2 campaign).
			run.banked_assets.append(id)
			var g: Array = run.v2.get("guaranteed", [])
			g.append(String(id))
			run.v2["guaranteed"] = g
			last_events.append({"type": "defense_card_gained", "asset": id, "text": "Defense card for the campaign: %s." % id})
		"firmware":
			var why := firmware_slot_error(id, slot)
			if why != "":
				return why
			run.operative.slot_firmware_ids[slot] = id
			last_events.append({"type": "firmware_socketed", "firmware": id, "slot": slot, "text": "Socketed %s into slot %d." % [id, slot]})
		"daemon":
			if run.operative.daemon_ids.has(id):
				return "Already installed."
			run.operative.daemon_ids.append(id)
			last_events.append({"type": "daemon_gained", "daemon": id, "text": "Daemon installed: %s." % id})
		"asset":
			run.unbanked_assets.append(id)
			last_events.append({"type": "asset_drop", "asset": id, "text": "Found a defense asset: %s." % id})
		_:
			return "Unknown reward kind %s." % kind
	return ""


# --- Terminal events ---------------------------------------------------------------

func current_event() -> TerminalEventData:
	return (lookup.get_content(run.event_id) as TerminalEventData) if run.event_id != &"" else null


func _open_event() -> void:
	var pool: Array = []
	for id in _pools["events"]:
		if (lookup.get_content(id) as TerminalEventData).min_tier <= run.tier:
			pool.append(id)
	if pool.is_empty():
		last_events.append({"type": "event_none", "text": "The Terminal is silent."})
		run.phase = RunState.Phase.MAP
		return
	var rng := streams.get_stream(&"events")
	# Weighted pick, deterministic in pool (id) order.
	var total := 0.0
	for id in pool:
		total += (lookup.get_content(id) as TerminalEventData).weight
	var roll := rng.randf() * total
	var chosen: StringName = pool[pool.size() - 1]
	for id in pool:
		roll -= (lookup.get_content(id) as TerminalEventData).weight
		if roll <= 0.0:
			chosen = id
			break
	run.event_id = chosen
	run.phase = RunState.Phase.EVENT
	var ev := lookup.get_content(chosen) as TerminalEventData
	last_events.append({"type": "event", "event_id": chosen, "text": "Terminal: %s" % ev.title})


## Picks choice `index` of the open event.
func choose_event_option(index: int) -> Array[Dictionary]:
	last_events = []
	var ev := current_event()
	if run.phase != RunState.Phase.EVENT or ev == null:
		return _refuse("No event open.")
	if not run.event_wheel.is_empty():
		return _refuse("Resolve the wheel first.")
	if index < 0 or index >= ev.choices.size():
		return _refuse("No such choice.")
	var choice := ev.choices[index]
	var err := choice_error(choice)
	if err != "":
		return _refuse(err)
	run.cycles -= choice.cycle_cost
	run.operative.hp = maxi(0, run.operative.hp - choice.hp_cost)
	last_events.append({"type": "event_choice", "label": choice.label, "text": "%s -> %s" % [choice.label, choice.result_text]})
	for e in choice.effects:
		if e != null:
			_apply_run_effect(e)
	if choice.reward != null:
		_grant_resource(choice.reward)
	_apply_map_edits(choice.map_edits)
	if choice.common_firmware and not is_waves():  # v2 port S7: no Waves Firmware ships
		_offer_common_firmware()
	if choice.next_combat_overrides != null:
		_queue_combat_mods(choice.next_combat_overrides)
	if choice.next_raid_overrides != null:
		_store_raid_mods(choice.next_raid_overrides)
	if choice.event_wheel != null and run.operative.hp > 0:
		# EV-01: the start tick is drawn once, now, and kept in the run (a reload cannot reroll it).
		run.event_wheel = EventRules.wheel_open(index, streams.get_stream(EventRules.STREAM).randi_range(0, RC.TICKS - 1))
		last_events.append({"type": "event_wheel", "tick": run.event_wheel["tick"], "text": "The wheel starts at tick %d." % run.event_wheel["tick"]})
		_sync()
		return last_events
	_end_event(choice.starts_combat)
	return last_events


## Closes the open event after its choice (or wheel slice) resolved: death, then the fight the
## choice opens, else back to the map (or the rewards the choice queued).
func _end_event(fight: EventFightData) -> void:
	run.event_id = &""
	run.event_wheel = {}
	if run.operative.hp <= 0:
		if run.kind == EVENT_KIND:
			run.operative.hp = 1  # EV-02 hosts: a hub event never kills
		else:
			_die()
			_sync()
			return
	if fight != null:
		_start_event_fight(fight)
		_sync()
		return
	if run.kind == EVENT_KIND:
		_after_event_step()
		_sync()
		return
	run.phase = RunState.Phase.REWARD if not run.pending_rewards.is_empty() else RunState.Phase.MAP
	_maybe_raid_interlude()
	_sync()


## EV-01: the fight an event opens. It is a combat of the run against `fight.enemy_id`, not a
## node fight: the normal-fight counter is untouched.
func _start_event_fight(fight: EventFightData) -> void:
	_add_heat(fight.entry_heat, "event fight")
	run.event_fight = {"normal": fight.normal_rewards, "stake": fight.stake_min_hp_pct, "win_cycles": fight.win_cycles,
		"win_heat": fight.win_heat, "win_firmware": fight.win_common_firmware}
	if fight.win_daemon:  # additive: absent unless the fight pays a Daemon
		run.event_fight["win_daemon"] = true
	if is_waves():
		_start_waves(NetrunWaves.KIND_ROUTER)  # S5: an event fight is a Router fight on Waves (no event combat mods yet)
		return
	var setup := _combat_setup(false, false, streams.get_stream(&"combat"), fight)
	combat = _combat_from(setup)
	run.phase = RunState.Phase.COMBAT
	last_events.append({"type": "combat_start", "enemy_id": fight.enemy_id, "elite": false, "mini_boss": false, "event_fight": true,
		"text": "Combat: %s." % fight.enemy_id})
	_apply_campaign_effects(combat.last_events)


## EV-01: the win payload of an event fight (a won fight only), stake permitting.
func _event_fight_payout() -> void:
	var f := run.event_fight
	run.event_fight = {}
	if f.is_empty():
		return
	var op := run.operative
	if not EventRules.stake_held(op.hp, op.max_hp, int(f.get("stake", 0))):
		last_events.append({"type": "event_stake_lost", "text": "Stake lost: %s ended below %d%% HP. The payout is withheld." % [op.name, int(f.get("stake", 0))]})
		return
	var cycles := int(f.get("win_cycles", 0))
	if cycles != 0:
		run.cycles = maxi(0, run.cycles + cycles)
		last_events.append({"type": "cycles", "amount": cycles, "text": "Cycles %+d (%d)." % [cycles, run.cycles]})
	_add_heat(int(f.get("win_heat", 0)), "event fight")
	if bool(f.get("win_firmware", false)):
		_offer_common_firmware()
	if bool(f.get("win_daemon", false)):
		_offer_event_daemon()


## EV-01: stores a next_combat_overrides entry; a random-normal escort is drawn now from the
## `events` stream (the corporation's normal pool, ids in pool order).
func _queue_combat_mods(mods: EventCombatModsData) -> void:
	if is_waves():
		# v2 port S7: the event combat modifiers are wheel rules (frozen wheel, resistance, free nudges, phases, HP %,
		# tier, extra enemy); none has a Waves meaning yet, so a Waves run drops them (DECISIONS 2026-10-29 S7).
		last_events.append({"type": "event_mods_dropped", "text": "The next fight is unchanged (no Shifting Waves effect)."})
		return
	var drawn: StringName = &""
	if mods.extra_enemy_random_normal:
		var pool: Array = normal_pool()
		if not pool.is_empty():
			drawn = pool[streams.get_stream(EventRules.STREAM).randi_range(0, pool.size() - 1)]
	run.combat_mods.append(EventRules.mods_entry(mods, drawn))


## EV-01: one common Firmware from the `events` stream, queued as a pick (socket it or skip).
func _offer_common_firmware() -> void:
	var pool: Array = _pools["common_firmware"]
	if pool.is_empty():
		return
	var id: StringName = pool[streams.get_stream(EventRules.STREAM).randi_range(0, pool.size() - 1)]
	run.pending_rewards.append({"kind": "firmware", "options": [String(id)]})
	last_events.append({"type": "event_firmware", "firmware": id, "text": "A Firmware chip is on offer: %s." % id})


## EV-02 hosts: one Daemon from the `events` stream, queued as a pick: a COMMON Daemon the operative lacks (the
## Daemon rarity pool), else any Daemon of the reward pool it lacks, else nothing.
func _offer_event_daemon() -> void:
	var pool: Array = []
	for id in _pools["common_daemons"]:
		if not run.operative.daemon_ids.has(id):
			pool.append(id)
	if pool.is_empty():
		for id in _pools["daemons"]:
			if not run.operative.daemon_ids.has(id):
				pool.append(id)
	if pool.is_empty():
		return
	var id: StringName = pool[streams.get_stream(EventRules.STREAM).randi_range(0, pool.size() - 1)]
	run.pending_rewards.append({"kind": "daemon", "options": [String(id)]})
	last_events.append({"type": "event_daemon", "daemon": id, "text": "A Daemon is on offer: %s." % id})


## EV-02 hosts: a hub event session after its choice, fight or pick resolved: the picks the event queued
## first, then the session closes.
func _after_event_step() -> void:
	if not run.pending_rewards.is_empty():
		run.phase = RunState.Phase.REWARD
		return
	_complete_event_run()


## EV-02 hosts: closes a hub event session. The Cycles it ended with convert back to Schematics against the purse
## it opened with (whole Schematics, rounded down), banked Schematics are added, the operative keeps its HP (no
## heal, no Rank, no netrun counted) and whatever it gained, and pending combat modifiers pass to the next run.
func _complete_event_run() -> void:
	run.outcome = RunState.Outcome.COMPLETED
	run.phase = RunState.Phase.ENDED
	var delta := EventRules.purse_schematics_delta(run.cycles, run.purse_cycles, config.cycles_per_schematic)
	campaign.schematics = maxi(0, campaign.schematics + run.banked_schematics + delta)
	_replace_in_roster(run.operative.duplicate_state())
	for m in run.combat_mods:
		campaign.carried_combat_mods.append(m.duplicate(true))
	run.combat_mods = []
	last_events.append({"type": "event_closed", "schematics": run.banked_schematics + delta,
		"text": "The event is closed (%+d Schematics)." % (run.banked_schematics + delta)})


## EV-02 hosts: a won raid offers one RAID_WIN event in the middle of a netrun (the run's Heat, Cycles and HP
## are the event's). Draws the pool and the pick from the run's `events` stream; nothing when the config turns
## it off or no event of the venue can be drawn at this tier. The event is open when this returns true.
func _offer_raid_win_event() -> bool:
	if not config.raid_win_event_enabled or run.kind == EVENT_KIND:
		return false
	var pool := EventRules.venue_pool(lookup, TerminalEventData.Venue.RAID_WIN, campaign.corporation_id, run.tier)
	var chosen := EventRules.venue_pick(lookup, pool, streams.get_stream(EventRules.STREAM))
	if chosen == &"":
		return false
	run.event_id = chosen
	run.phase = RunState.Phase.EVENT
	last_events.append({"type": "event", "event_id": chosen, "venue": TerminalEventData.Venue.RAID_WIN,
		"text": "After the raid: %s" % (lookup.get_content(chosen) as TerminalEventData).title})
	return true


## EV-01: stores a Terminal event's next-raid modifier on the campaign. A chance below 100 rolls
## the `events` stream once, here.
func _store_raid_mods(mods: EventRaidModsData) -> void:
	var hit := true
	if mods.extra_waves > 0 and mods.extra_waves_chance_pct < 100:
		hit = streams.get_stream(EventRules.STREAM).randi_range(1, 100) <= mods.extra_waves_chance_pct
	campaign.next_raid_mods = EventRules.raid_merge(campaign.next_raid_mods, EventRules.raid_entry(mods, hit))
	last_events.append({"type": "next_raid", "extra_waves": hit and mods.extra_waves > 0, "text": "The next raid is marked."})


## EV-01: applies map edits to the run (MapEditRules; `map_edits_preview` is the same call on copies).
func _apply_map_edits(edits: Array[MapEditData]) -> void:
	if edits.is_empty():
		return
	for r in MapEditRules.apply(run.map, run.current_node_id, run.closed_nodes, run.revealed_nodes, edits):
		last_events.append({"type": "map_edit", "ok": r["ok"], "to": r["to"], "text": r["text"]})


## What `edits` would change on the map now, exactly (nothing changes): one entry per edit as
## MapEditRules.apply reports it.
func map_edits_preview(edits: Array[MapEditData]) -> Array[Dictionary]:
	if run.map == null:
		return []
	return MapEditRules.preview(run.map, run.current_node_id, run.closed_nodes, run.revealed_nodes, edits)


## Whether an event closed `node_id`.
func node_closed(node_id: StringName) -> bool:
	return run.closed_nodes.has(node_id)


## Whether an event revealed the type of `node_id`.
func node_revealed(node_id: StringName) -> bool:
	return run.revealed_nodes.has(node_id)


# --- Event wheel (EV-01) -------------------------------------------------------------------

## The wheel the open event is spinning, or null.
func current_event_wheel() -> EventWheelData:
	var ev := current_event()
	if run.event_wheel.is_empty() or ev == null:
		return null
	return ev.choices[int(run.event_wheel["choice"])].event_wheel


## The slice under the pointer now (null with no wheel open).
func event_wheel_slice() -> EventWheelSliceData:
	var w := current_event_wheel()
	return w.slices[EventRules.slice_index(w, int(run.event_wheel["tick"]))] if w != null else null


## What nudging by `dir` (-1 or +1) does now, without doing it (EventRules.nudge_preview).
func event_wheel_preview(dir: int) -> Dictionary:
	var w := current_event_wheel()
	return EventRules.nudge_preview(w, run.event_wheel, dir) if w != null else {"ok": false, "why": "No wheel open."}


## Nudges the pointer one tick. Past the free nudges `pay` names the currency: &"hp", &"heat" or &"cycles".
func event_wheel_nudge(dir: int, pay: StringName = &"") -> Array[Dictionary]:
	last_events = []
	var w := current_event_wheel()
	if w == null:
		return _refuse("No wheel open.")
	var p := EventRules.nudge_preview(w, run.event_wheel, dir)
	if not p["ok"]:
		return _refuse(String(p["why"]))
	if p["free"]:
		run.event_wheel["free_used"] = int(run.event_wheel["free_used"]) + 1
	else:
		var price: Dictionary = p["pay"]
		if not price.has(String(pay)):
			return _refuse("Choose how to pay for the nudge.")
		var amount: int = price[String(pay)]
		match String(pay):
			"hp":
				if amount >= run.operative.hp:
					return _refuse("That would flatline %s (%d HP left)." % [run.operative.name, run.operative.hp])
				run.operative.hp -= amount
			"cycles":
				if amount > run.cycles:
					return _refuse("Not enough Cycles (%d needed)." % amount)
				run.cycles -= amount
			"heat":
				_add_heat(amount, "event wheel")
		run.event_wheel["extra_used"] = int(run.event_wheel["extra_used"]) + 1
	run.event_wheel["tick"] = p["tick"]
	last_events.append({"type": "event_wheel_nudge", "tick": p["tick"], "slice": p["slice"], "text": "Pointer at tick %d: %s." % [p["tick"], w.slices[p["slice"]].label]})
	_sync()
	return last_events


## Commits the wheel: the slice under the pointer resolves.
func event_wheel_commit() -> Array[Dictionary]:
	last_events = []
	var slice := event_wheel_slice()
	if slice == null:
		return _refuse("No wheel open.")
	last_events.append({"type": "event_wheel_result", "label": slice.label, "text": "The wheel settles on %s." % slice.label})
	for e in slice.effects:
		if e != null:
			_apply_run_effect(e)
	_apply_map_edits(slice.map_edits)
	if slice.common_firmware:
		_offer_common_firmware()
	if slice.next_combat_overrides != null:
		_queue_combat_mods(slice.next_combat_overrides)
	_end_event(slice.starts_combat)
	return last_events


## Why `choice` can't be taken now ("" when it can): too few Cycles, an HP cost that
## would flatline the operative, or a Daemon already installed.
func choice_error(choice: EventChoiceData) -> String:
	if choice.cycle_cost > run.cycles:
		return "Not enough Cycles (%d needed)." % choice.cycle_cost
	if choice_hp_loss(choice) >= run.operative.hp and choice_hp_loss(choice) > 0:
		return "That would flatline %s (%d HP left)." % [run.operative.name, run.operative.hp]
	if choice.reward is DaemonData and run.operative.daemon_ids.has((choice.reward as DaemonData).id):
		return "%s is already installed." % (choice.reward as DaemonData).display_name
	if choice.reward is FirmwareData and not _firmware_fits(choice.reward as FirmwareData):
		return "%s fits no slice on %s's wheel." % [(choice.reward as FirmwareData).display_name, run.operative.name]
	return ""


## Why Firmware `id` cannot be socketed into wheel slot `slot` of the running operative ("" when
## it can): the socket rule `_grant` applies (parity SHOP-06: the screens read it to grey the
## slots a chip does not fit; read-only).
func firmware_slot_error(id: StringName, slot: int) -> String:
	var fw := lookup.get_content(id) as FirmwareData
	if fw == null:
		return "Unknown Firmware."
	if slot < 0 or slot >= run.operative.slot_slice_ids.size():
		return "Choose a wheel slot for the Firmware."
	var slice := lookup.get_content(run.operative.slot_slice_ids[slot]) as SliceData
	if not fw.allowed_slice_types.is_empty() and not (slice.slice_type in fw.allowed_slice_types):
		return "%s does not fit a %s slice." % [id, RC.SliceType.keys()[slice.slice_type]]
	return ""


## G14: the Firmware chip a new chip socketed into wheel slot `slot` would destroy (the socket holds
## one; `_grant` overwrites it), or &"" when the slot is empty or does not exist. The confirm names it.
func firmware_replaced_at(slot: int) -> StringName:
	if run == null or slot < 0 or slot >= run.operative.slot_firmware_ids.size():
		return &""
	return run.operative.slot_firmware_ids[slot]


## Whether `fw` can be socketed into at least one slot of the operative's wheel.
func _firmware_fits(fw: FirmwareData) -> bool:
	if fw.allowed_slice_types.is_empty():
		return true
	for id in run.operative.slot_slice_ids:
		var slice := lookup.get_content(id) as SliceData
		if slice != null and slice.slice_type in fw.allowed_slice_types:
			return true
	return false


## HP a choice costs (its HP cost plus damage effects).
func choice_hp_loss(choice: EventChoiceData) -> int:
	var loss := choice.hp_cost
	for e in choice.effects:
		if e != null and e.type == RC.EffectType.DEAL_DAMAGE:
			loss += e.amount
	return loss


## What a choice costs and gives, from its data (Heat as it will apply): shown on the
## button so no cost is hidden.
func choice_costs(choice: EventChoiceData) -> String:
	var parts := PackedStringArray()
	if choice.cycle_cost > 0:
		parts.append("-%d Cycles" % choice.cycle_cost)
	if choice_hp_loss(choice) > 0:
		parts.append("-%d HP" % choice_hp_loss(choice))
	for e in choice.effects:
		if e == null:
			continue
		match e.type:
			RC.EffectType.GAIN_CYCLES:
				if e.amount != 0:
					parts.append("%+d Cycles" % e.amount)
			RC.EffectType.MODIFY_HEAT:
				parts.append("%+d Heat" % HeatRules.scaled_delta(campaign, e.amount, config))
			RC.EffectType.HEAL:
				parts.append("+%d HP" % e.amount)
			RC.EffectType.GAIN_SCHEMATICS:
				parts.append("%+d Schematics" % e.amount)
	for r in map_edits_preview(choice.map_edits):
		parts.append(String(r["text"]))
	if choice.starts_combat != null:
		parts.append("fight: %s" % choice.starts_combat.enemy_id)
		if choice.starts_combat.win_daemon:
			parts.append("win: Daemon ?")  # EV-02 hosts: the pick is drawn from the `events` stream after the win
	if choice.common_firmware:
		parts.append("Firmware: ?")
	if choice.event_wheel != null:
		parts.append("wheel (start ?)")
	if choice.next_raid_overrides != null:
		var rm := choice.next_raid_overrides
		if rm.strength_pct != 0:
			parts.append("next raid %+d%%" % rm.strength_pct)
		if rm.extra_waves > 0:
			parts.append("next raid +%d wave%s" % [rm.extra_waves, " ?" if rm.extra_waves_chance_pct < 100 else ""])
		if rm.scout_bonus:
			parts.append("next raid scouted")
	if choice.reward != null:
		var kind := "Card" if choice.reward is CardData else ("Firmware" if choice.reward is FirmwareData else ("Daemon" if choice.reward is DaemonData else ("Asset" if choice.reward is DefenseAssetData else "Operative")))
		if kind == "Operative":
			parts.append("rescue an operative")
		else:
			parts.append("%s: %s" % [kind, String(choice.reward.get("display_name"))])
	return ", ".join(parts)


func _apply_run_effect(e: EffectData) -> void:
	match e.type:
		RC.EffectType.GAIN_CYCLES:
			if e.amount == 0:
				return  # flavour-only choice
			run.cycles = maxi(0, run.cycles + e.amount)
			last_events.append({"type": "cycles", "amount": e.amount, "text": "Cycles %+d (%d)." % [e.amount, run.cycles]})
		RC.EffectType.MODIFY_HEAT:
			_add_heat(e.amount, "event")
		RC.EffectType.HEAL:
			var healed := mini(e.amount, run.operative.max_hp - run.operative.hp)
			run.operative.hp += healed
			last_events.append({"type": "heal", "amount": healed, "text": "Healed %d (%d/%d)." % [healed, run.operative.hp, run.operative.max_hp]})
		RC.EffectType.DEAL_DAMAGE:
			run.operative.hp = maxi(0, run.operative.hp - e.amount)
			last_events.append({"type": "damage", "amount": e.amount, "text": "Took %d damage (%d HP)." % [e.amount, run.operative.hp]})
		RC.EffectType.GAIN_SCHEMATICS:
			run.banked_schematics += e.amount
			last_events.append({"type": "schematics", "amount": e.amount, "text": "Schematics %+d banked." % e.amount})
		_:
			last_events.append({"type": "unsupported_effect", "text": "Run-level effect %s ignored." % RC.EffectType.keys()[e.type]})


func _grant_resource(res: Resource) -> void:
	if res is CardData and is_waves():
		# v2 port S7: an event card on a Waves run is a Waves card: the 3-card Waves offer, from the `rewards` stream.
		_offer(&"card", _card_pool(), config.card_reward_choices, streams.get_stream(&"rewards"))
	elif res is CardData:
		_grant("card", res.id, -1)
	elif (res is FirmwareData or res is DaemonData) and is_waves():
		last_events.append({"type": "event_chip_dropped", "text": "No Shifting Waves chip ships yet: the reward is lost."})
	elif res is FirmwareData:
		run.pending_rewards.append({"kind": "firmware", "options": [String(res.id)]})
	elif res is DaemonData:
		_grant("daemon", res.id, -1)
	elif res is DefenseAssetData:
		_grant("asset", res.id, -1)
	elif res is ClassData:
		var rescued := campaign.recruit(_rescue_class(res as ClassData))
		last_events.append({"type": "rescued", "operative": rescued.id, "text": "Rescued operative %s joins the roster." % rescued.name})



## A rescued operative (GDD 5.4) is one of the classes already on the roster (ids sorted,
## seeded "events" draw): rescues never bypass the Profile class unlocks. `fallback` when
## the roster is empty.
func _rescue_class(fallback: ClassData) -> ClassData:
	var ids: Array[String] = []
	for op in campaign.roster:
		if not ids.has(String(op.class_id)):
			ids.append(String(op.class_id))
	if ids.is_empty():
		return fallback
	ids.sort()
	var pick := lookup.get_content(StringName(ids[streams.get_stream(&"events").randi_range(0, ids.size() - 1)])) as ClassData
	return pick if pick != null else fallback

# --- Mainframe shop ----------------------------------------------------------------------

func _open_shop() -> void:
	var rng := streams.get_stream(&"rewards")
	if is_waves():
		_open_waves_shop(rng)
		return
	var stock := {"cards": [], "card_prices": [], "firmware": [], "firmware_prices": [], "daemons": [], "daemon_prices": [], "slices": []}
	var card_count := maxi(1, config.shop_card_stock + int(run.combat_overrides.get("shop_stock_delta", 0)))
	_stock(stock, "cards", "card_prices", _card_pool(), card_count, config.card_price_range, rng)
	_stock(stock, "firmware", "firmware_prices", _pools["firmware"], config.shop_firmware_stock, config.firmware_price_range, rng)
	var daemons: Array = []
	for d in _pools["daemons"]:
		if not run.operative.daemon_ids.has(d):
			daemons.append(d)
	_stock(stock, "daemons", "daemon_prices", daemons, config.shop_daemon_stock, config.daemon_price_range, rng)
	# Slice overwrites come from the config catalogue (designer ruling 2026-09-24).
	var catalogue: Array = []
	for slice in config.shop_slices:
		if slice != null:
			catalogue.append(slice.id)
	var remaining: Array = catalogue.duplicate()
	for i in mini(config.shop_slice_choices, remaining.size()):
		var idx := rng.randi_range(0, remaining.size() - 1)
		stock["slices"].append(String(remaining[idx]))
		remaining.remove_at(idx)
	run.shop = stock
	run.phase = RunState.Phase.SHOP
	last_events.append({"type": "shop", "text": "Mainframe: %d cards, %d Firmware, %d Daemon(s) for sale." % [stock["cards"].size(), stock["firmware"].size(), stock["daemons"].size()]})


func _stock(stock: Dictionary, key: String, price_key: String, pool: Array, count: int, price_range: Vector2i, rng: RandomNumberGenerator) -> void:
	var remaining: Array = pool.duplicate()
	for i in mini(count, remaining.size()):
		var idx := rng.randi_range(0, remaining.size() - 1)
		stock[key].append(String(remaining[idx]))
		stock[price_key].append(roundi(rng.randi_range(price_range.x, price_range.y) * _price_scale()))
		remaining.remove_at(idx)


## CYCLE_PRICE_PCT (ICE 4): every Mainframe price scales with it.
func _price_scale() -> float:
	return 1.0 + campaign.rule_modifier(config, RC.RuleModifierType.CYCLE_PRICE_PCT) / 100.0


func card_removal_price() -> int:
	return roundi((config.card_removal_price + config.card_removal_increment * run.card_removals) * _price_scale())


func slice_overwrite_price(slot: int) -> int:
	if is_waves():
		return roundi(config.slice_overwrite_price * _price_scale())
	var slice := lookup.get_content(run.operative.slot_slice_ids[slot]) as SliceData
	var base := config.null_slice_overwrite_price if slice.slice_type == RC.SliceType.NULL else config.slice_overwrite_price
	return roundi(base * _price_scale())


## Buys stock item `index` of `kind` ("cards", "firmware", "daemons"); Firmware needs `slot`.
func buy(kind: String, index: int, slot: int = -1) -> Array[Dictionary]:
	last_events = []
	if run.phase != RunState.Phase.SHOP:
		return _refuse("No shop open.")
	var items: Array = run.shop.get(kind, [])
	var prices: Array = run.shop.get(kind.trim_suffix("s") + "_prices", [])
	if index < 0 or index >= items.size():
		return _refuse("No such item.")
	var price := int(prices[index])
	if run.cycles < price:
		return _refuse("Not enough Cycles (%d needed, %d held)." % [price, run.cycles])
	var reward_kind := kind.trim_suffix("s")
	var err := _grant(reward_kind, StringName(String(items[index])), slot)
	if err != "":
		return _refuse(err)
	run.cycles -= price
	items.remove_at(index)
	prices.remove_at(index)
	last_events.append({"type": "purchase", "kind": kind, "price": price, "text": "Bought for %d Cycles (%d left)." % [price, run.cycles]})
	_sync()
	return last_events


## Removes the deck card at `deck_index` for the current removal price.
func remove_card(deck_index: int) -> Array[Dictionary]:
	last_events = []
	if run.phase != RunState.Phase.SHOP:
		return _refuse("No shop open.")
	var deck: Array[StringName] = run.operative.waves_deck if is_waves() else run.operative.deck
	if deck_index < 0 or deck_index >= deck.size():
		return _refuse("No such card.")
	var price := card_removal_price()
	if run.cycles < price:
		return _refuse("Not enough Cycles (%d needed)." % price)
	var removed: StringName = deck[deck_index]
	deck.remove_at(deck_index)
	run.cycles -= price
	run.card_removals += 1
	last_events.append({"type": "card_removed", "card": removed, "price": price, "text": "Removed %s for %d Cycles." % [removed, price]})
	_sync()
	return last_events


## Overwrites wheel slot `slot` with shop slice `stock_index` (100 Cycles; 150 for the NULL slot).
func overwrite_slice(slot: int, stock_index: int) -> Array[Dictionary]:
	last_events = []
	if run.phase != RunState.Phase.SHOP:
		return _refuse("No shop open.")
	var slices: Array = run.shop.get("slices", [])
	if is_waves():
		return _overwrite_waves_slice(slot, stock_index, slices)
	if slot < 0 or slot >= run.operative.slot_slice_ids.size() or stock_index < 0 or stock_index >= slices.size():
		return _refuse("No such slot or slice.")
	var price := slice_overwrite_price(slot)
	if run.cycles < price:
		return _refuse("Not enough Cycles (%d needed)." % price)
	var new_id := StringName(String(slices[stock_index]))
	var fw_id := run.operative.slot_firmware_ids[slot]
	if fw_id != &"":
		var fw := lookup.get_content(fw_id) as FirmwareData
		var slice := lookup.get_content(new_id) as SliceData
		if not fw.allowed_slice_types.is_empty() and not (slice.slice_type in fw.allowed_slice_types):
			return _refuse("Socketed %s would not fit the new slice." % fw_id)
	run.operative.slot_slice_ids[slot] = new_id
	run.cycles -= price
	last_events.append({"type": "slice_overwritten", "slot": slot, "slice": new_id, "price": price, "text": "Slot %d is now %s (%d Cycles)." % [slot, new_id, price]})
	_sync()
	return last_events


func leave_shop() -> Array[Dictionary]:
	last_events = []
	if run.phase != RunState.Phase.SHOP:
		return _refuse("No shop open.")
	run.shop = {}
	run.phase = RunState.Phase.MAP
	last_events.append({"type": "shop_left", "text": "Left the Mainframe."})
	_maybe_raid_interlude()
	_sync()
	return last_events


# --- REST node (RG-02, drafts/nodes/rest.md) -------------------------------------------------

func _open_rest() -> void:
	run.node_state = {"kind": "rest", "done": false, "mode": "", "swaps": 0, "undo_hp": 0, "undo_fw": []}
	run.phase = RunState.Phase.REST
	last_events.append({"type": "rest_open", "text": "REST: patch %d%% of max HP, or rewire one Firmware." % config.rest_heal_pct})


## Whether the open REST page has been used (PATCH or REWIRE; UNDO clears it).
func rest_done() -> bool:
	return run.phase == RunState.Phase.REST and bool(run.node_state.get("done", false))


## PATCH, exactly as it will apply: {"heal": HP restored (clamped to max HP), "hp_after", "max_hp"}.
func rest_patch_preview() -> Dictionary:
	var op := run.operative
	var heal := clampi((op.max_hp * config.rest_heal_pct + 50) / 100, 0, op.max_hp - op.hp)
	return {"heal": heal, "hp_after": op.hp + heal, "max_hp": op.max_hp}


## Why PATCH / REWIRE cannot be used now ("" when it can): not on a REST page, or the visit's one mode is spent.
func rest_error() -> String:
	if run.phase != RunState.Phase.REST:
		return "No REST open."
	if bool(run.node_state.get("done", false)):
		return "This REST is spent."
	return ""


## PATCH: heals `rest_heal_pct` of max HP (round half up, clamped). Spends the visit's mode.
func rest_patch() -> Array[Dictionary]:
	last_events = []
	var why := rest_error()
	if why != "":
		return _refuse(why)
	var pv := rest_patch_preview()
	run.node_state["undo_hp"] = run.operative.hp
	run.node_state["undo_fw"] = _strings(run.operative.slot_firmware_ids)
	run.operative.hp = int(pv["hp_after"])
	run.node_state["done"] = true
	run.node_state["mode"] = "patch"
	last_events.append({"type": "rest_patch", "heal": pv["heal"], "text": "Patched +%d HP (%d/%d)." % [pv["heal"], pv["hp_after"], pv["max_hp"]]})
	_sync()
	return last_events


## Why moving the Firmware of slot `a` and slot `b` (swapping them; an empty socket is a legal partner) is not
## allowed ("" when it is): the same socket rule as a new chip (`firmware_slot_error`) for each chip that moves.
func rest_rewire_error(a: int, b: int) -> String:
	var why := rest_error()
	if why != "":
		return why
	var fw := run.operative.slot_firmware_ids
	if a < 0 or b < 0 or a >= fw.size() or b >= fw.size() or a == b:
		return "Choose two different wheel slots."
	if fw[a] == &"" and fw[b] == &"":
		return "Neither slot holds Firmware."
	if fw[a] != &"":
		why = firmware_slot_error(fw[a], b)
		if why != "":
			return why
	if fw[b] != &"":
		why = firmware_slot_error(fw[b], a)
		if why != "":
			return why
	return ""


## The Firmware ids per slot after swapping `a` and `b` (the wheel as it will be); the current ones when illegal.
func rest_rewire_preview(a: int, b: int) -> Array[StringName]:
	var out: Array[StringName] = run.operative.slot_firmware_ids.duplicate()
	if rest_rewire_error(a, b) == "":
		var t := out[a]
		out[a] = out[b]
		out[b] = t
	return out


## REWIRE: swaps the Firmware of two slots. Only Firmware moves; slices stay. Spends the visit's mode.
func rest_rewire(a: int, b: int) -> Array[Dictionary]:
	last_events = []
	var why := rest_rewire_error(a, b)
	if why != "":
		return _refuse(why)
	run.node_state["undo_hp"] = run.operative.hp
	run.node_state["undo_fw"] = _strings(run.operative.slot_firmware_ids)
	var after := rest_rewire_preview(a, b)
	run.operative.slot_firmware_ids = after
	run.node_state["swaps"] = int(run.node_state.get("swaps", 0)) + 1
	run.node_state["done"] = int(run.node_state["swaps"]) >= config.rest_rewire_swaps
	run.node_state["mode"] = "rewire"
	last_events.append({"type": "rest_rewire", "a": a, "b": b, "text": "Rewired slots %d and %d." % [a, b]})
	_sync()
	return last_events


## UNDO (the one step back while the page is open): restores the HP and the Firmware layout from before the use.
func rest_undo() -> Array[Dictionary]:
	last_events = []
	if run.phase != RunState.Phase.REST or String(run.node_state.get("mode", "")) == "":
		return _refuse("Nothing to undo.")
	run.operative.hp = int(run.node_state["undo_hp"])
	run.operative.slot_firmware_ids = RunState._names(run.node_state["undo_fw"])
	run.node_state["done"] = false
	run.node_state["mode"] = ""
	run.node_state["swaps"] = 0
	last_events.append({"type": "rest_undo", "text": "Undone."})
	_sync()
	return last_events


## LEAVE: commits the page and returns to the map (a queued raid is fought first).
func leave_rest() -> Array[Dictionary]:
	last_events = []
	if run.phase != RunState.Phase.REST:
		return _refuse("No REST open.")
	run.node_state = {}
	run.phase = RunState.Phase.MAP
	last_events.append({"type": "rest_left", "text": "Left the REST."})
	_maybe_raid_interlude()
	_sync()
	return last_events


# --- WORKSHOP node (RG-03, drafts/nodes/workshop.md) -----------------------------------------
# N18 slice upgrades (Levels) and card upgrades do not exist on this branch, so the Workshop is the
# existing slice-overwrite interface (the Mainframe's slice refit: `overwrite_slice`'s socket rule)
# at the Workshop's own price, with the draft's shape: `workshop_offers_per_visit` offers drawn at
# entry from the `rewards` stream (no new stream), `workshop_buys_per_visit` purchase(s), a two-step pick.

func _open_workshop() -> void:
	var rng := streams.get_stream(&"rewards")
	var catalogue: Array = []
	for slice in config.shop_slices:
		if slice != null:
			catalogue.append(slice.id)
	var offers := []
	for i in mini(config.workshop_offers_per_visit, catalogue.size()):
		var idx := rng.randi_range(0, catalogue.size() - 1)
		offers.append(String(catalogue[idx]))
		catalogue.remove_at(idx)
	run.node_state = {"kind": "workshop", "offers": offers, "bought": 0}
	run.phase = RunState.Phase.WORKSHOP
	last_events.append({"type": "workshop_open", "text": "Workshop: refit a wheel slice (%d offers)." % offers.size()})


## Cycles the Workshop charges to refit wheel slot `slot` (the NULL slot costs more; CYCLE_PRICE_PCT applies).
func workshop_price(slot: int) -> int:
	var slice := lookup.get_content(run.operative.slot_slice_ids[slot]) as SliceData
	var base := config.workshop_null_slice_price if slice.slice_type == RC.SliceType.NULL else config.workshop_slice_price
	return roundi(base * _price_scale())


## Why offer `offer` cannot refit wheel slot `slot` now ("" when it can): no page, the visit's buy is spent, a bad
## index, too few Cycles, or a socketed Firmware that would not fit the new slice.
func workshop_error(offer: int, slot: int) -> String:
	if run.phase != RunState.Phase.WORKSHOP:
		return "No Workshop open."
	var offers: Array = run.node_state.get("offers", [])
	if int(run.node_state.get("bought", 0)) >= config.workshop_buys_per_visit:
		return "This Workshop is spent."
	if offer < 0 or offer >= offers.size() or slot < 0 or slot >= run.operative.slot_slice_ids.size():
		return "No such slot or slice."
	var price := workshop_price(slot)
	if run.cycles < price:
		return "Not enough Cycles (%d needed)." % price
	var fw_id := run.operative.slot_firmware_ids[slot]
	if fw_id != &"":
		var fw := lookup.get_content(fw_id) as FirmwareData
		var slice := lookup.get_content(StringName(String(offers[offer]))) as SliceData
		if not fw.allowed_slice_types.is_empty() and not (slice.slice_type in fw.allowed_slice_types):
			return "Socketed %s would not fit the new slice." % fw_id
	return ""


## The refit as it will apply: {"price", "cycles_after", "slice"}.
func workshop_preview(offer: int, slot: int) -> Dictionary:
	var offers: Array = run.node_state.get("offers", [])
	var price := workshop_price(slot)
	return {"price": price, "cycles_after": run.cycles - price, "slice": StringName(String(offers[offer]))}


## Refits wheel slot `slot` with offer `offer`, for the Workshop price.
func workshop_buy(offer: int, slot: int) -> Array[Dictionary]:
	last_events = []
	var why := workshop_error(offer, slot)
	if why != "":
		return _refuse(why)
	var pv := workshop_preview(offer, slot)
	run.operative.slot_slice_ids[slot] = pv["slice"]
	run.cycles -= int(pv["price"])
	run.node_state["bought"] = int(run.node_state.get("bought", 0)) + 1
	last_events.append({"type": "slice_overwritten", "slot": slot, "slice": pv["slice"], "price": pv["price"],
		"text": "Slot %d is now %s (%d Cycles)." % [slot, pv["slice"], pv["price"]]})
	_sync()
	return last_events


func leave_workshop() -> Array[Dictionary]:
	last_events = []
	if run.phase != RunState.Phase.WORKSHOP:
		return _refuse("No Workshop open.")
	run.node_state = {}
	run.phase = RunState.Phase.MAP
	last_events.append({"type": "workshop_left", "text": "Left the Workshop."})
	_maybe_raid_interlude()
	_sync()
	return last_events


# --- CACHE node (RG-04, drafts/nodes/cache.md) -----------------------------------------------

## A plain reward: Cycles (config range, tier reward scale) from the `rewards` stream, then a card offer. The
## mini-puzzle is off by config (and none is vetted), so nothing else happens.
func _open_cache() -> void:
	var rng := streams.get_stream(&"rewards")
	var cycles := roundi(rng.randi_range(config.cache_cycles_range.x, config.cache_cycles_range.y) * reward_scale())
	run.cycles += cycles
	last_events.append({"type": "cache", "amount": cycles, "puzzle": CacheRules.puzzle_active(config),
		"text": "Cache: +%d Cycles (%d)." % [cycles, run.cycles]})
	_offer(&"card", _card_pool(), config.cache_card_choices, rng)
	run.phase = RunState.Phase.REWARD if not run.pending_rewards.is_empty() else RunState.Phase.MAP
	if run.phase == RunState.Phase.MAP:
		_maybe_raid_interlude()


# --- Mid-run raid interlude (GDD 4.4, 7.3) ---------------------------------------------------

## Whenever the run would return to the map with a raid queued on the campaign, the raid
## is fought first. Needs the corporation (bare rule tests have none: no interludes).
func _maybe_raid_interlude() -> void:
	if corporation == null or run.phase != RunState.Phase.MAP or campaign.pending_raids.is_empty() or run.is_over():
		return
	if CampaignRules.uses_tide(corporation):
		return  # V1d B1: a tide raid is played on the HQ's tide screen; the netrun has no page for it (it left a blank panel)
	run.phase = RunState.Phase.RAID
	var raid := CampaignRules.raid_data(campaign.pending_raids[0], lookup)
	last_events.append({"type": "raid_interlude", "raid_id": raid.id if raid != null else &"",
		"queued_raid_id": String(campaign.pending_raids[0].get("raid_id", "")),
		"text": "RAID INTERLUDE: %s. %s" % [raid.display_name if raid != null else "?", raid.warning_text if raid != null else ""]})


func in_raid() -> bool:
	return run.phase == RunState.Phase.RAID


func raid_pending() -> Dictionary:
	return CampaignRules.pending_raid(campaign)


func raid_projection() -> RaidResolver.RaidResult:
	return CampaignRules.project_raid(campaign, corporation, config, lookup, raid_pending()) if in_raid() else null


## Assets the run carries (banked first, then unbanked), usable in a mid-run raid (7.3).
func run_assets() -> Array[StringName]:
	var out: Array[StringName] = run.banked_assets.duplicate()
	out.append_array(run.unbanked_assets)
	return out


## Deploys one of the run's own assets onto a node; it stays there afterwards.
func raid_deploy_run_asset(index: int, site_id: StringName) -> Array[Dictionary]:
	last_events = []
	if not in_raid():
		return _refuse("No raid in progress.")
	var assets := run_assets()
	if index < 0 or index >= assets.size():
		return _refuse("No such run asset.")
	var asset := assets[index]
	# Route through the Armory rules so slots and node state are checked the same way.
	campaign.armory.append(asset)
	var events := CampaignRules.deploy_asset(campaign, config, lookup, campaign.armory.size() - 1, site_id)
	if events[0]["type"] == "refused":
		campaign.armory.pop_back()
		last_events.append_array(events)
		return last_events
	if index < run.banked_assets.size():
		run.banked_assets.remove_at(index)
	else:
		run.unbanked_assets.remove_at(index - run.banked_assets.size())
	last_events.append_array(events)
	_sync()
	return last_events


func raid_deploy_armory(index: int, site_id: StringName) -> Array[Dictionary]:
	last_events = []
	if not in_raid():
		return _refuse("No raid in progress.")
	last_events.append_array(CampaignRules.deploy_asset(campaign, config, lookup, index, site_id))
	_sync()
	return last_events


func raid_move(from_site: StringName, index: int, to_site: StringName) -> Array[Dictionary]:
	last_events = []
	if not in_raid():
		return _refuse("No raid in progress.")
	last_events.append_array(CampaignRules.move_asset(campaign, config, lookup, from_site, index, to_site))
	_sync()
	return last_events


## Plays the raid out; the run continues on the map unless the home server fell.
func raid_fight() -> Array[Dictionary]:
	last_events = []
	if not in_raid():
		return _refuse("No raid in progress.")
	var won_before := campaign.raids_won
	last_events.append_array(CampaignRules.fight_raid(campaign, corporation, config, lookup, raid_pending()))
	if campaign.is_over():
		run.outcome = RunState.Outcome.ABORTED
		run.phase = RunState.Phase.ENDED
		last_events.append({"type": "run_aborted", "text": "The run is over: the home server is gone."})
	else:
		run.phase = RunState.Phase.MAP
		# EV-02 hosts (designer call, Q6): a raid win offers one RAID_WIN event; the next raid waits for its end.
		if campaign.raids_won > won_before and _offer_raid_win_event():
			_sync()
			return last_events
		_maybe_raid_interlude()
	_sync()
	return last_events


# --- Ending ------------------------------------------------------------------------------

## Completion (GDD 4.2): Cycles convert 10:1, the operative keeps everything, heals,
## gains a Rank; banked Schematics and assets reach the campaign.
func _complete_run() -> void:
	run.outcome = RunState.Outcome.COMPLETED
	run.phase = RunState.Phase.ENDED
	var converted := int(run.cycles / config.cycles_per_schematic)
	campaign.schematics += run.banked_schematics + converted
	var op := run.operative.duplicate_state()
	op.hp = op.max_hp
	# Rank = full netruns survived (decision 2026-09-24): Reclaim runs are one fight and do
	# not count; the final breach ends the campaign.
	if run.kind == "netrun" and CampaignRules.clear_counts_for_rank(campaign, op, lookup.get_content(op.class_id) as ClassData, run.tier):
		op.rank += 1
	op.runs_completed += 1
	for card in run.temp_cards:
		op.deck.erase(card)
	_replace_in_roster(op)
	_bank_assets_to_armory()
	campaign.runs_completed += 1
	_return_doses()
	if run.kind == "netrun":
		_mark_hq_event_due()
	last_events.append({"type": "run_complete", "schematics": run.banked_schematics + converted, "rank": op.rank,
		"text": "Netrun complete. %d Cycles -> %d Schematics; +%d banked; %s is now Rank %d." % [run.cycles, converted, run.banked_schematics, op.name, op.rank]})
	for e in _run_daemon_hooks(RC.Trigger.ON_NETRUN_COMPLETE):
		if e.get("type", "") == "campaign_effect" and int(e.get("effect", -1)) == RC.EffectType.MODIFY_HEAT:
			_add_heat(int(e["amount"]), String(e.get("source_id", "daemon")))
	if corporation != null:
		var done := CampaignRules.on_run_completed(campaign, corporation, config, run, lookup)
		if run.kind != EVENT_KIND:
			done.append_array(CampaignRules.on_run_closed(campaign, corporation, config, lookup, false))  # the Infected Tide counts the netrun
		CampaignRules.name_pending_raids(campaign, lookup, done)
		last_events.append_array(done)
		_eye_turn_end(done)


## EV-02 hosts: every `hq_event_every_runs`-th completed netrun owes the HQ one HQ_VIEW event (kept until
## the hub opens it; a RAID_WIN event already owed is not replaced; nothing owed when no event can be drawn).
func _mark_hq_event_due() -> void:
	if campaign.venue_event_due >= 0 or not EventRules.hq_event_due(config, campaign.runs_completed):
		return
	if EventRules.venue_pool(lookup, TerminalEventData.Venue.HQ_VIEW, campaign.corporation_id, run.tier).is_empty():
		return
	campaign.venue_event_due = TerminalEventData.Venue.HQ_VIEW


## Death (GDD 4.2): permadeath, unbanked loot lost, banked loot kept, Heat +10 + tier.
func _die() -> void:
	run.outcome = RunState.Outcome.DIED
	run.phase = RunState.Phase.ENDED
	var op := campaign.get_operative(run.operative.id)
	if op != null:
		op.alive = false
		op.hp = 0
	CampaignRules.recall(campaign, run.operative.id)  # a dead operative frees its post
	campaign.deaths += 1
	campaign.schematics += run.banked_schematics
	_bank_assets_to_armory()
	var lost := run.unbanked_assets.size()
	run.unbanked_assets.clear()
	last_events.append({"type": "run_died", "text": "%s is flatlined. Unbanked loot lost (%d Cycles, %d asset(s)); %d banked Schematics kept." % [run.operative.name, run.cycles, lost, run.banked_schematics]})
	_add_heat(HeatRules.death_heat(campaign, config, run.tier), "operative death")
	if corporation != null and run.kind != EVENT_KIND:  # the Infected Tide counts the netrun; a dead Genome Core run is a failed breach
		last_events.append_array(CampaignRules.on_run_closed(campaign, corporation, config, lookup, run.kind == "boss" or run.kind == HQ_LADDER_KIND))
	_eye_turn_end([] as Array[Dictionary])


## Abandon run (designer ruling 2026-10-05, GDD 4.5): the operative is killed on the run, so
## the consequences are the death's (`_die`, GDD 4.2: lost for good with everything unbanked,
## banked loot kept, Heat +death_heat_base + tier). A fight in progress ends with it.
func abandon() -> Array[Dictionary]:
	last_events = []
	if run.is_over():
		return _refuse("The run is already over.")
	if run.kind == EVENT_KIND:
		return _refuse("There is nothing to abandon at HQ: pick a choice.")
	last_events.append({"type": "run_abandoned", "operative": String(run.operative.id),
		"text": "%s abandons the run." % run.operative.name})
	combat = null
	_waves_clear()
	_die()
	_sync()
	return last_events


## What `abandon` costs, worked out by abandoning a copy of the run and the campaign (so the
## dialog's numbers are the rule's own: preview == result); {} once the run is over. Keys:
## operative (name), operative_id, rank, tier; lost unbanked: cycles, assets, cards_added,
## firmware, daemons (gained this run); heat (the change), heat_before, heat_after; kept:
## schematics_kept, assets_kept (banked at Server Racks); raids (raids the Heat queues).
func abandon_preview() -> Dictionary:
	if run.is_over():
		return {}
	var c := campaign.duplicate_state()
	var copy := NetrunSession.from_dict(resolver, c, to_dict(), corporation)
	copy.abandon()
	var home := campaign.get_operative(run.operative.id)
	return {
		"operative": run.operative.name, "operative_id": String(run.operative.id), "rank": run.operative.rank,
		"tier": run.tier, "cycles": run.cycles, "assets": run.unbanked_assets.size(),
		"cards_added": _gained(home.deck if home != null else ([] as Array[StringName]), run.operative.deck, run.temp_cards),
		"firmware": _firmware_gained(home), "daemons": _gained(home.daemon_ids if home != null else ([] as Array[StringName]), run.operative.daemon_ids),
		"heat": c.heat - campaign.heat, "heat_before": campaign.heat, "heat_after": c.heat,
		"schematics_kept": c.schematics - campaign.schematics, "assets_kept": c.armory.size() - campaign.armory.size(),
		"raids": c.pending_raids.size() - campaign.pending_raids.size(),
	}


## How many ids `now` holds beyond `before` (a multiset difference), not counting `skip`
## (the run-only boost cards).
static func _gained(before: Array[StringName], now: Array[StringName], skip: Array[StringName] = []) -> int:
	var left := before.duplicate()
	left.append_array(skip)
	var n := 0
	for id in now:
		var i := left.find(id)
		if i >= 0:
			left.remove_at(i)
		else:
			n += 1
	return n


## Firmware socketed this run: slots whose Firmware is not the one the roster copy holds there.
func _firmware_gained(home: OperativeState) -> int:
	var n := 0
	for i in run.operative.slot_firmware_ids.size():
		var fw := run.operative.slot_firmware_ids[i]
		var was: StringName = home.slot_firmware_ids[i] if home != null and i < home.slot_firmware_ids.size() else &""
		if fw != &"" and fw != was:
			n += 1
	return n


func _replace_in_roster(op: OperativeState) -> void:
	for i in campaign.roster.size():
		if campaign.roster[i].id == op.id:
			campaign.roster[i] = op
			return
	campaign.roster.append(op)


func _bank_assets_to_armory() -> void:
	var guaranteed: Array = run.v2.get("guaranteed", [])
	for a in run.banked_assets:
		var gi := guaranteed.find(String(a))
		if gi >= 0:
			guaranteed.remove_at(gi)
		if campaign.armory.size() >= config.armory_capacity:
			last_events.append({"type": "armory_full", "asset": a, "text": "Armory full (%d): %s discarded." % [config.armory_capacity, a]})
			continue
		campaign.armory.append(a)
		# R-C: an Armory asset is a defense card of the tide; S5: an Elite / layer-4 Rack choice is dealt first next raid.
		SolaceTideCampaign.asset_banked(campaign, config, lookup, a, gi >= 0)
	run.banked_assets.clear()
	if is_waves():
		run.v2["guaranteed"] = []
		_bank_doses()


# --- Shifting Waves netrun (v2 port S5: the combat_model seam) --------------------------------------------

## Whether this run plays Shifting Waves fights (the seam; false for the v1 wheel).
func is_waves() -> bool:
	return String(run.v2.get("model", "")) == String(NetrunWaves.MODEL_WAVES)


func _wclass() -> WavesClassData:
	if _waves_class == null:
		_waves_class = NetrunWaves.load_class(config)
	return _waves_class


## The rules the next (or live) fight runs on: the operative's Waves build at the run's tier.
func _waves_rules_now() -> WavesRules:
	return NetrunWaves.rules_for(run.operative, _wclass(), load(WavesRules.CONFIG_PATH) as WavesConfigData, run.tier)


## Launch on Waves (GDD 2.10, 4.2, 7.4): the operative's Waves build, run HP at full (config run_hp), the map marks from
## the `map` stream (the Adjuster flag per Router by the Heat band, the final Rack's fight seed), the final Rack's danger
## label, and one Bug card per INFECTED card of the defense deck, at most config bug_cap.
func _waves_begin() -> void:
	run.v2 = {"model": String(NetrunWaves.MODEL_WAVES)}
	NetrunWaves.init_operative(run.operative, _wclass())
	run.operative.max_hp = config.run_hp
	run.operative.hp = config.run_hp
	NetrunWaves.mark_map(run.v2, run.map, config, SolaceRaidRules.heat_band_index(campaign, config), streams.get_stream(&"map"), campaign.runs_started)
	run.v2["danger"] = NetrunWaves.danger_index(NetrunWaves.danger_score(final_rack_lineup(), _waves_rules_now()), config)
	var bugs := mini(SolaceTideCampaign.infected_count(campaign), config.bug_cap)
	run.v2["bugs"] = bugs
	if bugs > 0:
		last_events.append({"type": "bug_cards", "amount": bugs, "text": "INFECTED: %d Bug card(s) ride into every fight." % bugs})


## v2 port S7 (GDD 4.3, 7.4): the operative takes up to `n` DOSE cards (at most config dose_carry_max, lowest ids first)
## out of the defense deck; each is a held dose (`use_dose` pushes the Bloom back). While carried they are out of the
## deck, so they do not count as healthy for CITY LOST. `_return_doses` puts the unspent ones back; a death loses them.
func _carry_doses(n: int) -> void:
	if n <= 0 or not is_waves() or not SolaceTideCampaign.active(campaign):
		return
	var tide := campaign.corp_theme.solace.tide
	var cards := tide.dose_cards()
	var take := mini(mini(n, config.dose_carry_max), cards.size())
	if take <= 0:
		return
	var carried: Array = []
	for i in take:
		carried.append((cards[i] as Array).duplicate())
		tide.remove_card(String(cards[i][0]))
	run.v2["carried_doses"] = carried
	run.corp_theme.solace.doses_held += take
	last_events.append({"type": "doses_carried", "amount": take,
		"text": "%d DOSE(s) carried from the defense deck: each pushes the Bloom back once." % take})


## The carried DOSEs not spent go back to the defense deck (a completed run or a jack out; GDD 4.3). The run's held
## doses are the carried ones (a Waves Mainframe never sells one), so the unspent count is the doses still held.
func _return_doses() -> void:
	var carried: Array = run.v2.get("carried_doses", []) if is_waves() else []
	if carried.is_empty() or not SolaceTideCampaign.active(campaign):
		return
	var back := mini(carried.size(), run.corp_theme.solace.doses_held)
	var tide := campaign.corp_theme.solace.tide
	for i in back:
		tide.deck.append((carried[i] as Array).duplicate())
	tide.sort_deck()
	run.v2["carried_doses"] = []
	if back > 0:
		last_events.append({"type": "doses_returned", "amount": back, "text": "%d unspent DOSE(s) return to the defense deck." % back})


## Whether the Adjuster runs the fight at `node_id` (GDD 2.5: every Elite and Rack, the flagged Routers); shown on the map.
func node_has_adjuster(node_id: StringName) -> bool:
	var node := run.map.get_node(node_id) if run.map != null else {}
	if not is_waves() or node.is_empty() or not [RC.InfilNodeType.ROUTER, RC.InfilNodeType.SERVER_RACK].has(int(node["type"])):
		return false
	return NetrunWaves.has_adjuster(NetrunWaves.fight_kind(node, node_id == run.map.final_node_id()), node_id, run.v2)


## The final Rack's lineup, fixed and printed from launch (GDD 4.2): the waves its fight will play, in order.
func final_rack_lineup() -> Array:
	return NetrunWaves.final_lineup(_waves_rules_now(), run.v2) if is_waves() else []


## The final Rack's danger label index (NetrunWaves.DANGER_KEYS); -1 off Waves.
func final_rack_danger() -> int:
	return int(run.v2.get("danger", -1)) if is_waves() else -1


## Bug cards in every fight of this run (GDD 7.4).
func bug_cards() -> int:
	return int(run.v2.get("bugs", 0))


func _start_waves(kind: StringName) -> void:
	var final := kind == NetrunWaves.KIND_RACK
	var seed_value := int(String(run.v2.get("final_seed", "0"))) if final else streams.get_stream(&"combat").randi()
	var adj := NetrunWaves.has_adjuster(kind, run.current_node_id, run.v2)
	if not run.event_fight.is_empty():
		adj = false  # an event fight is a plain Router fight
	waves_rules = _waves_rules_now()
	_waves_stream = NetrunWaves.fight_stream(seed_value)
	waves = WavesSession.start(waves_rules, kind, adj, run.operative.hp, _waves_stream, bug_cards())
	run.v2["fight"] = {"kind": String(kind), "adjuster": adj, "seed": str(seed_value)}
	run.v2["mend_used"] = 0
	run.phase = RunState.Phase.COMBAT
	last_events.append({"type": "combat_start", "waves": true, "kind": kind, "adjuster": adj, "elite": kind != NetrunWaves.KIND_ROUTER,
		"mini_boss": final, "text": "Fight: %s%s." % [kind, ", the Adjuster runs it" if adj else ""]})


## Takes `action` in the live Waves fight (a card play, or END TURN and the next draw), then settles a finished fight.
## False (nothing changes) when there is no fight or the action is not legal.
func waves_act(action: WavesAction) -> bool:
	if waves == null or run.phase != RunState.Phase.COMBAT or not waves.act(action):
		return false
	waves_after_change()
	return true


## Undoes this turn's last play (never past the draw).
func waves_undo() -> bool:
	if waves == null or not waves.can_rewind():
		return false
	var ok := waves.undo()
	_sync()
	return ok


## Rewinds the turn to its draw (never across it).
func waves_rewind() -> bool:
	if waves == null or not waves.can_rewind():
		return false
	var ok := waves.rewind()
	_sync()
	return ok


## After the live fight changed (waves_act, or a fight view acting on `waves` itself): settles it when it is over,
## and syncs the run (the save). last_events holds the settlement.
func waves_after_change() -> void:
	last_events = []
	if waves != null and waves.is_over():
		_finish_waves()
	_sync()


func _waves_clear() -> void:
	waves = null
	waves_rules = null
	_waves_stream = null
	run.v2.erase("fight")


## A finished Waves fight (GDD 2.10, 2.11, 4.2, 4.3): run HP carries; a loss (or 0 HP) is death; a win moves the Bloom
## by the fight's turns, pays Cycles, the 40 % asset drop, the star rewards, the 3-card offer, the Elite / layer-4 Rack
## defense-card choice, and a Rack's capture.
func _finish_waves() -> void:
	var won := waves.status() == WavesResolver.Status.WIN
	var turns := waves.record.size()
	var met: Array[StringName] = []
	if won:
		for c in waves.state.challenges:
			if WavesStars.progress(waves.state, waves.rules, c, true) == WavesStars.Progress.MET:
				met.append(c)
	var reward_types: Array[StringName] = waves.rewards.duplicate()
	var challenges: Array[StringName] = waves.state.challenges.duplicate()
	var stars := waves.stars()
	run.operative.hp = clampi(waves.state.run_hp, 0, run.operative.max_hp)
	_waves_clear()
	last_events.append({"type": "waves_end", "won": won, "turns": turns, "stars": stars, "hp": run.operative.hp,
		"text": "%s in %d turns: %d star(s), %d/%d run HP." % ["Won" if won else "Lost", turns, stars, run.operative.hp, run.operative.max_hp]})
	if not won or run.operative.hp <= 0:
		run.event_fight = {}
		_die()
		return
	_bloom_refresh_heat()
	if run.corp_theme.solace.enabled and BloomRules.end_fight(run.corp_theme.solace, config, turns):
		_bloom_caught()
		return
	run.combats_won += 1
	run.combat_mods = EventRules.spend(run.combat_mods)
	var node := run.current_node()
	var elite: bool = node.get("elite", false)
	var is_rack: bool = node.get("type", -1) == RC.InfilNodeType.SERVER_RACK
	var final := is_rack and run.current_node_id == run.map.final_node_id()
	if elite:
		run.elites_defeated += 1
	var rewards := streams.get_stream(&"rewards")
	var normal := run.event_fight.is_empty() or bool(run.event_fight.get("normal", true))
	if normal:
		var range_: Vector2i = config.cycles_elite_range if elite else config.cycles_router_range
		var cycles := roundi(rewards.randi_range(range_.x, range_.y) * reward_scale())
		run.cycles += cycles
		last_events.append({"type": "cycles", "amount": cycles, "text": "Won the fight: +%d Cycles (%d)." % [cycles, run.cycles]})
		if rewards.randf() < config.asset_drop_chance and not _pools["assets"].is_empty():
			var asset: StringName = _pools["assets"][rewards.randi_range(0, _pools["assets"].size() - 1)]
			run.unbanked_assets.append(asset)
			last_events.append({"type": "asset_drop", "asset": asset, "text": "Found a defense asset: %s (unbanked until a Server Rack)." % asset})
	for i in challenges.size():
		if met.has(challenges[i]):
			_waves_star_reward(challenges[i], reward_types[i], rewards)
	_event_fight_payout()
	if normal:
		_offer(&"card", NetrunWaves.card_pool(_wclass()), config.card_reward_choices, rewards)
		if (elite and not is_rack) or (is_rack and not final):
			_offer_defense_card()
	if is_rack:
		_capture_rack()
	if final:
		if run.pending_rewards.is_empty():
			_complete_run()
		else:
			run.phase = RunState.Phase.REWARD  # the run completes once the Rack's offers are resolved
		return
	run.phase = RunState.Phase.REWARD if not run.pending_rewards.is_empty() else RunState.Phase.MAP
	_maybe_raid_interlude()


## A met challenge pays its typed reward (GDD 2.11): a DOSE (banked with the assets), a defense card (an unbanked
## asset), or "other": MEND (+config star_mend_run_hp run HP, at most star_mend_per_fight a fight), then a card offer.
func _waves_star_reward(challenge: StringName, reward: StringName, rng: RandomNumberGenerator) -> void:
	match reward:
		&"dose":
			run.v2["doses"] = int(run.v2.get("doses", 0)) + 1
			last_events.append({"type": "star_dose", "challenge": challenge, "text": "Star (%s): a DOSE (banked with the assets)." % challenge})
		&"defense_card":
			if _pools["assets"].is_empty():
				return
			var asset: StringName = _pools["assets"][rng.randi_range(0, _pools["assets"].size() - 1)]
			run.unbanked_assets.append(asset)
			last_events.append({"type": "star_defense_card", "challenge": challenge, "asset": asset, "text": "Star (%s): defense card %s (unbanked)." % [challenge, asset]})
		_:
			if int(run.v2.get("mend_used", 0)) < config.star_mend_per_fight:
				run.v2["mend_used"] = int(run.v2.get("mend_used", 0)) + 1
				var heal := mini(config.star_mend_run_hp, run.operative.max_hp - run.operative.hp)
				run.operative.hp += heal
				last_events.append({"type": "star_mend", "challenge": challenge, "heal": heal, "text": "Star (%s): MEND +%d run HP (%d)." % [challenge, heal, run.operative.hp]})
			else:
				_offer(&"card", NetrunWaves.card_pool(_wclass()), config.card_reward_choices, rng)


## The Elite / layer-4 Rack choice (GDD 4.2): one typed defense card (D GUARD, N JAM, E SHIFT) for the campaign. The
## Firmware-chip side waits for the Waves chips (parked with the enemy design pass), so only the cards are offered.
func _offer_defense_card() -> void:
	var options := []
	for a in config.defense_card_choice_assets:
		if lookup.has(StringName(a)):
			options.append(a)
	if options.is_empty():
		return
	run.pending_rewards.append({"kind": "defense_card", "options": options})
	last_events.append({"type": "reward_offer", "kind": &"defense_card", "options": options,
		"text": "Choose a defense card for the campaign: %s (or skip)." % ", ".join(options)})


func _waves_load() -> void:
	var f: Dictionary = run.v2.get("fight", {})
	if not is_waves() or not f.has("session"):
		return
	waves_rules = _waves_rules_now()
	_waves_stream = NetrunWaves.fight_stream(int(String(f["seed"])))
	_waves_stream.state = int(String(f["stream_state"]))
	waves = WavesSession.from_dict(f["session"], waves_rules, _waves_stream)


## The Mainframe on Waves (GDD 4.2, 11.2): Waves cards, tower slices (BULWARK, THORN, RAILGUN and the class's own) and
## card removal; no Firmware or Daemons yet (no Waves chips ship) and never a DOSE.
func _open_waves_shop(rng: RandomNumberGenerator) -> void:
	var stock := {"cards": [], "card_prices": [], "firmware": [], "firmware_prices": [], "daemons": [], "daemon_prices": [], "slices": []}
	var card_count := maxi(1, config.shop_card_stock + int(run.combat_overrides.get("shop_stock_delta", 0)))
	_stock(stock, "cards", "card_prices", NetrunWaves.card_pool(_wclass()), card_count, config.card_price_range, rng)
	var remaining: Array = NetrunWaves.slice_pool(_wclass(), load(WavesRules.CONFIG_PATH) as WavesConfigData)
	for i in mini(config.shop_slice_choices, remaining.size()):
		var idx := rng.randi_range(0, remaining.size() - 1)
		stock["slices"].append(String(remaining[idx]))
		remaining.remove_at(idx)
	run.shop = stock
	run.phase = RunState.Phase.SHOP
	last_events.append({"type": "shop", "text": "Mainframe: %d cards, %d tower slices for sale." % [stock["cards"].size(), stock["slices"].size()]})


func _overwrite_waves_slice(slot: int, stock_index: int, slices: Array) -> Array[Dictionary]:
	if slot < 0 or slot >= run.operative.waves_tower.size() or stock_index < 0 or stock_index >= slices.size():
		return _refuse("No such slot or slice.")
	var price := slice_overwrite_price(slot)
	if run.cycles < price:
		return _refuse("Not enough Cycles (%d needed)." % price)
	var new_id := StringName(String(slices[stock_index]))
	run.operative.waves_tower[slot] = new_id
	run.cycles -= price
	slices.remove_at(stock_index)
	last_events.append({"type": "slice_overwritten", "slot": slot, "slice": new_id, "price": price, "text": "Slice %d is now %s (%d Cycles)." % [slot, new_id, price]})
	_sync()
	return last_events


## Banked star DOSEs join the defense deck (GDD 7.4) when the run banks.
func _bank_doses() -> void:
	var n := int(run.v2.get("banked_doses", 0))
	run.v2["banked_doses"] = 0
	if n <= 0 or not SolaceTideCampaign.active(campaign):
		return
	for i in n:
		SolaceTideRules.add_dose(campaign.corp_theme.solace.tide)
	last_events.append({"type": "doses_banked", "amount": n, "text": "%d DOSE(s) join the defense deck." % n})


## Whether the operative may jack out now (GDD 4.2): on the map after a jack-out layer's node (config jack_out_layers;
## one point, after layer 6), with run HP below config jack_out_hp_threshold.
func can_jack_out() -> bool:
	if not is_waves() or run.is_over() or run.phase != RunState.Phase.MAP or run.current_node_id == &"":
		return false
	return config.jack_out_layers.has(int(run.current_node()["layer"])) and run.operative.hp < config.jack_out_hp_threshold


## Jack out (GDD 4.2): the run ends here. The operative keeps the build and everything banked (Schematics and assets
## banked at a Rack, the campaign's defense cards); the Site is not cleared, Rank does not rise, no death Heat. The
## unbanked loot (Cycles, unbanked assets, unbanked star DOSEs) stays behind. The Tide counts the netrun.
func jack_out() -> Array[Dictionary]:
	last_events = []
	if not can_jack_out():
		return _refuse("No jack-out point here.")
	run.outcome = RunState.Outcome.JACKED_OUT
	run.phase = RunState.Phase.ENDED
	campaign.schematics += run.banked_schematics
	var op := run.operative.duplicate_state()
	op.hp = op.max_hp
	for card in run.temp_cards:
		op.deck.erase(card)
	_replace_in_roster(op)
	_bank_assets_to_armory()
	run.unbanked_assets.clear()
	_return_doses()
	last_events.append({"type": "jacked_out", "schematics": run.banked_schematics,
		"text": "%s jacks out: build and %d banked Schematics kept; the Site is not cleared." % [op.name, run.banked_schematics]})
	if corporation != null:
		last_events.append_array(CampaignRules.on_run_closed(campaign, corporation, config, lookup, false))
	_sync()
	return last_events


## What jack_out does, worked out on a copy of the run and the campaign (preview == result); {} when it is not offered.
## Keys: hp, schematics_kept, cycles_lost, assets_lost, heat (the change).
func jack_out_preview() -> Dictionary:
	if not can_jack_out():
		return {}
	var c := campaign.duplicate_state()
	var copy := NetrunSession.from_dict(resolver, c, to_dict(), corporation)
	copy.jack_out()
	return {"hp": run.operative.hp, "schematics_kept": c.schematics - campaign.schematics, "cycles_lost": run.cycles,
		"assets_lost": run.unbanked_assets.size(), "heat": c.heat - campaign.heat}


# --- Heat and Daemon hooks -----------------------------------------------------------------

func _add_heat(delta: int, reason: String) -> void:
	if delta == 0:
		return
	var before := campaign.heat
	var events := HeatRules.add_heat(campaign, delta, config, reason)
	CampaignRules.name_pending_raids(campaign, lookup, events)
	run.heat_gained += campaign.heat - before
	last_events.append_array(events)


## Campaign-level effects reported by combat (Burner, Clean Signal).
func _apply_campaign_effects(events: Array[Dictionary]) -> void:
	for e in events:
		if e.get("type", "") == "campaign_effect":
			match int(e.get("effect", -1)):
				RC.EffectType.MODIFY_HEAT:
					_add_heat(int(e["amount"]), String(e.get("source_id", "combat")))
				RC.EffectType.GAIN_CYCLES:
					run.cycles = maxi(0, run.cycles + int(e["amount"]))
				RC.EffectType.GAIN_SCHEMATICS:
					run.banked_schematics += int(e["amount"])


## Applies data-driven Daemon hook results (from _run_daemon_hooks): Heat, Cycles,
## banked Schematics and healing the operative.
func _apply_hook_effects(hooks: Array[Dictionary]) -> void:
	for e in hooks:
		if e.get("type", "") != "campaign_effect":
			continue
		var amount := int(e.get("amount", 0))
		match int(e.get("effect", -1)):
			RC.EffectType.MODIFY_HEAT:
				_add_heat(amount, String(e.get("source_id", "daemon")))
			RC.EffectType.GAIN_CYCLES:
				run.cycles = maxi(0, run.cycles + amount)
			RC.EffectType.GAIN_SCHEMATICS:
				run.banked_schematics += amount
			RC.EffectType.HEAL:
				run.operative.hp = mini(run.operative.max_hp, run.operative.hp + amount)


## Runs the operative's Daemons for a run-level trigger: data-driven effects with that
## trigger and custom handlers. Returns the events (heat overrides included).
func _run_daemon_hooks(trigger: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in run.operative.daemon_ids:
		var d := lookup.get_content(id) as DaemonData
		if d == null:
			continue
		for te in d.triggered_effects:
			if te != null and te.trigger == trigger:
				for e in te.effects:
					if e != null:
						out.append({"type": "campaign_effect", "effect": e.type, "amount": e.amount, "source_id": d.id,
							"text": "%s: %s %+d." % [d.id, RC.EffectType.keys()[e.type], e.amount]})
		if d.custom_handler != null:
			out.append_array(d.custom_handler.new().handle({"trigger": trigger, "source_id": d.id, "daemon": d, "run": run}, run, streams.get_stream(&"events")))
	for e in out:
		last_events.append(e)
	return out


# --- Pools ---------------------------------------------------------------------------------

func _build_pools() -> void:
	var enemies: Array = []
	var elites: Array = []
	var mini_bosses: Array = []
	var easy_enemies: Array = []
	var hard_enemies: Array = []
	for id in lookup.ids_of_class(&"EnemyData"):
		var e := lookup.get_content(id) as EnemyData
		if e.corporation_id != campaign.corporation_id or e.is_boss or e.wheel == null or e.wheel.slice_count != RC.SLICES:
			continue
		if e.is_mini_boss:
			mini_bosses.append(id)
		elif e.is_elite:
			elites.append(id)
		else:
			enemies.append(id)
			if e.normal_pool == RC.NormalPool.EASY:
				easy_enemies.append(id)
			else:
				hard_enemies.append(id)
	# REBEL_CELL (built at runtime): its elites are this campaign's Mirrors only. Mirrors
	# from earlier builds in the session stay in the lookup and must not leak in.
	if corporation != null and corporation.generated_from_profile:
		elites.clear()
		for e in corporation.elites:
			if e != null:
				elites.append(e.id)
		elites.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var shared_cards: Array = []
	var class_cards := {}
	for id in lookup.ids_of_class(&"CardData"):
		var c := lookup.get_content(id) as CardData
		if not c.offered:
			continue
		if c.class_id == &"":
			shared_cards.append(id)
		else:
			class_cards.get_or_add(c.class_id, []).append(id)
	var events: Array = []
	for id in lookup.ids_of_class(&"TerminalEventData"):
		var ev := lookup.get_content(id) as TerminalEventData
		if ev.venue == TerminalEventData.Venue.TERMINAL and (ev.corporation_id == &"" or ev.corporation_id == campaign.corporation_id):
			events.append(id)
	# Built-in node defenses (Firewall turret) are not loot.
	var built_in := {}
	for id in lookup.ids_of_class(&"NetworkNodeData"):
		var node := lookup.get_content(id) as NetworkNodeData
		if node != null and node.built_in_asset != null:
			built_in[node.built_in_asset.id] = true
	var assets: Array = []
	for id in lookup.ids_of_class(&"DefenseAssetData"):
		if not built_in.has(id):
			assets.append(id)
	var common_firmware: Array = []
	for id in lookup.ids_of_class(&"FirmwareData"):
		if (lookup.get_content(id) as FirmwareData).rarity == RC.Rarity.COMMON:
			common_firmware.append(id)
	var common_daemons: Array = []
	for id in lookup.ids_of_class(&"DaemonData"):
		if (lookup.get_content(id) as DaemonData).rarity == RC.Rarity.COMMON:
			common_daemons.append(id)
	_pools = {
		"common_daemons": common_daemons,
		"enemies": enemies, "easy_enemies": easy_enemies, "hard_enemies": hard_enemies, "elites": elites, "mini_bosses": mini_bosses, "shared_cards": shared_cards, "class_cards": class_cards,
		"firmware": lookup.ids_of_class(&"FirmwareData"), "common_firmware": common_firmware,
		"daemons": lookup.ids_of_class(&"DaemonData"), "assets": assets, "events": events,
	}


func _card_pool() -> Array:
	if run != null and is_waves():
		return NetrunWaves.card_pool(_wclass())  # S5: every card offer of a Waves run is a Waves card
	var out: Array = _pools["shared_cards"].duplicate()
	var cls := lookup.get_content(run.operative.class_id) as ClassData
	out.append_array(_pools["class_cards"].get(cls.pool_class_id() if cls != null else run.operative.class_id, []))
	return out


func pools() -> Dictionary:
	return _pools


func _refuse(reason: String) -> Array[Dictionary]:
	last_events.append({"type": "refused", "text": reason})
	return last_events


static func _strings(names: Array[StringName]) -> Array:
	var out := []
	for n in names:
		out.append(String(n))
	return out
