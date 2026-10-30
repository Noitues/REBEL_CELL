class_name CampaignState
extends RefCounted
## Campaign-level state a netrun touches (GDD 3, 4.3, 11): Heat, Schematics, the
## roster and the Armory. M3 adds the City Grid, territory, thresholds and raids.

## ABANDONED = the player ended it from the pause menu (designer ruling 2026-10-05, GDD 4.5);
## the profile counts it as a lost campaign.
enum Outcome { NONE, WON, LOST, ABANDONED }

var corporation_id: StringName = &"solace"
var campaign_seed: int = 0
## Plan 2 NA-12: the campaign's city (CityPlan.for_seed), set once at campaign start from the
## campaign seed (CampaignRules.city_seed_for) and saved as a u64 decimal string; 0 = the fixed
## city. Its own field so a "reroll city" can set another without a save-format change.
var city_seed: int = 0
var heat: int = 0
var schematics: int = 0
var roster: Array[OperativeState] = []
## Banked defense asset ids (Armory, GDD 7.3).
var armory: Array[StringName] = []
## Exploit types (RC.ExploitType) extracted so far.
var exploits: Array[int] = []
var runs_started: int = 0
var runs_completed: int = 0
var deaths: int = 0
var next_operative_number: int = 1
## Heat thresholds already crossed (their one-time events fired), by heat value.
var thresholds_fired: Array[int] = []
## ICE difficulty level for this campaign (0 = none; ladder arrives with the profile).
var ice_level: int = 0
## City Grid runtime state (null until CampaignRules.new_campaign builds it).
var grid: GridState = null
## Story path chosen at campaign start and how many beats have been revealed.
var story_path_id: StringName = &""
var story_beats_revealed: int = 0
## Raids waiting to be fought at HQ: {"raid_id", "source", "heat"|"site_id"}.
var pending_raids: Array[Dictionary] = []
## Netrun complications from MINOR thresholds, consumed by the next run:
## {"type": RC.RuleModifierType, "value": float}.
var pending_complications: Array[Dictionary] = []
var heat_purchases: int = 0
## Netrun boosts bought at HQ, consumed by the next run launched (NetrunBoostData ids).
var pending_boosts: Array[StringName] = []
## Heat-objective Sites switched off by HEAT_OBJECTIVE_SITES (ICE 2) at campaign start.
var disabled_objectives: Array[StringName] = []
## Home-server variant this campaign runs on (HomeServerVariantData id).
var home_variant_id: StringName = &"home_standard"
## REBEL_CELL (GDD 8.5): the profile-usage snapshot the corporation was built from, so a
## resumed campaign rebuilds the same enemy (RebelCellBuilder.snapshot). Empty otherwise.
var generated: Dictionary = {}
## Assist mode (GAP_ANALYSIS P2 13): {"free_nudges": int, "hp_multiplier": float}; empty =
## a normal campaign. Set at campaign start, never changed later.
var assist: Dictionary = {}
## The class the campaign started with (share codes stay valid after that operative dies).
var start_class_id: StringName = &"breaker"
var raids_won: int = 0
var raids_lost: int = 0
## Result of the last raid (RaidResult.to_dict()) for the summary screen.
var last_raid: Dictionary = {}
var outcome: int = Outcome.NONE
## Plan 2 EV-01: the pending raid modifier a Terminal event left (EventRules.raid_entry), spent by the next raid.
var next_raid_mods: Dictionary = {}
## Plan 2 EV-02 hosts: the venue (TerminalEventData.Venue) whose event the hub owes the player, -1 = none.
## Set by a won raid fought at HQ (RAID_WIN) or a completed netrun (HQ_VIEW, every hq_event_every_runs-th);
## cleared when the hub's event session opens (NetrunSession.start_venue_event).
var venue_event_due: int = -1
## EV-02 hosts: next_combat_overrides entries (EventRules.mods_entry) an HQ event left, given to the next run.
var carried_combat_mods: Array[Dictionary] = []
## Plan 2 WH-02: the corporation themes' campaign and raid fields (CampaignThemeState). Saved
## as "corp_theme" only when a field is not default, so older saves load it as defaults and a
## campaign without theme data hashes as before.
var corp_theme: CampaignThemeState = CampaignThemeState.new()
## v2 port S7: the campaign's fight model (NetrunWaves.MODEL_*): &"waves" for a v2 campaign (the title's New campaign),
## &"" on old saves and v1 campaigns (RunManager then reads config netrun_combat_model). Saved only when set.
var combat_model: StringName = &""


## v2 port S7: true for a v2 campaign (fights on Shifting Waves; the v2 HQ rules: on post, wounds, rank picks, DOSE carry).
func is_v2() -> bool:
	return combat_model == NetrunWaves.MODEL_WAVES


func is_over() -> bool:
	return outcome != Outcome.NONE


func has_exploit(exploit_type: int) -> bool:
	return exploits.has(exploit_type)


func get_operative(id: StringName) -> OperativeState:
	for o in roster:
		if o.id == id:
			return o
	return null


func living_operatives() -> Array[OperativeState]:
	var out: Array[OperativeState] = []
	for o in roster:
		if o.alive:
			out.append(o)
	return out


## Adds `delta` Heat within [0, heat_max]. Returns the change actually applied.
func add_heat(delta: int, config: CampaignConfigData) -> int:
	var before := heat
	heat = clampi(heat + delta, 0, config.heat_max)
	return heat - before


## MAJOR thresholds at or below the current Heat (CORRUPTED scales with this).
func heat_majors_crossed(config: CampaignConfigData) -> int:
	var n := 0
	for t in config.heat_thresholds:
		if t != null and t.kind == RC.ThresholdKind.MAJOR and heat >= t.heat:
			n += 1
	return n


## Sum of a RuleModifierType over every ongoing Heat-threshold modifier active now
## (thresholds at or below the current Heat) and every ICE level up to `ice_level`.
func rule_modifier(config: CampaignConfigData, type: int) -> float:
	var total := 0.0
	for t in config.heat_thresholds:
		if t == null or heat < t.heat:
			continue
		for m in t.ongoing_modifiers:
			if m != null and m.type == type:
				total += m.value
	for level in config.ice_ladder:
		if level == null or level.level > ice_level:
			continue
		for m in level.modifiers:
			if m != null and m.type == type:
				total += m.value
	return total


## Elite Router frequency bonus in percent (Heat 25+, ICE 3+).
func elite_frequency_pct(config: CampaignConfigData) -> float:
	return rule_modifier(config, RC.RuleModifierType.ELITE_FREQUENCY_PCT)


## Recruits a fresh operative of `class_data` (GDD 5.4).
func recruit(class_data: ClassData, p_name: String = "") -> OperativeState:
	var id := StringName("op_%d" % next_operative_number)
	next_operative_number += 1
	var o := OperativeState.from_class(class_data, id, p_name if p_name != "" else "%s %d" % [class_data.display_name, next_operative_number - 1])
	_apply_assist_hp(o)
	roster.append(o)
	return o


func is_assisted() -> bool:
	return not assist.is_empty()


## Turns assist mode on for this campaign and applies it to the current roster.
func enable_assist(free_nudges: int, hp_multiplier: float) -> void:
	assist = {"free_nudges": free_nudges, "hp_multiplier": hp_multiplier}
	for o in roster:
		_apply_assist_hp(o)


func _apply_assist_hp(o: OperativeState) -> void:
	if assist.has("hp_multiplier"):
		o.max_hp = roundi(o.max_hp * float(assist["hp_multiplier"]))
		o.hp = o.max_hp


func duplicate_state() -> CampaignState:
	return from_dict(to_dict())


## JSON-normalised (numbers as floats) so a saved-and-reloaded campaign hashes identically.
func to_dict() -> Dictionary:
	return JSON.parse_string(JSON.stringify(_raw_dict()))


func _raw_dict() -> Dictionary:
	var ops := []
	for o in roster:
		ops.append(o.to_dict())
	var armory_out := []
	for a in armory:
		armory_out.append(String(a))
	var out := {
		"corporation_id": String(corporation_id), "campaign_seed": str(campaign_seed),
		"city_seed": ArtSeed.u64_str(city_seed),
		"heat": heat, "schematics": schematics, "roster": ops, "armory": armory_out,
		"exploits": exploits.duplicate(), "runs_started": runs_started, "runs_completed": runs_completed,
		"deaths": deaths, "next_operative_number": next_operative_number,
		"thresholds_fired": thresholds_fired.duplicate(),
		"ice_level": ice_level,
		"grid": grid.to_dict() if grid != null else {},
		"story_path_id": String(story_path_id), "story_beats_revealed": story_beats_revealed,
		"pending_raids": pending_raids.duplicate(true), "pending_complications": pending_complications.duplicate(true),
		"heat_purchases": heat_purchases, "pending_boosts": _names(pending_boosts),
		"disabled_objectives": _names(disabled_objectives), "home_variant_id": String(home_variant_id), "generated": generated.duplicate(true), "assist": assist.duplicate(), "start_class_id": String(start_class_id),
		"raids_won": raids_won, "raids_lost": raids_lost,
		"last_raid": last_raid.duplicate(true), "outcome": outcome,
	}
	var theme := corp_theme.to_dict()
	if not theme.is_empty():  # absent at defaults: campaigns without theme data hash as before WH-02
		out["corp_theme"] = theme
	if not next_raid_mods.is_empty():  # EV-01: additive, absent at default
		out["next_raid_mods"] = next_raid_mods.duplicate()
	if venue_event_due >= 0:  # EV-02 hosts: additive, absent at default
		out["venue_event_due"] = venue_event_due
	if not carried_combat_mods.is_empty():
		out["carried_combat_mods"] = carried_combat_mods.duplicate(true)
	if combat_model != &"":  # v2 port S7: additive, absent on v1 campaigns
		out["combat_model"] = String(combat_model)
	return out


static func from_dict(d: Dictionary) -> CampaignState:
	var c := CampaignState.new()
	c.corporation_id = StringName(String(d.get("corporation_id", "solace")))
	c.campaign_seed = int(String(d.get("campaign_seed", "0")))
	c.city_seed = ArtSeed.u64_from_str(String(d.get("city_seed", "0")))
	c.heat = int(d.get("heat", 0))
	c.schematics = int(d.get("schematics", 0))
	for od in d.get("roster", []):
		c.roster.append(OperativeState.from_dict(od))
	for a in d.get("armory", []):
		c.armory.append(StringName(String(a)))
	for e in d.get("exploits", []):
		c.exploits.append(int(e))
	c.runs_started = int(d.get("runs_started", 0))
	c.runs_completed = int(d.get("runs_completed", 0))
	c.deaths = int(d.get("deaths", 0))
	c.next_operative_number = int(d.get("next_operative_number", 1))
	for t in d.get("thresholds_fired", []):
		c.thresholds_fired.append(int(t))
	c.ice_level = int(d.get("ice_level", 0))
	var gd: Dictionary = d.get("grid", {})
	c.grid = GridState.from_dict(gd) if not gd.is_empty() else null
	c.story_path_id = StringName(String(d.get("story_path_id", "")))
	c.story_beats_revealed = int(d.get("story_beats_revealed", 0))
	for r in d.get("pending_raids", []):
		c.pending_raids.append(_norm(r))
	for m in d.get("pending_complications", []):
		c.pending_complications.append({"type": int(m.get("type", 0)), "value": float(m.get("value", 0.0))})
	c.heat_purchases = int(d.get("heat_purchases", 0))
	for b in d.get("pending_boosts", []):
		c.pending_boosts.append(StringName(String(b)))
	for o in d.get("disabled_objectives", []):
		c.disabled_objectives.append(StringName(String(o)))
	c.home_variant_id = StringName(String(d.get("home_variant_id", "home_standard")))
	c.generated = (d.get("generated", {}) as Dictionary).duplicate(true)
	c.assist = (d.get("assist", {}) as Dictionary).duplicate()
	c.start_class_id = StringName(String(d.get("start_class_id", "breaker")))
	c.raids_won = int(d.get("raids_won", 0))
	c.raids_lost = int(d.get("raids_lost", 0))
	c.last_raid = d.get("last_raid", {}).duplicate(true)
	c.outcome = int(d.get("outcome", Outcome.NONE))
	var theme: Variant = d.get("corp_theme", {})
	if theme is Dictionary:
		c.corp_theme.load_dict(theme)
	c.venue_event_due = int(d.get("venue_event_due", -1))
	for m in d.get("carried_combat_mods", []):
		c.carried_combat_mods.append(m.duplicate(true))
	c.combat_model = StringName(String(d.get("combat_model", "")))
	var raid_mods: Variant = d.get("next_raid_mods", {})
	if raid_mods is Dictionary:
		c.next_raid_mods = {}
		for k in raid_mods:
			c.next_raid_mods[String(k)] = raid_mods[k] if raid_mods[k] is bool else int(raid_mods[k])
	return c


static func _names(names: Array[StringName]) -> Array:
	var out := []
	for n in names:
		out.append(String(n))
	return out


## Normalises a pending-raid entry read from JSON (ints back from floats, strings kept).
static func _norm(r: Dictionary) -> Dictionary:
	var out := {}
	for k in r:
		var v: Variant = r[k]
		out[String(k)] = int(v) if v is float else v
	return out


func state_hash() -> int:
	return hash(JSON.stringify(to_dict()))
