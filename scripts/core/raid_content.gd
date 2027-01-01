class_name RaidContent
extends RefCounted
## The raid content of Campaign B, read once from `content/b/` and `content/config/b_raid_config.tres` (read-only),
## keyed by the prototype id the raid state stores (weapon key, unit letter, device kind, trait, talent, mod).
## Rule code asks this class for rows, op lists and rule membership; it never names a content id.

const ROOT := "res://content/b"
const CFG := "res://content/config/b_raid_config.tres"
## Device rules that act on a ground step: their devices stand ON the road (the page's ROADDEV set).
const ROAD_RULES: Array[String] = ["r_dev_wall", "r_dev_mine", "r_dev_tar", "r_dev_shock", "r_dev_gate"]

static var _shared: RaidContent = null

var cfg: BRaidConfigData = null
var rules: BRaidRulesData = null
var weapons: Dictionary = {}
var units: Dictionary = {}
var devices: Dictionary = {}
var mods: Dictionary = {}
var traits: Dictionary = {}
var talents: Dictionary = {}
var chains: Dictionary = {}
var roles: Dictionary = {}
var link_effects: Dictionary = {}
## SY15 (v58d): the corp unit mix sets of a site raid, Heat tier (25 / 50 / 75 / 100) -> Array of unit-id Arrays in set order;
## the counter chart by unit (data only, no rule reads it).
var mix_sets: Dictionary = {}
## SY23 (C5, raid_mix.json sets_c5): the same, only where a C5 set exists: Heat tier -> {set_index: unit-id Array} (behaviorRule 1 reads it).
var mix_sets_c5: Dictionary = {}
## SY23 (C5): the unit's template row (enemies.json) by unit letter: the body the damage type table reads.
var enemies: Dictionary = {}
var counters: Dictionary = {}
## Raid strength tiers (page FIGHTS: easy / medium / hard) and corp doctrines, by proto id.
var levels: Dictionary = {}
var doctrines: Dictionary = {}
## Trait synergies in the page's SYN order (Array of BTraitSynergyData).
var synergies: Array = []
## Chain proto id by its rule (`r_ch_*`), and the rule set of each device kind.
var chain_by_rule: Dictionary = {}
var device_rules: Dictionary = {}
var _lever_field: Dictionary = {}


## The shared, loaded content.
static func shared() -> RaidContent:
	if _shared == null:
		_shared = RaidContent.new()
		_shared.load_all()
	return _shared


## Loads every raid kind.
func load_all() -> void:
	cfg = load(CFG)
	rules = load(ROOT.path_join("raid_rules/b_raid_rules.tres"))
	var ids: Dictionary = cfg.get_script().get_script_constant_map().get("PROTO_IDS", {})
	for f in ids:
		_lever_field[String(ids[f])] = String(f)
	weapons = _load_kind("weapon")
	units = _load_kind("unit")
	devices = _load_kind("device")
	mods = _load_kind("mod")
	traits = _load_kind("trait")
	talents = _load_kind("talent")
	# PTT2a: the game-owned wheel talents (new signatures, enhancers, the chain seam) join by proto id; the generated ones win a clash
	var own: Dictionary = TalentWheel.own_talents()
	for pk in own:
		if not talents.has(pk):
			talents[pk] = own[pk]
	chains = _load_kind("chain")
	roles = _load_kind("role")
	var links: Dictionary = _load_kind("device_link")
	for k in links:
		var l: BDeviceLinkData = links[k]
		link_effects[l.proto_id] = l
	levels = _load_kind("raid_level")
	doctrines = _load_kind("doctrine")
	var sets: Array = _load_kind("raid_mix_set").values()
	sets.sort_custom(func(a: BRaidMixSetData, b: BRaidMixSetData) -> bool:
		return a.heat_tier < b.heat_tier or (a.heat_tier == b.heat_tier and a.set_index < b.set_index))
	for st in sets:
		if not st.replaces.is_empty():
			var c5: Dictionary = mix_sets_c5.get(st.heat_tier, {})
			c5[st.set_index] = Array(st.units)
			mix_sets_c5[st.heat_tier] = c5
			continue
		var tier_sets: Array = mix_sets.get(st.heat_tier, [])
		tier_sets.append(Array(st.units))
		mix_sets[st.heat_tier] = tier_sets
	enemies = _load_kind("enemy")
	counters = _load_kind("raid_counter")
	var syn: Dictionary = _load_kind("trait_synergy")
	for k in rules.synergy_order:
		synergies.append(syn[k])
	for k in chains:
		for op in _ops_of(chains[k], "base"):
			if String(op.get("op", "")) == "rule_mod":
				chain_by_rule[String(op["rule"])] = k
	for k in devices:
		var rs: Dictionary = {}
		for op in _ops_of(devices[k], "base"):
			if String(op.get("op", "")) == "rule_mod":
				rs[String(op["rule"])] = op
		device_rules[k] = rs


## The raid rules row (engine tables, role tab, orders).
func raid_rules() -> BRaidRulesData:
	return rules


## The value of lever `id` in `lv` (a lever named by content data, e.g. a unit's hp lever or an op amount).
func lever(lv: BRaidConfigData, id: String) -> int:
	var f: String = String(_lever_field.get(id, ""))
	if f == "":
		push_error("RaidContent: unknown raid lever '%s'" % id)
		return 0
	return int(lv.get(f))


## True when device kind `k` carries rule `rule`.
func device_has(k: String, rule: String) -> bool:
	return (device_rules.get(k, {}) as Dictionary).has(rule)


## True when a device of kind `k` goes on a road cell.
func device_on_road(k: String) -> bool:
	for r in ROAD_RULES:
		if device_has(k, r):
			return true
	return false


## The ops of `res` under `section` ("base", "star3", "star4").
static func ops_of(res: Resource, section: String) -> Array:
	return _ops_of(res, section)


static func _ops_of(res: Resource, section: String) -> Array:
	if res == null:
		return []
	var o: Variant = res.get("ops")
	if not o is Dictionary:
		return []
	return (o as Dictionary).get(section, [])


func _load_kind(kind: String) -> Dictionary:
	var out: Dictionary = {}
	var dir: String = ROOT.path_join(kind)
	var names: Array = Array(DirAccess.get_files_at(dir))
	IdSort.sort_ids(names)
	for f in names:
		var fn: String = String(f).trim_suffix(".remap")
		if not fn.ends_with(".tres"):
			continue
		var res: BContentData = load(dir.path_join(fn))
		out[res.proto_id] = res
	return out
