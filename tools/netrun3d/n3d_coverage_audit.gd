extends SceneTree
## A-220 coverage audit (headless): every netrun room kind the game can generate and the modeled interior it gets.
##   godot --headless --path . -s tools/netrun3d/n3d_coverage_audit.gd [-- --seeds=300 --out=<file.json> --kit=<a kit .tres>]
## 1. Node types: StreetGenerator over seeds 1..N, every street depth from 3 to the HQ depth, plain and boss streets:
##    how often each node type appears, the densest street (most rooms) and the longest. With --campaigns=N, campaign
##    seeds 1..N: the mean room count of each campaign's site streets, the densest campaigns first.
## 2. Kinds: each node type's kit room kinds (CityConfig.zr_e_kit_c_rooms.kinds, the composer's choice list), the 3D
##    kind the bridge draws (a kind with no light preset falls back to dims.bridge.kind_fallback), its kind_sets on
##    both hosts, every set's hero, and the flags: FALLBACK (drawn as another kind), STUB (interior.stub_kinds: events
##    and the HQ keep their stub look, A-217 / build scope), SHARED (a set another generated kind also uses), SINGLE
##    (one set: identical rooms side by side).
## Prints a table; with --out also writes it as JSON. Exits 1 when a generated, non-stub kind is flagged.

func _init() -> void:
	var seeds: int = 300
	var out_path: String = ""
	var kit_path: String = NetrunKit3dDef.CONTENT_PATH
	var campaigns: int = 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = int(a.trim_prefix("--seeds="))
		elif a.begins_with("--out="):
			out_path = a.trim_prefix("--out=")
		elif a.begins_with("--kit="):
			kit_path = a.trim_prefix("--kit=")
		elif a.begins_with("--campaigns="):
			campaigns = int(a.trim_prefix("--campaigns="))
	var C: TakeoverContent = TakeoverContent.shared()
	var cfg: CityConfig = load("res://content/config/city_config.tres")
	var def: NetrunKit3dDef = load(kit_path)
	var it: Dictionary = def.dims.get("interior", {})
	var bd: Dictionary = def.dims.get("bridge", {})
	# ---- 1. node types across seeds and lengths
	var types: Dictionary = {}
	var densest: Dictionary = {"n": 0}
	var longest: Dictionary = {"depth": 0}
	var max_d: int = maxi(C.lv("hqDepth"), C.lv("streetDepth"))
	for seed in range(1, seeds + 1):
		for depth in range(3, max_d + 1):
			for boss: bool in [false, true]:
				var s: StreetState = StreetGenerator.generate(seed, 2, StreetGenerator.options(depth, boss), C)
				var n: int = 0
				for layer: Array in s.layers:
					for nd: StreetNodeState in layer:
						types[nd.type] = int(types.get(nd.type, 0)) + 1
						n += 1
				if n > int(densest["n"]):
					densest = {"n": n, "seed": seed, "depth": depth, "boss": boss}
				if depth > int(longest["depth"]):
					longest = {"depth": depth, "seed": seed, "n": n, "boss": boss}
	# ---- 1b. campaign seeds 1..--campaigns: every non-HQ site's street (as the game opens it), its room count; the
	# densest campaign by its mean (the capture plays a campaign's first street, so a campaign of dense sites)
	var dense: Array = []
	for cs in range(1, campaigns + 1):
		var cst: BCampaignState = BCampaignSession.new_campaign(cs).c
		var ns: Array = []
		for site: Dictionary in cst.sites:
			if String(site.get("id", "")) == BCampaignState.HQ:
				continue
			var st2: StreetState = StreetGenerator.generate(int(site["seed"]), 2, StreetGenerator.options(0, false), C)
			var n2: int = 0
			for layer: Array in st2.layers:
				n2 += layer.size()
			ns.append(n2)
		if ns.is_empty():
			continue
		var mean: float = 0.0
		for v: int in ns:
			mean += float(v)
		mean /= float(ns.size())
		dense.append({"campaign": cs, "mean": snappedf(mean, 0.01), "max": ns.max(), "min": ns.min(), "sites": ns.size()})
	dense.sort_custom(func(p: Dictionary, q: Dictionary) -> bool:
		if float(p["mean"]) != float(q["mean"]):
			return float(p["mean"]) > float(q["mean"])
		return int(p["campaign"]) < int(q["campaign"]))
	if not dense.is_empty():
		print("densest campaigns (mean rooms per site street): %s" % str(dense.slice(0, 5)))
		for cs: int in [6, 7, 11]:
			for d: Dictionary in dense:
				if int(d["campaign"]) == cs:
					print("campaign %d: %s" % [cs, str(d)])
	# ---- 2. kinds, sets, heroes, flags
	var kmap: Dictionary = cfg.zr_e_kit_c_rooms["kinds"]
	var stubs: Array = it.get("stub_kinds", [])
	var fallback: String = String(bd.get("kind_fallback", "terminal"))
	var kit := NetrunModuleKit.new(def, 6)
	var drawn: Dictionary = {}  # 3D kind -> [node types]
	var rows: Array = []
	var type_keys: Array = kmap.keys()
	IdSort.sort_ids(type_keys)
	for t: String in type_keys:
		for k: String in kmap[t]:
			var k3: String = k if def.light_presets.has(k) else fallback
			if not drawn.has(k3):
				drawn[k3] = []
			drawn[k3].append(t)
			rows.append({"type": t, "kind": k, "kind3d": k3, "count": int(types.get(t, 0))})
	var set_users: Dictionary = {}  # set -> {3D kind: true}
	for k3: String in drawn.keys():
		for host: String in ["work", "corp"]:
			for v in 8:
				var sn: String = kit.interior_set_of(k3, host, v)
				if not set_users.has(sn):
					set_users[sn] = {}
				set_users[sn][k3] = true
	var bad: int = 0
	print("A-220 coverage audit: %d seeds x depths 3..%d x plain / boss" % [seeds, max_d])
	print("node types: %s" % str(types))
	print("densest street: %s; longest: %s" % [str(densest), str(longest)])
	print("type | kind | 3D kind | sets (work / corp) | heroes | flags")
	for r: Dictionary in rows:
		var k3: String = r["kind3d"]
		var work: Array = []
		var corp: Array = []
		for v in 8:
			var sw: String = kit.interior_set_of(k3, "work", v)
			var sc: String = kit.interior_set_of(k3, "corp", v)
			if not work.has(sw):
				work.append(sw)
			if not corp.has(sc):
				corp.append(sc)
		var heroes: Array = []
		for sn: String in work + corp:
			var h: String = String(((it.get("sets", {}) as Dictionary).get(sn, {}) as Dictionary).get("hero", ""))
			if not heroes.has(h):
				heroes.append(h)
		var flags: Array = []
		if k3 != String(r["kind"]):
			flags.append("FALLBACK->" + k3)
		if stubs.has(k3):
			flags.append("STUB")
		for sn: String in work + corp:
			if (set_users.get(sn, {}) as Dictionary).size() > 1 and not flags.has("SHARED"):
				flags.append("SHARED")
		if work.size() < 2:
			flags.append("SINGLE")
		r["sets_work"] = work
		r["sets_corp"] = corp
		r["heroes"] = heroes
		r["flags"] = flags
		var gap: bool = not stubs.has(k3) and (flags.has("SHARED") or flags.has("SINGLE") or k3 != String(r["kind"]))
		if gap and int(r["count"]) > 0:
			bad += 1
		print("%s | %s | %s | %s / %s | %s | %s%s" % [r["type"], r["kind"], k3, ",".join(work), ",".join(corp),
			",".join(heroes), " ".join(flags), "  <- GAP" if gap else ""])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(JSON.stringify({"types": types, "densest": densest, "longest": longest, "campaigns": dense, "rows": rows}, "  "))
		f.close()
	print("A-220 COVERAGE: %s (%d gaps)" % ["PASS" if bad == 0 else "GAPS", bad])
	quit(0 if bad == 0 else 1)
