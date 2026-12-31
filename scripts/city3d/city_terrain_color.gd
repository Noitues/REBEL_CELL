class_name CityTerrainColor
extends RefCounted
## LOOK L5 (whole-city plate parity, hybrid port): the land's albedo by height, slope and noise, ported from the Blender
## plate build (art-pass city_all_corps/scripts/city_world_a2.py `terrain_col`, day TCOL): meadow -> forest with height and
## noise, rock on steep or high ground, snow on the peaks, beach on the low shore. Heights are BU (the Blender build's lot is
## the same 6 BU); `terrain_h_scale` maps the Blender thresholds onto r2's lower mountains. Pure: same inputs, same colour.

const SEED_COARSE := 7750
const SEED_FINE := 7751


## The albedo of land corner `l` (lot coordinates) of `terrain`.
static func at(cfg: CityConfig, terrain: CityA2Terrain, l: Vector2i) -> Color:
	var r: Dictionary = cfg.terrain_rule
	var k: float = cfg.terrain_h_scale
	var h := terrain.height_at(l.x, l.y)
	var sl := slope_at(cfg, terrain, l)
	var n := CityMeshKit.hash01(SEED_COARSE, l.x >> 1, l.y >> 1) * 0.5 + CityMeshKit.hash01(SEED_FINE, l.x, l.y) * 0.5
	var tc: Dictionary = cfg.terrain_colors
	var base := (tc["meadow"] as Color).lerp(tc["forest"], clampf(float(r["forest_from"]) + h / (float(r["forest_h"]) * k)
			+ (n - 0.5) * float(r["forest_noise"]), 0.0, 1.0))
	var rock := clampf((sl - float(r["rock_slope"])) / float(r["rock_slope_span"]), 0.0, 1.0) \
			+ maxf(0.0, (h - float(r["rock_h"]) * k) / (float(r["rock_h_span"]) * k))
	var c := base.lerp(tc["rock"], clampf(rock, 0.0, 1.0))
	if h > float(r["snow_h"]) * k:
		c = c.lerp(tc["snow"], clampf((h - float(r["snow_h"]) * k) / (float(r["snow_span"]) * k) + (n - 0.5) * 0.5, 0.0, 1.0))
	# Designer 2026-10-20 (the stepped coast): the shore corners at sea level take the beach too, else they read as dark
	# lot steps between the sand ones.
	if h < float(r["beach_h"]) and h >= 0.0:
		c = c.lerp(tc["beach"], float(r["beach_k"]))
	var g: float = float(r["noise_lo"]) + float(r["noise_span"]) * n
	# LOOK L5 (designer 2026-10-20, mountain character): ridges lighter and bare, gullies darker and greener, by the ground's
	# curvature over `curv_lots` lots (BU of rise against the mean of four neighbours, x `curv_k`).
	var ck: float = float(r.get("curv_k", 0.0))
	if ck > 0.0 and h > 0.0:
		var s := int(r.get("curv_lots", 3))
		var cv := h - 0.25 * (terrain.height_at(l.x + s, l.y) + terrain.height_at(l.x - s, l.y)
				+ terrain.height_at(l.x, l.y + s) + terrain.height_at(l.x, l.y - s))
		var q := clampf(cv * ck, -1.0, 1.0)
		if q > 0.0:
			c = c.lerp(tc["rock"], q * 0.6)
		else:
			c = c.lerp(tc["forest"], -q * 0.5)
		g *= 1.0 + 0.35 * q
	var out := Color(c.r * g, c.g * g, c.b * g)
	if cfg.r6_seabed_on:
		out = Color(out.r * cfg.r6_land_mul.r, out.g * cfg.r6_land_mul.g, out.b * cfg.r6_land_mul.b)  # round 33: the land past the city is dark grey-green like the ground (the plan's water mask says it is land)
	if cfg.r6_seabed_on:
		# Round 31 / 35: the translucent water reads blue only over the plan's river and the south sea (terrain at or below `r6_seabed_from`), never over land: the land colour blends to a blue seabed there (pre-divided by the ground multiplier it is drawn through).
		var sk := 0.0
		# RIV1: with the river bed the banks are level land up to the quay: no blue seabed tint on the lots beside a river (it read as a wider river).
		if not terrain.river_bed and terrain.near_plan_river(l.x, l.y):
			sk = 1.0
		elif h < cfg.r6_seabed_from:
			sk = clampf((cfg.r6_seabed_from - h) / maxf(cfg.r6_seabed_span, 0.001), 0.0, 1.0)
		if sk > 0.0:
			out = out.lerp(Color(cfg.r6_seabed.r / maxf(cfg.r6_ground_mul.r, 0.01), cfg.r6_seabed.g / maxf(cfg.r6_ground_mul.g, 0.01), cfg.r6_seabed.b / maxf(cfg.r6_ground_mul.b, 0.01)), sk)
	return out


## The ground's slope at corner `l` (rise per BU, central differences over one lot).
static func slope_at(cfg: CityConfig, terrain: CityA2Terrain, l: Vector2i) -> float:
	var dx := terrain.height_at(l.x + 1, l.y) - terrain.height_at(l.x - 1, l.y)
	var dy := terrain.height_at(l.x, l.y + 1) - terrain.height_at(l.x, l.y - 1)
	return Vector2(dx, dy).length() / (2.0 * cfg.lot_bu)
