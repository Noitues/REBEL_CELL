class_name Underground
extends RefCounted
## PG8a (procgen S8, PROCGEN_REDESIGN 2.8, designer A-195): the underground planner of one street edge, laid out as strata
## (depth bands and continuous runs of volumes) in METRES, and the legal room boxes inside them (`slots_along`). Pure
## data, no Node: the same edge, config and city seed give the same strata (a stream per edge: ArtSeed.derive(city_seed,
## CITY_UNDERGROUND_STREAM, [edge key, ...]); ties by id). Slice 4 / 7 re-base the edge on parcels without changing
## this interface.
##
## Coordinates (metres): x along the edge (lot i spans [i x lot_m, (i + 1) x lot_m]), y across (0 = the street's centre;
## the frontage side is +y; the street lot spans +-lot_m / 2, the frontage lot [lot_m / 2, 3 lot_m / 2]), z DOWN from
## grade. A stratum: {"id", "kind", "form", "material", "zone", "room" (a room may stand in it), "band" (a ground band
## the volumes cut through, never a room volume), "lot0", "lot1" (the edge's lot index range), "x0", "x1", "y0", "y1",
## "z0", "z1", "bid" (the building a basement belongs to, else ""), "path" (PackedVector3Array x / y / z centre line of a
## linear kind: sewer, storm, duct bank, metro, tunnel; else empty), "station" (a metro station box)}.
## The edge: {"key": String, "lot_m": float, "lots": Array of {"bid": String (the frontage building, "" none), "top_bu":
## float (its roof), "floors": int, "open": bool (open land: plaza, park), "junction": bool, "corp": bool (the frontage
## lot lies in a corp HQ precinct), "metro": int (0 none, 1 a metro line passes under, 2 a station), "tunnel": bool (an
## undercity tunnel passes under)}}. `BCityMap.underground_edge` builds one from a street run.
## Metres turn into BU through `bu_of` only (the one metre seam: PG0's CityScaleConfig repoints BCityMap.m_per_bu).

const K_UTILITY := &"utility"
const K_SEWER := &"sewer"
const K_STORM := &"storm"
const K_BASEMENT := &"basement"
const K_SERVICE := &"service_corridor"
const K_METRO := &"metro"
const K_TUNNEL := &"tunnel"
const K_VAULT := &"data_vault"
const K_FILL := &"fill"
const K_WATER := &"water_table"
const K_ROCK := &"rock"
## Where a volume lies across the street.
const ZONE_CARRIAGEWAY := &"carriageway"
const ZONE_SIDEWALK := &"sidewalk"
const ZONE_FRONTAGE := &"frontage"
const ZONE_ALL := &"all"

var cfg: CityUndergroundConfigData = null
var edge_key: String = ""
var lot_m: float = 0.0
var lot_count: int = 0
## Every stratum (bands first, then volumes in lot order, ties by id).
var strata: Array[Dictionary] = []
var _slots: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _seed: int = 0


## The strata of `edge` under config `p_cfg` for the city seed `city_seed`.
static func make(edge: Dictionary, p_cfg: CityUndergroundConfigData, city_seed: int) -> Underground:
	var u := Underground.new()
	u.cfg = p_cfg
	u.edge_key = String(edge["key"])
	u.lot_m = float(edge["lot_m"])
	u._seed = city_seed
	var lots: Array = edge["lots"]
	u.lot_count = lots.size()
	u._lay(lots)
	return u


## The legal room boxes along `edge` (see `slots`): the convenience for callers that need no strata.
static func slots_along(edge: Dictionary, p_cfg: CityUndergroundConfigData, city_seed: int) -> Array[Dictionary]:
	return make(edge, p_cfg, city_seed).slots()


## Metres -> BU, the one conversion (`m_per_bu`: metres in one BU).
static func bu_of(metres: float, m_per_bu: float) -> float:
	return metres / m_per_bu


## The legal room boxes, in lot order then depth then id: {"id", "volume" (the stratum id), "kind", "form", "zone", "lot",
## "x0", "x1", "y0", "y1", "z0", "z1", "material"}; one per edge lot a room volume reaches.
func slots() -> Array[Dictionary]:
	return _slots


## The slots on lot `lot` in `zone` (ZONE_ALL = any), first those whose kind comes first in `kinds` (empty = any kind),
## each kind's slots by depth: the order a room picks from. Empty when none.
func slots_at(lot: int, zone: StringName, kinds: Array[StringName] = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in (kinds if not kinds.is_empty() else [StringName()]):
		for s in _slots:
			if int(s["lot"]) == lot and (zone == ZONE_ALL or s["zone"] == zone) and (k == StringName() or s["kind"] == k):
				out.append(s)
	return out


## The stratum with id `id` ({} when unknown).
func stratum(id: String) -> Dictionary:
	return _by_id.get(id, {})


## True when slot `s` lies inside its volume (boxes in metres, within an epsilon).
func slot_inside(s: Dictionary) -> bool:
	var v: Dictionary = stratum(String(s["volume"]))
	if v.is_empty():
		return false
	var e: float = 0.0001
	return float(s["x0"]) >= float(v["x0"]) - e and float(s["x1"]) <= float(v["x1"]) + e and float(s["y0"]) >= float(v["y0"]) - e \
		and float(s["y1"]) <= float(v["y1"]) + e and float(s["z0"]) >= float(v["z0"]) - e and float(s["z1"]) <= float(v["z1"]) + e


## The whole plan as plain data for art's section view and dumps (read-only): {"edge", "lot_m", "lots", "strata", "slots"},
## paths as arrays of [x, y, z].
func to_dict() -> Dictionary:
	var st: Array = []
	for s in strata:
		var d: Dictionary = s.duplicate()
		var path: Array = []
		for p in (s["path"] as PackedVector3Array):
			path.append([p.x, p.y, p.z])
		d["path"] = path
		st.append(d)
	return {"edge": edge_key, "lot_m": lot_m, "lots": lot_count, "strata": st, "slots": _slots}


## A hash of the plan (determinism digests).
func digest() -> String:
	return var_to_str(to_dict()).sha256_text()


# ---------------------------------------------------------------- layout

## A seeded 0..1 pick of `tag` for this edge (pure arithmetic of the city seed, the stream and the keys).
func _pick(tag: String, sub: String = "") -> float:
	var h: int = ArtSeed.derive(_seed, String(RngStreams.CITY_UNDERGROUND_STREAM), [edge_key, tag, sub])
	return float((h >> 11) & 0xFFFF) / 65535.0


func _jit(tag: String) -> float:
	return (_pick(tag) * 2.0 - 1.0) * cfg.jitter_m


func _lay(lots: Array) -> void:
	var span: float = float(lots.size()) * lot_m
	var half: float = lot_m * 0.5
	# the ground bands: fill from grade, the water table, rock to the section's bottom (never in the room volumes' way)
	_add({"kind": K_FILL, "form": "", "material": "fill", "zone": ZONE_ALL, "room": false, "band": true, "lot0": 0, "lot1": maxi(lots.size() - 1, 0),
		"x0": 0.0, "x1": span, "y0": -half, "y1": half + lot_m, "z0": 0.0, "z1": cfg.fill_m, "bid": "", "station": false})
	var wt: float = cfg.water_table_m + _jit("water")
	_add({"kind": K_WATER, "form": "", "material": "water", "zone": ZONE_ALL, "room": false, "band": true, "lot0": 0, "lot1": maxi(lots.size() - 1, 0),
		"x0": 0.0, "x1": span, "y0": -half, "y1": half + lot_m, "z0": wt, "z1": wt + cfg.water_thickness_m, "bid": "", "station": false})
	var rock: float = cfg.rock_top_m + _jit("rock")
	_add({"kind": K_ROCK, "form": "", "material": "rock", "zone": ZONE_ALL, "room": false, "band": true, "lot0": 0, "lot1": maxi(lots.size() - 1, 0),
		"x0": 0.0, "x1": span, "y0": -half, "y1": half + lot_m, "z0": rock, "z1": cfg.bottom_m, "bid": "", "station": false})
	var carr: float = lot_m * cfg.carriageway_frac * 0.5  # the carriageway's half width
	var open_runs: Dictionary = {}  # lane key -> the stratum index of the run still open
	for i in lots.size():
		var lot: Dictionary = lots[i]
		var x0: float = float(i) * lot_m
		var x1: float = x0 + lot_m
		var boxes: Array[Dictionary] = []
		# the carriageway: sewer main on the centre line, the utility gallery or the metro, the deep level
		var sw: float = minf(cfg.sewer_w_m, carr * 2.0) * 0.5
		boxes.append(_box(K_SEWER, "main", "concrete_pipe", ZONE_CARRIAGEWAY, false, -sw, sw, cfg.sewer_top_m, cfg.sewer_top_m + cfg.sewer_d_m, true))
		var metro: int = int(lot.get("metro", 0))
		if metro > 0:
			var mh: float = half if metro == 2 else carr
			boxes.append(_box(K_METRO, "station" if metro == 2 else "line", "tunnel_lining", ZONE_CARRIAGEWAY, true, -mh, mh, cfg.metro_top_m, cfg.metro_bottom_m, true,
				"", metro == 2))
		else:
			boxes.append(_box(K_UTILITY, "gallery", "concrete", ZONE_CARRIAGEWAY, true, -carr, carr, cfg.gallery_top_m, cfg.gallery_bottom_m, false))
		var dz0: float = cfg.deep_below_metro_top_m if metro > 0 else cfg.deep_top_m
		var dz1: float = cfg.deep_below_metro_bottom_m if metro > 0 else cfg.deep_bottom_m
		if bool(lot.get("tunnel", false)):
			boxes.append(_box(K_TUNNEL, "undercity", "tunnel_lining", ZONE_CARRIAGEWAY, true, -carr, carr, dz0, dz1, true))
		else:
			boxes.append(_box(K_SERVICE, "deep", "concrete", ZONE_CARRIAGEWAY, true, -carr, carr, dz0, dz1, false))
		# the sidewalks: duct banks, the storm drain under the kerb, a service corridor under the CBD / corp frontage sidewalk
		var storm_w: float = (half - carr) * cfg.storm_frac
		for sgn in [-1.0, 1.0]:
			var ya: float = minf(sgn * carr, sgn * half)
			var yb: float = maxf(sgn * carr, sgn * half)
			boxes.append(_box(K_UTILITY, "duct_bank", "cable_conduit", ZONE_SIDEWALK, false, ya, yb, cfg.duct_top_m, cfg.duct_bottom_m, true))
			var ks: float = sgn * carr
			var ke: float = sgn * (carr + storm_w)
			boxes.append(_box(K_STORM, "drain", "concrete_pipe", ZONE_SIDEWALK, false, minf(ks, ke), maxf(ks, ke), cfg.storm_top_m, cfg.storm_bottom_m, true))
		if metro != 2 and (bool(lot.get("corp", false)) or float(lot.get("top_bu", 0.0)) > cfg.cbd_top_bu):
			boxes.append(_box(K_SERVICE, "sidewalk", "concrete", ZONE_SIDEWALK, true, carr, half, cfg.sidewalk_service_top_m, cfg.sidewalk_service_bottom_m, false))
		# the frontage lot: the HQ data vault, a basement under its building, an undercroft under open land
		if bool(lot.get("corp", false)):
			boxes.append(_box(K_VAULT, "vault", "reinforced_concrete", ZONE_FRONTAGE, true, half, half + lot_m, cfg.vault_top_m, cfg.vault_bottom_m, false))
		if String(lot.get("bid", "")) != "":
			var bid: String = String(lot["bid"])
			var extra: int = 1 if _pick("basement", bid) >= 0.5 else 0
			var levels: int = clampi(cfg.basement_min_levels + int(lot.get("floors", 0)) / cfg.floors_per_level + extra, cfg.basement_min_levels, cfg.basement_max_levels)
			# PG4: the lot's building has its own S5 basement count (0 = none under it): it replaces the per-lot guess.
			if int(lot.get("basements", -1)) >= 0:
				levels = clampi(int(lot["basements"]), cfg.basement_min_levels, cfg.basement_max_levels)
			if levels > 0:
				boxes.append(_box(K_BASEMENT, "slab", "reinforced_concrete", ZONE_FRONTAGE, true, half, half + lot_m, cfg.basement_top_m,
					cfg.basement_top_m + float(levels) * cfg.level_m, false, bid))
		elif bool(lot.get("open", false)):
			boxes.append(_box(K_SERVICE, "undercroft", "concrete", ZONE_FRONTAGE, true, half, half + lot_m, cfg.basement_top_m,
				cfg.basement_top_m + float(cfg.undercroft_levels) * cfg.level_m, false))
		for b in boxes:
			var key: String = "%s|%s|%s|%.4f|%.4f|%.4f|%.4f|%s|%s" % [b["kind"], b["form"], b["zone"], b["y0"], b["y1"], b["z0"], b["z1"], b["bid"], b["station"]]
			if open_runs.has(key) and int(strata[int(open_runs[key])]["lot1"]) == i - 1:
				var s: Dictionary = strata[int(open_runs[key])]
				s["lot1"] = i
				s["x1"] = x1
			else:
				b["lot0"] = i
				b["lot1"] = i
				b["x0"] = x0
				b["x1"] = x1
				open_runs[key] = strata.size()
				_add(b)
	_paths_and_slots()


## One volume's fields (positions in x, the lot range, the id are filled by the caller).
func _box(kind: StringName, form: String, material: String, zone: StringName, room: bool, y0: float, y1: float, z0: float, z1: float,
		linear: bool, bid: String = "", station: bool = false) -> Dictionary:
	return {"kind": kind, "form": form, "material": material, "zone": zone, "room": room, "band": false, "y0": y0, "y1": y1, "z0": z0, "z1": z1,
		"bid": bid, "station": station, "linear": linear}


func _add(s: Dictionary) -> void:
	s["id"] = "u%03d" % strata.size()
	s["path"] = PackedVector3Array()
	strata.append(s)
	_by_id[s["id"]] = s


## Centre lines of the linear kinds and the room slots (one per lot a room volume reaches).
func _paths_and_slots() -> void:
	for s in strata:
		if bool(s.get("linear", false)):
			var ym: float = (float(s["y0"]) + float(s["y1"])) * 0.5
			var zm: float = (float(s["z0"]) + float(s["z1"])) * 0.5
			s["path"] = PackedVector3Array([Vector3(float(s["x0"]), ym, zm), Vector3(float(s["x1"]), ym, zm)])
		s.erase("linear")
	for s in strata:
		if not bool(s["room"]):
			continue
		for i in range(int(s["lot0"]), int(s["lot1"]) + 1):
			_slots.append({"id": "%s/%d" % [s["id"], i], "volume": s["id"], "kind": s["kind"], "form": s["form"], "zone": s["zone"], "lot": i,
				"x0": float(i) * lot_m, "x1": float(i + 1) * lot_m, "y0": s["y0"], "y1": s["y1"], "z0": s["z0"], "z1": s["z1"], "material": s["material"]})
	_slots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["lot"]) != int(b["lot"]):
			return int(a["lot"]) < int(b["lot"])
		if float(a["z0"]) != float(b["z0"]):
			return float(a["z0"]) < float(b["z0"])
		return String(a["id"]) < String(b["id"]))
