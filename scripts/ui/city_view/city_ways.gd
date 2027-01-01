class_name CityWays
extends RefCounted
## Ways along the streets of the city: what a raid would take.

## A corner that is kept off counts so many times its length.
const SHUNNED := 30.0


## The way in `city` from the corner nearest to `from` to the one nearest to `to`, by its streets (metres), and on to `to` itself. No alleys.
## `shuns`: func(corner: Vector2) -> bool; it goes a long way round to keep off those.
static func along(city: RaidBoardCity, from: Vector2, to: Vector2, shuns: Callable = Callable()) -> PackedVector2Array:
	var out := PackedVector2Array()
	var net := AStar2D.new()
	net.reserve_space(city.corners.size())
	for i in city.corners.size():
		net.add_point(i, city.corners[i], SHUNNED if shuns.is_valid() and shuns.call(city.corners[i]) else 1.0)
	var course := {}
	for i in city.ends.size():
		var e := city.ends[i]
		if city.kinds[i] != RaidBoardCity.Kind.ALLEY:
			net.connect_points(e.x, e.y)
			course[e] = i
	var ids := net.get_id_path(net.get_closest_point(from), net.get_closest_point(to), true)
	for k in range(1, ids.size()):
		var e := Vector2i(ids[k - 1], ids[k])
		var line := city.courses[course[e]] if course.has(e) else city.courses[course[Vector2i(e.y, e.x)]].duplicate()
		if not course.has(e):
			line.reverse()
		out.append_array(line)
	out.append(to)
	return out
