class_name RaidWays
extends RefCounted
## The ways of a raid on several places as the map draws them: each along the streets, apart from the others, and never over our HQ or another of the places
## they want. Only their start and their ends are the rules' own: which streets each group takes is seen on the board. Pure maths, in city metres.


## One way from `start` to each of `goals`, in their order; the last one's is found first, for it is what the raid is about. They keep `clear` metres off `home`, off
## the other goals and off each other once they have left the start, and half as far off every one of `signs`.
static func apart(city: RaidBoardCity, start: Vector2, goals: Array[Vector2], home: Vector2, signs: Array[Vector2], clear: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for k in goals.size():
		var goal := goals[-1 - k]
		var off: Array[Vector2] = [home]
		off.append_array(goals)
		off = off.filter(func(p: Vector2) -> bool: return p != goal)
		for way in out:
			for p in way:
				if p.distance_to(start) > clear and p.distance_to(goal) > clear:
					off.append(p)
		var shuns := func(p: Vector2) -> bool: return p.distance_to(goal) > clear * 0.5 and (off.any(func(q: Vector2) -> bool: return q.distance_squared_to(p) < clear * clear) or signs.any(func(q: Vector2) -> bool: return q != goal and q.distance_to(p) < clear * 0.5))
		var way := CityWays.straight(CityWays.along(city, start, goal, shuns), shuns)
		if way[0] != start:
			way.insert(0, start)
		out.push_front(way)
	return out
