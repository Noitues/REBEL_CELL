extends GutTest
## Netrun FASTPATH rev 2, R2: NetrunKitInput (the real run's adapter to NetrunKitCompose) on a synthetic run and PG8a plan:
## it is deterministic; every PG8a ground band is drawn (the water table too; ruling (a)); no under-grade volume stands on
## an open room's cell; every free band cell is dressed (ruling (b): no empty earth cell); an above-grade room stands in
## a building tall enough for it; the composed street finds every piece.

const CONFIG_PATH := "res://content/config/city_config.tres"

var cfg: CityConfig = null
var kit: NetrunKitDef = null


func before_all() -> void:
	cfg = load(CONFIG_PATH) as CityConfig
	kit = load(NetrunKitDef.CONTENT_PATH) as NetrunKitDef


func _plan(lots: int) -> Dictionary:
	var lot_m := 20.0
	var span: float = float(lots) * lot_m
	var st: Array = [
		{"id": "u000", "kind": "fill", "form": "", "material": "fill", "band": true, "lot0": 0, "lot1": lots - 1, "x0": 0.0, "x1": span, "z0": 0.0, "z1": 1.0},
		{"id": "u001", "kind": "water_table", "form": "", "material": "water", "band": true, "lot0": 0, "lot1": lots - 1, "x0": 0.0, "x1": span, "z0": 9.0, "z1": 9.6},
		{"id": "u002", "kind": "rock", "form": "", "material": "rock", "band": true, "lot0": 0, "lot1": lots - 1, "x0": 0.0, "x1": span, "z0": 20.0, "z1": 30.0},
		{"id": "u003", "kind": "sewer", "form": "main", "material": "concrete_pipe", "band": false, "lot0": 0, "lot1": lots - 1, "x0": 0.0, "x1": span, "z0": 2.0, "z1": 4.4},
		{"id": "u004", "kind": "utility", "form": "gallery", "material": "concrete", "band": false, "lot0": 0, "lot1": lots - 1, "x0": 0.0, "x1": span, "z0": 4.8, "z1": 6.6},
		{"id": "u005", "kind": "utility", "form": "duct_bank", "material": "cable_conduit", "band": false, "lot0": 0, "lot1": lots - 1, "x0": 0.0, "x1": span, "z0": 0.5, "z1": 1.7},
		{"id": "u006", "kind": "service_corridor", "form": "deep", "material": "concrete", "band": false, "lot0": 0, "lot1": lots - 1, "x0": 0.0, "x1": span, "z0": 7.0, "z1": 14.0},
		{"id": "u007", "kind": "basement", "form": "slab", "material": "reinforced_concrete", "band": false, "lot0": 0, "lot1": 2, "x0": 0.0, "x1": 3.0 * lot_m, "z0": 1.0, "z1": 8.2}]
	return {"edge": "t", "lot_m": lot_m, "lots": lots, "strata": st, "slots": []}


func _case(seed: int) -> Dictionary:
	var cols := 6
	var cells: Dictionary = {1: Vector2i(0, 0), 2: Vector2i(1, -1), 3: Vector2i(2, -2), 4: Vector2i(3, -1), 5: Vector2i(3, 1),
		6: Vector2i(4, -2), 7: Vector2i(5, -1)}
	var lay: Dictionary = {"cols": cols, "cells": cells}
	var rooms: Array = []
	var states: Dictionary = {1: "walked", 2: "walked", 3: "current", 4: "next", 5: "next", 6: "ahead", 7: "ahead"}
	for id: int in cells.keys():
		rooms.append({"id": id, "type": StreetNodeState.T_FIGHT, "kind": "router", "state": states[id], "open": true, "crew": true})
	var links: Array = [[1, 2], [2, 3], [3, 4], [3, 5], [4, 6], [5, 6], [6, 7]]
	var blds: Array = []
	for i in cols:
		blds.append({"bid": "b%d" % (i / 2), "type": "walkup" if i != 3 else "", "age": 0.3, "storeys": 3 + i, "retail_ground": false,
			"lit_seed": 0})
	return NetrunKitInput.make(cfg, kit, lay, rooms, links, blds, _plan(cols), "T1", "t_run", seed)


func test_deterministic() -> void:
	assert_eq(var_to_str(_case(3)), var_to_str(_case(3)), "same run, same input")


func test_every_pg8a_band_is_drawn() -> void:
	assert_eq(_case(3)["bands"], ["fill", "water_table", "rock"], "the PG8a bands top down, the water table included")


func test_no_volume_on_an_open_room_and_every_free_cell_dressed() -> void:
	var inp: Dictionary = _case(3)
	var gr: NetrunKitCompose = NetrunKitCompose.grid(kit, cfg)
	var room_rects: Array[Rect2] = []
	var taken: Dictionary = {}
	for r: Dictionary in inp["rooms"]:
		if not bool(r["up"]):
			room_rects.append(gr.room_rect(r))
			taken[Vector2i(int(r["col"]), int(r["row"]))] = true
	var vols: Array[Rect2] = []
	for v: Dictionary in inp["under"]:
		var vr := Rect2(float(v["x0"]), float(v["y0"]), float(v["x1"]) - float(v["x0"]), float(v["y1"]) - float(v["y0"]))
		vols.append(vr)
		for rr: Rect2 in room_rects:
			assert_false(rr.grow(-2.0).intersects(vr.grow(-2.0)), "volume %s clear of the rooms" % String(v["id"]))
	var rows_n: int = int(cfg.zr_e_kit_c_under["rows"])
	for c in int(inp["cols"]):
		for r in rows_n:
			if taken.has(Vector2i(c, r)):
				continue
			var cell := Rect2(gr.xc(c), gr.feat_bottom(r) - kit.band_h, kit.col_w, kit.band_h)
			var hit: bool = false
			for vr: Rect2 in vols:
				if vr.intersects(cell.grow(-2.0)):
					hit = true
			assert_true(hit, "free cell (%d, %d) dressed" % [c, r])


func test_up_rooms_stand_in_buildings() -> void:
	var inp: Dictionary = _case(3)
	var gr: NetrunKitCompose = NetrunKitCompose.grid(kit, cfg)
	var yf: float = float(cfg.zr_e_kit_c_grid["frontage_y"])
	for r: Dictionary in inp["rooms"]:
		if not bool(r["up"]):
			continue
		var rr: Rect2 = gr.room_rect(r)
		var ok: bool = false
		for b: Dictionary in inp["buildings"]:
			var top: float = yf - float(b["storeys"]) * kit.storey_h
			if float(b["x0"]) <= rr.get_center().x and rr.get_center().x < float(b["x1"]) and top <= rr.position.y:
				ok = true
		assert_true(ok, "room %d inside a building" % int(r["id"]))


func test_composes_without_misses() -> void:
	var res: Dictionary = NetrunKitCompose.make(_case(3), kit, cfg, 3)
	assert_eq((res["missed"] as PackedStringArray).size(), 0, "every lookup finds a piece: %s" % str(res["missed"]))
	assert_eq((res["rooms"] as Dictionary).size(), 7, "every room has its rect")
