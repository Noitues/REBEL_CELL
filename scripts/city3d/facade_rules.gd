class_name FacadeRules
extends RefCounted
## A-186 facade rules (D:/rc_tmp/critic/world/FACADE_RULES.md, B1): the facade spec of every building of a city and the
## pure maths the building shader shares (shaders/city/facade_rules.gdshaderinc): the type (A1), the class of each face
## (A2), the storeys (A3), the bays (A4) and the occupancy units with their lit state over the time of night (A5). View
## data only: no game rule reads it. Seeds come from the city's `RngStreams.CITY_FACADE_STREAM` (made on demand from the
## city seed, never saved), one draw per building in prism key order; every per-building pick then comes from that
## building's own generator in a fixed order. The unit hash is an integer hash both here and in the shader, so the CPU
## twin and the GPU agree bit for bit. Every number is a CityConfig fr_* value.

const TYPE_RES := 0
const TYPE_OFFICE := 1
const TYPE_IND := 2
const TYPE_CORP := 3
## The occupancy row of the shop units (CityConfig fr_occ rows: the four types, then retail).
const ROW_RETAIL := 4

const FACE_SIDE := 0
const FACE_FRONT := 1
const FACE_REAR := 2
const FACE_PARTY := 3

## The four world directions a face is classed by (index = the shader's direction index): +X, -X, +Z, -Z.
const DIRS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(0.0, -1.0)]
## No stair-core face (FacadeRules.stair_dir).
const NO_DIR := 4

## Texels per building in the spec texture and the texture's width.
const TEXELS := 2
const TEX_W := 2048

const MASK32 := 0xFFFFFFFF
const SEED_MASK := 0xFFFFFF


## The facade spec of every prism of `m` (index = prism index): {type, retail, seed, faces: PackedInt32Array(4),
## party_top: PackedFloat32Array(4) (BU, world y), flat_bays, office_half, two_win, shop_bays, stair_dir}.
static func specs(cfg: CityConfig, m: CityModel) -> Array[Dictionary]:
	var prisms: Array[Dictionary] = m.prisms
	var out: Array[Dictionary] = []
	out.resize(prisms.size())
	var streets: Dictionary = {}
	for s in m.streets:
		streets[Vector2i(s["lot"])] = true
	var grid: Dictionary = lot_grid(cfg, prisms)
	var rng: RandomNumberGenerator = RngStreams.make_stream(m.city_seed, RngStreams.CITY_FACADE_STREAM)
	for n in key_order(prisms):
		var sub: int = rng.randi()
		out[n] = spec_of(cfg, prisms, n, grid, streets, sub)
	return out


## The prism indices of `prisms` in key order (ties by index: CLAUDE.md rule 7).
static func key_order(prisms: Array[Dictionary]) -> PackedInt32Array:
	var ord: Array = []
	for n in prisms.size():
		ord.append([int(prisms[n]["key"]), n])
	ord.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var out := PackedInt32Array()
	for e in ord:
		out.append(int(e[1]))
	return out


## Lot (Vector2i) -> PackedInt32Array of the prisms whose footprint box covers it.
static func lot_grid(cfg: CityConfig, prisms: Array[Dictionary]) -> Dictionary:
	var g: Dictionary = {}
	for n in prisms.size():
		var bb: Rect2 = box_of(prisms[n]["poly"])
		var a: Vector2 = CityIsoCamera.world_to_lot(cfg, Vector3(bb.position.x, 0.0, bb.position.y))
		var b: Vector2 = CityIsoCamera.world_to_lot(cfg, Vector3(bb.end.x, 0.0, bb.end.y))
		for y in range(int(floor(a.y)), int(floor(b.y)) + 1):
			for x in range(int(floor(a.x)), int(floor(b.x)) + 1):
				var k := Vector2i(x, y)
				if not g.has(k):
					g[k] = PackedInt32Array()
				var arr: PackedInt32Array = g[k]
				arr.append(n)
				g[k] = arr
	return g


## The spec of prism `n` (see `specs`), its picks from generator seed `sub`.
static func spec_of(cfg: CityConfig, prisms: Array[Dictionary], n: int, grid: Dictionary, streets: Dictionary, sub: int) -> Dictionary:
	var pr: Dictionary = prisms[n]
	var r := RandomNumberGenerator.new()
	r.seed = sub
	var mb: float = cfg.fr_m_per_bu
	var h_m: float = float(pr["h"]) * mb
	var fp_m2: float = absf(area_of(pr["poly"])) * mb * mb
	# the picks, always all of them and always in this order (one building's draws never depend on its type)
	var p_office: float = r.randf()
	var p_retail: float = r.randf()
	var flat_bays: int = r.randi_range(cfg.fr_flat_bays.x, cfg.fr_flat_bays.y)
	var p_half: float = r.randf()
	var two_win: int = 1 if r.randf() < 0.5 else 0
	var shop_bays: int = r.randi_range(1, maxi(cfg.fr_shop_bays_max, 1))
	var seed24: int = r.randi() & SEED_MASK
	var type: int = building_type(cfg, pr, h_m, fp_m2, p_office)
	var fc: Dictionary = face_classes(cfg, prisms, n, grid, streets)
	var faces: PackedInt32Array = fc["cls"]
	var retail: bool = (type == TYPE_RES or type == TYPE_OFFICE) and faces.has(FACE_FRONT) and p_retail < cfg.fr_retail_share
	return {"type": type, "retail": retail, "seed": seed24, "faces": faces, "party_top": fc["party_top"],
		"flat_bays": flat_bays, "office_half": 1 if p_half < cfg.fr_office_half_share else 0, "two_win": two_win,
		"shop_bays": shop_bays, "stair_dir": stair_dir(type, faces, floors(cfg, type, float(pr["h"]), retail)["n"])}


## The type of prism `pr` (FACADE_RULES A1) `h_m` tall on `fp_m2`; `pick` its seeded office draw.
static func building_type(cfg: CityConfig, pr: Dictionary, h_m: float, fp_m2: float, pick: float) -> int:
	var terr: String = String(pr.get("terr", &""))
	if bool(pr.get("hq", false)) or (CityMeshKit.TERR_CORPS.has(StringName(terr)) and h_m >= cfg.fr_corp_min_h_m):
		return TYPE_CORP
	if h_m <= cfg.fr_ind_max_h_m and (cfg.fr_ind_terrs.has(terr) or fp_m2 >= cfg.fr_ind_min_fp_m2):
		return TYPE_IND
	if h_m >= cfg.fr_office_min_h_m and pick < cfg.fr_office_share:
		return TYPE_OFFICE
	return TYPE_RES


## The class of each of prism `n`'s four world-direction faces (DIRS order) and, for a party wall, the neighbour's top
## (BU, world y; 0 elsewhere): {"cls": PackedInt32Array, "party_top": PackedFloat32Array}. A party wall when another prism
## stands within fr_party_gap_m of the face's middle; a front when a street lot lies within fr_front_max_m; the face opposite
## the main front (the longest, ties by direction index) is the rear; the rest are sides.
static func face_classes(cfg: CityConfig, prisms: Array[Dictionary], n: int, grid: Dictionary, streets: Dictionary) -> Dictionary:
	var bb: Rect2 = box_of(prisms[n]["poly"])
	var c: Vector2 = bb.get_center()
	var half: Vector2 = bb.size * 0.5
	var gap: float = cfg.fr_party_gap_m / cfg.fr_m_per_bu
	var reach: float = cfg.fr_front_max_m / cfg.fr_m_per_bu
	var cls := PackedInt32Array([FACE_SIDE, FACE_SIDE, FACE_SIDE, FACE_SIDE])
	var tops := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var front_len: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	for d in DIRS.size():
		var dv: Vector2 = DIRS[d]
		var edge: float = absf(dv.x) * half.x + absf(dv.y) * half.y
		var mid: Vector2 = c + dv * edge
		var top: float = neighbour_top(cfg, prisms, n, grid, mid + dv * gap)
		if top > 0.0:
			cls[d] = FACE_PARTY
			tops[d] = top
			continue
		var step: float = cfg.lot_bu * 0.5
		var t: float = step * 0.5
		while t <= reach:
			var lot: Vector2 = CityIsoCamera.world_to_lot(cfg, Vector3(mid.x + dv.x * t, 0.0, mid.y + dv.y * t))
			if streets.has(Vector2i(int(floor(lot.x)), int(floor(lot.y)))):
				cls[d] = FACE_FRONT
				front_len[d] = absf(dv.y) * bb.size.x + absf(dv.x) * bb.size.y
				break
			t += step
	var main: int = -1
	for d in DIRS.size():
		if front_len[d] >= 0.0 and (main < 0 or front_len[d] > front_len[main]):
			main = d
	if main >= 0:
		var opp: int = main ^ 1
		if cls[opp] == FACE_SIDE:
			cls[opp] = FACE_REAR
	return {"cls": cls, "party_top": tops}


## The top (BU, world y) of the tallest other prism whose footprint holds world point `p` (x, z); 0 when none.
static func neighbour_top(cfg: CityConfig, prisms: Array[Dictionary], n: int, grid: Dictionary, p: Vector2) -> float:
	var lot: Vector2 = CityIsoCamera.world_to_lot(cfg, Vector3(p.x, 0.0, p.y))
	var cand: Variant = grid.get(Vector2i(int(floor(lot.x)), int(floor(lot.y))))
	if cand == null:
		return 0.0
	var best: float = 0.0
	for m: int in cand:
		if m == n:
			continue
		if Geometry2D.is_point_in_polygon(p, prisms[m]["poly"]):
			best = maxf(best, float(prisms[m]["y0"]) + float(prisms[m]["h"]))
	return best


## The face (direction index) whose bay column carries the lit stair core: the first rear, else the first side, of a
## residential tower (over 7 floors) or an office; NO_DIR otherwise.
static func stair_dir(type: int, faces: PackedInt32Array, n_floors: int) -> int:
	if not ((type == TYPE_RES and n_floors > 7) or type == TYPE_OFFICE):
		return NO_DIR
	for want in [FACE_REAR, FACE_SIDE]:
		for d in faces.size():
			if faces[d] == want:
				return d
	return NO_DIR


## The storeys of a `type` building `h` BU tall (retail ground floor or not): {"ground", "storey", "crown" (BU), "n" (floors
## over the ground storey)}. The height left over goes to the crown, never to a part storey.
static func floors(cfg: CityConfig, type: int, h: float, retail: bool) -> Dictionary:
	var k: float = 1.0 / cfg.fr_m_per_bu
	var ground: float = (cfg.fr_ground_retail_m if retail else cfg.fr_ground_m[type]) * k
	var storey: float = cfg.fr_storey_m[type] * k
	var crown: float = cfg.fr_crown_m[type] * k
	var n: int = maxi(int(floor((h - ground - crown) / storey)), 0)
	return {"ground": ground, "storey": storey, "crown": crown, "n": n}


## The bays of a `type` face `L` BU long: {"pier" (BU), "n", "w" (BU each)}. Equal bays between the corner piers.
static func bays(cfg: CityConfig, type: int, L: float) -> Dictionary:
	var k: float = 1.0 / cfg.fr_m_per_bu
	var pier: float = minf(cfg.fr_pier_m[type] * k, L * 0.25)
	var clear: float = L - pier * 2.0
	var n: int = maxi(int(round(clear / (cfg.fr_bay_m[type] * k))), 1)
	return {"pier": pier, "n": n, "w": clear / float(n)}


## The occupancy unit of bay `bi` (of `n`) on floor `fi` (-1 = the ground storey) of a `type` building: a residential
## flat of `flat_bays` bays, an office half floor (`office_half` 1) or floor, a corp floor, the industrial volume; on a
## retail ground storey the shop unit of `shop_bays` bays (`retail_ground`).
static func unit_of(type: int, fi: int, bi: int, n: int, flat_bays: int, office_half: int, shop_bays: int, retail_ground: bool) -> int:
	if retail_ground:
		return bi / maxi(shop_bays, 1)
	match type:
		TYPE_RES:
			return bi / maxi(flat_bays, 1)
		TYPE_OFFICE:
			return (1 if bi * 2 >= n else 0) if office_half == 1 else 0
	return 0


## Share of `row`'s units lit at `hour` (CityConfig fr_occ / fr_occ_hours; linear between the band centres, flat outside).
static func occupancy(cfg: CityConfig, row: int, hour: float) -> float:
	var hs: PackedFloat32Array = cfg.fr_occ_hours
	var nb: int = hs.size()
	var base: int = row * nb
	if hour <= hs[0]:
		return cfg.fr_occ[base]
	for i in range(1, nb):
		if hour <= hs[i]:
			return lerpf(cfg.fr_occ[base + i - 1], cfg.fr_occ[base + i], (hour - hs[i - 1]) / (hs[i] - hs[i - 1]))
	return cfg.fr_occ[base + nb - 1]


## The unit draw (0..1) of unit `unit` on floor `fi` of face `dir` of a building with seed `seed`: lit when under the
## occupancy, so a later hour only ever puts lights out. The shader's fr_u (the same integer hash).
static func unit_u(seed: int, dir: int, fi: int, unit: int, salt: int = 0) -> float:
	var h: int = hash4(seed, dir + 8 * salt, fi + 1, unit)
	return float(h >> 8) / 16777216.0


## Whether a unit with draw `u` is lit at occupancy `occ` (times the view's quiet).
static func lit(u: float, occ: float) -> bool:
	return u < occ


## PCG hash of 32 bits (the shader's fr_pcg).
static func pcg(v: int) -> int:
	var state: int = (v * 747796405 + 2891336453) & MASK32
	var word: int = (((state >> ((state >> 28) + 4)) ^ state) * 277803737) & MASK32
	return ((word >> 22) ^ word) & MASK32


## The four-int hash of the units (the shader's fr_hash).
static func hash4(a: int, b: int, c: int, d: int) -> int:
	return pcg((a & MASK32) ^ pcg((b & MASK32) ^ pcg((c & MASK32) ^ pcg(d & MASK32))))


## The spec texture of `specs` (TEXELS RGBAF texels per building, TEX_W wide): texel 0 = (type + 8 * retail, seed,
## face classes c0 + 4 c1 + 16 c2 + 64 c3, flat_bays + 8 office_half + 16 two_win + 32 shop_bays + 128 stair_dir);
## texel 1 = the party walls' neighbour tops (BU) per direction.
static func pack(specs_: Array[Dictionary]) -> Image:
	var rows: int = maxi(int(ceil(float(specs_.size() * TEXELS) / float(TEX_W))), 1)
	var data := PackedFloat32Array()
	data.resize(TEX_W * rows * 4)
	for i in specs_.size():
		var s: Dictionary = specs_[i]
		if s.is_empty():
			continue
		var o: int = i * TEXELS * 4
		var f: PackedInt32Array = s["faces"]
		data[o] = float(int(s["type"]) + (8 if bool(s["retail"]) else 0))
		data[o + 1] = float(int(s["seed"]))
		data[o + 2] = float(f[0] + 4 * f[1] + 16 * f[2] + 64 * f[3])
		data[o + 3] = float(int(s["flat_bays"]) + 8 * int(s["office_half"]) + 16 * int(s["two_win"]) + 32 * int(s["shop_bays"]) + 128 * int(s["stair_dir"]))
		var t: PackedFloat32Array = s["party_top"]
		for d in 4:
			data[o + 4 + d] = t[d]
	return Image.create_from_data(TEX_W, rows, false, Image.FORMAT_RGBAF, data.to_byte_array())


## The world direction index (DIRS) of a face whose outward normal is `nrm` (x, z): the shader's fr_dir.
static func dir_of(nrm: Vector2) -> int:
	if absf(nrm.x) >= absf(nrm.y):
		return 0 if nrm.x > 0.0 else 1
	return 2 if nrm.y > 0.0 else 3


static func box_of(poly: PackedVector2Array) -> Rect2:
	var bb := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		bb = bb.expand(p)
	return bb


static func area_of(poly: PackedVector2Array) -> float:
	var a: float = 0.0
	for i in poly.size():
		var p: Vector2 = poly[i]
		var q: Vector2 = poly[(i + 1) % poly.size()]
		a += p.x * q.y - q.x * p.y
	return a * 0.5
