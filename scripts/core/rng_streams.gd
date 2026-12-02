class_name RngStreams
extends RefCounted
## Named, seeded RNG streams derived from one seed (TECH_SPEC 4), as pure data for the
## core. RngService (autoload) wraps one of these for the campaign; a netrun owns its
## own set derived from the run seed so map, combat, rewards and events never interfere.
##
## 64-bit seeds and states are serialised as decimal strings (JSON keeps only 2^53).

const STREAM_NAMES: Array[StringName] = [&"map", &"combat", &"rewards", &"events", &"raids"]
## Plan 2 NA-12: named streams made on demand by `make_stream`, never part of the saved set
## (so a city never advances a gameplay stream): the campaign's city seed from its campaign
## seed (`CITY_SEED_STREAM`; `city_seed_for` below), and a city's layout from its city seed (`CITY_LAYOUT_STREAM`).
const CITY_SEED_STREAM: StringName = &"city_seed"
const CITY_LAYOUT_STREAM: StringName = &"city_layout"
## Plan 2 WH-10: the Solace HQ ladder's room kinds, made on demand from the run seed.
const HQ_GRAPH_STREAM: StringName = &"hq_graph"
## Plan 2 EX-03: an exploit building's run graph (ExploitBuildingGraph), made on demand from the run seed, never saved.
const EXPLOIT_GRAPH_STREAM: StringName = &"exploit_graph"
## CITY-A2: a city's blocks, lots and buildings inside the A2 plan (CityA2Builder.lots_for), from its city seed.
const CITY_BLOCKS_STREAM: StringName = &"city_blocks"
## CITY-A2 step 2: the A2 terrain's noise lattice (CityA2Terrain), from the config's fixed terrain seed (no campaign seed).
const CITY_TERRAIN_STREAM: StringName = &"city_terrain"
## A-186 (facade rules, FACADE_RULES.md A0): a city's per-building facade seeds (FacadeRules.specs), made on demand from
## its city seed, never saved and never advancing another stream.
const CITY_FACADE_STREAM: StringName = &"city_facade"
## PG2 (procgen S1 / S3, PROCGEN_REDESIGN 2.1, 2.3): the zone map's per-corp precinct draw and the density field's noise
## lattice. Never advance another stream: ArtSeed.derive(city_seed, <name>, [ids]) per entity (pure arithmetic).
const CITY_ZONES_STREAM: StringName = &"city_zones"
const CITY_DENSITY_STREAM: StringName = &"city_density"
## PG3 (procgen S2): the street graph / blocks draws (per-neighbourhood bearing and phase, per-block lane and alley draws):
## ArtSeed.derive(city_seed, <name>, [keys]); never advances another stream.
const CITY_STREETS_STREAM: StringName = &"city_streets"
## PG4 (procgen S4 / S5): the parcel frontage / assembly draws (per block) and the building height / type draws (per parcel):
## ArtSeed.derive(city_seed, <name>, [block id, parcel id]); never advances another stream.
const CITY_PARCELS_STREAM: StringName = &"city_parcels"
const CITY_BUILDINGS_STREAM: StringName = &"city_buildings"
## PG8a (procgen S8, Underground): the underground planner's per-edge draws (ground band jitter, a basement's extra level):
## ArtSeed.derive(city_seed, <name>, [edge key, ...]) per edge; never advances another stream.
const CITY_UNDERGROUND_STREAM: StringName = &"city_underground"
## Netrun E13 (the 2D E7 kit, KIT_SPEC "Procgen compatibility"): the netrun kit stage's per-entity choices (a piece's variant,
## material, prop, sign, filler): ArtSeed.derive(city_seed, <name>, [site_id, street_id, node or building id, slot]) per
## entity (NetrunKitCompose); never advances another stream.
const NETRUN_KIT_STREAM: StringName = &"netrun_kit"
## PG6 (designer 2026-11-19, dense lots): the open-lot draws (which open lots stay open, each one's dressing type, an infill
## building's draws): CityDraw.make(city_seed, <name>, [what, lot x, lot y]) per lot; never advances another stream.
const CITY_OPEN_LOTS_STREAM: StringName = &"city_open_lots"
## S8U (underground buildings under open lots): which open parking / plaza lots hold one: CityDraw.make(city_seed, <name>,
## ["pick", lot x, lot y]) per lot; never advances another stream.
const CITY_OPEN_UNDERGROUND_STREAM: StringName = &"city_open_underground"
## R3 (GDD 7.2): the type of the n-th GUARD card an Elite win adds to the defense deck, made on demand from the campaign seed
## as `elite_guard_<n>` (n = cards added so far; never saved, never advances another stream).
const ELITE_GUARD_STREAM_PREFIX := "elite_guard_"
## Halcyon v2: the Eye's first octant, drawn once at campaign start and stored.
const EYE_START_STREAM: StringName = &"eye_start"
## HQB1: which HQ boss of the pool this campaign meets (TakeoverBoss1.pick; drawn on demand, only when the pool has more than one).
const BOSS_PICK_STREAM: StringName = &"boss_pick"

var root_seed: int = 0
var _streams: Dictionary = {}


static func derive_seed(p_root_seed: int, stream_name: StringName) -> int:
	return hash([p_root_seed, stream_name])


## The campaign's city seed (G5B: moved here from the old CampaignRules): 64 bits drawn from the campaign
## seed's own named stream (made here: no saved stream advances); never 0 (0 = the fixed city).
static func city_seed_for(campaign_seed: int) -> int:
	var rng := make_stream(campaign_seed, CITY_SEED_STREAM)
	var hi := rng.randi()
	var lo := rng.randi()
	var s := (hi << 32) | lo
	return s if s != 0 else 1


static func make_stream(p_root_seed: int, stream_name: StringName) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = derive_seed(p_root_seed, stream_name)
	return rng


static func seeded(p_root_seed: int) -> RngStreams:
	var s := RngStreams.new()
	s.reseed(p_root_seed)
	return s


func reseed(p_root_seed: int) -> void:
	root_seed = p_root_seed
	_streams.clear()
	for stream_name in STREAM_NAMES:
		_streams[stream_name] = make_stream(p_root_seed, stream_name)


func is_seeded() -> bool:
	return not _streams.is_empty()


func get_stream(stream_name: StringName) -> RandomNumberGenerator:
	if not _streams.has(stream_name):
		push_error("RngStreams: unknown or unseeded stream '%s'." % stream_name)
		return null
	return _streams[stream_name]


func get_stream_state(stream_name: StringName) -> int:
	var rng := get_stream(stream_name)
	return rng.state if rng != null else 0


func set_stream_state(stream_name: StringName, state: int) -> void:
	var rng := get_stream(stream_name)
	if rng != null:
		rng.state = state


func to_dict() -> Dictionary:
	var streams := {}
	for stream_name in STREAM_NAMES:
		if _streams.has(stream_name):
			var rng: RandomNumberGenerator = _streams[stream_name]
			streams[String(stream_name)] = {"seed": str(rng.seed), "state": str(rng.state)}
	return {"root_seed": str(root_seed), "streams": streams}


static func from_dict(data: Dictionary) -> RngStreams:
	var s := RngStreams.new()
	s.reseed(int(String(data.get("root_seed", data.get("campaign_seed", "0")))))
	var streams: Dictionary = data.get("streams", {})
	for stream_name in STREAM_NAMES:
		var entry: Variant = streams.get(String(stream_name))
		if entry is Dictionary:
			var rng: RandomNumberGenerator = s._streams[stream_name]
			rng.seed = int(String(entry.get("seed", str(rng.seed))))
			rng.state = int(String(entry.get("state", str(rng.state))))
	return s
