extends GutTest
## SY10 (prototype V55, lever gridSource 1): the page plays a site raid on the port's RGD1 grids (tools/proto_web/export/city_grids, written by
## tools/raid/rgd1_grid_dump.gd). The port is the truth for those grids, so a city campaign built the way the dump builds it must give the same
## grid for every stop: a seeded replay of the raid grid (layout, size, HQ, path cells, inter / choke / spot / turret cells, sites, water, spur).
## Samples across the seeds, rows and columns; the dump's own rerun is byte-identical (export README).

const CITY_GRIDS := "res://tools/proto_web/export/city_grids/seed_%02d.json"
## [seed, row, target column]
const SAMPLES: Array = [[1, 0, 1], [5, 2, 2], [9, 3, 3], [12, 4, 3]]

var _route_rule: Variant = null


func before_all() -> void:
	_route_rule = TakeoverContent.shared().levers.get("routeRule")
	TakeoverContent.shared().levers["routeRule"] = 1  # as the dump tool


func after_all() -> void:
	TakeoverContent.shared().levers["routeRule"] = _route_rule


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


func test_a_city_campaign_builds_the_dumped_raid_grids() -> void:
	var checked: int = 0
	for s in SAMPLES:
		var seed: int = int(s[0])
		var row: int = int(s[1])
		var tcol: int = int(s[2])
		var dump: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CITY_GRIDS % seed))
		var raid: Dictionary = (dump["raids"] as Array)[row * 3 + tcol - 1]
		assert_eq([int(raid["row"]), int(raid["col"])], [row, tcol], "the dump's raid order is row x column")
		var g: BCampaignSession = _session(seed, row, tcol)
		var stops: Array = g.c.rctx["stops"]
		var want: Array = raid["stops"]
		assert_eq(stops.size(), want.size(), "stops of seed %d row %d col %d" % [seed, row, tcol])
		for st in want:
			var i: int = int(st["stop"])
			var gr: RaidGrid = g.raid.stop_grid(i)
			var d: Dictionary = st["grid"]
			var tag: String = "seed %d row %d col %d stop %d (%s)" % [seed, row, tcol, i, st["stop_id"]]
			assert_eq(String(stops[i]), String(st["stop_id"]), "stop id " + tag)
			assert_not_null(gr, "grid " + tag)
			if gr == null:
				continue
			assert_eq(gr.layout_id, String(d["layout_id"]), "layout " + tag)
			assert_eq([gr.w, gr.h, gr.hq], [int(d["w"]), int(d["h"]), int(d["hq"])], "size and HQ " + tag)
			var paths: Array = []
			for p in gr.paths:
				paths.append(_ints(p.cells))
			var dpaths: Array = []
			for p in d["paths"]:
				dpaths.append(_ints((p as Dictionary)["cells"]))
			assert_eq(paths, dpaths, "path cells " + tag)
			assert_eq(_ints(gr.inter), _ints(d["inter"]), "inter " + tag)
			assert_eq(_ints(gr.choke), _ints(d["choke"]), "choke " + tag)
			assert_eq(_ints(gr.spot_cells), _ints(d["spot_cells"]), "spot cells " + tag)
			assert_eq(_ints(gr.turret_cells), _ints(d["turret_cells"]), "turret cells " + tag)
			var water: Array = []
			var spur: Array = []
			for c in gr.cells:
				if c.water:
					water.append(c.id)
				if c.spur:
					spur.append(c.id)
			var dwater: Array = []
			var dspur: Array = []
			for c in d["cells"]:
				if bool((c as Dictionary)["water"]):
					dwater.append(int(c["id"]))
				if bool((c as Dictionary)["spur"]):
					dspur.append(int(c["id"]))
			assert_eq(water, dwater, "water " + tag)
			assert_eq(spur, dspur, "spur " + tag)
			var sites: Array = []
			for x in gr.sites:
				sites.append([String(x["id"]), int(x["cell"]), int(x["path"]), int(x["idx"])])
			var dsites: Array = []
			for x in d["sites"]:
				dsites.append([String((x as Dictionary)["id"]), int(x["cell"]), int(x["path"]), int(x["idx"])])
			assert_eq(sites, dsites, "sites " + tag)
			checked += 1
	assert_gt(checked, 8, "grids compared")
