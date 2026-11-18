class_name NetrunUnderStub
extends RefCounted
## Art lane A (netrun E11, A-195): a stand-in for build's PG8a `Underground.slots_along(edge)` (procgen S8 pulled forward;
## brief port_b/briefs/PG8a_underground.md) until it lands: the same shape, so the section view merges onto the real planner
## without rework. One street edge in, {strata, slots} out, in METRES:
## - strata: [{kind: String, box: {a0, a1 (m along the edge from its start), d0, d1 (m below grade)}, material: String}]
##   as continuous depth bands: fill (the paving), utility / duct_bank under the sidewalk, basement per building with a
##   footing between two, service_corridor (corp streets), sewer (the main along the street), metro over a stretch of the
##   edge with a station platform, tunnel (the undercity) for the rest of that band, rock below.
## - slots: [{kind, box}] the volumes a netrun room may stand in (basement, service_corridor, metro, station, tunnel).
## No two strata overlap in (along, depth). Bands and shares are CityConfig zr_e_ug_* (the interim of build's
## city_underground.tres). Randomness only from the edge's own named stream (RngStreams.make_stream; never global).
## Pure: the same edge gives the same plan. Not rules data: a view stand-in, replaced by PG8a.

const STREAM_PREFIX := "netrun_under_stub/"
## Kinds a room may stand in.
const HOSTS: Array[String] = ["basement", "metro", "service_corridor", "station", "tunnel"]


## The plan of edge `edge`: {length_m: float, lots: Array ([a0, a1] m along: the buildings' frontages, in order; empty: lots
## of zr_e_ug_lot_m), corp: bool, seed: int, key: String}. {strata, slots}; both empty for an edge shorter than a metre.
static func slots_along(cfg: CityConfig, edge: Dictionary) -> Dictionary:
	var strata: Array[Dictionary] = []
	var slots: Array[Dictionary] = []
	var length: float = float(edge.get("length_m", 0.0))
	if length < 1.0:
		return {"strata": strata, "slots": slots}
	var rng: RandomNumberGenerator = RngStreams.make_stream(int(edge.get("seed", 0)),
		StringName(STREAM_PREFIX + String(edge.get("key", ""))))
	var b: PackedFloat32Array = cfg.zr_e_ug_bands_m  # paving, utility, basement, sewer, deep: each band's bottom (m)
	_add(strata, "fill", 0.0, length, 0.0, b[0], "paving")
	# the utility band: a continuous gallery, duct-bank runs in it
	var a: float = 0.0
	var duct: bool = false
	while a < length - 0.001:
		var run: float = minf(length - a, lerpf(cfg.zr_e_ug_run_m.x, cfg.zr_e_ug_run_m.y, rng.randf()))
		_add(strata, "duct_bank" if duct else "utility", a, a + run, b[0], b[1], "concrete")
		duct = not duct
		a += run
	# basements under the buildings, a footing between two; a corp street's service corridor in the gaps
	var lots: Array = edge.get("lots", [])
	if lots.is_empty():
		var n: int = maxi(1, floori(length / cfg.zr_e_ug_lot_m))
		var lw: float = length / float(n)
		for i in n:
			lots.append([lw * float(i), lw * float(i + 1)])
	var fw: float = cfg.zr_e_ug_footing_m
	var prev_end: float = 0.0
	for lot in lots:
		var l0: float = clampf(float(lot[0]), 0.0, length)
		var l1: float = clampf(float(lot[1]), 0.0, length)
		if l1 - l0 <= fw * 2.0:
			continue
		if l0 > prev_end + 0.001:
			_add(strata, "service_corridor" if bool(edge.get("corp", false)) else "fill", prev_end, l0, b[1], b[2],
				"concrete" if bool(edge.get("corp", false)) else "soil")
		_add(strata, "footing", l0, l0 + fw, b[1], b[2], "concrete")
		_add(strata, "basement", l0 + fw, l1 - fw, b[1], b[2], "concrete")
		_add(strata, "footing", l1 - fw, l1, b[1], b[2], "concrete")
		prev_end = l1
	if prev_end < length - 0.001:
		_add(strata, "service_corridor" if bool(edge.get("corp", false)) else "fill", prev_end, length, b[1], b[2], "soil")
	_add(strata, "sewer", 0.0, length, b[2], b[3], "brick")
	# the deep band: the metro over a stretch (a station platform in it), the undercity tunnel for the rest
	var ml: float = clampf(length * cfg.zr_e_ug_metro_share, 0.0, length)
	var m0: float = (length - ml) * rng.randf()
	if m0 > 0.001:
		_add(strata, "tunnel", 0.0, m0, b[3], b[4], "lining")
	if ml > 0.001:
		var pl: float = minf(cfg.zr_e_ug_station_m, ml)
		var p0: float = m0 + (ml - pl) * 0.5
		if p0 > m0 + 0.001:
			_add(strata, "metro", m0, p0, b[3], b[4], "lining")
		_add(strata, "station", p0, p0 + pl, b[3], b[4], "tile")
		if m0 + ml > p0 + pl + 0.001:
			_add(strata, "metro", p0 + pl, m0 + ml, b[3], b[4], "lining")
	if m0 + ml < length - 0.001:
		_add(strata, "tunnel", m0 + ml, length, b[3], b[4], "lining")
	_add(strata, "rock", 0.0, length, b[4], b[4] + cfg.zr_e_ug_rock_m, "rock")
	for st: Dictionary in strata:
		if HOSTS.has(String(st["kind"])):
			slots.append({"kind": st["kind"], "box": st["box"]})
	return {"strata": strata, "slots": slots}


static func _add(out: Array[Dictionary], kind: String, a0: float, a1: float, d0: float, d1: float, mat: String) -> void:
	if a1 - a0 <= 0.001 or d1 - d0 <= 0.001:
		return
	out.append({"kind": kind, "box": {"a0": a0, "a1": a1, "d0": d0, "d1": d1}, "material": mat})
