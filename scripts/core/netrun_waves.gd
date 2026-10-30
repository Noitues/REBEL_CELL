class_name NetrunWaves
extends RefCounted
## v2 port S5: the netrun side of Shifting Waves fights (GDD 2.10, 4.2, 6.3, 11). Pure helpers NetrunSession calls at
## its fight seam: the combat tier, the operative's Waves build and the rules made from it, the map marks (the Adjuster
## flag per Router by the Heat band share, the final Rack's fixed fight seed and its danger label), the fight node kind,
## and the Waves-shaped reward / shop pools. RefCounted, no Node use (rule 1); RNG only from passed-in streams.

const MODEL_WHEEL := &"wheel"
const MODEL_WAVES := &"waves"
## Waves node kinds (WavesConfigData.NODE_IDS).
const KIND_ROUTER := &"router"
const KIND_ELITE := &"elite"
const KIND_RACK := &"rack"
const KIND_RACK_L4 := &"rack_l4"
## The danger label of the final Rack, by index (GDD 4.2: low, mid or high). Text keys in strings.csv.
const DANGER_KEYS: Array[String] = ["DANGER_LOW", "DANGER_MID", "DANGER_HIGH"]


## The Waves combat tier of a netrun tier (1..4 -> t1..t4, clamped).
static func tier_id(tier: int) -> StringName:
	return WavesTierData.TIER_IDS[clampi(tier - 1, 0, 3)]


## The v2 class the netrun plays (config `waves_class_path`).
static func load_class(cfg: CampaignConfigData) -> WavesClassData:
	return load(cfg.waves_class_path) as WavesClassData


## Gives `op` its Waves build from `cls` when it has none yet (the deck and the tower, by kind).
static func init_operative(op: OperativeState, cls: WavesClassData) -> void:
	if op.waves_deck.is_empty():
		for c in cls.starting_deck:
			op.waves_deck.append(c.kind)
	if op.waves_tower.is_empty():
		for s in cls.tower:
			op.waves_tower.append(s.kind)


## The rules a fight of `op` runs on at netrun `tier`: a runtime class (never the loaded one, rule 3) holding the
## operative's deck and tower, over `wcfg`. Kinds the base rules do not know are skipped.
static func rules_for(op: OperativeState, cls: WavesClassData, wcfg: WavesConfigData, tier: int) -> WavesRules:
	var base := WavesRules.make(wcfg, cls, tier_id(tier))
	var built := WavesClassData.new()
	built.id = cls.id
	built.ram_per_turn = cls.ram_per_turn
	built.run_hp = cls.run_hp
	for k in op.waves_deck:
		var c := base.card(k)
		if c != null:
			built.starting_deck.append(c)
	for k in op.waves_tower:
		var s := base.slice(k)
		if s != null:
			built.tower.append(s)
	return WavesRules.make(wcfg, built, tier_id(tier))


## Marks a fresh map into `v2` from the `map` stream (after the map's own draws): every plain Router rolls the
## Adjuster flag, `share` in `cycle` (config adjuster_router_share_by_band at `band`, adjuster_router_cycle; one draw
## per Router in map order, so the draw count never depends on the band), then the final Rack's fight seed.
static func mark_map(v2: Dictionary, graph: MapGraph, cfg: CampaignConfigData, band: int, rng: RandomNumberGenerator, netrun_no: int = 0) -> void:
	var shares := cfg.adjuster_router_share_by_band
	var share: int = shares[clampi(band, 0, shares.size() - 1)] if not shares.is_empty() else 0
	var ids: Array = []
	for node in graph.all_nodes():
		if int(node["type"]) == RC.InfilNodeType.ROUTER and not bool(node["elite"]):
			var flagged := rng.randi_range(0, cfg.adjuster_router_cycle - 1) < share
			if flagged and not gentle_first_fight(cfg, netrun_no, int(node["layer"])):
				ids.append(String(node["id"]))
	v2["adjuster_nodes"] = ids
	v2["final_seed"] = str(rng.randi())


## V1f (GDD 2.5): whether a Router in `layer` of the campaign's `netrun_no`-th netrun (1-based; 0 = unknown, never gentle)
## is spared the Adjuster: the first config.adjuster_free_netruns netruns, layers 1..config.adjuster_free_first_layers.
static func gentle_first_fight(cfg: CampaignConfigData, netrun_no: int, layer: int) -> bool:
	return netrun_no >= 1 and netrun_no <= cfg.adjuster_free_netruns and layer <= cfg.adjuster_free_first_layers


## The Waves node kind of a fight at `node` (GDD 2.10): the final Rack, the layer-4 Rack (the Elite lineup), an Elite
## or a Router.
static func fight_kind(node: Dictionary, final_rack: bool) -> StringName:
	if final_rack:
		return KIND_RACK
	if int(node.get("type", -1)) == RC.InfilNodeType.SERVER_RACK:
		return KIND_RACK_L4
	if bool(node.get("elite", false)):
		return KIND_ELITE
	return KIND_ROUTER


## Whether the Adjuster runs a fight of `kind` at `node_id` (GDD 2.5): every Elite and Rack, and the flagged Routers.
static func has_adjuster(kind: StringName, node_id: StringName, v2: Dictionary) -> bool:
	return kind != KIND_ROUTER or (v2.get("adjuster_nodes", []) as Array).has(String(node_id))


## A fight stream seeded with `seed_value` (each fight owns one; its state is saved with the fight).
static func fight_stream(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## The final Rack's lineup, fixed from launch (GDD 4.2): the same draw its fight makes first from its seed.
static func final_lineup(rules: WavesRules, v2: Dictionary) -> Array:
	return WavesLineup.generate(KIND_RACK, rules, fight_stream(int(String(v2.get("final_seed", "0")))))["lineup"]


## The danger score of a lineup: the run HP its units could land, sum of hit x width.
static func danger_score(lineup: Array, rules: WavesRules) -> int:
	var total := 0
	for wave in lineup:
		for e in wave:
			var u := rules.unit(StringName(e["kind"]))
			if u != null:
				total += u.hit * int(e["width"])
	return total


## The danger label index (DANGER_KEYS) of `score`: low up to config cut 0, mid up to cut 1, high above.
static func danger_index(score: int, cfg: CampaignConfigData) -> int:
	var i := 0
	for cut in cfg.final_rack_danger_cuts:
		if score > cut:
			i += 1
	return mini(i, DANGER_KEYS.size() - 1)


## The cards a Waves reward or shop offers: each distinct card kind of the class deck, by kind.
static func card_pool(cls: WavesClassData) -> Array:
	var out: Array = []
	for c in cls.starting_deck:
		if c != null and not out.has(c.kind):
			out.append(c.kind)
	IdSort.sort_ids(out)
	return out


## The tower slices a Mainframe sells: the reward slices (BULWARK, THORN, RAILGUN) and the class's own, by kind.
static func slice_pool(cls: WavesClassData, wcfg: WavesConfigData) -> Array:
	var out: Array = []
	for s in wcfg.reward_slices:
		if s != null and not out.has(s.kind):
			out.append(s.kind)
	for s in cls.tower:
		if s != null and not out.has(s.kind):
			out.append(s.kind)
	IdSort.sort_ids(out)
	return out
