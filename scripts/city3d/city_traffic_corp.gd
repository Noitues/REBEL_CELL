class_name CityTrafficCorp
extends RefCounted
## Art variant (designer, 2026-10-30): the city's colour comes only from traffic. Every car takes ONE corporation, picked the way a building's is (CityCorpColor.weights: random, weighted toward the nearest HQ,
## capped at `cfg.corp_max_share`), seeded per car from the city seed and the car's key, so it is deterministic. A car's headlights are its corporation colour lerped toward white, its taillights the same hue
## at a lower value, saturated. Everything is behind `CityConfig.traffic_corp_colour_on` (default off); the tuning lives in the `traffic_*` exports of CityConfig. Pure and view-only.

## The corporations that have an HQ in the city (CityCorpColor.present order).
var corps: Array[StringName] = []
## corp id -> HQ centre in lots.
var hq_at: Dictionary = {}
var city_seed: int = 0
var cfg: CityConfig


## The picker for a city with HQ table `hqs` (corp id -> Rect2i of lots). A city with no known HQ gives an empty picker (every car white).
static func make(p_cfg: CityConfig, hqs: Dictionary, p_city_seed: int) -> CityTrafficCorp:
	var t := CityTrafficCorp.new()
	t.cfg = p_cfg
	t.city_seed = p_city_seed
	t.corps = CityCorpColor.present(p_cfg, hqs)
	for c in t.corps:
		var r: Rect2i = hqs[c] if hqs.has(c) else hqs[String(c)]
		t.hq_at[c] = Vector2(r.get_center())
	return t


## The corporation of the car with key `key` at lot point `lot`: the seeded draw over CityCorpColor.weights. &"" when the city has no corporation.
func corp_of(lot: Vector2, key: int) -> StringName:
	if corps.is_empty():
		return &""
	var w := CityCorpColor.weights(cfg, corps, hq_at, lot)
	var u := CityMeshKit.hash01(key, cfg.traffic_corp_salt + city_seed % 997, 5)
	for i in corps.size():
		if u < w[i]:
			return corps[i]
		u -= w[i]
	return corps[corps.size() - 1]


## The corporation colour of the car (white when the city has no corporation).
func colour_of(lot: Vector2, key: int) -> Color:
	var c := corp_of(lot, key)
	if c == &"":
		return Color.WHITE
	return cfg.corp_colors.get(c, Color.WHITE)


## Headlight: the corporation colour lerped toward white by `cfg.traffic_head_white`.
static func head(cfg_: CityConfig, corp_col: Color) -> Color:
	var c := corp_col.lerp(Color.WHITE, cfg_.traffic_head_white)
	c.a = 1.0
	return c


## Taillight: the corporation hue at value `cfg.traffic_tail_value`, saturation `cfg.traffic_tail_saturation`.
static func tail(cfg_: CityConfig, corp_col: Color) -> Color:
	return Color.from_hsv(corp_col.h, cfg_.traffic_tail_saturation, cfg_.traffic_tail_value)


## Speed of a street car in BU per second: the base (`lot_bu` per `lot_s` seconds) times `cfg.traffic_street_speed`.
static func street_speed_bu(cfg_: CityConfig, lot_bu: float, lot_s: float) -> float:
	return lot_bu / maxf(lot_s, 0.01) * cfg_.traffic_street_speed


## Speed of a deck car in BU per second: `cfg.traffic_deck_speed_mult` times the street car's.
static func deck_speed_bu(cfg_: CityConfig, lot_bu: float, lot_s: float) -> float:
	return street_speed_bu(cfg_, lot_bu, lot_s) * cfg_.traffic_deck_speed_mult


## The moving cars of the deck lane rows `rows` ({"points": PackedVector3Array (uniform arc samples), "length": BU, "tail": bool}): one car every `cfg.traffic_deck_gap` BU, a seeded offset per row, each with its corporation
## from `picker` at its start point (`lot_of`: world -> lot point). Car: {"row", "phase", "speed" (loops per second along the row), "streak" (BU), "tail", "color" (corporation colour), "key"}. Pure.
static func deck_cars(cfg_: CityConfig, rows: Array[Dictionary], lot_bu: float, lot_s: float, picker: CityTrafficCorp, lot_of: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var v := deck_speed_bu(cfg_, lot_bu, lot_s)
	for r in rows.size():
		var row: Dictionary = rows[r]
		var length := float(row["length"])
		var n := maxi(1, roundi(length / maxf(cfg_.traffic_deck_gap, 0.1)))
		var off := CityMeshKit.hash01(r, 4409 + picker.city_seed % 997, 7)
		var pts: PackedVector3Array = row["points"]
		for c in n:
			var phase := fposmod((float(c) + off) / float(n), 1.0)
			var key := 2000000 + r * 4001 + c
			var p := pts[clampi(int(phase * float(pts.size() - 1)), 0, pts.size() - 1)]
			out.append({"row": r, "phase": phase, "speed": v / maxf(length, 0.01), "streak": cfg_.traffic_deck_streak, "tail": bool(row["tail"]),
				"color": picker.colour_of(lot_of.call(p), key), "key": key})
	return out
