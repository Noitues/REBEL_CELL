class_name NetrunSectionLayout
extends RefCounted
## Art lane A (netrun E12, the section stage): the run laid on the stage's one even grid (alt_E7). Stage metres: x along the
## street (L1 at the left), y up from grade (0), z toward the camera (the frontage's face at z 0, the section's face at the
## kerb, z = zr_e_stage_street_m). Each run level is a column zr_e_stage_col_m wide, centred on x 0; a frontage room takes
## its storey row above grade (rows 0 .. zr_e_grid_up_rows - 1), a section room its tier's band row under grade (-1, -2).
## The current room is laid first; its forks sit within zr_e_grid_fork_rows rows of it (above grade stays above, under stays
## under); two rooms of one column in one row: the later (id order) moves to the next free row. View only, pure: the same
## street and records give the same grid.

const ROW_MIN := -2


## The grid of street `s` (records `recs`: node id -> gs.room_lot record; place, storey, tier, slot), the room `cur` first
## and the ids of `forks` near its row: {cols: int, x0, x1 (the stage's extent along x, m), cells: id -> Vector2i(column,
## row), boxes: id -> BStreetRooms-shaped box in stage metres (front face toward +z), up: id -> bool (above grade)}.
static func lay(cfg: CityConfig, s: StreetState, recs: Dictionary, cur: int = -1, forks: Array = []) -> Dictionary:
	var cols: int = s.layers.size()
	var cw: float = cfg.zr_e_stage_col_m
	var half_w: float = float(cols) * cw * 0.5
	var out := {"cols": cols, "x0": -half_w - cfg.zr_e_stage_side_m, "x1": half_w + cfg.zr_e_stage_side_m, "cells": {}, "boxes": {},
		"up": {}}
	var lvl: Dictionary = {}
	for li in cols:
		for nd in s.layers[li]:
			lvl[(nd as StreetNodeState).id] = li
	var ids: Array = lvl.keys()
	IdSort.sort_ids(ids)
	var order: Array = []
	if cur >= 0 and lvl.has(cur):
		order.append(cur)
	var fk: Array = forks.duplicate()
	IdSort.sort_ids(fk)
	for id in fk:
		if lvl.has(id) and not order.has(id):
			order.append(id)
	for id in ids:
		if not order.has(id):
			order.append(id)
	var up_rows: int = maxi(cfg.zr_e_grid_up_rows, 1)
	var taken: Dictionary = {}
	var cur_row: int = 0
	var has_cur := false
	for id in order:
		var rec: Dictionary = recs.get(id, {})
		var li: int = int(lvl[id])
		var up: bool = is_up(rec)
		var row: int = 0
		if up:
			row = clampi(int(rec.get("storey", 0)), 0, up_rows - 1)
		else:
			row = -1 - clampi(tier_of(rec), 0, -ROW_MIN - 1)
		if has_cur and fk.has(id):
			# a fork: the free row nearest its own within zr_e_grid_fork_rows of the current room's, its own side of grade
			# first, across grade when that side is full (zr_e_grid_fork_cross)
			var best: int = row
			var best_cost: int = 1 << 20
			for r in range(cur_row - cfg.zr_e_grid_fork_rows, cur_row + cfg.zr_e_grid_fork_rows + 1):
				if r < ROW_MIN or r >= up_rows or taken.has(_key(li, r)):
					continue
				var cross: bool = (r >= 0) != up
				if cross and not cfg.zr_e_grid_fork_cross:
					continue
				var cost: int = absi(r - row) + (100 if cross else 0)
				if cost < best_cost:
					best_cost = cost
					best = r
			row = best
		var tries: int = 0
		while taken.has(_key(li, row)) and tries < up_rows - ROW_MIN:
			row = _next_row(row, up, up_rows)
			tries += 1
		if taken.has(_key(li, row)):
			# the column's own band is full: any free row of the column (above first for a frontage room)
			var above: Array = range(0, up_rows)
			var below: Array = range(-1, ROW_MIN - 1, -1)
			var any_row: Array = above + below if up else below + above
			for r in any_row:
				if not taken.has(_key(li, r)):
					row = r
					break
		taken[_key(li, row)] = true
		if id == cur:
			cur_row = row
			has_cur = true
		(out["cells"] as Dictionary)[id] = Vector2i(li, row)
		(out["up"] as Dictionary)[id] = row >= 0
		(out["boxes"] as Dictionary)[id] = cell_box(cfg, cols, li, row)
	return out


## True when room record `rec` stands above grade (a frontage room; no record: above). Pure.
static func is_up(rec: Dictionary) -> bool:
	if rec.is_empty():
		return true
	if not (rec.get("slot", {}) as Dictionary).is_empty():
		return false
	return String(rec.get("place", BStreetRun.PLACE_FRONTAGE)) == BStreetRun.PLACE_FRONTAGE


## The band tier of a section room record (its slot's tier, else its own; 0 the shallow band). Pure.
static func tier_of(rec: Dictionary) -> int:
	var sl: Dictionary = rec.get("slot", {})
	if sl.has("tier"):
		return int(sl["tier"])
	return maxi(int(rec.get("tier", 0)), 0)


## The centre x (m) of column `li` of `cols`. Pure.
static func col_x(cfg: CityConfig, cols: int, li: int) -> float:
	return (float(li) - float(cols - 1) * 0.5) * cfg.zr_e_stage_col_m


## The base and top (y, m) of grid row `row` (>= 0 storeys above grade, < 0 bands under it). Pure.
static func row_span(cfg: CityConfig, row: int) -> Vector2:
	var h: float = cfg.zr_e_stage_room_m.y
	if row >= 0:
		var b: float = cfg.zr_e_stage_ground_m + float(row) * cfg.zr_e_stage_up_pitch_m
		return Vector2(b, b + cfg.zr_e_stage_up_room_h_m)
	var tops: PackedFloat32Array = cfg.zr_e_stage_under_tops_m
	var i: int = clampi(-row - 1, 0, maxi(tops.size() - 1, 0))
	var top: float = -(tops[i] if not tops.is_empty() else 1.0)
	return Vector2(top - h, top)


## The room box of cell (`li`, `row`): BStreetRooms' shape (centre, half, s, t, base, top, underground false: every stage
## room is a cut-open box with its ceiling), its open front on the frontage face (z 0) above grade or the section face (z =
## zr_e_stage_street_m) under it, zr_e_stage_room_m deep behind. Pure.
static func cell_box(cfg: CityConfig, cols: int, li: int, row: int) -> Dictionary:
	var rm: Vector3 = cfg.zr_e_stage_room_m
	var ys: Vector2 = row_span(cfg, row)
	var zf: float = 0.0 if row >= 0 else cfg.zr_e_stage_street_m
	var c := Vector3(col_x(cfg, cols, li), (ys.x + ys.y) * 0.5, zf - rm.z * 0.5)
	return {"centre": c, "half": Vector3(rm.x * 0.5, (ys.y - ys.x) * 0.5, rm.z * 0.5), "s": Vector2(1, 0), "t": Vector2(0, -1),
		"base": ys.x, "top": ys.y, "underground": false, "door": Vector2(c.x, zf)}


static func _key(li: int, row: int) -> String:
	return "%d/%d" % [li, row]


static func _next_row(row: int, up: bool, up_rows: int) -> int:
	if up:
		return row + 1 if row + 1 < up_rows else 0
	return row - 1 if row - 1 >= ROW_MIN else -1
