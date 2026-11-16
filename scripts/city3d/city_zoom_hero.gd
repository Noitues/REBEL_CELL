class_name CityZoomHero
extends RefCounted
## ART zoom rules round 2 (docs ZOOM_RULES.md 2.1.5, tier T1): at the street camera there is at most ONE hero sign per frame and its projected area is at most `zr_hero_cap` (6 %) of the frame. Pure
## functions over {"area": share of the frame, "id": int} items; the view applies the answer (drop, or scale a panel's emission and size to the cap). Ties break by id.


## The ids to keep: the single biggest item whose area is at most the cap (none when every item is over it); the order of ties is by id.
static func pick(cfg: CityConfig, items: Array[Dictionary]) -> Array[int]:
	var best_id := -1
	var best_area := -1.0
	for it: Dictionary in items:
		var a := float(it["area"])
		if a > cfg.zr_hero_cap:
			continue
		if a > best_area or (is_equal_approx(a, best_area) and int(it["id"]) < best_id):
			best_area = a
			best_id = int(it["id"])
	var out: Array[int] = []
	if best_id >= 0:
		out.append(best_id)
	return out


## The linear scale (<= 1) that brings a panel of frame share `area` to the cap (the area scales with its square).
static func scale_to_cap(cfg: CityConfig, area: float) -> float:
	if area <= cfg.zr_hero_cap:
		return 1.0
	return sqrt(cfg.zr_hero_cap / area)


## True when a screen of world size `size` (BU, long x short side) may be the hero: at most zr_hero_max_bu long (the T1 billboard, 12-16 x 5-7 m) and zr_hero_max_bu * 0.5 on the short side.
static func size_ok(cfg: CityConfig, size: Vector2) -> bool:
	return size.x <= cfg.zr_hero_max_bu and size.y <= cfg.zr_hero_max_bu * 0.5
