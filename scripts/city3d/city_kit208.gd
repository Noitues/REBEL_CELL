class_name CityKit208
extends RefCounted
## Art city kit 1 (A-208 keyframe, RECIPE "A-208" sections 6, 7, 9, 10): the city's sign / clutter / life layer, as quads in the
## CityNeonKit quad format, drawn in the city's one neon mesh (and its additive haze mesh) by `CityView3D._build_neon`:
##   blades      blade signs on the street fronts of retail-ground buildings (dark box, neon caps and edge, stacked glyph blocks);
##   billboards  wall billboards on 4+ storey buildings and roof billboards on legs on low arterial buildings (backing, neon frame,
##               one abstract ad layout in two palette colours: logos, type, stripes; never a figure or a face, A-213);
##   holo        scanlined holo panels over corp towers and cbd office towers, and holo ads over the streets of wealthy blocks;
##   storefront  the lit band at the foot of every street front of a retail-ground building (shop bays, vacancies, a neon fascia,
##               awnings outside the corp precinct);
##   clutter     wall AC units, roof water tanks, antennas, dishes, cables, laundry lines and roof string lights, scaled by
##               clutter_k (poor = more clutter; none in the corp precinct);
##   beacon      amber / white aircraft beacons on tall roofs; the mast tips (`CityNeonKit.masts`) recoloured amber / white;
##   life        steam columns over roof vents and street manholes (additive, rising with `rc_time`: static under reduce motion).
##   street light  lamp pools under the post's streetlights, storefront spill onto the pavement and wet-road reflection streaks
##               (additive ground shapes in the haze mesh: modes 8 pool, 9 spill, 10 wet streak; never a real light).
## Pure and deterministic: every choice is a hash of the building's layout key (or the street lot) and a channel (no RNG). Numbers
## live in `CityKitConfigData` (`content/config/city/city_kit.tres`); each piece has its own switch, LOD floor and per-chunk cap.
## The PG5c placement guard holds: a wall item is skipped where the point just outside the wall lies in a neighbouring building.

const SALT := 20800
const PIECES: Array[StringName] = [&"blades", &"billboards", &"holo", &"storefront", &"clutter", &"beacon", &"life", &"lights", &"street_light"]
## The camera-facing axis of free-standing items (the raid camera sees the +x / +z walls) and the tangent across it.
const FACE_N := Vector3(0.70710678, 0.0, 0.70710678)
const FACE_T := Vector3(0.70710678, 0.0, -0.70710678)
## How far a wall normal may point away from +x / +z and still count as seen (CityNeonKit.FACING).
const FACING := 0.5
const STEAM_MODE := 6
const HOLO_MODE := 4
## The street light shapes (city_neon_haze.gdshader): a round pool, a spill falling off away from its wall, a wet streak.
const POOL_MODE := 8
const SPILL_MODE := 9
const WET_MODE := 10
## A-223.5 beacon glow sprite (city_neon_haze.gdshader mode 11: hot core, red halo, horizontal flare, blink).
const BEACON_MODE := 11
## Capped parts that are not pieces of their own (`_take`).
const CAP_PARTS: Array[StringName] = [&"pools", &"spill"]
## The kit sign mode (city_neon.gdshader `kit_sign`) and its kinds: blade, board (+ the AD_LAYOUTS index), string lights.
const SIGN_MODE := 7
const KIND_BLADE := 1
const KIND_BOARD := 2
const KIND_LIGHTS := 6
const RES_TYPES: Array[StringName] = [&"rowhouse", &"walkup", &"res_slab", &"res_tower"]


## The mast quads of `quads` (CityNeonKit.masts, "mast": true) with their tips in the beacon colour (A-223.5: red, bright; was RECIPE 6
## amber / white) and their shafts a dim neutral; the other quads untouched. Returns a new array (the inputs are not changed).
## S9e.1: `keep` (from `mast_keep`; null = every mast) names the buildings (prism indices) whose mast keeps a beacon; the other masts pass through unchanged.
static func recolour_beacons(kc: CityKitConfigData, quads: Array[Dictionary], keep: Variant = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for q: Dictionary in quads:
		if not bool(q.get("mast", false)) or kc.beacon_cols.is_empty() or (keep != null and not (keep as Dictionary).has(int(q.get("own", -1)))):
			out.append(q)
			continue
		var pts: Array = q["pts"]
		# The tip: the round 28 diamond (its second corner is its top) or the A-213 flat bar (hooks/city_neon_kit_mast_a213.patch: wider
		# than tall); the shaft is a tall thin quad.
		var tip := (pts[1] as Vector3).y > (pts[0] as Vector3).y + 0.01 or absf((pts[2] as Vector3).y - (pts[0] as Vector3).y) < (pts[1] as Vector3).distance_to(pts[0] as Vector3)
		var c := q.duplicate()
		var col: Color
		if tip:
			var p0: Vector3 = pts[0]
			var u := CityMeshKit.hash01(roundi(p0.x * 4.0), roundi(p0.z * 4.0), SALT + 1)
			col = kc.beacon_cols[mini(kc.beacon_cols.size() - 1, floori(u * kc.beacon_cols.size()))] * kc.beacon_gain
		else:
			col = kc.clutter_top * 1.6
		col.a = 1.0
		c["cols"] = [col, col, col, col]
		c["tip"] = tip
		out.append(c)
	return out


## S9e.1: the share `kc.beacon_share` of `cands` ({"id": int, "key": int, "h": float}) that keeps a beacon, as a set id -> true. Ranked by height
## plus `beacon_share_jitter_m` x a hash of the building key (the tallest keep theirs first, the skyline still reads), ties by key then id;
## the first ceil(share x n) win. Deterministic for the same candidates.
static func beacon_keep(kc: CityKitConfigData, cands: Array[Dictionary]) -> Dictionary:
	var out := {}
	var n := cands.size()
	if n == 0:
		return out
	var take := n if kc.beacon_share >= 1.0 else clampi(ceili(kc.beacon_share * float(n)), 0, n)
	var ranked: Array[Dictionary] = []
	for c: Dictionary in cands:
		ranked.append({"id": int(c["id"]), "key": int(c["key"]), "s": float(c["h"]) + kc.beacon_share_jitter_m * _u(int(c["key"]), 92)})
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["s"] != b["s"]:
			return float(a["s"]) > float(b["s"])
		return int(a["key"]) < int(b["key"]) or (int(a["key"]) == int(b["key"]) and int(a["id"]) < int(b["id"])))
	for i in take:
		out[int(ranked[i]["id"])] = true
	return out


## S9e.1: `beacon_keep` over the masts of `prisms` (CityNeonKit.masts: one per tall building); the set holds prism indices (the masts' "own").
static func mast_keep(cfg: CityConfig, kc: CityKitConfigData, prisms: Array[Dictionary]) -> Dictionary:
	var cands: Array[Dictionary] = []
	var seen := {}
	for q: Dictionary in CityNeonKit.masts(cfg, prisms):
		var own := int(q.get("own", -1))
		if own < 0 or own >= prisms.size() or seen.has(own):
			continue
		seen[own] = true
		var pr: Dictionary = prisms[own]
		cands.append({"id": own, "key": int(pr["key"]), "h": float(pr["y0"]) + float(pr["h"])})
	return beacon_keep(kc, cands)


## The recoloured mast tips of `masts` (CityNeonKit.masts), each grown by `grow` round its centre and moved a little toward the
## camera, so they cover the view's own tips when the neon plan itself was not recoloured (the kit layer without build's hook line).
static func mast_overdraw(kc: CityKitConfigData, masts: Array[Dictionary], grow: float = 1.25, keep: Variant = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for q: Dictionary in recolour_beacons(kc, masts, keep):
		if not bool(q.get("tip", false)):
			continue
		var pts: Array = q["pts"]
		var c := Vector3.ZERO
		for p: Vector3 in pts:
			c += p
		c /= 4.0
		var np: Array = []
		for p: Vector3 in pts:
			np.append(c + (p - c) * grow + FACE_N * 0.05)
		q["pts"] = np
		q.erase("mast")
		q["cat"] = "kit_beacon"
		out.append(q)
	return out



## A-223.5: one glow sprite per mast of `masts` (CityNeonKit.masts: two crossed tip bars per mast), centred on the tip, its blink
## phase a hash of the mast's building key (`prisms[own]`). Haze quads (mode 11), cat "kit_beacon_glow".
static func beacon_glows(cfg: CityConfig, kc: CityKitConfigData, masts: Array[Dictionary], prisms: Array[Dictionary], keep: Variant = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if kc.beacon_cols.is_empty():
		return out
	var seen := {}
	for q: Dictionary in recolour_beacons(kc, masts, keep):
		if not bool(q.get("tip", false)):
			continue
		var c := Vector3.ZERO
		for p: Vector3 in q["pts"]:
			c += p
		c /= 4.0
		var k := Vector3i(roundi(c.x * 8.0), roundi(c.y * 8.0), roundi(c.z * 8.0))
		if seen.has(k):
			continue
		seen[k] = true
		var own := int(q.get("own", -1))
		var key: int = int(prisms[own]["key"]) if own >= 0 and own < prisms.size() else k.x * 7919 + k.z
		var col: Color = (q["cols"] as Array)[0]
		_glow(kc, out, own, c, col * (kc.beacon_glow_gain / maxf(kc.beacon_gain, 0.001)), key, 1.0 / cfg.fr_m_per_bu, kc.lod_px_beacon)
	return out


## A flat glow sprite in the screen plane (FACE_T across, up) centred on `c`: `beacon_glow_m` half-height, `beacon_flare` times as
## wide, CUSTOM0 = (half-height BU, least half-height px, flare, core share) for the haze shader's size floor and core.
## `lod_px`: the least screen px per BU at which it draws (the roof-corner glows drop out at map zoom, A-223.6).
static func _glow(kc: CityKitConfigData, out: Array[Dictionary], n: int, c: Vector3, col: Color, key: int, mb: float, lod_px: float) -> void:
	var r := kc.beacon_glow_m * mb
	var w := FACE_T * (r * kc.beacon_flare)
	var up := Vector3(0, r, 0)
	var o := c + FACE_N * (0.3 * mb)
	var q := _q([o - w - up, o + w - up, o + w + up, o - w + up], col, col, BEACON_MODE, lod_px, "kit_beacon_glow", n, _u(key, 91))
	q["ck"] = Color(r, kc.beacon_glow_min_px, kc.beacon_flare, kc.beacon_core_share)
	out.append(q)


## Every kit quad of the prisms `prisms` (S5 prisms only: a prism with no fields carries none), the street lots `streets`
## ({"lot", "traffic", "along_i", "along_j"}) and the terrain `ground(lot) -> BU`. Deterministic for the same inputs. `lamps`: the view's streetlights (lot space,
## `CityView3D.lamp_lots`) for the street light pools.
static func plan(cfg: CityConfig, kc: CityKitConfigData, prisms: Array[Dictionary], fields: CityBuildingFields, streets: Array, ground: Callable,
		city_seed: int, lamps: PackedVector2Array = PackedVector2Array()) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if fields == null or not kc.kit_on:
		return out
	var bl := fields.buildings
	var mb := 1.0 / cfg.fr_m_per_bu
	var by_lot := CityNeonKit._prisms_by_lot(prisms)
	var caps := {}
	var owners := PackedInt32Array()
	var roof_beacons: Array[Dictionary] = []  # S9e.1: {"id", "key", "h", "b"} of the roofs tall enough for corner beacons
	for n in prisms.size():
		var pr: Dictionary = prisms[n]
		var bid := int(pr.get("bid", -1))
		var poly: PackedVector2Array = pr["poly"]
		if bid < 0 or poly.size() != 4 or bl.type[bid] == CityBuildings.NONE:
			continue
		var o0 := out.size()
		_building_quads(cfg, kc, prisms, by_lot, n, pr, bid, bl, fields, caps, mb, out, roof_beacons)
		for i in range(o0, out.size()):
			owners.append(n)
	# S9e.1: only the kept share of the tall roofs carries corner beacons (beacon_keep), each owned by its building.
	var rk := beacon_keep(kc, roof_beacons)
	for rb: Dictionary in roof_beacons:
		var rid := int(rb["id"])
		if rk.has(rid):
			var ob := out.size()
			_beacons(kc, rid, rb["b"], mb, out)
			for i in range(ob, out.size()):
				owners.append(rid)
	var o1 := out.size()
	if kc.street_light_on and kc.pools_on:
		_pools(cfg, kc, prisms, by_lot, lamps, ground, city_seed, caps, mb, out)
	if kc.life_on:
		_manhole_steam(cfg, kc, prisms, by_lot, streets, ground, city_seed, caps, mb, out)
	for i in range(o1, out.size()):
		owners.append(-1)
	last_owner = owners
	return out


## PERF1: the index (in the planned prisms) of the building each quad of the last `plan` belongs to; -1 for the street's own
## (light pools, manhole steam). The view drops a hidden building's quads by it instead of planning again.
static var last_owner: PackedInt32Array = PackedInt32Array()


static func _building_quads(cfg: CityConfig, kc: CityKitConfigData, prisms: Array[Dictionary], by_lot: Dictionary, n: int, pr: Dictionary,
		bid: int, bl: CityBuildings, fields: CityBuildingFields, caps: Dictionary, mb: float, out: Array[Dictionary], roof_beacons: Array[Dictionary]) -> void:
	var b := _building(cfg, kc, fields, pr, bid)
	var chunk := _chunk_of(cfg, pr)
	if kc.storefront_on and int(pr["part"]) == 0 and bool(b["retail"]):
		_storefront(cfg, kc, prisms, by_lot, n, b, chunk, caps, mb, out)
	if kc.street_light_on and (kc.spill_on or kc.wet_on) and int(pr["part"]) == 0 and bool(b["retail"]):
		_spill(cfg, kc, prisms, by_lot, n, b, chunk, caps, mb, out)
	if kc.blades_on and int(pr["part"]) == 0 and bool(b["retail"]) and not bool(b["corp"]):
		_blades(cfg, kc, prisms, by_lot, n, b, chunk, caps, mb, out)
	var top := int(pr["part"]) == int(pr["parts_n"]) - 1
	if kc.billboards_on and top:
		_billboards(cfg, kc, prisms, by_lot, n, b, chunk, caps, mb, out)
	if kc.holo_on and top:
		_holo(cfg, kc, prisms, by_lot, n, b, chunk, caps, mb, out)
	if kc.clutter_on and not bool(b["corp"]):
		_clutter(cfg, kc, prisms, by_lot, n, b, chunk, caps, mb, top, out)
	if kc.beacon_on and top and float(b["h_m"]) >= kc.beacon_min_m:
		roof_beacons.append({"id": n, "key": int(b["key"]), "h": float(b["h_m"]), "b": b})  # S9e.1: drawn after the share pick in plan
	if kc.life_on and top and not bool(b["corp"]):
		_vent_steam(kc, n, b, chunk, caps, mb, out)


# --- building record ---------------------------------------------------------------------------

## The look record of prism `pr` (S5 building `bid`): key, type, land use, wealth, age, storeys, height (m), retail, corp, clutter_k,
## its footprint centre / polygon and wall heights (BU).
static func _building(cfg: CityConfig, kc: CityKitConfigData, f: CityBuildingFields, pr: Dictionary, bid: int) -> Dictionary:
	var bl := f.buildings
	var poly: PackedVector2Array = pr["poly"]
	var c := (poly[0] + poly[1] + poly[2] + poly[3]) * 0.25
	var w: float = f.wealth[bid]
	var b := {"key": int(pr["key"]), "bid": bid, "type": CityBuildingsConfigData.TYPES[bl.type[bid]],
		"land": CityZoneMap.LAND_USES[f.look_land_use[bid]], "wealth": w, "age": bl.age[bid], "storeys": bl.storeys[bid],
		"h_m": bl.h_m[bid], "retail": bl.retail_ground[bid] == 1, "corp": f.corp[bid] != &"", "corp_id": f.corp[bid],
		"ck": kc.clutter_k(w), "c": c, "poly": poly, "y0": float(pr["y0"]), "h": float(pr["h"]), "taper": float(pr.get("taper", 1.0)),
		"faces": _face_classes(f, bid)}
	b["walls"] = _seen_walls(b)
	return b


static func _face_classes(f: CityBuildingFields, bid: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for e in CityBuildingFields.FACES:
		out.append(int(f.face_class[bid * CityBuildingFields.FACES + e]))
	return out


## The chunk (CityConfig.chunk_lots squares of lots) of prism `pr`.
static func _chunk_of(cfg: CityConfig, pr: Dictionary) -> Vector2i:
	var cell: Rect2i = pr["cell"]
	var k := maxi(1, cfg.chunk_lots)
	return Vector2i(floori(float(cell.position.x) / k), floori(float(cell.position.y) / k))


## True (and counts it) while piece `piece` is under `cap` items in `chunk`.
static func _take(caps: Dictionary, piece: StringName, chunk: Vector2i, cap: int) -> bool:
	var i := PIECES.find(piece)
	if i < 0:
		i = PIECES.size() + CAP_PARTS.find(piece)
	var k := Vector3i(i, chunk.x, chunk.y)
	var n := int(caps.get(k, 0))
	if n >= cap:
		return false
	caps[k] = n + 1
	return true


static func _u(key: int, ch: int, e: int = 0) -> float:
	return CityMeshKit.hash01(key, SALT + ch, e)


static func _pick(cols: Array[Color], u: float) -> Color:
	if cols.is_empty():
		return Color(1, 1, 1)
	return cols[mini(cols.size() - 1, floori(u * cols.size()))]


## The seen walls of building record `b`: [{"e", "a", "b", "nrm", "len"}] (outward normal toward +x or +z).
static func _seen_walls(b: Dictionary) -> Array[Dictionary]:
	var poly: PackedVector2Array = b["poly"]
	var c: Vector2 = b["c"]
	var out: Array[Dictionary] = []
	for e in 4:
		var a := poly[e]
		var bb := poly[(e + 1) % 4]
		var nrm := (bb - a).orthogonal().normalized()
		if nrm.dot((a + bb) * 0.5 - c) < 0.0:
			nrm = -nrm
		if nrm.x < FACING and nrm.y < FACING:
			continue
		out.append({"e": e, "a": a, "b": bb, "nrm": nrm, "len": a.distance_to(bb)})
	return out


## Wall point `p` of building `b` pulled toward the centre by the taper at height `y` (BU, world).
static func _at_height(b: Dictionary, p: Vector2, y: float) -> Vector2:
	var yk := clampf((y - float(b["y0"])) / maxf(float(b["h"]), 0.001), 0.0, 1.0)
	var c: Vector2 = b["c"]
	return c + (p - c) * lerpf(1.0, float(b["taper"]), yk)


## Whether the wall of prism `n` at `mid` (outward `nrm`) is against a neighbour reaching height `y` (the PG5c guard).
static func _blocked(cfg: CityConfig, prisms: Array[Dictionary], by_lot: Dictionary, n: int, mid: Vector2, nrm: Vector2, y: float) -> bool:
	return CityNeonKit._inside_other(cfg, prisms, by_lot, mid + nrm * CityNeonKit.WALL_PROBE_BU, n, y)


# --- quad helpers ------------------------------------------------------------------------------

## A quad: 4 world points (bottom-left, bottom-right, top-right, top-left), emission `c0` at the bottom and `c1` at the top, the
## mode, a phase and the piece's LOD floor packed in the phase (`phase + 16 * round(lod_px * 10)`: city_neon.gdshader unpacks it).
static func _q(pts: Array, c0: Color, c1: Color, mode: int, lod_px: float, cat: String, own: int, phase: float = 0.0) -> Dictionary:
	c0.a = 1.0
	c1.a = 1.0
	return {"pts": pts, "cols": [c0, c0, c1, c1], "phase": pack_phase(phase, lod_px), "mode": mode, "cat": cat, "own": own}


## The phase channel carrying `phase` (0..1) and the LOD floor `lod_px` (screen px per BU).
static func pack_phase(phase: float, lod_px: float) -> float:
	return fposmod(phase, 1.0) * 0.999 + 16.0 * float(maxi(0, roundi(lod_px * 10.0)))


## The LOD floor (px per BU) packed in phase channel `ph`.
static func lod_of(ph: float) -> float:
	return floorf(ph / 16.0) * 0.1


## A vertical rectangle: origin `o`, horizontal unit axis `r`, from u0..u1 along it and v0..v1 up.
static func _rect(o: Vector3, r: Vector3, u0: float, u1: float, v0: float, v1: float) -> Array:
	return [o + r * u0 + Vector3(0, v0, 0), o + r * u1 + Vector3(0, v0, 0), o + r * u1 + Vector3(0, v1, 0), o + r * u0 + Vector3(0, v1, 0)]


## A horizontal rectangle at height `y` round (x, z) centre `c`, half sizes along x / z.
static func _flat(c: Vector2, y: float, hx: float, hz: float) -> Array:
	return [Vector3(c.x - hx, y, c.y - hz), Vector3(c.x + hx, y, c.y - hz), Vector3(c.x + hx, y, c.y + hz), Vector3(c.x - hx, y, c.y + hz)]


## A small box (top + the two seen sides) standing at (x, z) `c` from `y0`, sizes (BU) `sx` x `sy` (up) x `sz`.
static func _box(out: Array[Dictionary], kc: CityKitConfigData, c: Vector2, y0: float, sx: float, sy: float, sz: float, tone: float, lod: float, own: int) -> void:
	var top := kc.clutter_top * tone
	var side := kc.clutter_side * tone
	out.append(_q(_flat(c, y0 + sy, sx * 0.5, sz * 0.5), top, top, 0, lod, "kit_clutter", own))
	out.append(_q(_rect(Vector3(c.x + sx * 0.5, y0, c.y), Vector3(0, 0, 1), -sz * 0.5, sz * 0.5, 0.0, sy), side, side * 1.2, 0, lod, "kit_clutter", own))
	out.append(_q(_rect(Vector3(c.x, y0, c.y + sz * 0.5), Vector3(1, 0, 0), -sx * 0.5, sx * 0.5, 0.0, sy), side * 0.8, side, 0, lod, "kit_clutter", own))


# --- 1. blades ---------------------------------------------------------------------------------

static func _blades(cfg: CityConfig, kc: CityKitConfigData, prisms: Array[Dictionary], by_lot: Dictionary, n: int, b: Dictionary, chunk: Vector2i,
		caps: Dictionary, mb: float, out: Array[Dictionary]) -> void:
	if float(b["h_m"]) < kc.blade_min_h_m:
		return
	var key: int = b["key"]
	var y0: float = b["y0"]
	var top_y := y0 + float(b["h"]) - 0.3 * mb
	for wl: Dictionary in b["walls"]:
		var e: int = wl["e"]
		var cls: int = (b["faces"] as PackedInt32Array)[e]
		if cls < 0 or cls >= CityStreetsConfigData.CLASSES.size():
			continue
		var share := float(kc.blade_share.get(CityStreetsConfigData.CLASSES[cls], 0.0))
		if float(b["age"]) < kc.blade_old_age:
			share *= kc.blade_old_k
		if share <= 0.0:
			continue
		var len_m: float = float(wl["len"]) / mb
		var slots := floori(len_m / kc.blade_every_m)
		var nrm: Vector2 = wl["nrm"]
		var a: Vector2 = wl["a"]
		var bb: Vector2 = wl["b"]
		for s in slots:
			if _u(key, 1, e * 32 + s) >= share:
				continue
			var z0 := y0 + kc.blade_z0_m * mb
			var z1 := minf(z0 + lerpf(kc.blade_h_m.x, kc.blade_h_m.y, _u(key, 2, e * 32 + s)) * mb, top_y)
			if z1 - z0 < 2.0 * mb:
				continue
			var t := (float(s) + 0.5) / float(slots)
			var p := _at_height(b, a.lerp(bb, t), z0)
			if _blocked(cfg, prisms, by_lot, n, p, nrm, z1) or _blocked(cfg, prisms, by_lot, n, p + nrm * kc.blade_w_m * mb, nrm, z0):
				continue
			if not _take(caps, &"blades", chunk, kc.cap_blades):
				return
			_blade(kc, out, n, key, e * 32 + s, p, nrm, z0, z1, mb)


## One blade sign standing out of the wall at `p` along `nrm`, from z0 to z1 (BU): one mode-7 quad (kind 1) whose shader draws the
## dark box, the neon caps and outer edge and the stacked glyph blocks (`blade_glyph_m` pitch, `blade_glyph_gap` missing).
static func _blade(kc: CityKitConfigData, out: Array[Dictionary], n: int, key: int, slot: int, p: Vector2, nrm: Vector2, z0: float, z1: float, mb: float) -> void:
	var w := kc.blade_w_m * mb
	var r := Vector3(nrm.x, 0.0, nrm.y)
	var o := Vector3(p.x, 0.0, p.y) + r * (0.12 * mb)
	var col := _pick(kc.palette, _u(key, 3, slot))
	var k := kc.blade_gain
	var su := _u(key, 4, slot)
	if su < kc.blade_dead:
		k *= kc.dead_k
	elif su < kc.blade_dead + kc.blade_flicker:
		k *= kc.flicker_k
	var hgt := z1 - z0
	var q := _q(_rect(o, r, 0.0, w, z0, z1), col * k, col * k, SIGN_MODE, kc.lod_px_blade, "kit_blade", n, _u(key, 5, slot))
	q["ck"] = Color(0, 0, 0, KIND_BLADE)
	q["kp"] = Color(floorf((hgt - 0.44 * mb) / (kc.blade_glyph_m * mb)), kc.blade_glyph_gap, (0.22 * mb) / hgt, 0.0)
	out.append(q)


# --- 1b. billboards ----------------------------------------------------------------------------

static func _billboards(cfg: CityConfig, kc: CityKitConfigData, prisms: Array[Dictionary], by_lot: Dictionary, n: int, b: Dictionary, chunk: Vector2i,
		caps: Dictionary, mb: float, out: Array[Dictionary]) -> void:
	var key: int = b["key"]
	if bool(b["corp"]) and float(b["wealth"]) >= 0.9:
		return
	var y0: float = b["y0"]
	var h: float = b["h"]
	var storeys: int = b["storeys"]
	# Wall billboard: one per building, on its first seen street face wide enough to carry it. On a tower (`billboard_tower_storeys` up)
	# the board takes a share of the wall's width (`billboard_tower_share`, at most `billboard_tower_max_m`), so it still reads beside
	# 30-60 m wide facades.
	if storeys >= kc.billboard_min_storeys and _u(key, 20) < float(kc.billboard_wall_share.get(b["land"], kc.billboard_wall_share.get(&"_else", 0.0))):
		var aspect := lerpf(kc.billboard_aspect.x, kc.billboard_aspect.y, _u(key, 22))
		var tower := storeys >= kc.billboard_tower_storeys
		for wl: Dictionary in b["walls"]:
			var e: int = wl["e"]
			if (b["faces"] as PackedInt32Array)[e] == CityParcels.NONE:
				continue
			var wm := lerpf(kc.billboard_w_m.x, kc.billboard_w_m.y, _u(key, 21)) * mb
			if tower:
				wm = maxf(wm, minf(float(wl["len"]) * lerpf(kc.billboard_tower_share.x, kc.billboard_tower_share.y, _u(key, 21)), kc.billboard_tower_max_m * mb))
			var hm := wm * aspect
			var base := y0 + h * lerpf(kc.billboard_base.x, kc.billboard_base.y, _u(key, 23))
			if base + hm > y0 + h - 0.6 * mb:
				base = y0 + h - 0.6 * mb - hm
			if base < y0 + 0.5 * mb:
				continue
			var pa := _at_height(b, wl["a"], base + hm)
			var pb := _at_height(b, wl["b"], base + hm)
			var wlen := pa.distance_to(pb)
			if wlen < wm + 1.0 * mb:
				continue
			var mid := (pa + pb) * 0.5
			var nrm: Vector2 = wl["nrm"]
			if _blocked(cfg, prisms, by_lot, n, mid, nrm, base) or _blocked(cfg, prisms, by_lot, n, mid + (pb - pa).normalized() * wm * 0.5, nrm, base):
				continue
			if not _take(caps, &"billboards", chunk, kc.cap_billboards):
				break
			var r3 := Vector3(pb.x - pa.x, 0.0, pb.y - pa.y).normalized()
			var o := Vector3(mid.x, 0.0, mid.y) + Vector3(nrm.x, 0.0, nrm.y) * (0.1 * mb)
			_ad(kc, out, n, key, o, r3, Vector3(nrm.x, 0.0, nrm.y), wm, base, hm, kc.lod_px_billboard, "kit_billboard")
			break
	# Roof billboard on legs: low buildings on an arterial front.
	if storeys <= kc.billboard_roof_max_storeys and (b["faces"] as PackedInt32Array).has(1) and _u(key, 24) < kc.billboard_roof_share:
		var poly: PackedVector2Array = b["poly"]
		var c: Vector2 = b["c"]
		var span := INF
		for e in 4:
			span = minf(span, poly[e].distance_to(poly[(e + 1) % 4]))
		var wm := minf(lerpf(kc.billboard_w_m.x, kc.billboard_w_m.y, _u(key, 25)) * mb, span * float(b["taper"]) * 0.9)
		if wm < kc.billboard_w_m.x * 0.6 * mb:
			return
		var hm := wm * lerpf(kc.billboard_aspect.x, kc.billboard_aspect.y, _u(key, 26))
		var roof := y0 + h
		var leg := kc.billboard_roof_leg_m * mb
		if not _take(caps, &"billboards", chunk, kc.cap_billboards):
			return
		var o := Vector3(c.x, 0.0, c.y)
		var lw := 0.18 * mb
		for s: float in [-0.35, 0.35]:
			out.append(_q(_rect(o + FACE_T * (wm * s), FACE_T, -lw, lw, roof, roof + leg + hm * 0.5), kc.clutter_side, kc.clutter_side, 0, kc.lod_px_billboard, "kit_billboard", n))
		_ad(kc, out, n, key, o + FACE_N * (0.15 * mb), FACE_T, FACE_N, wm, roof + leg, hm, kc.lod_px_billboard, "kit_billboard")


## One ad board centred at `o` (x, z; y ignored) across unit axis `r`, facing `nrm`, `w` wide from `base` up `hh` (BU): one mode-7 quad
## (kinds 2-5, the AD_LAYOUTS order) whose shader draws the dark backing, the neon frame and the abstract layout in two palette colours.
static func _ad(kc: CityKitConfigData, out: Array[Dictionary], n: int, key: int, o: Vector3, r: Vector3, nrm: Vector3, w: float, base: float, hh: float,
		lod: float, cat: String) -> void:
	o.y = 0.0
	var c1 := _pick(kc.palette, _u(key, 30)) * kc.billboard_gain
	var c2 := _pick(kc.palette, fposmod(_u(key, 30) + 0.3 + 0.4 * _u(key, 31), 1.0)) * kc.billboard_gain
	var q := _q(_rect(o + nrm * 0.04, r, -w * 0.5, w * 0.5, base, base + hh), c1, c1, SIGN_MODE, lod, cat, n, _u(key, 32))
	q["ck"] = Color(c2.r, c2.g, c2.b, KIND_BOARD + CityKitConfigData.AD_LAYOUTS.find(ad_layout(key)))
	q["kp"] = Color(w / hh, 0.05 * minf(w, hh) / hh, 0.0, 0.0)
	out.append(q)


## The ad layout of building `key` (one of CityKitConfigData.AD_LAYOUTS).
static func ad_layout(key: int) -> StringName:
	var ls := CityKitConfigData.AD_LAYOUTS
	return ls[mini(ls.size() - 1, floori(_u(key, 36) * ls.size()))]


# --- 2. holo -----------------------------------------------------------------------------------

static func _holo(cfg: CityConfig, kc: CityKitConfigData, prisms: Array[Dictionary], by_lot: Dictionary, n: int, b: Dictionary, chunk: Vector2i,
		caps: Dictionary, mb: float, out: Array[Dictionary]) -> void:
	var key: int = b["key"]
	var typ: StringName = b["type"]
	var share := 0.0
	if typ == &"corp_tower" and bool(b["corp"]):
		share = kc.holo_corp
	elif typ in [&"office_tower", &"corp_tower"] and b["land"] == &"cbd":
		share = kc.holo_cbd
	var col := _pick(kc.palette, _u(key, 40))
	if bool(b["corp"]):
		var cc := Palette.corp_color(b["corp_id"])
		if not _is_red(cc):
			col = cc
	if share > 0.0 and _u(key, 41) < share and _take(caps, &"holo", chunk, kc.cap_holo):
		var c: Vector2 = b["c"]
		var w := lerpf(kc.holo_w_m.x, kc.holo_w_m.y, _u(key, 42)) * mb
		var hh := lerpf(kc.holo_h_m.x, kc.holo_h_m.y, _u(key, 43)) * mb
		var base := float(b["y0"]) + float(b["h"]) + kc.holo_gap_m * mb
		_holo_panel(kc, out, n, key, Vector3(c.x, 0.0, c.y), FACE_T, w, base, hh, col)
		return
	# Over-street holo ad by a wealthy building: a big panel standing out over its street front.
	if float(b["wealth"]) < kc.holo_street_min_wealth or _u(key, 44) >= kc.holo_street_share:
		return
	for wl: Dictionary in b["walls"]:
		var cls: int = (b["faces"] as PackedInt32Array)[int(wl["e"])]
		if cls < 1 or cls > kc.holo_street_class:
			continue
		var z0 := float(b["y0"]) + lerpf(kc.holo_street_z_m.x, kc.holo_street_z_m.y, _u(key, 45)) * mb
		var w := lerpf(kc.holo_w_m.x, kc.holo_w_m.y, _u(key, 46)) * mb
		var hh := w * 0.45
		if z0 + hh * 0.5 > float(b["y0"]) + float(b["h"]):
			continue
		var nrm: Vector2 = wl["nrm"]
		var mid := _at_height(b, (Vector2(wl["a"]) + Vector2(wl["b"])) * 0.5, z0)
		if _blocked(cfg, prisms, by_lot, n, mid, nrm, z0) or _blocked(cfg, prisms, by_lot, n, mid + nrm * w, nrm, z0):
			continue
		if not _take(caps, &"holo", chunk, kc.cap_holo):
			return
		var r := Vector3(nrm.x, 0.0, nrm.y)
		_holo_panel(kc, out, n, key, Vector3(mid.x, 0.0, mid.y) + r * (w * 0.5 + 0.6 * mb), r, w, z0, hh, col)
		return


## A holo panel centred at `o` across `r`, `w` wide from `base` up `hh`: the scanlined additive body (mode 4) and two neon side bars.
static func _holo_panel(kc: CityKitConfigData, out: Array[Dictionary], n: int, key: int, o: Vector3, r: Vector3, w: float, base: float, hh: float, col: Color) -> void:
	var hc := col * kc.holo_gain
	var ph := _u(key, 47)
	out.append(_q(_rect(o, r, -w * 0.5, w * 0.5, base, base + hh), hc, hc, HOLO_MODE, kc.lod_px_holo, "kit_holo", n, ph))
	var bw := w * 0.03
	for s: float in [-0.5, 0.5]:
		out.append(_q(_rect(o, r, w * s - bw, w * s + bw, base, base + hh), hc * 0.9, hc * 0.9, 0, kc.lod_px_holo, "kit_holo", n, ph))


## Whether colour `c` falls in the red band of the sheets (hue under 20 or over 345 degrees, saturation over 0.35).
static func _is_red(c: Color) -> bool:
	var hd := c.h * 360.0
	return c.s > 0.35 and (hd < 20.0 or hd > 345.0)


# --- 3. storefront -----------------------------------------------------------------------------

## The colour of shop bay `s` of wall `e` of building `key` (a vacancy: the dark backing), storefront gain included.
static func _bay_col(kc: CityKitConfigData, key: int, e: int, s: int) -> Color:
	var ch := e * 64 + s
	if _u(key, 50, ch) < kc.storefront_vacancy:
		return kc.backing * 2.0
	if _u(key, 51, ch) < kc.storefront_warm_share:
		return _pick(kc.fascia_warm, _u(key, 52, ch)) * kc.storefront_gain
	return _pick(kc.palette, _u(key, 53, ch)) * kc.storefront_gain


## True when shop bay `s` of wall `e` of building `key` stands empty (no light, no spill).
static func _vacant(kc: CityKitConfigData, key: int, e: int, s: int) -> bool:
	return _u(key, 50, e * 64 + s) < kc.storefront_vacancy


static func _storefront(cfg: CityConfig, kc: CityKitConfigData, prisms: Array[Dictionary], by_lot: Dictionary, n: int, b: Dictionary, chunk: Vector2i,
		caps: Dictionary, mb: float, out: Array[Dictionary]) -> void:
	var key: int = b["key"]
	var y0: float = b["y0"]
	if float(b["h"]) < kc.storefront_fascia_m.y * mb + 0.5 * mb:
		return
	var lod := kc.lod_px_storefront
	for wl: Dictionary in b["walls"]:
		var e: int = wl["e"]
		var cls: int = (b["faces"] as PackedInt32Array)[e]
		if cls < 1 or cls >= CityStreetsConfigData.CLASSES.size() or CityStreetsConfigData.CLASSES[cls] == &"stair":
			continue
		var nrm: Vector2 = wl["nrm"]
		var a: Vector2 = wl["a"]
		var bb: Vector2 = wl["b"]
		if _blocked(cfg, prisms, by_lot, n, (a + bb) * 0.5, nrm, y0 + 1.0 * mb):
			continue
		if not _take(caps, &"storefront", chunk, kc.cap_storefront):
			return
		var r := Vector3(bb.x - a.x, 0.0, bb.y - a.y).normalized()
		var wlen: float = wl["len"]
		var o := Vector3(a.x, 0.0, a.y) + Vector3(nrm.x, 0.0, nrm.y) * (0.1 * mb)
		var bays := maxi(1, roundi(wlen / mb / kc.storefront_bay_m))
		var bw := wlen / float(bays)
		var mull := minf(0.25 * mb, bw * 0.1)
		for s in bays:
			var u := _u(key, 50, e * 64 + s)
			var col := _bay_col(kc, key, e, s)
			out.append(_q(_rect(o, r, bw * s + mull, bw * (s + 1) - mull, y0 + kc.storefront_band_m.x * mb, y0 + kc.storefront_band_m.y * mb),
				col, col * 0.65, 0, lod, "kit_store", n, u))
		var fc := _pick(kc.palette, _u(key, 54, e)) * kc.storefront_gain
		out.append(_q(_rect(o, r, mull, wlen - mull, y0 + kc.storefront_fascia_m.x * mb, y0 + kc.storefront_fascia_m.y * mb), fc, fc, 0, lod, "kit_store", n))
		if not bool(b["corp"]) and _u(key, 55, e) < kc.awning_share:
			var ac := _pick(kc.awning_cols, _u(key, 56, e)) * 0.45
			var d := Vector3(nrm.x, 0.0, nrm.y) * (kc.awning_depth_m * mb)
			var ya := y0 + kc.storefront_band_m.y * mb + 0.1 * mb
			var p0 := o + r * mull
			var p1 := o + r * (wlen - mull)
			out.append(_q([p0 + d + Vector3(0, ya - 0.35 * mb, 0), p1 + d + Vector3(0, ya - 0.35 * mb, 0), p1 + Vector3(0, ya + 0.15 * mb, 0), p0 + Vector3(0, ya + 0.15 * mb, 0)],
				ac, ac * 1.3, 0, lod, "kit_store", n))


# --- 3b. street light ---------------------------------------------------------------------------

## Storefront spill and wet streaks of building `b`'s street fronts (the storefront piece's walls and bay colours, on or off).
static func _spill(cfg: CityConfig, kc: CityKitConfigData, prisms: Array[Dictionary], by_lot: Dictionary, n: int, b: Dictionary, chunk: Vector2i,
		caps: Dictionary, mb: float, out: Array[Dictionary]) -> void:
	var key: int = b["key"]
	var y := float(b["y0"]) + kc.street_lift_bu
	var lod := kc.lod_px_street
	for wl: Dictionary in b["walls"]:
		var e: int = wl["e"]
		var cls: int = (b["faces"] as PackedInt32Array)[e]
		if cls < 1 or cls >= CityStreetsConfigData.CLASSES.size() or CityStreetsConfigData.CLASSES[cls] == &"stair":
			continue
		var nrm: Vector2 = wl["nrm"]
		var a: Vector2 = wl["a"]
		var bb: Vector2 = wl["b"]
		if _blocked(cfg, prisms, by_lot, n, (a + bb) * 0.5, nrm, float(b["y0"]) + 1.0 * mb):
			continue
		if not _take(caps, &"spill", chunk, kc.cap_spill):
			return
		var r := Vector3(bb.x - a.x, 0.0, bb.y - a.y).normalized()
		var nv := Vector3(nrm.x, 0.0, nrm.y)
		var wlen: float = wl["len"]
		var o := Vector3(a.x, y, a.y) + nv * (0.1 * mb)
		var bays := maxi(1, roundi(wlen / mb / kc.storefront_bay_m))
		var bw := wlen / float(bays)
		var d := nv * (kc.spill_depth_m * mb)
		for s in bays:
			if _vacant(kc, key, e, s):
				continue
			var col := _bay_col(kc, key, e, s)
			var p0 := o + r * (bw * s)
			var p1 := o + r * (bw * (s + 1))
			if kc.spill_on:
				var sc := col * kc.spill_gain
				out.append(_q([p0, p1, p1 + d, p0 + d], sc, sc, SPILL_MODE, lod, "kit_spill", n, _u(key, 57, e * 64 + s)))
			if kc.wet_on and _u(key, 58, e * 64 + s) < kc.wet_bay_share:
				_wet(kc, out, n, (p0 + p1) * 0.5 + nv * (0.3 * mb), kc.storefront_band_m.y * mb, col * kc.wet_gain, _u(key, 59, e * 64 + s), mb)


## Lamp pools (and their wet streaks) under the streetlights `lamps` (lot space), `pool_share` of them, outside every building.
static func _pools(cfg: CityConfig, kc: CityKitConfigData, prisms: Array[Dictionary], by_lot: Dictionary, lamps: PackedVector2Array, ground: Callable,
		city_seed: int, caps: Dictionary, mb: float, out: Array[Dictionary]) -> void:
	var rr := kc.pool_r_m * mb
	var pc := kc.pool_col * kc.pool_gain
	pc.a = 1.0
	for l in lamps:
		var li := Vector2i(roundi(l.x * 8.0), roundi(l.y * 8.0))
		if CityMeshKit.hash01(li.x * 92821 + li.y, city_seed, SALT + 120) >= kc.pool_share:
			continue
		var w := CityIsoCamera.lot_to_world(cfg, l)
		var g := float(ground.call(l))
		if CityNeonKit._inside_other(cfg, prisms, by_lot, Vector2(w.x, w.z), -1, g + 0.5):
			continue
		var chunk := Vector2i(floori(l.x / maxi(1, cfg.chunk_lots)), floori(l.y / maxi(1, cfg.chunk_lots)))
		if not _take(caps, &"pools", chunk, kc.cap_pools):
			continue
		var c := Vector3(w.x, g + kc.street_lift_bu, w.z)
		out.append(_q([c + Vector3(-rr, 0, -rr), c + Vector3(rr, 0, -rr), c + Vector3(rr, 0, rr), c + Vector3(-rr, 0, rr)], pc, pc, POOL_MODE,
			kc.lod_px_street, "kit_pool", -1, CityMeshKit.hash01(li.x, li.y, SALT + 121)))
		if kc.wet_on:
			var wc := kc.pool_col * kc.wet_gain
			wc.a = 1.0
			_wet(kc, out, -1, c, kc.wet_lamp_h_m * mb, wc, CityMeshKit.hash01(li.x, li.y, SALT + 122), mb)


## A wet-road reflection streak of a light `h` high standing over ground point `p`: a ground quad from `p` toward the camera
## (FACE_N), `wet_len_k * h` long and `wet_w_m` wide, falling off and broken up along its length in the haze shader (mode 10).
static func _wet(kc: CityKitConfigData, out: Array[Dictionary], n: int, p: Vector3, h: float, col: Color, ph: float, mb: float) -> void:
	var hw := FACE_T * (kc.wet_w_m * mb * 0.5)
	var ln := FACE_N * (kc.wet_len_k * h)
	var q := Vector3(p.x, p.y + 0.01, p.z)
	col.a = 1.0
	out.append(_q([q - hw, q + hw, q + hw + ln, q - hw + ln], col, col, WET_MODE, kc.lod_px_street, "kit_wet", n, ph))


# --- 4. clutter--------------------------------------------------------------------------------

static func _clutter(cfg: CityConfig, kc: CityKitConfigData, prisms: Array[Dictionary], by_lot: Dictionary, n: int, b: Dictionary, chunk: Vector2i,
		caps: Dictionary, mb: float, top: bool, out: Array[Dictionary]) -> void:
	var ck: float = b["ck"]
	var key: int = b["key"]
	var y0: float = b["y0"]
	var h: float = b["h"]
	var lod := kc.lod_px_clutter
	# Wall AC units under the windows of the poorer homes (one cap item per building, at most `ac_max` units).
	if ck > 0.0 and (RES_TYPES.has(b["type"]) or b["land"] == &"informal") and float(b["h_m"]) >= kc.wall_ac_min_h_m:
		var placed := 0
		for wl: Dictionary in b["walls"]:
			var e: int = wl["e"]
			var nrm: Vector2 = wl["nrm"]
			var bays := floori(float(wl["len"]) / mb / kc.ac_bay_m)
			var floors := maxi(1, floori(h / mb / 3.2) - 1)
			if bays <= 0 or placed >= kc.ac_max:
				continue
			for f in floors:
				for s in bays:
					if placed >= kc.ac_max or _u(key, 60, (e * 64 + f) * 64 + s) >= kc.ac_per_bay * ck:
						continue
					var y := y0 + (float(f) + 1.0) * 3.2 * mb + 0.2 * mb
					if y + 1.0 * mb > y0 + h:
						continue
					if placed == 0 and (_blocked(cfg, prisms, by_lot, n, (Vector2(wl["a"]) + Vector2(wl["b"])) * 0.5, nrm, y0 + h * 0.5) or not _take(caps, &"clutter", chunk, kc.cap_clutter)):
						return
					var p := _at_height(b, Vector2(wl["a"]).lerp(Vector2(wl["b"]), (float(s) + 0.5) / float(bays)), y) + nrm * (0.4 * mb)
					_box(out, kc, p, y, 1.0 * mb, 0.9 * mb, 1.0 * mb, 1.1, lod, n)
					placed += 1
	if not top:
		return
	var poly: PackedVector2Array = b["poly"]
	var c: Vector2 = b["c"]
	var tp: float = b["taper"]
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in poly:
		var pt := c + (p - c) * tp
		lo = lo.min(pt)
		hi = hi.max(pt)
	if hi.x - lo.x < kc.roof_min_side_m * mb or hi.y - lo.y < kc.roof_min_side_m * mb:
		return
	var roof := y0 + h
	var inset := 1.2 * mb
	var spot := func(ch: int) -> Vector2:
		return Vector2(lerpf(lo.x + inset, hi.x - inset, _u(key, ch, 0)), lerpf(lo.y + inset, hi.y - inset, _u(key, ch, 1)))
	# Every roof item takes one of the chunk's clutter slots (the string lights have their own cap).
	if _u(key, 61) < kc.tank_share * maxf(ck, kc.tank_floor_k):
		var tc: Vector2 = spot.call(62)
		if Geometry2D.is_point_in_polygon(tc, poly) and _take(caps, &"clutter", chunk, kc.cap_clutter):
			var tone: float = [0.9, 1.25, 1.0][floori(_u(key, 63) * 3.0) % 3]
			for lx: float in [-0.9, 0.9]:
				out.append(_q(_rect(Vector3(tc.x + lx * mb, 0, tc.y + lx * mb), FACE_T, -0.08 * mb, 0.08 * mb, roof, roof + 1.3 * mb), kc.clutter_side, kc.clutter_side, 0, lod, "kit_clutter", n))
			_box(out, kc, tc, roof + 1.3 * mb, 2.4 * mb, 2.6 * mb, 2.4 * mb, tone, lod, n)
	if ck > 0.0 and _u(key, 64) < kc.antenna_share * ck and _take(caps, &"clutter", chunk, kc.cap_clutter):
		var ac: Vector2 = spot.call(65)
		var ah := lerpf(4.0, 7.0, _u(key, 66)) * mb
		out.append(_q(_rect(Vector3(ac.x, 0, ac.y), FACE_T, -0.06 * mb, 0.06 * mb, roof, roof + ah), kc.clutter_top * 1.4, kc.clutter_top * 1.4, 0, lod, "kit_clutter", n))
		out.append(_q(_rect(Vector3(ac.x, 0, ac.y), FACE_T, -0.6 * mb, 0.6 * mb, roof + ah * 0.7, roof + ah * 0.7 + 0.08 * mb), kc.clutter_top * 1.4, kc.clutter_top * 1.4, 0, lod, "kit_clutter", n))
	if ck > 0.0 and _u(key, 67) < kc.dish_share * ck and _take(caps, &"clutter", chunk, kc.cap_clutter):
		var dc: Vector2 = spot.call(68)
		var dr := 0.6 * mb
		var dt := kc.clutter_top * 2.2
		out.append(_q([Vector3(dc.x - dr, roof + 0.4 * mb, dc.y), Vector3(dc.x, roof + 0.4 * mb, dc.y - dr), Vector3(dc.x + dr * 0.7, roof + 1.6 * mb, dc.y + dr * 0.7), Vector3(dc.x - dr * 0.2, roof + 1.7 * mb, dc.y + dr * 0.9)],
			dt, dt, 0, lod, "kit_clutter", n))
	if ck > 0.0 and _u(key, 69) < kc.laundry_share * ck and _take(caps, &"clutter", chunk, kc.cap_clutter):
		_laundry(kc, out, n, key, spot.call(70), roof, mb)
	if ck > 0.0 and _u(key, 71) < kc.cable_share * ck and _take(caps, &"clutter", chunk, kc.cap_clutter):
		_cable(cfg, kc, out, prisms, by_lot, n, b, roof, mb)
	if kc.lights_on and _u(key, 72) < kc.roof_lights_share * maxf(ck, kc.roof_lights_floor_k) and _take(caps, &"lights", chunk, kc.cap_lights):
		_roof_lights(kc, out, n, key, poly, c, tp, roof, mb)


## A laundry line on the roof: two poles, a sagging line and 3-8 cloths in the cloth colours.
static func _laundry(kc: CityKitConfigData, out: Array[Dictionary], n: int, key: int, at: Vector2, roof: float, mb: float) -> void:
	var lod := kc.lod_px_clutter
	var half := 2.2 * mb
	var o := Vector3(at.x, 0, at.y)
	var y := roof + 2.4 * mb
	for s: float in [-half, half]:
		out.append(_q(_rect(o + FACE_T * s, FACE_T, -0.05 * mb, 0.05 * mb, roof, y), kc.clutter_side, kc.clutter_side, 0, lod, "kit_clutter", n))
	out.append(_q(_rect(o, FACE_T, -half, half, y - 0.3 * mb, y - 0.25 * mb), kc.clutter_side, kc.clutter_side, 0, lod, "kit_clutter", n))
	var cn := 3 + floori(_u(key, 73) * 6.0)
	for k in cn:
		var u := lerpf(-half * 0.85, half * 0.85, (float(k) + 0.5) / float(cn))
		var cw := lerpf(0.6, 1.2, _u(key, 74, k)) * mb * 0.5
		var chh := lerpf(0.8, 1.5, _u(key, 75, k)) * mb
		var cc := _pick(kc.cloth_cols, _u(key, 76, k)) * 0.35
		var top := y - 0.3 * mb
		out.append(_q(_rect(o + FACE_N * 0.02, FACE_T, u - cw, u + cw, top - chh, top), cc, cc, 0, lod, "kit_clutter", n))


## A sagging cable from this roof's seen corner to the nearest other roof corner within reach (thin dark ribbon in 6 pieces).
static func _cable(cfg: CityConfig, kc: CityKitConfigData, out: Array[Dictionary], prisms: Array[Dictionary], by_lot: Dictionary, n: int, b: Dictionary, roof: float, mb: float) -> void:
	var poly: PackedVector2Array = b["poly"]
	var c: Vector2 = b["c"]
	var tp: float = b["taper"]
	var start := Vector2(-INF, -INF)
	for p in poly:
		var pt := c + (p - c) * tp
		if pt.x + pt.y > start.x + start.y:
			start = pt
	var lot := CityIsoCamera.world_to_lot(cfg, Vector3(c.x, 0, c.y))
	var best := -1
	var best_d := 25.0 * mb
	var best_p := Vector2.ZERO
	var own_bid := int(b["bid"])
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			for o: int in by_lot.get(Vector2i(floori(lot.x) + dx, floori(lot.y) + dy), []):
				var po: Dictionary = prisms[o]
				if o == n or int(po.get("bid", -1)) == own_bid or int(po.get("part", 0)) != int(po.get("parts_n", 1)) - 1:
					continue
				var pp: PackedVector2Array = po["poly"]
				for q in pp:
					var d := q.distance_to(start)
					if d > 3.0 * mb and d < best_d:
						best_d = d
						best = o
						best_p = q
	if best < 0:
		return
	var y1 := float(prisms[best]["y0"]) + float(prisms[best]["h"])
	if absf(y1 - roof) > 12.0 * mb:
		return
	var a := Vector3(start.x, roof + 1.0 * mb, start.y)
	var z := Vector3(best_p.x, y1 + 1.0 * mb, best_p.y)
	var sag := best_d * 0.12
	var col := kc.clutter_side * 0.7
	var hw := 0.05 * mb
	for k in 6:
		var t0 := float(k) / 6.0
		var t1 := float(k + 1) / 6.0
		var p0 := a.lerp(z, t0) - Vector3(0, sag * 4.0 * t0 * (1.0 - t0), 0)
		var p1 := a.lerp(z, t1) - Vector3(0, sag * 4.0 * t1 * (1.0 - t1), 0)
		out.append(_q([p0 - Vector3(0, hw, 0), p1 - Vector3(0, hw, 0), p1 + Vector3(0, hw, 0), p0 + Vector3(0, hw, 0)], col, col, 0, kc.lod_px_clutter, "kit_clutter", n))


## Roof string lights: one mode-7 quad (kind 6) per roof edge, its shader drawing a dot every `roof_light_every_m` sagging 0.5 m in the
## middle (RECIPE 7: the strongest "lived in" read at raid zoom); at most `roof_light_max` dots per edge.
static func _roof_lights(kc: CityKitConfigData, out: Array[Dictionary], n: int, key: int, poly: PackedVector2Array, c: Vector2, tp: float, roof: float, mb: float) -> void:
	var col := _pick(kc.roof_light_cols, _u(key, 80)) * 1.3
	var hh := 1.6 * mb
	var y := roof + 0.3 * mb
	for e in 4:
		var a := c + (poly[e] - c) * tp * 0.97
		var bb := c + (poly[(e + 1) % 4] - c) * tp * 0.97
		var ln := a.distance_to(bb)
		var k := mini(kc.roof_light_max, maxi(1, floori(ln / (kc.roof_light_every_m * mb))))
		var r := Vector3(bb.x - a.x, 0.0, bb.y - a.y) / maxf(ln, 0.001)
		var q := _q(_rect(Vector3(a.x, 0, a.y), r, 0.0, ln, y, y + hh), col, col, SIGN_MODE, kc.lod_px_lights, "kit_lights", n)
		q["ck"] = Color(0, 0, 0, KIND_LIGHTS)
		q["kp"] = Color(float(k), 0.16, 0.5 * mb / hh, ln / hh)
		out.append(q)


# --- 5. beacons --------------------------------------------------------------------------------

static func _beacons(kc: CityKitConfigData, n: int, b: Dictionary, mb: float, out: Array[Dictionary]) -> void:
	if float(b["h_m"]) < kc.beacon_min_m or kc.beacon_cols.is_empty():
		return
	var key: int = b["key"]
	var poly: PackedVector2Array = b["poly"]
	var c: Vector2 = b["c"]
	var tp: float = b["taper"]
	var roof := float(b["y0"]) + float(b["h"])
	var s := kc.beacon_size_m * mb * 0.5
	var col := _pick(kc.beacon_cols, _u(key, 90)) * kc.beacon_gain
	# The two corners most toward the camera.
	var corners: Array[Vector2] = []
	for p in poly:
		corners.append(c + (p - c) * tp * 0.92)
	corners.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x + p.y > q.x + q.y or (p.x + p.y == q.x + q.y and p.x > q.x))
	for i in 2:
		var p: Vector2 = corners[i]
		out.append(_q(_rect(Vector3(p.x, 0, p.y), FACE_T, -s, s, roof + 0.3 * mb, roof + 0.3 * mb + 2.0 * s), col, col, 0, kc.lod_px_beacon, "kit_beacon", n))
		_glow(kc, out, n, Vector3(p.x, roof + 0.3 * mb + s, p.y), _pick(kc.beacon_cols, _u(key, 90)) * kc.beacon_glow_gain, key, mb, kc.lod_px_beacon_glow_corner)


# --- 6. life -----------------------------------------------------------------------------------

static func _vent_steam(kc: CityKitConfigData, n: int, b: Dictionary, chunk: Vector2i, caps: Dictionary, mb: float, out: Array[Dictionary]) -> void:
	var key: int = b["key"]
	if _u(key, 100) >= kc.vent_share * float(b["ck"]):
		return
	if not _take(caps, &"life", chunk, kc.cap_steam):
		return
	var c: Vector2 = b["c"]
	var poly: PackedVector2Array = b["poly"]
	var tp: float = b["taper"]
	var p := c.lerp(c + (poly[floori(_u(key, 101) * 4.0) % 4] - c) * tp, 0.5)
	_steam(kc, out, n, Vector3(p.x, float(b["y0"]) + float(b["h"]), p.y), _u(key, 102), mb, 1.0)


static func _manhole_steam(cfg: CityConfig, kc: CityKitConfigData, prisms: Array[Dictionary], by_lot: Dictionary, streets: Array, ground: Callable, city_seed: int,
		caps: Dictionary, mb: float, out: Array[Dictionary]) -> void:
	for s: Dictionary in streets:
		var l: Vector2i = s["lot"]
		if CityMeshKit.hash01(l.x * 92821 + l.y, city_seed, SALT + 110) >= kc.manhole_share:
			continue
		var at := Vector2(l) + Vector2(CityMeshKit.hash01(l.x, l.y, SALT + 111), CityMeshKit.hash01(l.x, l.y, SALT + 112)) * 0.6 + Vector2(0.2, 0.2)
		var w := CityIsoCamera.lot_to_world(cfg, at)
		var g := float(ground.call(at))
		if CityNeonKit._inside_other(cfg, prisms, by_lot, Vector2(w.x, w.z), -1, g + 0.5):
			continue
		var chunk := Vector2i(floori(float(l.x) / maxi(1, cfg.chunk_lots)), floori(float(l.y) / maxi(1, cfg.chunk_lots)))
		if not _take(caps, &"life", chunk, kc.cap_steam):
			continue
		_steam(kc, out, -1, Vector3(w.x, g, w.z), CityMeshKit.hash01(l.x, l.y, SALT + 113), mb, 0.7)


## A steam column standing at `p` (additive, mode 6: puffs rise and fade in city_neon_haze.gdshader; frozen under reduce motion).
static func _steam(kc: CityKitConfigData, out: Array[Dictionary], n: int, p: Vector3, ph: float, mb: float, k: float) -> void:
	var w := kc.steam_w_m * mb * k
	var hh := kc.steam_h_m * mb * k
	var col := kc.steam_col * kc.steam_gain
	out.append(_q(_rect(Vector3(p.x, 0, p.z), FACE_T, -w * 0.5, w * 0.5, p.y, p.y + hh), col, col, STEAM_MODE, kc.lod_px_life, "kit_steam", n, ph))


## Quads of `quads` per kit category ("kit_*" cats), for tests and logs.
static func census(quads: Array[Dictionary]) -> Dictionary:
	var out := {}
	for q: Dictionary in quads:
		var cat := String(q.get("cat", ""))
		if cat.begins_with("kit_"):
			out[cat] = int(out.get(cat, 0)) + 1
	return out
