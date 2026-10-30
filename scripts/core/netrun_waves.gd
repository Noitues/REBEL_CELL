class_name NetrunWaves
extends RefCounted
## v2 port S5: the netrun side of Shifting Waves fights (GDD 2.10, 4.2, 6.3, 11). Pure helpers NetrunSession calls at
## its fight seam: the combat tier, the operative's Waves build and the rules made from it, the map marks (the Adjuster
## flag per Router by the Heat band share, the final Rack's fixed fight seed and its danger label), the fight node kind,
## and the Waves-shaped reward / shop pools. RefCounted, no Node use (rule 1); RNG only from passed-in streams.

const MODEL_WAVES := &"waves"
## Waves node kinds (WavesConfigData.NODE_IDS).
const KIND_ROUTER := &"router"
const KIND_ELITE := &"elite"
const KIND_RACK := &"rack"
const KIND_RACK_L4 := &"rack_l4"
## R1 (GDD 11.6): the Genome Core's fight, the breach and the HQ ladder's crown. It plays the rack_l4 lineup row (a
## placeholder until the enemy design pass) with the Exploit and INFECTED mods of `genome_core_mods`.
const KIND_GENOME_CORE := &"genome_core"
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
static func mark_map(v2: Dictionary, graph: MapGraph, cfg: CampaignConfigData, band: int, rng: RandomNumberGenerator, tier: int = 0) -> void:
	var shares := cfg.adjuster_router_share_by_band
	var share: int = shares[clampi(band, 0, shares.size() - 1)] if not shares.is_empty() else 0
	var ids: Array = []
	for node in graph.all_nodes():
		if int(node["type"]) == RC.InfilNodeType.ROUTER and not bool(node["elite"]):
			var flagged := rng.randi_range(0, cfg.adjuster_router_cycle - 1) < share
			if flagged and not gentle_first_fight(cfg, tier, int(node["layer"])):
				ids.append(String(node["id"]))
	v2["adjuster_nodes"] = ids
	v2["final_seed"] = str(rng.randi())


## R1 (designer 2026-10-30, GDD 2.5): whether a Router in `layer` of a netrun at `tier` (0 = unknown, never gentle) is
## spared the Adjuster: every Tier 1 netrun (tier <= config.adjuster_free_max_tier), layers 1..config.adjuster_free_first_layers.
static func gentle_first_fight(cfg: CampaignConfigData, tier: int, layer: int) -> bool:
	return tier >= 1 and tier <= cfg.adjuster_free_max_tier and layer <= cfg.adjuster_free_first_layers


## The Waves node kind of a fight at `node` (GDD 2.10): the final Rack, the layer-4 Rack (the Elite lineup), an Elite
## or a Router.
static func fight_kind(node: Dictionary, final_rack: bool) -> StringName:
	if bool(node.get("boss", false)):
		return KIND_GENOME_CORE
	if final_rack:
		return KIND_RACK
	if int(node.get("type", -1)) == RC.InfilNodeType.SERVER_RACK:
		return KIND_RACK_L4
	if bool(node.get("elite", false)):
		return KIND_ELITE
	return KIND_ROUTER


## The lineup row (WavesConfigData.NODE_IDS) a fight of `kind` draws: every kind is its own row, the Genome Core's is rack_l4.
static func node_for_kind(kind: StringName) -> StringName:
	return KIND_RACK_L4 if kind == KIND_GENOME_CORE else kind


## R1: the fight kind a forced enemy (a Reclaim run's) gives, by what the enemy is: a boss the Genome Core, a mini-boss a
## layer-4 Rack, an Elite an Elite, anything else a Router. Null reads as a Router.
static func kind_for_enemy(e: EnemyData) -> StringName:
	if e == null:
		return KIND_ROUTER
	if e.is_boss:
		return KIND_GENOME_CORE
	if e.is_mini_boss:
		return KIND_RACK_L4
	if e.is_elite:
		return KIND_ELITE
	return KIND_ROUTER


## R1 (GDD 11.6): the Genome Core fight's mods (WavesResolver.MOD_*): +config solace_tide_boss_hp_pct_per_infected percent
## Adjuster HP per INFECTED card (at most config bug_cap of them), one wave fewer with the Breach Exploit held, units
## entering wounded by config genome_core_virus_wound with the Virus Exploit. Pure; `corp` may be null.
static func genome_core_mods(campaign: CampaignState, corp: CorporationData, cfg: CampaignConfigData) -> Dictionary:
	var mods := {}
	var pct := mini(SolaceTideCampaign.infected_count(campaign), cfg.bug_cap) * cfg.solace_tide_boss_hp_pct_per_infected
	if pct > 0:
		mods[WavesResolver.MOD_HP_PCT] = pct
	if corp != null:
		for ex in corp.exploits:
			if ex == null or not campaign.has_exploit(ex.exploit_type):
				continue
			if ex.bloom_setback:
				mods[WavesResolver.MOD_WAVES_FEWER] = cfg.genome_core_breach_waves_fewer
			if ex.bloom_pace_cut and cfg.genome_core_virus_wound > 0:
				mods[WavesResolver.MOD_WOUND] = cfg.genome_core_virus_wound
	return mods


## R1: whether the Intel Exploit (the Bloom's turn cut) is held, which reveals the Genome Core's lineup at the breach.
static func intel_held(campaign: CampaignState, corp: CorporationData) -> bool:
	if corp == null:
		return false
	for ex in corp.exploits:
		if ex != null and ex.bloom_turn_cut and campaign.has_exploit(ex.exploit_type):
			return true
	return false


## The seed of the Genome Core's fight, fixed from launch from the map's `final_seed` (so Intel can print the lineup before it).
static func genome_core_seed(v2: Dictionary) -> int:
	return ("genome_core:" + String(v2.get("final_seed", "0"))).hash()


## The Genome Core's lineup as its fight will draw it (the same draw its fight makes first from its seed): preview == result.
static func genome_core_lineup(rules: WavesRules, v2: Dictionary, mods: Dictionary) -> Array:
	return WavesLineup.generate(node_for_kind(KIND_GENOME_CORE), rules, fight_stream(genome_core_seed(v2)), int(mods.get(WavesResolver.MOD_WAVES_FEWER, 0)))["lineup"]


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
