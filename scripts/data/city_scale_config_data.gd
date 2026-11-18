class_name CityScaleConfigData
extends Resource
## PG0 (procgen slice 0, PROCGEN_REDESIGN 1.2 / 2.0, designer pick option B): the ONE metre of the city and the plan scale.
## `m_per_bu` turns every human-scale metre (storeys 3 m, eye height, seawall, facade bays) into world units (BU);
## `plan_scale` reads the A2 plan at 1:2 (the raster cell, a block, is 60.6 m); `lot_bu` is derived. Read-only at runtime; the
## shipped values live in `content/config/city/city_scale.tres`. Every metre in a config (building heights, setbacks,
## terrain relief, facade fields) reaches the world through `bu_per_m()`, never through a second literal.

const CONFIG_PATH := "res://content/config/city/city_scale.tres"

## Metres per BU (FACADE_RULES A0: a 1.8 BU storey is 3.0 m).
@export var m_per_bu: float = 1.667
## The plan's reading scale (option B: 0.5 = the A2 plan at 1:2; widths of roads are not scaled).
@export var plan_scale: float = 0.5
## Metres of the A2 plan per raster lot (the same number as `city_a2_metres_per_lot`; a test keeps them equal).
@export var plan_m_per_lot: float = 121.212
## The lot size the BU constants of the pre-PG0 configs were tuned to (6 BU = 10 m at 1.667 m per BU): `retune_k()` is the
## ratio the composition-bound constants (camera orthos, band edges, snaps) were multiplied by.
@export var legacy_lot_bu: float = 6.0


## A block (one raster cell) in world metres.
func block_m() -> float:
	return plan_m_per_lot * plan_scale


## BU per metre (1 / m_per_bu).
func bu_per_m() -> float:
	return 1.0 / m_per_bu


## One block (one raster lot, one building today) in BU.
func lot_bu() -> float:
	return block_m() / m_per_bu


## The ratio of the lot now to the lot the legacy BU constants were tuned to.
func retune_k() -> float:
	return lot_bu() / legacy_lot_bu


## The problems of this config (empty = valid).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if m_per_bu <= 0.0 or plan_scale <= 0.0 or plan_m_per_lot <= 0.0 or legacy_lot_bu <= 0.0:
		out.append("City scale: m_per_bu, plan_scale, plan_m_per_lot and legacy_lot_bu must be above 0.")
	return out
