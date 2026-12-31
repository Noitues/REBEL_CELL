extends Node
## A-196 holo pass: scans seeds for a rs_story raid where a placed device really triggers. The same fixture as
## critic_world_capture's _rs1b_session and the same placing rule as its storyboard (_story_free: devices first, ids
## sorted, the first free slot; two pieces at the first stop, one at each new stop), played through the rules' own
## moves headless. Prints per seed the pops (device triggers) and kills per round. Usage:
## godot --headless --path . res://tools/b_capture/raid_device_scan.tscn -- --seeds=2,3,4


func _ready() -> void:
	var seeds: Array = [2, 3, 4, 5, 6, 8, 9, 10, 11, 12]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = []
			for s in a.trim_prefix("--seeds=").split(","):
				seeds.append(int(s))
	for sd in seeds:
		_scan(int(sd))
	get_tree().quit()


func _session(seed: int) -> BCampaignSession:
	TakeoverContent.shared().levers["routeRule"] = 1
	var g: BCampaignSession = BCampaignSession.new_campaign(seed, null, null, BCitySource.maker())
	g.move("op:%s" % g.cr.op_classes[0])
	g.move("op:%s" % g.cr.op_classes[1])
	g.move("start")
	var t2: Dictionary = {}
	for x in g.c.sites:
		if int(x["row"]) == g.c.our_row and (int(x["col"]) == 1 or int(x["col"]) == 2):
			x["state"] = "claimed"
			g.c.claim_seq += 1
			x["claimedAt"] = g.c.claim_seq
			x["assets"] = {}
			if int(x["col"]) == 2:
				t2 = x
	g.stn()
	if t2.is_empty():
		return null
	g.c.stn_at[g.c.crew[0].id] = String(t2["id"])
	g.c.stn_launches[String(t2["id"])] = 1
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	return g


func _place_one(g: BCampaignSession) -> bool:
	var m: BRaidPlaceModel = BRaidPlaceModel.make(g.c.rs, g.RK)
	for kind in [BRaidPlaceModel.DEVICE, BRaidPlaceModel.WEAPON]:
		var ids: Array = []
		for pc in m.pieces():
			if String(pc["kind"]) == kind and int(pc["at"]) < 0:
				ids.append(String(pc["id"]))
		IdSort.sort_ids(ids)
		for pid in ids:
			for c in m.slots(String(pid)):
				if m.piece_at(c) == "":
					g.move(m.move_for(String(pid), int(c)))
					return true
	return false


func _scan(seed: int) -> void:
	var g: BCampaignSession = _session(seed)
	if g == null:
		print("SCAN seed=%d no fixture" % seed)
		return
	var seen: Dictionary = {}
	var total: int = 0
	var log: PackedStringArray = []
	for guard in 40:
		if g.c.screen == BCampaignState.SCREEN_AFTER:
			break
		if g.c.screen == BCampaignState.SCREEN_BRIEF:
			g.move("deploy:%d" % maxi(0, g.c.credits - g.raid.slot_cost_total()))
			continue
		if g.c.rs == null:
			break
		if g.c.rs.d.get("result") != null:
			g.move("continue")
			continue
		var b: Dictionary = g.raid.route_banner()
		var si: int = int(b.get("stop", 1))
		if not seen.has(si):
			seen[si] = true
			_place_one(g)
			if si == 1:
				_place_one(g)
		g.move("round")
		var fr: Array = (g.c.rev as Dictionary).get("frames", []) if g.c.rev is Dictionary else []
		var pops: int = 0
		var kills: int = 0
		for f in fr:
			for pp in f.get("pops", []):
				if pp.get("from") == null:
					pops += 1
			kills = maxi(kills, (f.get("kills", []) as Array).size() if f.get("kills") is Array else int(f.get("kills", 0)))
		var acts: int = 0
		for dv in (g.c.rev as Dictionary).get("devs", []):
			for t in dv.get("fx", []):
				if String(t) in ["bursts", "slows", "shocks", "catches", "redirects"]:
					acts += 1
		total += pops + acts
		log.append("s%d:dev%d/act%d/k%d" % [si, pops, acts, kills])
	print("SCAN seed=%d stops=%s pops=%d rounds=%s" % [seed, str(g.c.rctx.get("stops")), total, " ".join(log)])
