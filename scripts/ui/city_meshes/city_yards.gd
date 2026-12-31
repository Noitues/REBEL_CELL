class_name CityYards
extends RefCounted
## What stands on the blocks of the browser city that hold no house: rows of containers, sheds, half-built houses under cranes, pits, and masts with
## floodlights. Boxes as `WorldHarbour` draws them: [middle of the foot (x, up, y), size, kind, luck, turn], in metres. Pure: the same city gives the same.

## A yard is laid out in fields this big (metres), with lanes between.
const FIELD := Vector2(170, 120)
## The kind of field that is a long shed (`_field`).
const SHED := 0.5
const LANE := 26.0
## From a block's edge (the middle of its street) to its first field.
const EDGE := 22.0
## A bare piece smaller than this (square metres) stays bare.
const LEAST := 7000.0
## A pit is this big (metres), one in a yard of at least so many square metres, in this share of them.
const PIT := Vector2(230, 150)
const PIT_FROM := 90000.0
const PITS := 0.55
const CELL := 120.0
## A mast's light on the ground is so wide (metres), and stands in one lane crossing of so many.
const POOL := 110.0
const POOLS := 0.16


## All boxes of `city`'s yards: of its empty blocks, and of the `bare` pieces of others (CityViewMesher.bare). On any thread.
static func boxes(city: RaidBoardCity, bare: Array[PackedVector2Array] = []) -> Array[Array]:
	var out: Array[Array] = []
	var whole := PackedInt32Array()
	for b in empty(city):
		var before := out.size()
		_yard(city.blocks[b], b, EDGE, out)
		if out.slice(before).all(func(box: Array) -> bool: return box[2] == WorldHarbour.Kind.POOL):
			out.resize(before)  # no field fits into its shape: it is filled piece by piece
		else:
			whole.append(b)
	for i in bare.size():
		if absf(CityViewMesher._area(bare[i])) > LEAST and not _on(bare[i], city, whole):
			_yard(bare[i], 1000 + i, 0.0, out)
	return out


## Whether `piece` lies on one of the `blocks` of `city`.
static func _on(piece: PackedVector2Array, city: RaidBoardCity, blocks: PackedInt32Array) -> bool:
	var mid := CityViewMesher._middle(piece)
	for b in blocks:
		if Geometry2D.is_point_in_polygon(mid, city.blocks[b]):
			return true
	return false


## The blocks of `city` without a house, by number.
static func empty(city: RaidBoardCity) -> PackedInt32Array:
	var cells: Dictionary[Vector2i, PackedVector2Array] = {}
	for foot in city.footprints:
		if foot.size() < 3:
			continue
		var mid := PencilShapes.bounds(foot).get_center()
		var cell := Vector2i((mid / CELL).floor())
		if not cells.has(cell):
			cells[cell] = PackedVector2Array()
		cells[cell].append(mid)
	var out := PackedInt32Array()
	for b in city.blocks.size():
		if not _built(city.blocks[b], cells):
			out.append(b)
	return out


static func _built(block: PackedVector2Array, cells: Dictionary[Vector2i, PackedVector2Array]) -> bool:
	var box := PencilShapes.bounds(block)
	var from := Vector2i((box.position / CELL).floor())
	var to := Vector2i((box.end / CELL).floor())
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			for p: Vector2 in cells.get(Vector2i(x, y), PackedVector2Array()):
				if Geometry2D.is_point_in_polygon(p, block):
					return true
	return false


static func _yard(block: PackedVector2Array, n: int, edge: float, out: Array[Array]) -> void:
	var way := CityViewMesher._way(block)
	var turn := wrapf(way.angle(), -PI / 4.0, PI / 4.0)  # a quarter turn more or less is the same yard
	var x := Vector2.from_angle(turn)
	var lots := Geometry2D.offset_polygon(CityViewMesher._turned(block), -edge - 1.0, Geometry2D.JOIN_MITER)
	for lot in lots:
		var box := Rect2(Vector2(lot[0].dot(x), lot[0].dot(x.orthogonal())), Vector2.ZERO)
		for p in lot:
			box = box.expand(Vector2(p.dot(x), p.dot(x.orthogonal())))
		var at := func(q: Vector2) -> Vector2: return x * q.x + x.orthogonal() * q.y
		var inside := func(r: Rect2) -> bool:
			for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
				if not Geometry2D.is_point_in_polygon(at.call(c), lot):
					return false
			return true
		var pit := Rect2(box.get_center() - PIT * 0.5, PIT)
		var dug: bool = absf(CityViewMesher._area(lot)) > PIT_FROM and _luck(n, 0, 1) < PITS and inside.call(pit)
		if dug:
			_put(out, at.call(pit.get_center()), 0.0, Vector3(PIT.x, 0.6, PIT.y), WorldHarbour.Kind.PIT, _luck(n, 0, 2), turn)
			_crane(out, at.call(pit.get_center() + PIT * Vector2(0.5, -0.5) + Vector2(12, 0)), 84.0, _luck(n, 0, 3), turn)
		var before := out.size()
		var widest := Rect2()
		var many := Vector2i((box.size / FIELD).floor()).max(Vector2i.ONE)
		var step := box.size / Vector2(many)
		for v in many.y:
			for u in many.x:
				var field := Rect2(box.position + step * Vector2(u, v), step).grow(-LANE * 0.5)
				var salt := v * 64 + u
				if _luck(n, salt, 4) < POOLS:
					_put(out, at.call(field.position - Vector2.ONE * LANE * 0.5), 0.0, Vector3(POOL, 0.5, POOL), WorldHarbour.Kind.POOL, _luck(n, salt, 5), turn)
				for i in 3:  # where the block is narrow or slants the field is smaller
					if inside.call(field):
						break
					field = Rect2(field.get_center() - field.size * 0.36, field.size * 0.72)
				if inside.call(field) and not (dug and field.intersects(pit)):
					_field(out, field, at, n, _luck(n, salt, 6), salt, turn)
					if field.get_area() > widest.get_area():
						widest = field
		if not dug and widest.has_area() and out.slice(before).all(func(one: Array) -> bool: return one[2] == WorldHarbour.Kind.POOL):
			_field(out, widest, at, n, SHED, 0, turn)  # a yard is never quite empty


## What stands on one field, `kind` from 0 to 1.
static func _field(out: Array[Array], field: Rect2, at: Callable, n: int, kind: float, salt: int, turn: float) -> void:
	var luck := _luck(n, salt, 7)
	var mid := field.get_center()
	if kind < 0.34:  # rows of containers, two to four high
		var rows := maxi(1, int(field.size.y / 34.0))
		for i in rows:
			var one := _luck(n, salt * 8 + i, 8)
			if one < 0.16:
				continue
			var long := field.size.x * lerpf(0.55, 1.0, _luck(n, salt * 8 + i, 9))
			var y := field.position.y + (i + 0.5) * field.size.y / rows
			_put(out, at.call(Vector2(field.position.x + long * 0.5, y)), 0.0, Vector3(long, 8.0 * (1 + int(one * 2.6)), 21.0), WorldHarbour.Kind.STACK, one, turn)
	elif kind < 0.6:  # a long shed, its ridge and its lean-to
		var size := Vector3(field.size.x * 0.94, lerpf(16.0, 28.0, luck), field.size.y * lerpf(0.5, 0.72, luck))
		_put(out, at.call(mid), 0.0, size, WorldHarbour.Kind.SHED, luck, turn)
		_put(out, at.call(mid), size.y, Vector3(size.x * 0.86, 5.0, 18.0), WorldHarbour.Kind.SHED, luck, turn)
	elif kind < 0.74:  # a house that is being built
		var high := lerpf(26.0, 72.0, luck)
		_put(out, at.call(mid), 0.0, Vector3(field.size.x * 0.5, high, field.size.y * 0.7), WorldHarbour.Kind.FRAME, luck, turn)
		if luck > 0.3:
			_crane(out, at.call(mid + Vector2(field.size.x * 0.34, 0)), high + 26.0, luck, turn)


static func _crane(out: Array[Array], at: Vector2, high: float, luck: float, turn: float) -> void:
	var swing := turn + (0.0 if luck < 0.5 else PI / 2.0)
	var jib := Vector2.from_angle(swing)
	_put(out, at, 0.0, Vector3(6.0, high, 6.0), WorldHarbour.Kind.CRANE, luck, turn)
	_put(out, at + jib * 20.0, high, Vector3(86.0, 5.0, 5.0), WorldHarbour.Kind.CRANE, luck, swing)
	_put(out, at - jib * 16.0, high - 5.0, Vector3(9.0, 6.0, 7.0), WorldHarbour.Kind.CRANE, luck, swing)
	_put(out, at, high + 3.0, Vector3(3.6, 13.0, 3.6), WorldHarbour.Kind.CRANE, luck, turn)


static func _put(out: Array[Array], at: Vector2, up: float, size: Vector3, kind: WorldHarbour.Kind, luck: float, turn: float) -> void:
	out.append([Vector3(at.x, up, at.y), size, kind, luck * 0.999, turn])


## 0 to below 1, always the same for the same three numbers.
static func _luck(n: int, k: int, salt: int) -> float:
	return float(absi(hash(Vector3i(n, k, salt))) % 4096) / 4096.0
