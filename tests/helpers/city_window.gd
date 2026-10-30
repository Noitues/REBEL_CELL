class_name CityWindow
extends RefCounted
## Test helper: a window of a seed's real layout picked from the layout itself, so a test that needs "a dense built part of the city" keeps
## it whatever the layout generator does (a fixed rect went to park when layout P1 landed).


## The `size` x `size` window of city seed `city_seed`'s layout (corners on a 4-lot step, row order on a tie) holding the most building lots.
static func densest(city_seed: int, size: int) -> Rect2i:
	var plan := CityPlan.for_seed(city_seed)
	var lots := CityA2Builder.lots_for(plan, CityPlan.plan_config(), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
	var R: Rect2i = lots["rect"]
	var kind: PackedByteArray = lots["kind"]
	var best := Rect2i(R.position, Vector2i(size, size))
	var best_n := -1
	for y0 in range(R.position.y, R.end.y - size + 1, 4):
		for x0 in range(R.position.x, R.end.x - size + 1, 4):
			var n := 0
			for j in range(y0, y0 + size):
				var row := (j - R.position.y) * R.size.x - R.position.x
				for i in range(x0, x0 + size):
					if kind[row + i] == CityA2Builder.K_BUILDING:
						n += 1
			if n > best_n:
				best_n = n
				best = Rect2i(x0, y0, size, size)
	return best
