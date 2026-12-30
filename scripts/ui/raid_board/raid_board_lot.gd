class_name RaidBoardLot
extends RefCounted
## Where the house of a raid's site stands: on the corner the raid goes for, by one of its streets, its front to whoever looks at the
## board from the street. Only a picture: no rule knows of it. The same raid always gives the same lot.

const NEAR := 130.0
const STEP := 3.0
const SAMPLES := 5
## What a lot is chosen by: that its front shows, that it is behind the crossing, that it is near.
const FACING := 2.6
const BEHIND := 0.7
const FAR := 0.012
const LEAST_FACING := 0.4
## A house that turns its end to the street is worth this much less, and has a yard this deep before its front (metres).
const END_ON := 0.35
const YARD := 24.0

## The middle of its front on the ground (city metres), the way its front looks, and its four corners.
var front := Vector2.ZERO
var out := Vector2.DOWN
var ring := PackedVector2Array()
## The ground the city leaves free for it: its own, and its yard.
var free := PackedVector2Array()


## The lot for a house `size` (front, depth) at corner `n`, or null when there is no room for one.
static func find(model: RaidBoardModel, n: int, look: RaidBoardLookData, size: Vector2, set_back: float) -> RaidBoardLot:
	var mid := model.corners[n]
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	var away := Vector2(cos(yaw), -sin(yaw))
	var near: Array[PackedVector2Array] = []
	for i in (model.data["streets"] as Array).size():
		var line := model.course(i)
		if model.data["streets"][i]["kind"] != "tunnel" and PencilShapes.bounds(line, NEAR).has_point(mid):
			near.append(line)
	var best: RaidBoardLot = null
	var most := -INF
	for line in near:
		var t := size.x * 0.5
		var long := PencilShapes.length_of(line)
		while t < long:
			var part := PencilShapes.trim(line, maxf(0.0, t - 1.0), minf(long, t + 1.0))
			t += STEP
			if part.size() < 2 or part[0].distance_to(mid) > NEAR:
				continue
			var d := (part[part.size() - 1] - part[0]).normalized()
			for side: float in [-1.0, 1.0]:
				var back := d.orthogonal() * side
				var edge := part[0] + back * (look.road_half + set_back)
				for out_way: Vector2 in [-back, d, -d]:  # its front to the street, or its end, and then a yard before its front
					var facing := -out_way.dot(away)
					if facing < LEAST_FACING:
						continue
					var lot := RaidBoardLot.new()
					lot.out = out_way
					var on_street := out_way == -back
					lot.front = edge if on_street else edge + back * size.x * 0.5 + out_way * size.y * 0.5
					var half := out_way.orthogonal() * size.x * 0.5
					lot.ring = PackedVector2Array([lot.front - half, lot.front + half, lot.front + half - out_way * size.y, lot.front - half - out_way * size.y])
					lot.free = lot.ring if on_street else PackedVector2Array([lot.front - half + out_way * YARD, lot.front + half + out_way * YARD, lot.ring[2], lot.ring[3]])
					var to := lot.middle() - mid
					var worth := FACING * facing + BEHIND * to.normalized().dot(away) - FAR * to.length() - (0.0 if on_street else END_ON)
					if worth > most and lot._is_clear(near, model, look, set_back):
						most = worth
						best = lot
	return best


func _is_clear(near: Array[PackedVector2Array], model: RaidBoardModel, look: RaidBoardLookData, set_back: float) -> bool:
	if not Geometry2D.intersect_polygons(ring, model.city.river).is_empty():
		return false
	for k in 4:
		for i in SAMPLES:
			var p := ring[k].lerp(ring[(k + 1) % 4], float(i) / SAMPLES)
			for line in near:
				if _off(p, line) < look.road_half + set_back - 0.3:
					return false
			for line in model.city.decks:
				if _off(p, line) < look.deck_half + 2.0:
					return false
	return true


static func _off(p: Vector2, line: PackedVector2Array) -> float:
	var least := INF
	for k in line.size() - 1:
		least = minf(least, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1])))
	return least


## Where the middle of its front stands and how it is turned, in world units `metre` big.
func place(metre: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)).scaled(Vector3.ONE * metre), Vector3(front.x, 0.0, front.y) * metre)


## The middle of it (city metres).
func middle() -> Vector2:
	return (ring[0] + ring[2]) * 0.5
