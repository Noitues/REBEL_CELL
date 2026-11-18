class_name NetrunUnderFill
extends RefCounted
## Art lane A (netrun E, user ruling A-186 2): the section under the netrun street is the cut you peer into; where it holds no
## room it shows a rule fill, never blank: service corridors, pipes, cable runs, tunnels, packed dirt and rock strata. The
## section is cut into lot-long cells per tier (0 under the road, 1 the lower tier); each free cell takes a kind drawn from its
## tier's weights (CityConfig zr_e_fill_w_t0 / _t1: the depth rule), the kind of its left neighbour and of the cell above
## weighted up by zr_e_fill_run_k (the neighbour rule: corridors and tunnels run on), from the run's own named stream
## (RngStreams.make_stream; never a saved stream, never global randomness). Kinds are walked in name order (ties by id).
## Pure: the same section, slots and seed give the same fill. CityStreetRooms.show_section draws it.

const KINDS: Array[String] = ["cables", "corridor", "pipes", "strata", "tunnel"]
const STREAM_PREFIX := "netrun_under_fill/"


## The fill of a section `length_bu` long whose room slots are `slots` ([{at: share of the length, w: BU, tier}]), for run
## seed `root_seed` and run key `key`: [{tier, i, at0, at1 (shares of the length), kind}] for every cell no slot overlaps,
## tier 0 first, left to right. Empty when zr_e_fill_on is off or the section is shorter than a cell.
static func plan(cfg: CityConfig, length_bu: float, slots: Array, root_seed: int, key: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not cfg.zr_e_fill_on or length_bu < cfg.lot_bu * 0.5:
		return out
	var n: int = maxi(1, floori(length_bu / cfg.lot_bu))
	var cl: float = length_bu / float(n)
	var rng: RandomNumberGenerator = RngStreams.make_stream(root_seed, StringName(STREAM_PREFIX + key))
	var above: Dictionary = {}  # cell index -> tier 0 kind
	for tier in 2:
		var weights: Dictionary = cfg.zr_e_fill_w_t0 if tier == 0 else cfg.zr_e_fill_w_t1
		var prev: String = ""
		for i in n:
			var c0: float = cl * float(i)
			var c1: float = c0 + cl
			if _taken(slots, tier, c0, c1, length_bu):
				prev = ""
				continue
			var kind: String = pick(cfg, weights, [prev, String(above.get(i, ""))] if tier == 1 else [prev], rng.randf())
			if kind == "":
				prev = ""
				continue
			out.append({"tier": tier, "i": i, "at0": c0 / length_bu, "at1": c1 / length_bu, "kind": kind})
			prev = kind
			if tier == 0:
				above[i] = kind
	return out


## The kind `u` (0..1) lands on: the weights of `weights` (kind -> weight, KINDS only, in name order), each kind among
## `near` (the neighbours' kinds) times zr_e_fill_run_k. "" when every weight is 0. Pure.
static func pick(cfg: CityConfig, weights: Dictionary, near: Array, u: float) -> String:
	var ws: Array[float] = []
	var total := 0.0
	for k in KINDS:
		var w: float = maxf(float(weights.get(k, 0.0)), 0.0)
		if w > 0.0 and near.has(k):
			w *= cfg.zr_e_fill_run_k
		ws.append(w)
		total += w
	if total <= 0.0:
		return ""
	var x: float = clampf(u, 0.0, 0.999999) * total
	for j in KINDS.size():
		if x < ws[j]:
			return KINDS[j]
		x -= ws[j]
	for j in range(KINDS.size() - 1, -1, -1):
		if ws[j] > 0.0:
			return KINDS[j]
	return ""


## True when a slot of `slots` on tier `tier` overlaps the cell [c0, c1] (BU along a section `length_bu` long).
static func _taken(slots: Array, tier: int, c0: float, c1: float, length_bu: float) -> bool:
	for sl: Dictionary in slots:
		if clampi(int(sl.get("tier", 1)), 0, 1) != tier:
			continue
		var tc: float = length_bu * float(sl.get("at", 0.0))
		var hw: float = float(sl.get("w", 0.0)) * 0.5
		if tc + hw > c0 and tc - hw < c1:
			return true
	return false
