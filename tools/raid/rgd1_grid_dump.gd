extends Node
## RGD1 export tool: dumps every raid stop grid of the port's real city raids as JSON for the browser prototype
## (tools/proto_web/campaign_auto.html). Headless, run as a scene (the autoloads must exist):
##   godot --headless --path . res://tools/raid/rgd1_grid_dump.tscn -- --seeds=1-12 --out=res://tools/proto_web/export/city_grids
## Raids per seed are built exactly as tools/raid/rb1_free_cells.gd does: street rows 0..4 x target columns 1..3,
## a fresh city-mode campaign with that row's sites 1..column claimed, the target's operative stationed with one launch,
## begin_raid at the first Heat mark. Every stop's BCampaignRaid.stop_grid(i) is dumped. Deterministic: no timestamps,
## sorted keys, so two runs give byte-identical files. Numbers are read from config, nothing is tuned.

var seeds: Array[int] = []
var out_dir: String = "res://tools/proto_web/export/city_grids"


func _ready() -> void:
	var seed_arg: String = "1-12"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seed_arg = a.substr(8)
		elif a.begins_with("--out="):
			out_dir = a.substr(6)
	var parts: PackedStringArray = seed_arg.split("-")
	var lo: int = int(parts[0])
	var hi: int = int(parts[1]) if parts.size() > 1 else lo
	for s in range(lo, hi + 1):
		seeds.append(s)
	_run.call_deferred()


func _session(seed: int, row: int, tcol: int) -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(seed, null, null, BCitySource.maker())
	g.move("op:%s" % g.cr.op_classes[0])
	g.move("op:%s" % g.cr.op_classes[1])
	g.move("start")
	var target: Dictionary = {}
	for x in g.c.sites:
		if int(x["row"]) == row and int(x["col"]) >= 1 and int(x["col"]) <= tcol:
			x["state"] = "claimed"
			g.c.claim_seq += 1
			x["claimedAt"] = g.c.claim_seq
			x["assets"] = {}
			if int(x["col"]) == tcol:
				target = x
	g.stn()
	g.c.stn_at[g.c.crew[0].id] = String(target["id"])
	g.c.stn_launches[String(target["id"])] = 1
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	return g


func _ints(a: Variant) -> Array:
	var out: Array = []
	for v in a:
		out.append(int(v))
	return out


func _cell(c: RaidGrid.Cell) -> Dictionary:
	var idx: Dictionary = {}
	for k in c.idx:
		idx[str(k)] = int(c.idx[k])
	return {"id": c.id, "x": c.x, "y": c.y, "road": c.road, "paths": _ints(c.paths), "idx": idx, "entry": c.entry,
		"entries": _ints(c.entries), "hq": c.hq, "water": c.water, "spur": c.spur}


func _path(p: RaidGrid.Path) -> Dictionary:
	return {"id": p.id, "name": p.name, "cells": _ints(p.cells), "n": p.n}


func _grid(gr: RaidGrid) -> Dictionary:
	var cells: Array = []
	for c in gr.cells:
		cells.append(_cell(c))
	var paths: Array = []
	for p in gr.paths:
		paths.append(_path(p))
	var sites: Array = []
	for s in gr.sites:
		var d: Dictionary = {}
		for k in s:
			d[str(k)] = s[k]
		sites.append(d)
	return {"layout_id": gr.layout_id, "w": gr.w, "h": gr.h, "np": gr.np, "hq": gr.hq, "manhattan": gr.manhattan,
		"cells": cells, "paths": paths, "inter": _ints(gr.inter), "choke": _ints(gr.choke), "spot_cells": _ints(gr.spot_cells),
		"turret_cells": _ints(gr.turret_cells), "sites": sites, "road_all": _ints(gr.road_all), "city": gr.city}


func _write(path: String, d: Variant) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "", true) + "\n")
	f.close()


func _run() -> void:
	TakeoverContent.shared().levers["routeRule"] = 1
	var city: BCityConfigData = BCityConfigData.shipped()
	var rk: RaidContent = RaidContent.shared()
	var cfg: Dictionary = {"raid_entry_gap": city.raid_entry_gap, "raid_stop_spacing_lots": city.raid_stop_spacing_lots,
		"raid_cell_lots_min": city.raid_cell_lots_min, "site_raid_cell_lots": city.site_raid_cell_lots,
		"route_pass_lots": city.route_pass_lots, "grid_w": rk.cfg.grid_w, "grid_h": rk.cfg.grid_h, "camp_gap": rk.cfg.camp_gap,
		"spot_beside": rk.cfg.spot_beside}
	DirAccess.make_dir_recursive_absolute(out_dir)
	var index: Array = []
	var total: int = 0
	for seed in seeds:
		var raids: Array = []
		for row in 5:
			for tcol in range(1, 4):
				var g: BCampaignSession = _session(seed, row, tcol)
				var stops: Array = g.c.rctx["stops"]
				var out_stops: Array = []
				for i in stops.size():
					var gr: RaidGrid = g.raid.stop_grid(i)
					if gr == null:
						continue
					out_stops.append({"stop": i, "stop_id": String(stops[i]), "grid": _grid(gr)})
					total += 1
				raids.append({"seed": seed, "row": row, "col": tcol, "entry_gap": city.raid_entry_gap, "stops": out_stops})
		var fname: String = "seed_%02d.json" % seed
		_write(out_dir.path_join(fname), {"seed": seed, "entry_gap": city.raid_entry_gap, "raids": raids})
		index.append({"seed": seed, "file": fname, "raids": raids.size()})
		print("rgd1: seed ", seed, " done")
	_write(out_dir.path_join("index.json"), {"config": cfg, "seeds": index, "grids": total,
		"order": "raids = street row 0..4 x target column 1..3; stops = route stop 0.."})
	print("rgd1: grids ", total)
	get_tree().quit(0)
