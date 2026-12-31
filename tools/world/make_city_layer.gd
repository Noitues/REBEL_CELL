extends SceneTree
## Makes `content/config/world_city_layer.tres` from the browser's city: a good street for the run of every site, its front houses high enough for three
## lanes, and free ground for their HQ. The city file is only read. The same file gives the same layer.
##   godot --headless --path . -s tools/world/make_city_layer.gd

const CITY := "res://content/city/city.json"
const SITES := "res://content/city/districts.json"
const DISTRICTS := "res://content/city/districts.png"
## The grid taken ground is looked up in (metres).
const FINE := 6.0
## The shore's blocks (metres): the square one lies in, the ground round a house, half a street, and the least ground (square metres).
const SHORE_STEP := 250.0
const SHORE_RIM := 15.0
const SHORE_ROAD := 9.0
const SHORE_LEAST := 900.0
const THEIRS := CityViewModel.THEIRS
## The street of the run at their HQ: the one that runs straight at the Core from the south (`HqPose`), whatever its worth.
const AT_THEM := Vector2i(1426, 1)
## Its run ends before the gate (run lengths past the Core).
const AT_THEM_START := -1.48
## Metres: how far a street may be from its site, how long the run is, half the width of their HQ's plinth and what is kept free round it.
const AWAY := 260.0
const RUN := 420.0
const PLINTH := 165.0
const METRE := 0.1
const STEPS := 8.0
const GOOD := 12.0
## Metres a house needs for its shop and four rooms above each other; what the longest run asks of its steps (the rules' own most).
const LOW := 60.0
const NEED: Array[int] = [4, 4, 4, 4, 4, 4, 2]
## Streets a place has for the sites that share it, and how much of a front two of them may have in common.
const STRETCHES := 3
const SHARED := 0.15


func _init() -> void:
	var city := RaidBoardCity.read(CITY)
	var layer := WorldCityLayerData.new()
	layer.of_houses = city.footprints.size()
	var sites: Array = (JSON.parse_string(FileAccess.get_file_as_string(SITES)) as Dictionary)["sites"]
	for s: Dictionary in sites:  # their ground first: no run leads past what is gone
		if int(s["id"]) == THEIRS:
			var at := Vector2(s["x"], s["y"])
			for i in city.footprints.size():
				var foot := city.footprints[i]
				if foot.size() > 2 and absf(CityViewMesher._area(foot)) < CityViewMesher.GREAT and PencilShapes.bounds(foot).intersects(Rect2(at - Vector2.ONE * PLINTH, Vector2.ONE * PLINTH * 2.0)):
					layer.gone.append(i)
	for i in layer.gone:
		city.footprints[i] = PackedVector2Array()
	var taken := {}  # houses that are the front of a run already
	for stretch in STRETCHES:  # every site its best street first, then the others that share the place
		for s: Dictionary in sites:
			if stretch > 0 and int(s["id"]) in [CityViewModel.HOME, THEIRS]:
				continue
			var at := Vector2(s["x"], s["y"])
			var best := _best(city, at, taken if stretch > 0 else {})
			if int(s["id"]) == THEIRS:
				best = AT_THEM
				layer.starts[THEIRS] = AT_THEM_START
			if best.x < 0:
				print("NO STREET ", s["name"], " ", stretch)
				continue
			if stretch == 0:
				layer.streets[int(s["id"])] = best
			else:
				layer.others[Vector2i(int(s["id"]), stretch)] = best
			var plan := layer.plan_of(city, int(s["id"]), at, RUN, METRE, stretch)
			var raised := 0
			for h in plan.row:
				if float(h["u"]) < plan.from_u - 160.0 or float(h["u"]) > plan.to_u + 160.0:
					continue
				if int(s["id"]) == THEIRS:  # the Core is looked at over their roofs
					break
				var up := _height(int(h["i"]), float(h["wide"]))
				if up > float(h["high"]):
					layer.heights[int(h["i"])] = maxf(up, layer.heights.get(int(h["i"]), 0.0))
					raised += 1
			for h in _front(plan):
				taken[int(h["i"])] = true
			print("%-20s %d street %5d side %d worth %.1f places %d raised %d %.0f m off" % [s["name"], stretch, best.x, best.y, _worth(plan), plan.places().size(), raised, plan.at.distance_to(at)])
	layer.shore = _shore(city)
	print("shore ", layer.shore.size())
	city.blocks.append_array(layer.shore)
	layer.harbour = _harbour(city)
	print("harbour ", layer.harbour.size())
	print("raised ", layer.heights.size(), " gone ", layer.gone.size(), " saved ", ResourceSaver.save(layer, WorldCityLayerData.CONFIG_PATH))
	quit()


## Blocks round the houses that have none: in squares of `SHORE_STEP`, so that one is no greater than the city's own, with the streets left free.
func _shore(city: RaidBoardCity) -> Array[PackedVector2Array]:
	var boxes: Array[Rect2] = []
	for poly in city.blocks:
		boxes.append(PencilShapes.bounds(poly))
	var squares := {}
	for i in city.footprints.size():
		var foot := city.footprints[i]
		if foot.size() < 3 or absf(CityViewMesher._area(foot)) > CityViewMesher.GREAT:
			continue
		var mid := PencilShapes.bounds(foot).get_center()
		var held := false
		for b in boxes.size():
			held = held or (boxes[b].has_point(mid) and Geometry2D.is_point_in_polygon(mid, city.blocks[b]))
		if not held:
			var key := Vector2i((mid / SHORE_STEP).floor())
			if not squares.has(key):
				squares[key] = []
			(squares[key] as Array).append(i)
	var roads: Array[PackedVector2Array] = []
	for line in city.courses:
		for piece in Geometry2D.offset_polyline(line, SHORE_ROAD, Geometry2D.JOIN_MITER, Geometry2D.END_SQUARE):
			roads.append(piece)
	var keys: Array[Vector2i] = []
	keys.assign(squares.keys())
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x if a.x != b.x else a.y < b.y)
	var out: Array[PackedVector2Array] = []
	for key in keys:
		var parts: Array[PackedVector2Array] = []
		for i: int in squares[key]:
			for one in Geometry2D.offset_polygon(city.footprints[i], SHORE_RIM, Geometry2D.JOIN_MITER):
				parts = _joined(parts, one)
		var square := Rect2(Vector2(key) * SHORE_STEP, Vector2.ONE * SHORE_STEP)
		var frame := PackedVector2Array([square.position, Vector2(square.end.x, square.position.y), square.end, Vector2(square.position.x, square.end.y)])
		var cut: Array[PackedVector2Array] = []
		for part in parts:
			cut.append_array(Geometry2D.intersect_polygons(part, frame))
		var box := square.grow(1.0)
		for list: Array[PackedVector2Array] in [city.blocks, roads, [city.river] as Array[PackedVector2Array]]:
			for other in list:
				if other.size() > 2 and box.intersects(PencilShapes.bounds(other)):
					var left: Array[PackedVector2Array] = []
					for part in cut:
						for piece in Geometry2D.clip_polygons(part, other):
							if not Geometry2D.is_polygon_clockwise(piece):  # a hole is no ground of its own
								left.append(piece)
					cut = left
		for part in cut:
			if absf(CityViewMesher._area(part)) > SHORE_LEAST:
				out.append(part)
	return out


## `parts` with `one` laid to them; what touches grows together.
func _joined(parts: Array[PackedVector2Array], one: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for part in parts:
		var both := Geometry2D.merge_polygons(part, one).filter(func(p: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(p))
		if both.size() == 1:
			one = both[0]
		else:
			out.append(part)
	out.append(one)
	return out


## The places of the harbour: every spot of a grid that is ground (houses are near: the soil shader's own rule), with no house, street or block on it.
func _harbour(city: RaidBoardCity) -> PackedVector3Array:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SITES))
	var map := (load(DISTRICTS) as Texture2D).get_image()
	var from := float(info["from"])
	var wide := float(info["to"]) - from
	var near := func(p: Vector2) -> bool:
		var q := Vector2i(((p - Vector2(from, from)) / wide * map.get_width()).floor())
		return q.x >= 0 and q.y >= 0 and q.x < map.get_width() and q.y < map.get_height() and map.get_pixelv(q).g > 0.5
	var full := {}  # cells of 6 m that are taken
	var take := func(p: Vector2, r: float) -> void:
		for y in range(floori((p.y - r) / FINE), floori((p.y + r) / FINE) + 1):
			for x in range(floori((p.x - r) / FINE), floori((p.x + r) / FINE) + 1):
				full[Vector2i(x, y)] = true
	for foot in city.footprints:
		var box := PencilShapes.bounds(foot) if foot.size() > 2 and absf(CityViewMesher._area(foot)) < CityViewMesher.GREAT else Rect2()
		if box.has_area():
			for y in range(floori(box.position.y / FINE), floori(box.end.y / FINE) + 1):
				for x in range(floori(box.position.x / FINE), floori(box.end.x / FINE) + 1):
					full[Vector2i(x, y)] = true
	for line in city.courses:
		for k in line.size() - 1:
			var n := ceili(line[k].distance_to(line[k + 1]) / FINE)
			for i in n + 1:
				take.call(line[k].lerp(line[k + 1], float(i) / maxi(n, 1)), 15.0)
	var out := PackedVector3Array()
	var last := int(wide / WorldHarbour.CELL)
	for y in last:
		for x in last:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5) + (Vector2(from, from) / WorldHarbour.CELL).floor()) * WorldHarbour.CELL
			var free := true
			for a in range(-14, 15, 7):
				for b in range(-14, 15, 7):
					var q := p + Vector2(a, b)
					free = free and near.call(q) and not full.has(Vector2i((q / FINE).floor()))
			if not free or city.blocks.any(func(poly: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, poly)) or Geometry2D.is_point_in_polygon(p, city.river):
				continue
			var luck := fposmod(x * 0.7548776662 + y * 0.5698402910, 1.0)
			var sea := -1
			for k in 4:
				if not near.call(p + ([Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)][k] as Vector2) * 46.0):
					sea = k
			if sea >= 0 and luck < 0.3:
				out.append(Vector3(p.x, p.y, WorldHarbour.Kind.CRANE + (sea + luck) * 0.25))
			elif luck < 0.9:
				out.append(Vector3(p.x, p.y, (WorldHarbour.Kind.SHED if luck < 0.58 else WorldHarbour.Kind.STACK) + fposmod(luck * 11.0, 1.0) * 0.99))
	return out


## The best street near `at` (metres) whose front is not `taken` for the most part; (-1, 0) when there is none.
func _best(city: RaidBoardCity, at: Vector2, taken: Dictionary) -> Vector2i:
	var best := Vector2i(-1, 0)
	var most := -1e9
	for reach: float in [AWAY, AWAY * 2.0, AWAY * 3.0]:  # farther off only when there is nothing good near
		if most >= GOOD:
			break
		for i in city.courses.size():
			var line := city.courses[i]
			if line[0].distance_to(line[line.size() - 1]) < 60.0:
				continue
			var way := at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[0], line[line.size() - 1]))
			if way > reach:
				continue
			for other in 2:
				var plan := WorldStreetPlan.of(city, i, at, RUN, METRE, other == 1)
				var front := _front(plan)
				if front.filter(func(h: Dictionary) -> bool: return taken.has(int(h["i"]))).size() > front.size() * SHARED:
					continue
				if not _fits(plan):
					continue
				var worth := _worth(plan) - way / AWAY * 1.5
				if worth > most:
					most = worth
					best = Vector2i(i, other)
	return best


## Whether the longest run finds a house for every step here, once they are raised.
func _fits(plan: WorldStreetPlan) -> bool:
	for h in plan.row:
		h["was"] = h["high"]
		h["high"] = maxf(float(h["high"]), _height(int(h["i"]), float(h["wide"])))
	var can := plan.places()
	var out := not can.is_empty() and not WorldStreetPlan._pick(can, PackedInt32Array(NEED), StreetR2OneCity.floor_bu()).is_empty()
	for h in plan.row:
		h["high"] = h["was"]
	return out


## The houses a run along `plan` passes.
func _front(plan: WorldStreetPlan) -> Array[Dictionary]:
	return plan.row.filter(func(h: Dictionary) -> bool: return float(h["u"]) >= plan.from_u and float(h["u"]) <= plan.to_u)


## How good a street is for a run: its front without gaps, enough wide houses, and all of them in one line.
func _worth(plan: WorldStreetPlan) -> float:
	var bins := {}
	var off := 0.0
	for h in plan.row:
		var a := float(h["u"]) - float(h["wide"]) * 0.5
		var b := a + float(h["wide"])
		if b < plan.from_u - 40.0 or a > plan.to_u + 40.0:
			continue
		for k in range(floori(a / 10.0), ceili(b / 10.0)):
			if k * 10.0 >= plan.from_u - 40.0 and k * 10.0 <= plan.to_u + 40.0:
				bins[k] = true
		off += absf(float(h["v"]) - 15.0) * float(h["wide"]) / 100.0
	var gap := 0
	var most := 0
	for k in range(floori(plan.from_u / 10.0), ceili(plan.to_u / 10.0)):
		gap = 0 if bins.has(k) else gap + 1
		most = maxi(most, gap)
	off += 0.5 * maxi(0, most - 2) * 4.0  # a crossing is well, an open field in the middle of a run is not
	return 10.0 * bins.size() * 10.0 / (RUN + 80.0) + minf(plan.places().size(), STEPS) * 1.5 - off * 0.25


## High enough for a shop and the most rooms a step can have, some much higher; slender ones not.
func _height(i: int, wide: float) -> float:
	var luck := fposmod(i * 0.6180339887, 1.0)  # spread evenly over neighbours
	if wide < WorldStreetPlan.STEP_WIDE:
		return 30.0 + 20.0 * luck
	return lerpf(LOW, LOW + 14.0, luck * 2.0) if luck < 0.5 else (lerpf(84.0, 112.0, (luck - 0.5) * 4.0) if luck < 0.75 else lerpf(125.0, 180.0, (luck - 0.75) * 4.0))
