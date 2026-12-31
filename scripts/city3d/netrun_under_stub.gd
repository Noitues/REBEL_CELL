class_name NetrunUnderStub
extends RefCounted
## Art lane A (netrun E11, A-195): a stand-in for build's PG8a `Underground` (port-b/pg8a-under) until it merges into the
## art branch: the same `to_dict()` shape, so the section view switches to `BCityMap.underground_of` without rework
## (matched to port_b/pg8a/strata_dump_seed3.json). One street edge in, in METRES: x along the edge from its start, y across
## (0 the street centre, + the frontage side), z DOWN from grade:
## {edge: String, lot_m: float, lots: int, strata: [...], slots: [...]}
## - strata: {id, kind (utility, sewer, storm, basement, service_corridor, metro, tunnel; the bands fill, water_table, rock
##   with band true), form (a kind's variant: duct_bank, footing, station, gallery, slab, ...), material, zone
##   (carriageway / sidewalk / frontage / all), room (a room may stand in it), band, lot0, lot1, x0, x1, y0, y1, z0, z1,
##   bid, station, path}. Continuous runs: the utility gallery and duct banks under the sidewalk, a basement per lot with a
##   footing between two, the sewer main under the carriageway, the metro over a stretch with a station (the undercity
##   tunnel for the rest of that band), the fill and rock bands.
## - slots: {id, volume, kind, form, zone, lot, x0..z1, material}: one per room stratum and lot it spans.
## No two non-band strata overlap in (x, z). Sizes CityConfig zr_e_ug_*. Randomness only from the edge's own named stream
## (RngStreams.make_stream). Pure. Not rules data: a view stand-in, off once PG8a is merged.

const STREAM_PREFIX := "netrun_under_stub/"
## Kinds a room may stand in.
const HOSTS: Array[String] = ["basement", "metro", "service_corridor", "tunnel", "data_vault"]


## The plan of edge `edge` ({length_m: float, lots: Array ([x0, x1] m: the columns / buildings, in order; empty: lots of
## zr_e_ug_lot_m), corp: bool, seed: int, key: String}) as PG8a's to_dict(). Empty strata and slots under a metre.
static func slots_along(cfg: CityConfig, edge: Dictionary) -> Dictionary:
	var strata: Array[Dictionary] = []
	var slots: Array[Dictionary] = []
	var length: float = float(edge.get("length_m", 0.0))
	var out := {"edge": String(edge.get("key", "")), "lot_m": cfg.zr_e_ug_lot_m, "lots": 0, "strata": strata, "slots": slots}
	if length < 1.0:
		return out
	var rng: RandomNumberGenerator = RngStreams.make_stream(int(edge.get("seed", 0)),
		StringName(STREAM_PREFIX + String(edge.get("key", ""))))
	var b: PackedFloat32Array = cfg.zr_e_ug_bands_m  # paving, utility, basement, sewer, deep: each band's bottom (m)
	var lots: Array = (edge.get("lots", []) as Array).duplicate()
	if lots.is_empty():
		var n: int = maxi(1, floori(length / cfg.zr_e_ug_lot_m))
		var lw: float = length / float(n)
		for i in n:
			lots.append([lw * float(i), lw * float(i + 1)])
	out["lots"] = lots.size()
	var hw: float = cfg.zr_e_ug_half_w_m
	var add := func(kind: String, form: String, zone: String, x0: float, x1: float, z0: float, z1: float, mat: String,
			room: bool, band: bool = false) -> void:
		if x1 - x0 <= 0.001 or z1 - z0 <= 0.001:
			return
		strata.append({"id": "s%03d" % strata.size(), "kind": kind, "form": form, "material": mat, "zone": zone, "room": room,
			"band": band, "lot0": _lot_of(lots, x0 + 0.001), "lot1": _lot_of(lots, x1 - 0.001), "x0": x0, "x1": x1,
			"y0": -hw, "y1": hw, "z0": z0, "z1": z1, "bid": "", "station": form == "station", "path": []})
	add.call("fill", "", "all", 0.0, length, 0.0, b[0], "fill", false, true)
	var a: float = 0.0
	var duct: bool = false
	while a < length - 0.001:
		var run: float = minf(length - a, lerpf(cfg.zr_e_ug_run_m.x, cfg.zr_e_ug_run_m.y, rng.randf()))
		add.call("utility", "duct_bank" if duct else "gallery", "sidewalk", a, a + run, b[0], b[1], "concrete", false)
		duct = not duct
		a += run
	var fw: float = cfg.zr_e_ug_footing_m
	var prev_end: float = 0.0
	var corp: bool = bool(edge.get("corp", false))
	for lot in lots:
		var l0: float = clampf(float(lot[0]), 0.0, length)
		var l1: float = clampf(float(lot[1]), 0.0, length)
		if l1 - l0 <= fw * 2.0:
			continue
		if l0 > prev_end + 0.001:
			add.call("service_corridor" if corp else "fill", "sidewalk" if corp else "", "sidewalk", prev_end, l0, b[1], b[2],
				"concrete" if corp else "fill", corp)
		add.call("basement", "footing", "frontage", l0, l0 + fw, b[1], b[2], "concrete", false)
		add.call("basement", "slab", "frontage", l0 + fw, l1 - fw, b[1], b[2], "reinforced_concrete", true)
		add.call("basement", "footing", "frontage", l1 - fw, l1, b[1], b[2], "concrete", false)
		prev_end = l1
	if prev_end < length - 0.001:
		add.call("service_corridor" if corp else "fill", "sidewalk" if corp else "", "sidewalk", prev_end, length, b[1], b[2],
			"concrete" if corp else "fill", corp)
	add.call("sewer", "main", "carriageway", 0.0, length, b[2], b[3], "brick", false)
	var ml: float = clampf(length * cfg.zr_e_ug_metro_share, 0.0, length)
	var m0: float = (length - ml) * rng.randf()
	if m0 > 0.001:
		add.call("tunnel", "undercity", "carriageway", 0.0, m0, b[3], b[4], "lining", true)
	if ml > 0.001:
		var pl: float = minf(cfg.zr_e_ug_station_m, ml)
		var p0: float = m0 + (ml - pl) * 0.5
		if p0 > m0 + 0.001:
			add.call("metro", "box", "carriageway", m0, p0, b[3], b[4], "lining", true)
		add.call("metro", "station", "carriageway", p0, p0 + pl, b[3], b[4], "tile", true)
		if m0 + ml > p0 + pl + 0.001:
			add.call("metro", "box", "carriageway", p0 + pl, m0 + ml, b[3], b[4], "lining", true)
	if m0 + ml < length - 0.001:
		add.call("tunnel", "undercity", "carriageway", m0 + ml, length, b[3], b[4], "lining", true)
	add.call("rock", "", "all", 0.0, length, b[4], b[4] + cfg.zr_e_ug_rock_m, "rock", false, true)
	for st: Dictionary in strata:
		if not bool(st["room"]):
			continue
		for li in range(int(st["lot0"]), int(st["lot1"]) + 1):
			var lx0: float = maxf(float(st["x0"]), float(lots[li][0]))
			var lx1: float = minf(float(st["x1"]), float(lots[li][1]))
			if lx1 - lx0 <= 0.001:
				continue
			slots.append({"id": "%s/%d" % [st["id"], li], "volume": st["id"], "kind": st["kind"], "form": st["form"],
				"zone": st["zone"], "lot": li, "x0": lx0, "x1": lx1, "y0": st["y0"], "y1": st["y1"], "z0": st["z0"],
				"z1": st["z1"], "material": st["material"]})
	return out


## The drawing key of a stratum (stub or PG8a): its form when CityConfig zr_e_ug_cols has one for it, else its kind. Pure.
static func draw_key(cfg: CityConfig, st: Dictionary) -> String:
	var f: String = String(st.get("form", ""))
	return f if f != "" and cfg.zr_e_ug_cols.has(f) else String(st.get("kind", ""))


static func _lot_of(lots: Array, x: float) -> int:
	for i in lots.size():
		if x >= float(lots[i][0]) and x <= float(lots[i][1]):
			return i
	return maxi(lots.size() - 1, 0) if x > 0.0 else 0
