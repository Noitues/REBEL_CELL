class_name CityUndergroundSeat
extends RefCounted
## PG4s (designer 2026-11-18: "we can supplement empty lots by utilizing underground buildings"): the underground building seated on a
## lot that has no surface building. Pure data: no storeys above ground, `levels` basement levels (drawn from the config), and a surface
## entrance (a hatch / stair kiosk footprint in metres) at the lot's centre so the lot still reads on the map. The same city seed, lot
## and config give the same record: the draw is `CityDraw.make(city_seed, CITY_BUILDINGS_STREAM, ["underground", lot.x, lot.y])`, one
## draw sequence per lot, so no other building's draw depends on it.
##
## The record: {"lot": Vector2i, "levels": int, "entrance": PackedVector2Array (metres, the kiosk's footprint, plan x / y),
## "entrance_h_m": float, "type": &"underground"}.

const TYPE: StringName = &"underground"


## The underground building of `lot` (`mpc` metres per lot).
## `offset_lots` (S8U): the entrance's centre moves by this much (lots, from the lot centre), an open lot's entrance at its edge.
static func make(city_seed: int, lot: Vector2i, mpc: float, cfg: CityBuildingsConfigData, offset_lots: Vector2 = Vector2.ZERO) -> Dictionary:
	var dr := CityDraw.make(city_seed, RngStreams.CITY_BUILDINGS_STREAM, ["underground", lot.x, lot.y])
	var levels := dr.range_i(cfg.underground_levels.x, cfg.underground_levels.y)
	var c := (Vector2(lot) + Vector2(0.5, 0.5) + offset_lots) * mpc
	var half := cfg.underground_entrance_m * 0.5
	var poly := PackedVector2Array([c + Vector2(-half.x, -half.y), c + Vector2(half.x, -half.y), c + Vector2(half.x, half.y),
		c + Vector2(-half.x, half.y)])
	return {"lot": lot, "levels": levels, "entrance": poly, "entrance_h_m": cfg.underground_entrance_h_m, "type": TYPE}
