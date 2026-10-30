class_name CityTrafficGen
extends RefCounted
## Art variant (traffic_corp_colour_on): the random traffic. Rows are lanes (CitySkyLanes rows, offset lanes of one street or one deck carriageway); the cars on them are generated, not laid out on a grid.
## Seeded by the city seed (a RngStreams stream), deterministic, tuned only by `CityConfig.traffic_*`:
## - per street (or per deck road) a density: a share of them are quiet, the rest range over `traffic_density_range`;
## - per pool (the lanes of one direction of one street) one arrival stream along the row: gaps are a minimum gap plus an exponential (mean `traffic_gap_mean` / density), and with probability `traffic_platoon_share` the
##   next gap is tight (a platoon), so cars cluster with long gaps between; each arrival picks one of the pool's lanes at random (lane choice); a car too close to the leader of its lane is dropped;
## - per lane one speed, the base speed times 1 +/- `traffic_speed_var`: a lane never has cars of different speeds, so cars in a lane never pass through each other.
## Row dictionary in: {"length": BU, "tail": bool, "run": int (street / deck id: density key), "pool": int (lanes of one direction)}. Car out: {"row", "phase", "speed" (loops per second), "tail", "key"}.

const STREAM := &"city_traffic_corp"
## kind: 0 street, 1 deck (indexes the Vector2s of CityConfig).
enum Kind { STREET, DECK }


## The cars on `rows` for city seed `city_seed`; `base_bu` is the base speed (BU per second) of this kind, `salt` separates the streams of the kinds.
static func cars(cfg: CityConfig, rows: Array[Dictionary], city_seed: int, kind: int, base_bu: float) -> Array[Dictionary]:
	var rng := RngStreams.make_stream(city_seed, StringName("%s_%d" % [STREAM, kind]))
	var gap_mean: float = cfg.traffic_gap_mean.x if kind == Kind.STREET else cfg.traffic_gap_mean.y
	var min_gap: float = cfg.traffic_min_gap.x if kind == Kind.STREET else cfg.traffic_min_gap.y
	# Density per run, speed per row (drawn in row order: deterministic).
	var density := {}
	var mult := PackedFloat32Array()
	mult.resize(rows.size())
	for i in rows.size():
		var run: int = rows[i]["run"]
		if not density.has(run):
			var u := rng.randf()
			var d := lerpf(cfg.traffic_density_range.x, cfg.traffic_density_range.y, rng.randf())
			density[run] = cfg.traffic_quiet_density if u < cfg.traffic_quiet_share else d
		mult[i] = 1.0 + (rng.randf() * 2.0 - 1.0) * cfg.traffic_speed_var
	# Pools in order of first appearance.
	var pools := {}
	for i in rows.size():
		var pool: int = rows[i]["pool"]
		if not pools.has(pool):
			pools[pool] = []
		(pools[pool] as Array).append(i)
	var out: Array[Dictionary] = []
	for pool: int in pools:
		var lane_ids: Array = pools[pool]
		var len_max := 0.0
		for li: int in lane_ids:
			len_max = maxf(len_max, float(rows[li]["length"]))
		var dens := maxf(float(density[int(rows[lane_ids[0]]["run"])]), 0.01)
		var mean := gap_mean / dens
		var last := PackedFloat32Array()  # per lane: the position of its last car
		last.resize(lane_ids.size())
		last.fill(-1.0e9)
		var first := PackedFloat32Array()
		first.resize(lane_ids.size())
		first.fill(1.0e9)
		var pos := rng.randf() * (min_gap + mean)
		var placed: Array[Dictionary] = []
		while pos < len_max:
			var k := rng.randi_range(0, lane_ids.size() - 1)
			var li: int = lane_ids[k]
			var length := float(rows[li]["length"])
			if pos < length and pos - last[k] >= min_gap:
				last[k] = pos
				first[k] = minf(first[k], pos)
				placed.append({"row": li, "pos": pos})
			if rng.randf() < cfg.traffic_platoon_share:
				pos += min_gap * (1.0 + rng.randf())
			else:
				pos += min_gap - mean * log(1.0 - rng.randf() * 0.999)
		for p: Dictionary in placed:
			var li: int = p["row"]
			var k := lane_ids.find(li)
			var length := float(rows[li]["length"])
			# A car too close to the first car across the wrap of its (looping) row is dropped.
			if length - last[k] + first[k] < min_gap and float(p["pos"]) == last[k]:
				continue
			out.append({"row": li, "phase": float(p["pos"]) / length, "speed": base_bu * mult[li] / maxf(length, 0.01), "tail": bool(rows[li]["tail"]),
				"key": 3000000 * (kind + 1) + li * 4001 + int(float(p["pos"]) * 10.0)})
	return out


## How far a car of `speed_bu` (BU per second) is swapped for its light streak at `bu_per_px` (BU per screen pixel): 0 below `traffic_streak_px_per_s`, 1 above that times `traffic_streak_blend`, a smoothstep between (the shader does the same).
static func streak_mix(cfg: CityConfig, speed_bu: float, bu_per_px: float) -> float:
	var px := speed_bu / maxf(bu_per_px, 0.000001)
	return smoothstep(cfg.traffic_streak_px_per_s, cfg.traffic_streak_px_per_s * cfg.traffic_streak_blend, px)
