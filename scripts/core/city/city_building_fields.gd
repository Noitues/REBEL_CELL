class_name CityBuildingFields
extends RefCounted
## PG4q (A-208): the S5 / PG2 meaning of every building, kept as data the drawing code can read (the kits and the facade shader read
## it through `CityModel` / the building field texture; nothing here is a look number). Arrays parallel to the parcels / buildings
## (`CityBuildings`): for building `i`
##   land_use (zone byte), d_hq / d_centre (m), retail_front, night_k, p_tower (the home cell's density field values), wealth (0..1),
##   corp (the corp whose precinct reach holds the building, else &""), party_h (4 floats: per footprint face 0 front, 1 right, 2 rear,
##   3 left: the neighbour's height in m where a building abuts the face, else 0 = an exposed face), face_class (4 bytes: the street class
##   the face looks onto, `CityParcels.NONE` = none: the front face takes the parcel's front class; the open side of a corner parcel the
##   class of the block side it faces).
## Rules: a face is a party wall when the next / previous parcel of the same strip (same block, ring and side) holds a building whose
## footprint meets it (a corner within `PARTY_TOL_M`); a rear face is never marked (the court side). Pure data, deterministic.

const PARTY_TOL_M := 0.5
const FACES := 4

var buildings: CityBuildings = null
var land_use: PackedByteArray = PackedByteArray()
## The look-side land use (a CityZoneMap byte): `cbd` in corp territory within `cbd_reach_m` of an HQ, `commercial` in the rest of a corp's
## territory, else PG2's land use.
var look_land_use: PackedByteArray = PackedByteArray()
var d_hq: PackedFloat32Array = PackedFloat32Array()
var d_centre: PackedFloat32Array = PackedFloat32Array()
var retail_front: PackedFloat32Array = PackedFloat32Array()
var night_k: PackedFloat32Array = PackedFloat32Array()
var p_tower: PackedFloat32Array = PackedFloat32Array()
var wealth: PackedFloat32Array = PackedFloat32Array()
var corp: Array[StringName] = []
var party_h: PackedFloat32Array = PackedFloat32Array()
var face_class: PackedByteArray = PackedByteArray()


## The fields of `bl`. `look` carries the wealth numbers; `zones` / `density` / `blocks` are the stages `bl` was made from.
static func make(bl: CityBuildings, zones: CityZoneMap, density: CityDensityField, blocks: CityBlocks, look: CityLookConfigData) -> CityBuildingFields:
	var f := CityBuildingFields.new()
	f.buildings = bl
	var n := bl.count()
	f.land_use.resize(n)
	f.look_land_use.resize(n)
	f.d_hq.resize(n)
	f.d_centre.resize(n)
	f.retail_front.resize(n)
	f.night_k.resize(n)
	f.p_tower.resize(n)
	f.wealth.resize(n)
	f.corp.resize(n)
	f.party_h.resize(n * FACES)
	f.face_class.resize(n * FACES)
	f.face_class.fill(CityParcels.NONE)
	var pc := bl.parcels
	for i in n:
		if bl.type[i] == CityBuildings.NONE:
			continue
		var bi: int = pc.block[i]
		var k: int = pc.home[i]
		f.land_use[i] = blocks.land_use[bi]
		f.d_hq[i] = zones.d_hq[k]
		f.d_centre[i] = zones.d_centre[k]
		f.retail_front[i] = density.retail_front[k]
		f.night_k[i] = density.night_k[k]
		f.p_tower[i] = density.p_tower[k]
		var terr: StringName = bl.corp[i]
		var corp_terr := zones.precincts.has(terr)
		var lu: int = blocks.land_use[bi]
		if corp_terr:
			lu = CityZoneMap.CBD if zones.d_hq[k] <= look.cbd_reach_m else CityZoneMap.COMMERCIAL
		f.look_land_use[i] = lu
		var is_corp := corp_terr and nearest_hq(zones, k) == terr and zones.d_hq[k] <= look.corp_flag_reach_m 			and bl.storeys[i] >= look.corp_flag_min_storeys
		f.corp[i] = terr if is_corp else &""
		f.wealth[i] = wealth_of(look, CityZoneMap.LAND_USES[lu], zones.d_hq[k], bl.age[i], density.p_tower[k], f.corp[i], is_corp and pc.campus[i] == 1)
		f.face_class[i * FACES] = pc.front_class[i]
		# Party walls with the next building of the strip.
		var j := i + 1
		if j < n and bl.type[j] != CityBuildings.NONE and pc.block[j] == bi and pc.ring[j] == pc.ring[i] and pc.side[j] == pc.side[i]:
			var a := bl.footprint[i]
			var b := bl.footprint[j]
			if a[1].distance_to(b[0]) < PARTY_TOL_M or a[2].distance_to(b[3]) < PARTY_TOL_M:
				f.party_h[i * FACES + 1] = bl.h_m[j]
				f.party_h[j * FACES + 3] = bl.h_m[i]
				f.face_class[i * FACES + 1] = CityParcels.NONE
				f.face_class[j * FACES + 3] = CityParcels.NONE
			elif a[0].distance_to(b[1]) < PARTY_TOL_M or a[3].distance_to(b[2]) < PARTY_TOL_M:
				f.party_h[i * FACES + 3] = bl.h_m[j]
				f.party_h[j * FACES + 1] = bl.h_m[i]
				f.face_class[i * FACES + 3] = CityParcels.NONE
				f.face_class[j * FACES + 1] = CityParcels.NONE
	var side_class := PackedByteArray()
	side_class.resize(FACES)
	var cur_block := -1
	# The open side of a corner parcel looks onto the cross street: the class of the block side it faces (right = the next side clockwise).
	for i in n:
		if bl.type[i] == CityBuildings.NONE or pc.corner[i] != 1 or pc.ring[i] != 0:
			continue
		var bi: int = pc.block[i]
		if bi != cur_block:
			cur_block = bi
			side_class.fill(CityParcels.NONE)
			for fc: Dictionary in blocks.faces[bi]:
				var ci := CityStreetsConfigData.CLASSES.find(fc["class"])
				side_class[int(fc["side"])] = ci if ci >= 0 else CityParcels.NONE
		var s: int = pc.side[i]
		if f.party_h[i * FACES + 1] <= 0.0:
			f.face_class[i * FACES + 1] = side_class[(s + 1) % 4]
		if f.party_h[i * FACES + 3] <= 0.0:
			f.face_class[i * FACES + 3] = side_class[(s + 3) % 4]
	return f


## The id of the corp whose HQ rect is nearest to cell `k` (ties: the lower id), &"" with no HQ.
static func nearest_hq(zones: CityZoneMap, k: int) -> StringName:
	var c := zones.cell_at(k)
	var p := Vector2(c) + Vector2(0.5, 0.5)
	var best := INF
	var out: StringName = &""
	var ids: Array = zones.precincts.keys()
	IdSort.sort_ids(ids)
	for id: StringName in ids:
		var r: Rect2i = zones.precincts[id]["hq"]
		var dx := maxf(maxf(float(r.position.x) - p.x, p.x - float(r.end.x)), 0.0)
		var dy := maxf(maxf(float(r.position.y) - p.y, p.y - float(r.end.y)), 0.0)
		var d := dx * dx + dy * dy
		if d < best:
			best = d
			out = id
	return out


## Art's wealth (A-208 / RECIPE 1): a pure function of the land use, the distance to the nearest HQ (m), the age, the tower share of the
## neighbourhood, the corp and the campus flag. Corp / campus buildings are at least `corp_floor`; informal ones at most `informal_cap`.
static func wealth_of(look: CityLookConfigData, land: StringName, d_hq_m: float, age_v: float, p_tower_v: float, corp_id: StringName,
		is_campus: bool) -> float:
	var w := look.w_land * float(look.land_rank.get(land, 0.0)) + look.w_hq * (1.0 - clampf(d_hq_m / look.d_hq_max_m, 0.0, 1.0)) \
		+ look.w_age * age_v + look.w_dens * p_tower_v
	w = clampf(w, 0.0, 1.0)
	if corp_id != &"" or is_campus:
		w = maxf(w, look.corp_floor)
	if land == &"informal":
		w = minf(w, look.informal_cap)
	return w


## The party fraction of building `i`'s face `e` (0..1 of `own_h` m): how much of the wall a neighbour hides.
func party_fraction(i: int, e: int, own_h: float) -> float:
	return clampf(party_h[i * FACES + e] / maxf(own_h, 0.01), 0.0, 1.0)


## Whether face `e` of building `i` is a party wall.
func is_party(i: int, e: int) -> bool:
	return party_h[i * FACES + e] > 0.0


## SHA-256 hex of the data (the determinism digest).
func digest() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	CityDraw.feed(ctx, land_use)
	CityDraw.feed(ctx, look_land_use)
	CityDraw.feed(ctx, face_class)
	for fa: PackedFloat32Array in [d_hq, d_centre, retail_front, night_k, p_tower, wealth, party_h]:
		CityDraw.feed(ctx, fa.to_byte_array())
	var s := PackedStringArray()
	for c: StringName in corp:
		s.append(String(c))
	ctx.update("|".join(s).to_utf8_buffer())
	return ctx.finish().hex_encode()
