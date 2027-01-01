class_name CityGreatBlock
extends RefCounted
## A corporation's great block: a stepped pyramid, 460 metres wide, with the city's streets cut through it. The generated city lists each of its steps as a
## house of full height; CityViewMesher draws it whole, as it is seen from far off. This is the same shape in pieces that leave the streets free.

## Metres its first step is high, each other one, and how much of its half width a step goes in: as CityViewMesher draws it (a test holds them together).
const FOOT := 34.0
const RISE := 22.0
const STEPS := 6
const IN := 0.15
## Metres a piece keeps from its block's edge, the middle of the street.
const STREET := 15.0
## Pieces under this are no house (square metres).
const SCRAP := 150.0


## The numbers of the great blocks among the city's footprints.
static func all(city: RaidBoardCity) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in city.footprints.size():
		if city.footprints[i].size() > 2 and absf(CityViewMesher._area(city.footprints[i])) > CityViewMesher.GREAT:
			out.append(i)
	return out


## The pieces of the great block on `foot` that stand in `block`: [outline, height in metres] each.
static func pieces(foot: PackedVector2Array, block: PackedVector2Array) -> Array[Array]:
	var out: Array[Array] = []
	var lots := Geometry2D.offset_polygon(CityViewMesher._turned(block), -STREET, Geometry2D.JOIN_MITER)
	var outer := CityViewMesher._turned(foot)
	for step in STEPS:
		var high := FOOT + RISE * step
		var box := PencilShapes.bounds(outer)
		var inner := PackedVector2Array()
		if step < STEPS - 1:
			var less := Geometry2D.offset_polygon(outer, -minf(box.size.x, box.size.y) * IN, Geometry2D.JOIN_MITER)
			inner = _from(less[0], outer[0]) if less.size() == 1 and less[0].size() == outer.size() else PackedVector2Array()
		var parts: Array[PackedVector2Array] = []
		if inner.is_empty():
			parts.append(outer)
		else:  # the ring round the next step, a side at a time: a house has no hole
			for k in outer.size():
				var n := (k + 1) % outer.size()
				parts.append(PackedVector2Array([outer[k], outer[n], inner[n], inner[k]]))
		for part in parts:
			for lot in lots:
				for piece in Geometry2D.intersect_polygons(part, lot):
					if absf(CityViewMesher._area(piece)) > SCRAP:
						out.append([piece, high])
		if inner.is_empty():
			break
		outer = inner
	return out


## `poly` begun at its corner nearest to `at`.
static func _from(poly: PackedVector2Array, at: Vector2) -> PackedVector2Array:
	var best := 0
	for k in poly.size():
		if poly[k].distance_squared_to(at) < poly[best].distance_squared_to(at):
			best = k
	return poly.slice(best) + poly.slice(0, best)
