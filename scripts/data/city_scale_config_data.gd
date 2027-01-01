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
## PG5 (designer ruling 2026-11-19, plate scale: "I like my original plate still"): the metres of ONE lot as the procgen stack
## builds it (S2 streets, S4 parcels, S5 buildings, the density field's heights). The approved plate holds about one building per lot,
## so the stack's lot is a building's plot, not a 60.6 m block: its streets, parcels and buildings keep their real metres and come out
## `block_m() / stack_block_m` times larger against the lot. The real-world rules (land use, wealth, corp flag, the underground seat)
## keep reading plan metres (`block_m()` per lot), so they cover the same lots. 0 = `block_m()` (the stack at the PG0 block).
@export var stack_block_m: float = 0.0
## PG5b (plate target, designer 2026-11-19): the stack's vertical scale against its plan metre. The plate (zoned_a2.json) stands
## its buildings about three times their width (median 1.04 lots tall on 0.13 lot2), taller than the field's real storeys at the
## plot metre; field heights (and the S5 towers) turn into BU at `stack_bu_per_m() * stack_height_k`. Footprints and streets keep the
## plot metre. 1 = real proportions.
@export var stack_height_k: float = 1.0


## A block (one raster cell) in world metres.
func block_m() -> float:
	return plan_m_per_lot * plan_scale


## BU per metre (1 / m_per_bu).
func bu_per_m() -> float:
	return 1.0 / m_per_bu


## One block (one raster lot, one building today) in BU.
func lot_bu() -> float:
	return block_m() / m_per_bu


## PG5: metres per lot of the procgen stack's geometry (`stack_block_m`, else the block).
func stack_m_per_lot() -> float:
	return stack_block_m if stack_block_m > 0.0 else block_m()


## PG5: BU per metre of the procgen stack's geometry (a lot is always `lot_bu()`).
func stack_bu_per_m() -> float:
	return lot_bu() / stack_m_per_lot()


## PG5b: BU per metre of the stack's heights (`stack_bu_per_m` times the plate's vertical scale `stack_height_k`).
func stack_height_bu_per_m() -> float:
	return stack_bu_per_m() * stack_height_k


## PG5: the stack's lot against the plan's block (1 = the PG0 block; 0.4 = a 24.2 m plot): a metre number that is tied to the lot
## (tower caps, block areas) is the PG0 number times this (times it squared for an area).
func stack_k() -> float:
	return stack_m_per_lot() / block_m()


## The ratio of the lot now to the lot the legacy BU constants were tuned to.
func retune_k() -> float:
	return lot_bu() / legacy_lot_bu


## The problems of this config (empty = valid).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if m_per_bu <= 0.0 or plan_scale <= 0.0 or plan_m_per_lot <= 0.0 or legacy_lot_bu <= 0.0:
		out.append("City scale: m_per_bu, plan_scale, plan_m_per_lot and legacy_lot_bu must be above 0.")
	if stack_block_m < 0.0 or (plan_scale > 0.0 and plan_m_per_lot > 0.0 and stack_block_m > block_m()):
		out.append("City scale: stack_block_m is 0 (the block) or a plot in (0, block_m].")
	if stack_height_k <= 0.0:
		out.append("City scale: stack_height_k must be above 0.")
	return out
