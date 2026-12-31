class_name CityViewMesher
extends RefCounted
## The browser city as it is seen from far off: every block is cut into a few masses that can still be told apart at 7 metres
## a pixel. Same blocks, streets and river as the raid board's city; a mass is as high as the true houses under it, with the
## high ones drawn higher and thinner and the low ones melted together. Pure geometry; the materials carry the light.
##
## Vertex data: UV = metres along the wall and up (a roof: metres in from its rim, 0); UV2 = seed, part (`Part`)
## and up to a quarter more, how much light of a main road falls on it (CityGuides);
## CUSTOM0 = the wall's length, its height, metres under its foot, 0; CUSTOM1 = the mass's middle (world x, z), its half width and its top (metres).

enum Part { WALL, ROOF, SIGN }

## Metres from a block's edge (the middle of its street) to its houses, and half of what is left between two masses.
const STREET := 15.0
const GAP := 3.5
## Half of what an avenue keeps free, its pavements with it.
const AVENUE := 24.0
## A piece smaller than about this (square metres) is not cut again.
const LEAST := 5200.0
const MOST := 17000.0
## Pieces under this are no house (square metres).
const SCRAP := 420.0
## A corporation's great block fills a block. The city lists each of its steps as a house; the lowest is this big at least (square
## metres), the others are left out.
const GREAT := 200000.0
const STEP := 24000.0
const CELL := 120.0
const TILE := 1000.0
## From this height on (metres) a mass is a tower on a foot.
const TOWER := 95.0
const TALLEST := 210.0
## The high houses keep together: round each of these places (metres), over so many metres. Of the spots high enough for a tower so many get one there,
## and so many elsewhere; a house elsewhere is at most so high. A skyline needs low roofs round it.
const SKYLINES: Array[Vector2] = [Vector2(297, -3300), Vector2(640, -1150), Vector2(-1650, -1450), Vector2(3000, 2050)]
const SKYLINE := 640.0
const TOWERS := Vector2(0.5, 0.03)
const LOW := 38.0
## In the heart of every quarter (CityQuarters) stands a small group of higher ones, so high (metres), each quarter its own; near the Core less.
const HEARTS := Vector2(58, 132)
const CORE_CLEAR := Vector2(520, 62)

var metre := 0.1
## The pieces without a house in blocks that have some elsewhere: yards and squares (metres; CityYards).
var bare: Array[PackedVector2Array] = []
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _guides: CityGuides
var _c0 := PackedFloat32Array()
var _c1 := PackedFloat32Array()
var _mid := Vector2.ZERO
var _half := 0.0
var _top := 0.0
var _seed := 0.0
var _map: CityBlockMap
var _block := -1


func _init(p_metre: float) -> void:
	metre = p_metre


## The masses of all blocks of `city`. With `map` each says it stands on its own block's ground, so that it changes with that block.
func masses(city: RaidBoardCity, map: CityBlockMap = null, guides: CityGuides = null) -> ArrayMesh:
	_build(city, map, guides)
	return _mesh()


## The same cut between houses into tiles `TILE` metres wide: what is not in the picture is not drawn.
func mass_tiles(city: RaidBoardCity, map: CityBlockMap = null, guides: CityGuides = null) -> Array[ArrayMesh]:
	_build(city, map, guides)
	return _tiles()


func _build(city: RaidBoardCity, map: CityBlockMap, guides: CityGuides) -> void:
	_map = map
	_guides = guides
	var houses := {}  # cell -> [[middle, height, area]]
	var great: Array[int] = []
	for i in city.footprints.size():
		var foot := city.footprints[i]
		if foot.size() < 3:
			continue
		var area := absf(_area(foot))
		if area > GREAT:
			great.append(i)
		if area > STEP:
			continue
		var mid := _middle(foot)
		var cell := Vector2i((mid / CELL).floor())
		if not houses.has(cell):
			houses[cell] = []
		(houses[cell] as Array).append([mid, city.heights[i], area])
	var wide: Array[PackedVector2Array] = []
	for i in city.courses.size():
		if city.kinds[i] == RaidBoardCity.Kind.AVENUE:
			var line := city.courses[i]
			for k in line.size() - 1:
				var side := (line[k + 1] - line[k]).orthogonal().normalized() * AVENUE
				wide.append(PackedVector2Array([line[k] - side, line[k + 1] - side, line[k + 1] + side, line[k] + side]))
	for b in city.blocks.size():
		_block = b
		var held := false
		for i in great:
			if Geometry2D.is_point_in_polygon(_middle(city.footprints[i]), city.blocks[b]):
				held = true
				_great(city.footprints[i], i)
		if held:
			continue
		var n := 0
		var lots := Geometry2D.offset_polygon(_turned(city.blocks[b]), -STREET, Geometry2D.JOIN_MITER)
		var box := PencilShapes.bounds(city.blocks[b])
		for way in wide:
			if box.intersects(PencilShapes.bounds(way)):
				var left: Array[PackedVector2Array] = []
				for poly in lots:
					left.append_array(Geometry2D.clip_polygons(poly, way))
				lots = left
		for poly in lots:
			for piece in _cut(poly, b * 37 + n, 0):
				n += 1
				if not _mass(piece, houses, b * 53 + n):
					bare.append(piece)


## Polygon `poly` in pieces, cut across its long side again and again.
func _cut(poly: PackedVector2Array, salt: int, deep: int) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var area := absf(_area(poly))
	if area < SCRAP:
		return out
	var luck := RaidBoardEffects.luck(salt * 7 + deep * 131)
	if deep > 7 or area < lerpf(LEAST, MOST, luck * luck):
		out.append(poly)
		return out
	var d := _way(poly)
	var box := Rect2(_in(poly[0], d), Vector2.ZERO)
	for p in poly:
		box = box.expand(_in(p, d))
	var far := box.size.length() + 10.0
	var share := lerpf(0.36, 0.64, RaidBoardEffects.luck(salt * 11 + deep * 17 + 5))
	var one: Rect2
	var two: Rect2
	if box.size.x > box.size.y:
		var x := box.position.x + box.size.x * share
		one = Rect2(x - far, box.position.y - 5.0, far, far)
		two = Rect2(x, box.position.y - 5.0, far, far)
	else:
		var y := box.position.y + box.size.y * share
		one = Rect2(box.position.x - 5.0, y - far, far, far)
		two = Rect2(box.position.x - 5.0, y, far, far)
	var k := 0
	for r: Rect2 in [one, two]:
		var half := PackedVector2Array()
		for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			half.append(d * c.x + d.orthogonal() * c.y)
		for part in Geometry2D.intersect_polygons(poly, half):
			k += 1
			out.append_array(_cut(part, salt * 3 + k, deep + 1))
	return out


## One mass on `piece`, as high as the houses that stand there; false: none do.
func _mass(piece: PackedVector2Array, houses: Dictionary, n: int) -> bool:
	var found: Array[float] = []
	var box := PencilShapes.bounds(piece)
	var from := Vector2i((box.position / CELL).floor())
	var to := Vector2i((box.end / CELL).floor())
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			for h: Array in houses.get(Vector2i(x, y), []):
				if Geometry2D.is_point_in_polygon(h[0], piece):
					found.append(h[1])
	if found.is_empty():
		return false  # a yard, a square
	IdSort.sort_ids(found)
	var tall := found[int(found.size() * 0.8)] / 60.0
	var up := 12.0 + 24.0 * tall * lerpf(0.45, 1.5, RaidBoardEffects.luck(n + 9))
	var crowd := 0.0
	for p in SKYLINES:
		crowd = maxf(crowd, 1.0 - box.get_center().distance_to(p) / SKYLINE)
	up = minf(up, LOW if crowd <= 0.0 else TOWER - 1.0)
	var heart := CityQuarters.build().heart(box.get_center())
	if heart.x > 0.0:
		up = maxf(up, lerpf(HEARTS.x, HEARTS.y, heart.y * heart.y) * lerpf(0.55, 1.0, heart.x) * lerpf(0.6, 1.15, RaidBoardEffects.luck(n + 9)))
		if box.get_center().distance_to(GenomeCore.SITE) < CORE_CLEAR.x:
			up = minf(up, CORE_CLEAR.y)
	if tall > 1.25 and RaidBoardEffects.luck(n + 41) < (TOWERS.x if crowd > 0.0 else TOWERS.y):
		up = minf(TALLEST, 80.0 * tall * lerpf(0.9, 1.4, RaidBoardEffects.luck(n + 9)))
	for poly in Geometry2D.offset_polygon(_turned(piece), -GAP, Geometry2D.JOIN_MITER):
		if absf(_area(poly)) < SCRAP * 0.6:
			continue
		_whose(poly, up, n)
		if up < TOWER:
			_box(poly, 0.0, up)
			if up > 26.0 and RaidBoardEffects.luck(n + 77) < 0.5:
				_set_back(poly, up, up + lerpf(9.0, 24.0, RaidBoardEffects.luck(n + 3)), 0.24)
			continue
		var foot := lerpf(18.0, 38.0, RaidBoardEffects.luck(n + 31))
		_box(poly, 0.0, foot)
		var slim := _set_back(poly, foot, up, 0.2)
		if slim.size() > 2 and up > 140.0:
			_set_back(slim, up, up + 26.0, 0.22)
	return true


## A corporation's great block: steps, each smaller.
func _great(foot: PackedVector2Array, n: int) -> void:
	var poly := _turned(foot)
	_whose(poly, 100.0, n)
	_box(poly, 0.0, 34.0)
	var up := 34.0
	for i in 5:
		poly = _set_back(poly, up, up + 22.0, 0.15)
		up += 22.0
		if poly.size() < 3:
			return


## A smaller box on `poly`, `share` of its half width in from the walls; its outline (empty: no room).
func _set_back(poly: PackedVector2Array, low: float, up: float, share: float) -> PackedVector2Array:
	var box := PencilShapes.bounds(poly)
	var best := PackedVector2Array()
	for p in Geometry2D.offset_polygon(poly, -minf(box.size.x, box.size.y) * share, Geometry2D.JOIN_MITER):
		if absf(_area(p)) > maxf(absf(_area(best)), 160.0):
			best = p
	if best.size() > 2:
		_box(best, low, up)
	return best


func _box(poly: PackedVector2Array, low: float, up: float) -> void:
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		var long := a.distance_to(b)
		if long < 0.5:
			continue
		var out := -(b - a).orthogonal() / long
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.4, poly):
			out = -out
		var normal := Vector3(out.x, 0, out.y)
		var at := [[a, low, 0.0], [b, low, long], [b, up, long], [a, low, 0.0], [b, up, long], [a, up, 0.0]]
		for q: Array in at:
			_vertex(q[0], q[1], normal, Vector2(q[2], float(q[1]) - low), Part.WALL, [long, up - low, low, 0.0])
	# the roof, each side a triangle to the middle, so that a point knows how far its rim is
	var tris := Geometry2D.triangulate_polygon(poly)
	var inner := Geometry2D.offset_polygon(poly, -RIM, Geometry2D.JOIN_MITER)
	if inner.size() == 1 and inner[0].size() == poly.size():
		var shift := 0
		var least := INF
		for s in poly.size():
			var far := poly[0].distance_to(inner[0][s])
			if far < least:
				least = far
				shift = s
		var fits := true
		for k in poly.size():
			fits = fits and poly[k].distance_to(inner[0][(k + shift) % poly.size()]) < RIM * 3.0
		if fits:
			for k in poly.size():
				var m := (k + 1) % poly.size()
				var i := inner[0][(k + shift) % poly.size()]
				var j := inner[0][(m + shift) % poly.size()]
				for q: Array in [[poly[k], 0.0], [poly[m], 0.0], [j, RIM], [poly[k], 0.0], [j, RIM], [i, RIM]]:
					_vertex(q[0], up, Vector3.UP, Vector2(q[1], 0), Part.ROOF, [0.0, up - low, low, 0.0])
			poly = inner[0]
			tris = Geometry2D.triangulate_polygon(poly)
	for t in tris:
		_vertex(poly[t], up, Vector3.UP, Vector2(RIM, 0), Part.ROOF, [0.0, up - low, low, 0.0])


const RIM := 12.0


## Streets as ribbons: UV = metres along, -1 to 1 across; UV2 = its number, its kind (as RaidBoardCity.Kind; 9 = the highway;
## a quarter more: one of the main roads that lead the eye, CityGuides).
func streets(city: RaidBoardCity, deck_height: float, guides: CityGuides = null) -> ArrayMesh:
	_map = null
	_guides = null
	for i in city.courses.size():
		if city.kinds[i] != RaidBoardCity.Kind.TUNNEL:
			var avenue := city.kinds[i] == RaidBoardCity.Kind.AVENUE or (guides != null and guides.streets.has(i))
			var kind := float(city.kinds[i]) if guides == null or not guides.streets.has(i) else RaidBoardCity.Kind.AVENUE + 0.25
			_ribbon(city.courses[i], AVENUE * 0.8 if avenue else STREET * 0.72, 0.6 if avenue else 0.4, i, kind)
	for i in city.decks.size():
		_ribbon(city.decks[i], 13.0, deck_height, 5000 + i, 9)
	return _mesh()


func _ribbon(line: PackedVector2Array, half: float, up: float, n: int, kind: float) -> void:
	var along := 0.0
	_whose(line, up, n)
	for k in line.size() - 1:
		var a := line[k]
		var b := line[k + 1]
		var long := a.distance_to(b)
		if long < 0.1:
			continue
		var side := (b - a).orthogonal() / long * half
		var more := (b - a) / long * half * 0.5  # corners overlap
		for q: Array in [[a - side - more, 0.0, -1.0], [b - side + more, long, -1.0], [b + side + more, long, 1.0], [a - side - more, 0.0, -1.0], [b + side + more, long, 1.0], [a + side - more, 0.0, 1.0]]:
			_vertex(q[0], up, Vector3.UP, Vector2(along + float(q[1]), q[2]), kind, [long, 0.0, 0.0, 0.0])
		along += long


func _whose(poly: PackedVector2Array, up: float, n: int) -> void:
	var box := PencilShapes.bounds(poly)
	_mid = (_map.own_middle(box.get_center(), _block) if _map != null else box.get_center()) * metre
	_half = minf(box.size.x, box.size.y) * 0.5
	_top = up
	_seed = float(posmod(n, 997))


func _vertex(p: Vector2, up: float, normal: Vector3, uv: Vector2, part: float, more: Array) -> void:
	_v.append(Vector3(p.x, up, p.y) * metre)
	_n.append(normal)
	_uv.append(uv)
	_uv2.append(Vector2(_seed, part + (_guides.light_at(p) * 0.25 if _guides != null else 0.0)))
	_c0.append_array(PackedFloat32Array(more))
	_c1.append_array(PackedFloat32Array([_mid.x, _mid.y, _half, _top]))


func _tiles() -> Array[ArrayMesh]:
	var wide := TILE * metre
	var parts: Dictionary[Vector2i, CityViewMesher] = {}
	var order: Array[Vector2i] = []
	var from := 0
	while from < _v.size():
		var end := from + 1  # to where the house reaches that begins here
		while end < _v.size() and _c1[end * 4] == _c1[from * 4] and _c1[end * 4 + 1] == _c1[from * 4 + 1]:
			end += 1
		var key := Vector2i(floori(_c1[from * 4] / wide), floori(_c1[from * 4 + 1] / wide))
		if not parts.has(key):
			parts[key] = CityViewMesher.new(metre)
			order.append(key)
		var part := parts[key]
		part._v.append_array(_v.slice(from, end))
		part._n.append_array(_n.slice(from, end))
		part._uv.append_array(_uv.slice(from, end))
		part._uv2.append_array(_uv2.slice(from, end))
		part._c0.append_array(_c0.slice(from * 4, end * 4))
		part._c1.append_array(_c1.slice(from * 4, end * 4))
		from = end
	var out: Array[ArrayMesh] = []
	for key in order:
		out.append(parts[key]._mesh())
	return out


func _mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	a[Mesh.ARRAY_CUSTOM0] = _c0
	a[Mesh.ARRAY_CUSTOM1] = _c1
	var kind := Mesh.ARRAY_CUSTOM_RGBA_FLOAT
	var mesh := ArrayMesh.new()
	var flags := (kind << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (kind << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	CityShelf.remember(mesh, a, flags)
	return mesh


## The way of the longest side of `poly`.
static func _way(poly: PackedVector2Array) -> Vector2:
	var best := Vector2.RIGHT
	var most := 0.0
	for k in poly.size():
		var d := poly[(k + 1) % poly.size()] - poly[k]
		if d.length() > most:
			most = d.length()
			best = d / most
	return best


static func _in(p: Vector2, d: Vector2) -> Vector2:
	return Vector2(p.dot(d), p.dot(d.orthogonal()))


static func _area(poly: PackedVector2Array) -> float:
	var sum := 0.0
	for k in poly.size():
		sum += poly[k].cross(poly[(k + 1) % poly.size()])
	return sum * 0.5


static func _middle(poly: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for p in poly:
		sum += p
	return sum / maxf(1.0, poly.size())


## `poly` turned the way Geometry2D wants an outline, so that a negative offset makes it smaller.
static func _turned(poly: PackedVector2Array) -> PackedVector2Array:
	if not Geometry2D.is_polygon_clockwise(poly):
		return poly
	var out := poly.duplicate()
	out.reverse()
	return out
