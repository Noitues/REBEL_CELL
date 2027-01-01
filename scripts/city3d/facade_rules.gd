class_name FacadeRules
extends RefCounted
## A-186 facade rules, procgen slice 1 (FACADE_RULES.md B1-B3; PROCGEN_REDESIGN S6 on today's prisms): the facade spec of
## every building of a city and the CPU twin of the building shader's rules path (shaders/city/facade_rules.gdshaderinc):
## the type (A1, a stopgap guess until slice 5 hands typed buildings), the class of each face (A2, sampled from the street
## lots until slice 5's parcels), the storeys (A3), the bays (A4) and the occupancy units lit over the time of night (A5).
## View data only: no game rule reads it.
##
## Seeds: the city's `RngStreams.CITY_FACADE_STREAM` root (`RngStreams.derive_seed`, never saved, never advancing another
## stream) and one sub-seed per building from (root, prism key) by an integer hash, so a building's facade depends on its
## key alone, never on the build order. Every per-building pick and every unit draw is that same integer hash (`hash4`),
## which the shader repeats bit for bit. Metres turn into BU through ONE field, CityConfig.fr_m_per_bu (procgen slice 0
## moves it into CityScaleConfig). Every other number is a CityConfig fr_* value.

## The street probe of a face steps this share of fr_front_max_m (5/12: 3 BU at the 7.2 BU reach, as the 6 BU lot probed).
const FRONT_PROBE_SHARE := 0.41667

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
## No stair-core face.
const NO_DIR := 4

## What a sample of a face is (`sample`): the shader draws the same.
const K_WALL := 0
const K_PIER := 1
const K_SLAB := 2
const K_MECH := 3
const K_WIN := 4
const K_SHOP := 5
const K_LOBBY := 6
const K_DOOR := 7
const K_CROWN := 8
const K_PARTY := 9
const K_SPANDREL := 10
const K_MULLION := 11
const K_RISER := 12
const K_FASCIA := 13
const K_ROLLER := 14

## Lit states of a window sample.
const DARK := 0
const LIT := 1
const CURTAIN := 2

## Texels per building in the spec texture and the texture's width.
const TEXELS := 3
const TEX_W := 2048

const MASK32 := 0xFFFFFFFF
const SEED_MASK := 0xFFFFFF

## Pick salts (the order of a building's picks is fixed by these, never by its type).
const P_OFFICE := 1
const P_RETAIL := 2
const P_FLAT := 3
const P_HALF := 4
const P_TWO := 5
const P_SHOP := 6
const P_SEED := 7
const P_MECH := 8


## The facade spec of every prism of `m` (index = prism index; see `spec_of`).
static func specs(cfg: CityConfig, m: CityModel) -> Array[Dictionary]:
	var prisms: Array[Dictionary] = m.prisms
	var out: Array[Dictionary] = []
	out.resize(prisms.size())
	var streets: Dictionary = {}
	for s in m.streets:
		streets[Vector2i(s["lot"])] = true
	var grid: Dictionary = lot_grid(cfg, prisms)
	var root: int = RngStreams.derive_seed(m.city_seed, RngStreams.CITY_FACADE_STREAM)
	for n in key_order(prisms):
		out[n] = spec_of(cfg, prisms, n, grid, streets, sub_seed(root, int(prisms[n]["key"])))
	return out


## The sub-seed of the building with key `key` under stream root `root` (32 bits).
static func sub_seed(root: int, key: int) -> int:
	return hash4(root & MASK32, (root >> 32) & MASK32, key & MASK32, (key >> 32) & MASK32)


## A building's pick `salt` (0..1) from its sub-seed `sub`.
static func pick(sub: int, salt: int) -> float:
	return float(hash4(sub, salt, 0x9E37, 0) >> 8) / 16777216.0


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
				var arr: PackedInt32Array = g.get(k, PackedInt32Array())
				arr.append(n)
				g[k] = arr
	return g


## The spec of prism `n` from its sub-seed `sub`: {type, retail, seed (24 bits, the shader's unit seed), faces
## (PackedInt32Array, DIRS order), party_top (PackedFloat32Array, BU world y), flat_bays, office_half, two_win, shop_bays,
## stair_dir, mech_every}.
static func spec_of(cfg: CityConfig, prisms: Array[Dictionary], n: int, grid: Dictionary, streets: Dictionary, sub: int) -> Dictionary:
	var pr: Dictionary = prisms[n]
	var mb: float = cfg.fr_m_per_bu
	var h_m: float = float(pr["h"]) * mb
	var fp_m2: float = absf(area_of(pr["poly"])) * mb * mb
	var type: int = building_type(cfg, pr, h_m, fp_m2, pick(sub, P_OFFICE))
	var fc: Dictionary = face_classes(cfg, prisms, n, grid, streets)
	var faces: PackedInt32Array = fc["cls"]
	var retail: bool = (type == TYPE_RES or type == TYPE_OFFICE) and faces.has(FACE_FRONT) and pick(sub, P_RETAIL) < cfg.fr_retail_share
	var fspan: int = cfg.fr_flat_bays.y - cfg.fr_flat_bays.x
	var fb: int = cfg.fr_flat_bays.x + mini(int(pick(sub, P_FLAT) * float(fspan + 1)), fspan)
	var smax: int = maxi(cfg.fr_shop_bays_max, 1)
	var shop: int = 1 + mini(int(pick(sub, P_SHOP) * float(smax)), smax - 1)
	var me: int = cfg.fr_mech_every[type]
	if type == TYPE_OFFICE:
		var mspan: int = cfg.fr_mech_office.y - cfg.fr_mech_office.x
		me = cfg.fr_mech_office.x + mini(int(pick(sub, P_MECH) * float(mspan + 1)), mspan)
	var nf: int = floors(cfg, type, float(pr["h"]), retail)["n"]
	return {"type": type, "retail": retail, "seed": hash4(sub, P_SEED, 0, 0) & SEED_MASK, "faces": faces,
		"party_top": fc["party_top"], "flat_bays": fb, "office_half": 1 if pick(sub, P_HALF) < cfg.fr_office_half_share else 0,
		"two_win": 1 if pick(sub, P_TWO) < cfg.fr_two_win_share else 0, "shop_bays": shop,
		"stair_dir": stair_dir(type, faces, nf, cfg.fr_stair_min_floors), "mech_every": me}


## The type of prism `pr` (FACADE_RULES A1) `h_m` tall on `fp_m2`; `p_office` its office pick.
static func building_type(cfg: CityConfig, pr: Dictionary, h_m: float, fp_m2: float, p_office: float) -> int:
	var terr: String = String(pr.get("terr", &""))
	if bool(pr.get("hq", false)) or (CityMeshKit.TERR_CORPS.has(StringName(terr)) and h_m >= cfg.fr_corp_min_h_m):
		return TYPE_CORP
	if h_m <= cfg.fr_ind_max_h_m and (cfg.fr_ind_terrs.has(terr) or fp_m2 >= cfg.fr_ind_min_fp_m2):
		return TYPE_IND
	if h_m >= cfg.fr_office_min_h_m and p_office < cfg.fr_office_share:
		return TYPE_OFFICE
	return TYPE_RES


## The class of each of prism `n`'s four world-direction faces (DIRS order) and, for a party wall, the neighbour's top
## (BU, world y; 0 elsewhere): {"cls", "party_top"}. A party wall when another prism stands within fr_party_gap_m of the
## face's middle; a front when a street lot lies within fr_front_max_m; the face opposite the main front (the longest, ties
## by direction index) is the rear; the rest are sides.
static func face_classes(cfg: CityConfig, prisms: Array[Dictionary], n: int, grid: Dictionary, streets: Dictionary) -> Dictionary:
	var bb: Rect2 = box_of(prisms[n]["poly"])
	var c: Vector2 = bb.get_center()
	var half: Vector2 = bb.size * 0.5
	var gap: float = cfg.fr_party_gap_m / cfg.fr_m_per_bu
	var reach: float = cfg.fr_front_max_m / cfg.fr_m_per_bu
	var cls := PackedInt32Array([FACE_SIDE, FACE_SIDE, FACE_SIDE, FACE_SIDE])
	var tops := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var front_len: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	# PG0: the street probe steps by metres (a share of the reach), not only by lots: a 36 BU lot is wider than the 7 BU reach.
	var step: float = minf(cfg.lot_bu * 0.5, reach * FRONT_PROBE_SHARE)
	for d in DIRS.size():
		var dv: Vector2 = DIRS[d]
		var mid: Vector2 = c + dv * (absf(dv.x) * half.x + absf(dv.y) * half.y)
		var top: float = neighbour_top(cfg, prisms, n, grid, mid + dv * gap)
		if top > 0.0:
			cls[d] = FACE_PARTY
			tops[d] = top
			continue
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
	if main >= 0 and cls[main ^ 1] == FACE_SIDE:
		cls[main ^ 1] = FACE_REAR
	return {"cls": cls, "party_top": tops}


## The top (BU, world y) of the tallest other prism whose footprint holds world point `p` (x, z); 0 when none.
static func neighbour_top(cfg: CityConfig, prisms: Array[Dictionary], n: int, grid: Dictionary, p: Vector2) -> float:
	var lot: Vector2 = CityIsoCamera.world_to_lot(cfg, Vector3(p.x, 0.0, p.y))
	var cand: Variant = grid.get(Vector2i(int(floor(lot.x)), int(floor(lot.y))))
	if cand == null:
		return 0.0
	var best: float = 0.0
	for m: int in cand:
		if m != n and Geometry2D.is_point_in_polygon(p, prisms[m]["poly"]):
			best = maxf(best, float(prisms[m]["y0"]) + float(prisms[m]["h"]))
	return best


## The face (DIRS index) whose bay column carries the lit stair core: the first rear, else the first side, of a
## residential building over `min_floors` floors or an office; NO_DIR otherwise.
static func stair_dir(type: int, faces: PackedInt32Array, n_floors: int, min_floors: int) -> int:
	if not ((type == TYPE_RES and n_floors > min_floors) or type == TYPE_OFFICE):
		return NO_DIR
	for want in [FACE_REAR, FACE_SIDE]:
		for d in faces.size():
			if faces[d] == want:
				return d
	return NO_DIR


## The storeys of a `type` building `h` BU tall: {"ground", "storey", "crown" (BU), "n" (floors over the ground storey),
## "top" (BU, where the crown starts)}. The height left over goes to the crown, never to a part storey.
static func floors(cfg: CityConfig, type: int, h: float, retail: bool) -> Dictionary:
	var k: float = 1.0 / cfg.fr_m_per_bu
	var ground: float = (cfg.fr_ground_retail_m if retail else cfg.fr_ground_m[type]) * k
	var storey: float = cfg.fr_storey_m[type] * k
	var crown: float = cfg.fr_crown_m[type] * k
	var n: int = maxi(int(floor((h - ground - crown) / storey)), 0)
	return {"ground": ground, "storey": storey, "crown": crown, "n": n, "top": ground + float(n) * storey}


## The bays of a `type` face `L` BU long: {"pier" (BU), "n", "w" (BU each)}. Equal bays between the corner piers.
static func bays(cfg: CityConfig, type: int, L: float) -> Dictionary:
	var k: float = 1.0 / cfg.fr_m_per_bu
	var pier: float = minf(cfg.fr_pier_m[type] * k, L * 0.25)
	var clear: float = L - pier * 2.0
	var n: int = maxi(int(round(clear / (cfg.fr_bay_m[type] * k))), 1)
	return {"pier": pier, "n": n, "w": clear / float(n)}


## Share of `row`'s units lit at `hour` (CityConfig fr_occ / fr_occ_hours: linear between the band centres, flat outside).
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


## The unit draw (0..1) of unit `unit` on floor `fi` (-1 = the ground storey) of face `dir` of a building with unit seed
## `seed`, pick `salt` (0 = lit, 1 = run length, 2 = run start, 3 = TV, 4 = brightness). Lit when under the occupancy, so a
## later hour only ever puts lights out. The shader's fr_u.
static func unit_u(seed: int, dir: int, fi: int, unit: int, salt: int = 0) -> float:
	return float(hash4(seed, dir + 8 * salt, fi + 1, unit) >> 8) / 16777216.0


## PCG hash of 32 bits (the shader's fr_pcg).
static func pcg(v: int) -> int:
	var state: int = (v * 747796405 + 2891336453) & MASK32
	var word: int = (((state >> ((state >> 28) + 4)) ^ state) * 277803737) & MASK32
	return ((word >> 22) ^ word) & MASK32


## The four-int hash (the shader's fr_hash).
static func hash4(a: int, b: int, c: int, d: int) -> int:
	return pcg((a & MASK32) ^ pcg((b & MASK32) ^ pcg((c & MASK32) ^ pcg(d & MASK32))))


## The CPU twin of the shader's fr_facade: what the rules draw at `along` (BU from the wall's start corner) and `z` (BU
## over the base) on a face `L` BU long of the building of `spec` (`h` BU tall) whose outward direction is `dir` (DIRS
## index), at `hour` with the view's `quiet`: {"kind" (K_*), "lit" (DARK / LIT / CURTAIN), "unit", "fi", "bi"}.
static func sample(cfg: CityConfig, spec: Dictionary, dir: int, L: float, h: float, along: float, z: float, hour: float, quiet: float = 1.0) -> Dictionary:
	var out := {"kind": K_WALL, "lit": DARK, "unit": -1, "fi": -2, "bi": -1}
	var cls: int = (spec["faces"] as PackedInt32Array)[dir]
	if cls == FACE_PARTY:
		out["kind"] = K_PARTY
		return out
	var type: int = int(spec["type"])
	var retail: bool = bool(spec["retail"])
	var seed: int = int(spec["seed"])
	var k: float = 1.0 / cfg.fr_m_per_bu
	var f: Dictionary = floors(cfg, type, h, retail)
	var b: Dictionary = bays(cfg, type, L)
	var pier: float = b["pier"]
	var nb: int = b["n"]
	var bw: float = b["w"]
	if along < pier or along > L - pier:
		out["kind"] = K_PIER
		return out
	var bi: int = clampi(int(floor((along - pier) / bw)), 0, nb - 1)
	var lu: float = along - pier - float(bi) * bw
	out["bi"] = bi
	if type == TYPE_IND:
		var c1: float = h - float(f["crown"])
		var c0: float = c1 - cfg.fr_win_m[TYPE_IND].y * k
		if cls == FACE_FRONT and z < cfg.fr_roller_h_m * k and lu > bw * 0.2 and lu < bw * 0.8:
			out["kind"] = K_ROLLER
			return out
		if z < c0 or z > c1 or absf(lu - bw * 0.5) > cfg.fr_win_m[TYPE_IND].x * k * 0.5:
			return out
		out["kind"] = K_WIN
		out["unit"] = 0
		out["lit"] = LIT if unit_u(seed, 0, 0, 0) < occupancy(cfg, TYPE_IND, hour) * quiet else DARK
		return out
	if z >= float(f["top"]):
		out["kind"] = K_CROWN
		return out
	var ground: float = f["ground"]
	var storey: float = f["storey"]
	var fi: int = -1 if z < ground else int(floor((z - ground) / storey))
	var lv: float = z if fi < 0 else z - ground - float(fi) * storey
	out["fi"] = fi
	if fi >= 0:
		if (type != TYPE_RES or cfg.fr_res_slab_lines) and lv < cfg.fr_slab_m * k:
			out["kind"] = K_SLAB
			return out
		var me: int = int(spec["mech_every"])
		if me > 0 and fi > 0 and (fi + 1) % me == 0:
			out["kind"] = K_MECH
			return out
	if fi < 0:
		if cls != FACE_FRONT:
			return out
		if retail:
			var sh: Vector3 = cfg.fr_shop_m * k
			if lv < sh.x:
				out["kind"] = K_RISER
				return out
			if lv > sh.y:
				if lv < sh.y + sh.z:
					out["kind"] = K_FASCIA
				return out
			if lu < cfg.fr_shop_post_m * k or lu > bw - cfg.fr_shop_post_m * k:
				out["kind"] = K_PIER
				return out
			var su: int = bi / int(spec["shop_bays"])
			out["kind"] = K_SHOP
			out["unit"] = su
			out["lit"] = LIT if unit_u(seed, dir, -1, su) < occupancy(cfg, ROW_RETAIL, hour) * quiet else DARK
			return out
		if type == TYPE_OFFICE or type == TYPE_CORP:
			var q: int = nb / 4
			if bi < q or bi > nb - 1 - q or lv > ground * cfg.fr_lobby_k:
				return out
			out["kind"] = K_LOBBY
			out["lit"] = LIT
			return out
		if bi != nb / 2 or absf(lu - bw * 0.5) > cfg.fr_door_m.x * k * 0.5 or lv > cfg.fr_door_m.y * k:
			return out
		out["kind"] = K_DOOR
		out["lit"] = LIT
		return out
	var win: Vector2 = cfg.fr_win_m[type] * k
	var sill: float = cfg.fr_sill_m[type] * k
	var mull: float = cfg.fr_mullion_m[type] * k
	if cls == FACE_REAR and type == TYPE_RES:
		win *= cfg.fr_rear_win_k
	if mull > 0.0:
		var m0: float = cfg.fr_col_m * k
		if not (lu > m0 and lu < bw - m0 and lv > sill and lv < sill + win.y):
			out["kind"] = K_SPANDREL
			return out
		var gw: float = bw - 2.0 * m0
		var mp: float = gw / maxf(round(gw / mull), 1.0)
		if fposmod(lu - m0, mp) < cfg.fr_mullion_w_m * k:
			out["kind"] = K_MULLION
			return out
	else:
		var two: bool = int(spec["two_win"]) == 1 and bw >= cfg.fr_two_win_min_bay_m * k
		var slot: float = bw * 0.5 if two else bw
		var ww: float = minf(win.x, slot * (cfg.fr_two_win_k if two else cfg.fr_one_win_k))
		var lx: float = fposmod(lu, slot)
		if not (absf(lx - slot * 0.5) < ww * 0.5 and lv > sill and lv < sill + win.y):
			return out
	out["kind"] = K_WIN
	var unit: int = 0
	if type == TYPE_RES:
		unit = bi / int(spec["flat_bays"])
	elif type == TYPE_OFFICE and int(spec["office_half"]) == 1:
		unit = 1 if bi * 2 >= nb else 0
	out["unit"] = unit
	if int(spec["stair_dir"]) == dir and bi == (1 if nb > 2 else 0):
		out["lit"] = LIT
		out["unit"] = -2
		return out
	var on: bool = unit_u(seed, dir, fi, unit) < occupancy(cfg, type, hour) * quiet
	if type == TYPE_RES:
		if on:
			var fb: int = int(spec["flat_bays"])
			var w: int = mini(fb, nb - unit * fb)  # the last flat of a face can be short of `flat_bays`
			var kl: int = mini(1 + int(unit_u(seed, dir, fi, unit, 1) * float(w)), w)
			var off: int = int(unit_u(seed, dir, fi, unit, 2) * float(w - kl + 1))
			var local: int = bi - unit * fb
			out["lit"] = LIT if local >= off and local < off + kl else CURTAIN
	else:
		out["lit"] = LIT if on else DARK
	return out


## The window-to-wall ratio of one face (direction 0) of the building of `spec`, `L` BU long and `h` BU tall: the share of
## samples on a `steps` x `steps` grid over the typical floors (ground storey to crown; industrial: the whole wall) that
## are glass (K_WIN).
static func wwr(cfg: CityConfig, spec: Dictionary, L: float, h: float, steps: int = 64) -> float:
	var type: int = int(spec["type"])
	var f: Dictionary = floors(cfg, type, h, bool(spec["retail"]))
	var z0: float = 0.0 if type == TYPE_IND else float(f["ground"])
	var z1: float = h if type == TYPE_IND else float(f["top"])
	var win: int = 0
	for i in steps:
		for j in steps:
			var s: Dictionary = sample(cfg, spec, 0, L, h, L * (float(i) + 0.5) / float(steps), z0 + (z1 - z0) * (float(j) + 0.5) / float(steps), 20.0)
			if int(s["kind"]) == K_WIN:
				win += 1
	return float(win) / float(steps * steps)


## The spec texture of `specs_` (TEXELS RGBAF texels per building, TEX_W wide): texel 0 = (type + 8 * retail, seed, face
## classes c0 + 4 c1 + 16 c2 + 64 c3, flat_bays + 8 office_half + 16 two_win + 32 shop_bays + 128 stair_dir); texel 1 = the
## party walls' neighbour tops (BU) per direction; texel 2 = (mech_every, 0, 0, 0).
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
		data[o + 8] = float(int(s["mech_every"]))
	return Image.create_from_data(TEX_W, rows, false, Image.FORMAT_RGBAF, data.to_byte_array())


## The spec read back from a packed texture (the shader's decode; tests).
static func unpack(img: Image, i: int) -> Dictionary:
	var a: Color = img.get_pixel((i * TEXELS) % TEX_W, (i * TEXELS) / TEX_W)
	var b: Color = img.get_pixel((i * TEXELS + 1) % TEX_W, (i * TEXELS + 1) / TEX_W)
	var c: Color = img.get_pixel((i * TEXELS + 2) % TEX_W, (i * TEXELS + 2) / TEX_W)
	var tr: int = int(a.r + 0.5)
	var fc: int = int(a.b + 0.5)
	var pk: int = int(a.a + 0.5)
	return {"type": tr % 8, "retail": tr >= 8, "seed": int(a.g + 0.5),
		"faces": PackedInt32Array([fc & 3, (fc >> 2) & 3, (fc >> 4) & 3, (fc >> 6) & 3]),
		"party_top": PackedFloat32Array([b.r, b.g, b.b, b.a]), "flat_bays": pk % 8, "office_half": (pk / 8) % 2,
		"two_win": (pk / 16) % 2, "shop_bays": (pk / 32) % 4, "stair_dir": (pk / 128) % 8, "mech_every": int(c.r + 0.5)}


## The world direction index (DIRS) of a face whose outward normal is `nrm` (x, z): the shader's fr_dir.
static func dir_of(nrm: Vector2) -> int:
	if absf(nrm.x) >= absf(nrm.y):
		return 0 if nrm.x > 0.0 else 1
	return 2 if nrm.y > 0.0 else 3


## INSTANCE_CUSTOM.y holding trim ink `trim` (0..15) and prism `index` (-1 = none): trim + 16 * (index + 1).
static func pack_index(trim: float, index: int) -> float:
	return trim + 16.0 * float(index + 1)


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
