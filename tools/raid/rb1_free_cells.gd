extends Node
## RB1 measure-only tool: FREE CELLS per raid stop (the number the plan screen's chip shows) over campaign seeds, no rule
## and no shipped config changed. Headless, run as a scene (the autoloads must exist):
##   godot --headless --path . res://tools/raid/rb1_free_cells.tscn -- --seeds=1-12 --variant=base --out=<csv>
## Raids measured per seed: for each street row 0..4 and each target column 1..3 a fresh city-mode campaign with that row's
## sites 1..column claimed, the operative of the target stationed there with one launch, and begin_raid at the first
## Heat mark (the way tests/unit/test_raid_route.gd and tools/b_capture/rc1_raid_capture.gd build one). Every stop of
## the route is read at raid start from BCampaignRaid.stop_grid(i) (RR1). Per stop:
##  - stop 0 is the ACTUAL planning state (brief_preview): free = the plan screen's FREE CELLS n (legal cells of every
##    piece less the cells a piece or a post takes, RaidHoloDraw.free_cells over BRaidPlaceModel) and the pieces to place;
##  - every stop (0 too, as a cross-check) also gets the POST view: one operative stationed there, its weapon sockets
##    (RaidDock.sockets_of, the cells its weapons may dock on) less the cells a slot piece holds, and the street
##    cells and beside-the-road device cells it could use. Where a stop has no operative stationed, this is the
##    free-cell count a post would have there.
## Variants (in memory, on a copy of the values: nothing is written back to content/): see VARIANTS.
## Numbers are read from the campaign and raid configs; the tool tunes nothing.

const VARIANTS: Dictionary = {
	"base": {},
	## The prototype's own layouts: the same rules and levers on the page's layout library (golden mode, no city).
	"golden": {"golden": true},
	"gap2": {"city": {"raid_entry_gap": 2}},
	"gap4": {"city": {"raid_entry_gap": 4}},
	"gap5": {"city": {"raid_entry_gap": 5}},
	"gap4_win11": {"city": {"raid_entry_gap": 4}, "rk": {"grid_w": 11, "grid_h": 7}},
	"spacing6": {"city": {"raid_stop_spacing_lots": 6}},
	"spacing12": {"city": {"raid_stop_spacing_lots": 12}},
	"site_lots2": {"city": {"site_raid_cell_lots": 2}},
	"lots_min2": {"city": {"raid_cell_lots_min": 2}},
	"win_11x7": {"rk": {"grid_w": 11, "grid_h": 7}},
	"win_13x7": {"rk": {"grid_w": 13, "grid_h": 7}},
	"win_7x5": {"rk": {"grid_w": 7, "grid_h": 5}},
}

var seeds: Array[int] = []
var variant: String = "base"
var out_path: String = ""
var rows: PackedStringArray = PackedStringArray()


func _ready() -> void:
	var seed_arg: String = "1-12"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seed_arg = a.substr(8)
		elif a.begins_with("--variant="):
			variant = a.substr(10)
		elif a.begins_with("--out="):
			out_path = a.substr(6)
	var parts: PackedStringArray = seed_arg.split("-")
	var lo: int = int(parts[0])
	var hi: int = int(parts[1]) if parts.size() > 1 else lo
	for s in range(lo, hi + 1):
		seeds.append(s)
	if not VARIANTS.has(variant):
		print("rb1: unknown variant ", variant)
		get_tree().quit(2)
		return
	_run.call_deferred()


## Sets the variant's values on the shared (cached) config objects of this process only.
func _apply_variant() -> Dictionary:
	var v: Dictionary = VARIANTS[variant]
	var shown: Dictionary = {}
	var city: BCityConfigData = BCityConfigData.shipped()
	for k in (v.get("city", {}) as Dictionary):
		city.set(k, v["city"][k])
	var rk: RaidContent = RaidContent.shared()
	for k in (v.get("rk", {}) as Dictionary):
		rk.cfg.set(k, v["rk"][k])
	shown["city"] = {"raid_cell_lots_min": city.raid_cell_lots_min, "site_raid_cell_lots": city.site_raid_cell_lots, "raid_entry_gap": city.raid_entry_gap,
		"raid_stop_spacing_lots": city.raid_stop_spacing_lots, "route_pass_lots": city.route_pass_lots}
	shown["rk"] = {"grid_w": rk.cfg.grid_w, "grid_h": rk.cfg.grid_h}
	return shown


func _session(seed: int, row: int, tcol: int) -> BCampaignSession:
	var maker: Callable = Callable() if bool((VARIANTS[variant] as Dictionary).get("golden", false)) else BCitySource.maker()
	var g: BCampaignSession = BCampaignSession.new_campaign(seed, null, null, maker)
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


## The plan screen's FREE CELLS n/N for state `s` (the same count as RaidHoloDraw.free_cells over this model) and the
## pieces: [free, legal, weapons, devices, weapon_legal_free, street_dev_free, beside_dev_free].
func _actual(g: BCampaignSession, s: BRaidState) -> Array:
	var m: BRaidPlaceModel = BRaidPlaceModel.make(s, g.RK)
	var legal: Dictionary = {}
	var nw: int = 0
	var nd: int = 0
	var wleg: Dictionary = {}
	var street: Dictionary = {}
	var beside: Dictionary = {}
	for pc in m.pieces():
		var cells: Array[int] = m.slots(String(pc["id"]))
		for c in cells:
			legal[c] = true
		if String(pc["kind"]) == BRaidPlaceModel.WEAPON:
			nw += 1
			for c in cells:
				wleg[c] = true
		elif String(pc["kind"]) == BRaidPlaceModel.DEVICE:
			nd += 1
			if RaidDock.slot_piece(s, g.RK, String(pc["key"])):
				for c in cells:
					street[c] = true
			else:
				for c in cells:
					beside[c] = true
	var taken: Dictionary = {}
	for pc in m.pieces():
		if int(pc["at"]) >= 0:
			taken[int(pc["at"])] = true
	for po in m.posts():
		if int(po["cell"]) >= 0:
			taken[int(po["cell"])] = true
	var free: int = 0
	for c in legal:
		if not taken.has(c):
			free += 1
	var wf: int = 0
	for c in wleg:
		if not taken.has(c):
			wf += 1
	var unplaced: int = 0
	for pc in m.pieces():
		if int(pc["at"]) < 0:
			unplaced += 1
	return [free, legal.size(), nw, nd, wf, street.size(), beside.size(), unplaced]


## One operative of the crew at stop `i`, a throwaway raid state on its fixed grid (as BCampaignRaid.stop_sockets):
## [weapon sockets free, street cells, beside-device cells free, grid w, grid h, sockets, post cell].
func _post(g: BCampaignSession, i: int) -> Array:
	var grid: RaidGrid = g.raid.stop_grid(i)
	if grid == null:
		return []
	var id: String = String((g.c.rctx["stops"] as Array)[i])
	var o: BOperativeState = g.c.crew[0]
	var r: Dictionary = g.raid.op_record(o)
	r["spot"] = null
	r["stn"] = {"kind": "hq"} if id == BCampaignState.HQ else {"kind": BCampaignRaid.KIND_SITE, "site": id}
	var s := BRaidState.new()
	s.lv = g.RK.cfg.duplicate()
	var levers: Dictionary = {"dockRule": 1}
	for l in BCampaignRaid.DOCK_LEVERS:
		levers[l] = g.raid.lv(l)
	levers["dockHq"] = 1 if id == BCampaignState.HQ else 0
	BRaidState.apply_levers(s.lv, levers)
	s.grid = grid
	var lf: Array = []
	lf.resize(grid.np)
	lf.fill(0)
	s.d = {"ops": [r], "wpns": [], "walls": [], "dev": [], "turrets": [], "corp": [], "slots": [], "round": 1, "front": 0, "lf": lf}
	RaidDock.beacons(s, g.RK)
	var socks: Array = RaidDock.sockets_of(s, r)
	var street: int = 0
	for cl in grid.cells:
		if cl.road and not cl.hq and cl.entry < 0:
			street += 1
	var bf: int = 0
	for c in grid.cells.size():
		if RaidPlacement.why_cell(s, g.RK, r, c) == null:
			bf += 1
	return [socks.size(), street, bf, grid.w, grid.h, socks.size(), -1 if r.get("spot") == null else int(r["spot"])]


func _run() -> void:
	TakeoverContent.shared().levers["routeRule"] = 1
	var shown: Dictionary = _apply_variant()
	print("rb1: variant ", variant, " ", shown)
	rows.append("variant,seed,row,tcol,raid,stop,stop_id,kind,grid,actual,free,legal,weapons,devices,wpn_free,street_dev,beside_dev,unplaced,post_free,street,post_beside")
	var t0: int = Time.get_ticks_msec()
	for seed in seeds:
		for row in 5:
			for tcol in range(1, 4):
				var g: BCampaignSession = _session(seed, row, tcol)
				if seed == seeds[0] and row == 0 and tcol == 1:
					print("rb1: raid levers dockRadius ", g.raid.lv("dockRadius"), " dockRadiusHq ", g.raid.lv("dockRadiusHq"), " dockMin ", g.raid.lv("dockMin"),
						" dockMax ", g.raid.lv("dockMax"), " dockMaxHq ", g.raid.lv("dockMaxHq"), " dockPerSocket ", g.raid.lv("dockPerSocket"),
						" slotRule ", g.raid.lv("slotRule"), " slotShare ", g.raid.lv("slotShare"), " dockGap ", g.raid.lv("dockGap"), " stnSpread ", g.RK.cfg.stn_spread,
						" campGap ", g.RK.cfg.camp_gap, " spotBeside ", g.RK.cfg.spot_beside, " noGo ", g.RK.cfg.no_go_cells)
				var stops: Array = g.c.rctx["stops"]
				var s: BRaidState = g.raid.brief_preview()
				var act: Array = _actual(g, s)
				for i in stops.size():
					var id: String = String(stops[i])
					var pst: Array = _post(g, i)
					if pst.is_empty():
						continue
					var kind: String = "HQ" if id == BCampaignState.HQ else "site"
					var line: Array = [variant, seed, row, tcol, "r%d_%d" % [row, tcol], i, id, kind, "%dx%d" % [pst[3], pst[4]]]
					if i == 0:
						line.append_array([1, act[0], act[1], act[2], act[3], act[4], act[5], act[6], act[7]])
					else:
						line.append_array([0, "", "", "", "", "", "", "", ""])
					line.append_array([pst[0], pst[1], pst[2]])
					rows.append(",".join(PackedStringArray(line.map(func(v: Variant) -> String: return str(v)))))
		print("rb1: seed ", seed, " done ", Time.get_ticks_msec() - t0, " ms")
	if out_path != "":
		DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
		var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string("\n".join(rows) + "\n")
		f.close()
	get_tree().quit(0)
