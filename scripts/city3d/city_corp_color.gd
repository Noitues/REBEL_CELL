class_name CityCorpColor
extends RefCounted
## G1 round 27 (designer rulings 9 / 10): every building's window and neon light takes ONE corporation colour. The choice is a seeded random pick per building (a hash of the prism key and the city seed), with weights that are
## uniform over the corporations that have an HQ in the city (times `cfg.corp_base_weight`, Solace leads in this case study) and rise smoothly toward a corporation's own HQ (`corp_hq_boost`, `corp_hq_falloff_lots`).
## No corporation may take more than `cfg.corp_max_share` of the weight at any spot (the excess is spread over the others in proportion to their weights). Ties and order always follow `cfg.corp_order` (content id order).
## Pure and deterministic; the view reads `kinds` (prism key -> 1 + index in `cfg.corp_order`) when it builds the instance buffers. The kind is packed with the territory into COLOR.a (see `pack`).

## prism key -> kind (1 + the corporation's index in `cfg.corp_order`); the buildings not listed take no corporation colour (HQ stand-ins).
static var kinds: Dictionary = {}
## Art variant: the car-corporation picker while `traffic_corp_colour_on` is on (the neon kit reads it for its avenue dashes), else null.
static var traffic: CityTrafficCorp = null
## PERF4: the inputs `kinds` was last prepared for (_sig; [] = none) and its size then (a caller that cleared `kinds` since
## gets it prepared again).
static var _prepared: Array = []
static var _prepared_n: int = -1


## The inputs of a prepare: the config and its switch, the city seed, the HQ table, and the prisms' count and end keys.
static func _sig(cfg: CityConfig, hqs: Dictionary, prisms: Array[Dictionary], city_seed: int) -> Array:
	var k0: int = int(prisms[0]["key"]) if not prisms.is_empty() else -1
	var k1: int = int(prisms[-1]["key"]) if not prisms.is_empty() else -1
	return [cfg.get_instance_id(), cfg.corp_color_on, cfg.corp_order.hash(), city_seed, hqs.hash(), prisms.size(), k0, k1]


## The corporations of `cfg.corp_order` that have an HQ in `hqs` (corp id -> Rect2i of lots), in order.
static func present(cfg: CityConfig, hqs: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for c: StringName in cfg.corp_order:
		if hqs.has(c) or hqs.has(String(c)):
			out.append(c)
	return out


## The normalised weights of the corporations `corps` for a building at lot position `lot` (hq_at: corp id -> Vector2 HQ centre in lots): base x (1 + boost x DetMath.exp_f(-distance / falloff)), the cap `cfg.corp_max_share` applied,
## in the order of `corps`. The weights sum to 1 and none exceeds the cap (when the cap allows it at all: with n corporations the cap is at least 1 / n).
static func weights(cfg: CityConfig, corps: Array[StringName], hq_at: Dictionary, lot: Vector2) -> PackedFloat32Array:
	var n := corps.size()
	var w := PackedFloat32Array()
	w.resize(n)
	if n == 0:
		return w
	var total := 0.0
	for i in n:
		var c := corps[i]
		var d := lot.distance_to(hq_at[c])
		w[i] = float(cfg.corp_base_weight.get(c, 1.0)) * (1.0 + cfg.corp_hq_boost * DetMath.exp_f(-d / maxf(cfg.corp_hq_falloff_lots, 0.001)))
		total += w[i]
	for i in n:
		w[i] = w[i] / total
	var cap := maxf(cfg.corp_max_share, 1.0 / float(n) + 0.001)
	for _pass in n:
		var over := 0.0
		var free := 0.0
		for i in n:
			if w[i] > cap:
				over += w[i] - cap
				w[i] = cap
			elif w[i] < cap - 0.00001:
				free += w[i]
		if over <= 0.0000001 or free <= 0.0:
			break
		for i in n:
			if w[i] < cap - 0.00001:
				w[i] = w[i] + over * w[i] / free
	return w


## Picks the corporation colour of every prism in `prisms` into `kinds`. `hqs` is the model's HQ table (corp id -> Rect2i); a city with no HQ of a listed corporation simply has fewer colours. Returns the number of buildings coloured.
static func prepare(cfg: CityConfig, hqs: Dictionary, prisms: Array[Dictionary], city_seed: int) -> int:
	var sig := _sig(cfg, hqs, prisms, city_seed)
	if sig == _prepared and kinds.size() == _prepared_n:
		return _prepared_n  # PERF4: the same city again (the map, then the street's view of it): ~0.25 s a jack-in
	_prepared_n = _prepare_kinds(cfg, hqs, prisms, city_seed)
	_prepared = sig
	return _prepared_n


static func _prepare_kinds(cfg: CityConfig, hqs: Dictionary, prisms: Array[Dictionary], city_seed: int) -> int:
	kinds.clear()
	if not cfg.corp_color_on:
		return 0
	var corps := present(cfg, hqs)
	if corps.is_empty():
		return 0
	var hq_at := {}
	for c in corps:
		var r: Rect2i = hqs[c] if hqs.has(c) else hqs[String(c)]
		hq_at[c] = Vector2(r.get_center())
	for pr: Dictionary in prisms:
		var key := int(pr["key"])
		if key >= 7919 and key < 7919 + 64:
			continue
		var cell: Rect2i = pr["cell"]
		var lot := Vector2(cell.position) + Vector2(cell.size) * 0.5
		var w := weights(cfg, corps, hq_at, lot)
		var u := CityMeshKit.hash01(key, 9211 + city_seed % 997, 3)
		var pick := corps.size() - 1
		for i in corps.size():
			if u < w[i]:
				pick = i
				break
			u -= w[i]
		kinds[key] = 1 + cfg.corp_order.find(corps[pick])
	return kinds.size()


## The light colour of kind `kind` (1 .. corp_order.size()); white for 0.
static func color_of(cfg: CityConfig, kind: int) -> Color:
	if kind <= 0 or kind > cfg.corp_order.size():
		return Color.WHITE
	return cfg.corp_colors.get(cfg.corp_order[kind - 1], Color.WHITE)


## The sign colour of building `key`: its corporation colour, or (one sign in `cfg.corp_sign_complement`) the corporation's complementary sign colour. `fallback` when the building has no corporation colour.
static func sign_color(cfg: CityConfig, key: int, u: float, fallback: Color) -> Color:
	var k := int(kinds.get(key, 0))
	if k == 0:
		return fallback
	var corp: StringName = cfg.corp_order[k - 1]
	if u < cfg.corp_sign_complement:
		return cfg.corp_complement.get(corp, cfg.corp_colors.get(corp, fallback))
	return cfg.corp_colors.get(corp, fallback)


## The instance COLOR.a of a building with territory index `terr_idx` (0 none, 1 .. 4) and corporation kind `kind`: 1 - (terr_idx + 8 kind) / 128. The building shader decodes it the same way.
static func pack(terr_idx: int, kind: int) -> float:
	return 1.0 - float(terr_idx + 8 * kind) / 128.0
