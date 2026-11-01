class_name MovesHq
extends RefCounted
## GA1: the game moves of the HQ scene (GameMoves), by its page: the new-campaign setup (START with its picks), the HQ (JACK IN a
## Site with the runner, pick the runner, hire and recover, the market's boosts and unlocks, RECALL, CLAIM / REPAIR / UPGRADE /
## PATCH, the DOSE carry), the rank-up pick, the raid setup and report, the campaign's end. Each calls the page's own intent (the
## one its stickers and keys call) or emits the page's signal. Read from the campaign through CampaignRules, never the Control tree.


## {screen, moves} or {screen, waiting} for the HQ scene `hq`.
static func read(hq: Node) -> Dictionary:
	var page := String(hq.get("panel_name"))
	var c := RunManager.campaign
	var out: Array[Dictionary] = []
	match page:
		"start":
			out = _start(hq)
		"hq":
			if c == null:
				return {"screen": "hq", "waiting": "no campaign"}
			out = _hq(hq, c)
		"rank_pick":
			var op := CampaignRules.rank_pick_operative(c, RunManager.config())
			if op != null:
				for pick in CampaignRules.rank_pick_options(c, RunManager.config(), op):
					var p := StringName(pick)
					var oid := op.id
					out.append(GameMoves.mv("rank:%s" % p, "%s: %s" % [TranslationServer.translate(String((GameMoves.const_of(hq, "RANK_PICK_NAMES", {}) as Dictionary).get(p, String(p)))),
							String(hq.call("_rank_pick_text", p, RunManager.config()))], func(_a: Dictionary) -> String:
						hq.call("take_rank_pick", oid, p)
						return ""))
		"raid":
			out.append(GameMoves.mv("start_defense", TranslationServer.translate("START DEFENSE"), func(_a: Dictionary) -> String:
				hq.call("request_start_defense")
				return ""))
			out.append(GameMoves.mv("back", "BACK to the HQ", func(_a: Dictionary) -> String:
				hq.call("open_hand", 0)
				return ""))
		"raid_playout":
			return {"screen": "raid_playout", "waiting": "raid playout"}
		"raid_summary":
			out.append(GameMoves.mv("continue", "BACK TO THE GRID", func(_a: Dictionary) -> String:
				hq.call("_leave_raid_report")
				return ""))
		"end_lock":
			var lock: Node = hq.get("end_lock")
			if lock == null or not is_instance_valid(lock):
				return {"screen": "campaign_end", "waiting": "the campaign's end plays"}
			out.append(GameMoves.mv("continue", "OPEN the dossier", func(_a: Dictionary) -> String:
				lock.emit_signal(&"finished")
				return ""))
		"end":
			var d := GameMoves.visible_of(hq, func(n: Node) -> bool: return n is AuditDossier)
			if d == null:
				return {"screen": "campaign_end", "waiting": "the dossier opens"}
			out.append(GameMoves.mv("new_campaign", "NEW CAMPAIGN", func(_a: Dictionary) -> String:
				d.emit_signal(&"new_campaign_pressed")
				return ""))
			out.append(GameMoves.mv("main_menu", "MAIN MENU", func(_a: Dictionary) -> String:
				d.emit_signal(&"main_menu_pressed")
				return ""))
			return {"screen": "campaign_end", "moves": out}
		_:
			return {"screen": "hq", "waiting": "the page opens"}
	out.append(GameMoves.pause_move(hq))
	return {"screen": "hq" if page == "hq" else page, "moves": out}


## The new-campaign setup: START with the target, ICE, home server, crew and city seed (each argument's legal values; the defaults
## are what the page shows picked).
static func _start(hq: Node) -> Array[Dictionary]:
	var corps: Array = []
	for corp in RunManager.available_corporations():
		corps.append([String(corp.id), TextDb.t(corp, "display_name")])
	var homes: Array = []
	for v in RunManager.available_home_variants():
		homes.append([String(v.id), TextDb.t(v, "display_name")])
	var classes: Array = []
	for cls in RunManager.available_classes():
		classes.append([String(cls.id), TextDb.t(cls, "display_name")])
	var cap := 0
	for corp in RunManager.available_corporations():
		cap = maxi(cap, RunManager.ice_cap(corp.id))
	var ices: Array = []
	for i in cap + 1:
		ices.append([i, "ICE %d" % i])
	var seed_spin := hq.find_child("SeedSpin", true, false) as SpinBox
	var seed_now := int(seed_spin.value) if seed_spin != null else 1
	var seeds: Array = []
	for k in 10:
		seeds.append([seed_now + k, "seed %d" % (seed_now + k)])
	var args := [
		GameMoves.arg("corporation", corps, corps[0][0] if not corps.is_empty() else String(RunManager.DEFAULT_CORPORATION)),
		GameMoves.arg("ice", ices, 0),
		GameMoves.arg("home", homes, String(RunManager.DEFAULT_HOME)),
		GameMoves.arg("crew", classes, String(RunManager.DEFAULT_CLASS)),
		GameMoves.arg("seed", seeds, seed_now),
	]
	return [GameMoves.mv("start", "START a new campaign", func(a: Dictionary) -> String:
		hq.call("new_campaign", int(a["seed"]), int(a["ice"]), StringName(String(a["home"])), StringName(String(a["crew"])),
			StringName(String(a["corporation"])))
		return "", args)]


## The HQ page.
static func _hq(hq: Node, c: CampaignState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var corp := RunManager.corporation
	var cfg := RunManager.config()
	var lookup := RunManager.lookup()
	var op: OperativeState = hq.call("selected_op")
	if RunManager.has_active_run():
		out.append(GameMoves.mv("resume", "JACK IN: back into the run you left", func(_a: Dictionary) -> String:
			hq.call("resume_run")
			return ""))
	else:
		var sites: Array = []
		for sd in RunManager.launchable_sites():
			sites.append(sd)
		for sd in RunManager.patrol_sites():
			if not sites.has(sd):
				sites.append(sd)
		var ids: Array = []
		for sd: SiteData in sites:
			ids.append(sd.id)
		IdSort.sort_ids(ids)
		for sid in ids:
			var site := CampaignRules.site_data(corp, StringName(sid))
			if op == null or site == null or RunManager.launch_error(op.id, site.id) != "" or not CampaignRules.can_deploy(c, corp, cfg, lookup, site):
				continue
			var fsid := site.id
			out.append(GameMoves.mv("jack_in:%s" % fsid, "JACK IN to %s (%s) with %s" % [String(hq.call("site_name", fsid)),
					TranslationServer.translate(CampaignRules.run_kind_for(c, site)), op.name], func(_a: Dictionary) -> String:
				hq.call("select_site", fsid)  # the click on its Site (the card shows it)
				hq.call("press_verb", {"verb": "JACK IN", "price": -1}, fsid)  # the JACK IN sticker
				return ""))
	# The runner: every living operative who can run, but the one picked.
	for o in c.roster:
		if not o.alive or (op != null and o.id == op.id):
			continue
		var oid := o.id
		out.append(GameMoves.mv("runner:%s" % oid, "Pick %s R%d as the runner" % [o.name, o.rank], func(_a: Dictionary) -> String:
			hq.call("pick_runner", oid)
			return ""))
	var price := CampaignRules.rookie_price(c, cfg)
	for cls in RunManager.available_classes():
		var cid := cls.id
		if CampaignRules.needs_crew(c):
			out.append(GameMoves.mv("recover:%s" % cid, "RECOVER: hire a %s rookie (%s)" % [TextDb.t(cls, "display_name"), "FREE" if price <= 0 else "%d SCHEMATICS" % price],
					func(_a: Dictionary) -> String:
				hq.call("recruit", cid)
				return ""))
		elif c.schematics >= price:
			out.append(GameMoves.mv("hire:%s" % cid, "HIRE a %s (%d SCHEMATICS)" % [TextDb.t(cls, "display_name"), price], func(_a: Dictionary) -> String:
				hq.call("recruit", cid)
				return ""))
	for b in cfg.netrun_boosts:
		if b == null or c.pending_boosts.has(b.id) or c.schematics < b.cost:
			continue
		var bid := b.id
		out.append(GameMoves.mv("boost:%s" % bid, "BUY the next run's %s (%d SCHEMATICS): %s" % [TextDb.t(b, "display_name").to_upper(), b.cost,
				TextDb.t(b, "description")], func(_a: Dictionary) -> String:
			hq.call("buy_boost", bid)
			return ""))
	var unlock_ids: Array = lookup.ids_of_class(&"ProfileUnlockData")
	IdSort.sort_ids(unlock_ids)
	for id in unlock_ids:
		var u := lookup.get_content(id) as ProfileUnlockData
		if u == null or RunManager.profile.has_unlock(u.id) or u.schematic_cost == 0 or c.schematics < u.schematic_cost:
			continue
		var uid := u.id
		out.append(GameMoves.mv("unlock:%s" % uid, "UNLOCK %s (%d SCHEMATICS)" % [TextDb.t(u, "display_name"), u.schematic_cost], func(_a: Dictionary) -> String:
			hq.call("purchase_unlock", uid)
			return ""))
	for o in c.roster:
		var where := CampaignRules.stationed_site(c, o.id)
		if not o.alive or where == &"" or CampaignRules.recall_error(c, o.id) != "":
			continue
		var roid := o.id
		out.append(GameMoves.mv("recall:%s" % roid, "RECALL %s from %s" % [o.name, String(hq.call("site_name", where))], func(_a: Dictionary) -> String:
			hq.call("recall", roid)
			return ""))
	out.append_array(_site_verbs(hq, c))
	out.append_array(_doses(hq, c))
	return out


## CLAIM (each node type the rules let it build), REPAIR, UPGRADE and PATCH on every Site whose card offers one the Cell can pay.
static func _site_verbs(hq: Node, c: CampaignState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var corp := RunManager.corporation
	var cfg := RunManager.config()
	var lookup := RunManager.lookup()
	var ids: Array = []
	for sd in corp.city_grid.sites:
		if sd != null:
			ids.append(sd.id)
	IdSort.sort_ids(ids)
	for sid in ids:
		var site := CampaignRules.site_data(corp, StringName(sid))
		var v: Dictionary = hq.call("site_verb", site, false)
		var verb := String(v.get("verb", ""))
		var fsid := site.id
		var where := String(hq.call("site_name", fsid))
		match verb:
			"CLAIM":
				for node: NetworkNodeData in hq.call("_node_choices"):
					if not CampaignRules.node_available(RunManager.profile, lookup, node) \
							or CampaignRules.claim_error(c, corp, cfg, lookup, fsid, node.id, RunManager.profile) != "":
						continue
					var nid := node.id
					out.append(GameMoves.mv("claim:%s:%s" % [fsid, nid], "CLAIM %s as %s (%d SCHEMATICS)" % [where, TextDb.t(node, "display_name"), node.install_cost],
							func(_a: Dictionary) -> String:
						hq.call("select_site", fsid)
						hq.call("pick_claim", nid)
						hq.call("press_verb", {"verb": "CLAIM", "node": String(nid)}, fsid)
						return ""))
			"REPAIR", "UPGRADE", "PATCH":
				if int(v.get("price", 0)) > c.schematics:
					continue
				var fv := v
				out.append(GameMoves.mv("%s:%s" % [verb.to_lower(), fsid], "%s %s (%d SCHEMATICS)" % [verb, where, int(v.get("price", 0))],
						func(_a: Dictionary) -> String:
					hq.call("select_site", fsid)
					hq.call("press_verb", fv, fsid)
					return ""))
	return out


## The DOSEs the next netrun carries (0 .. the most it may): the DOSE row's - and + set the same number.
static func _doses(hq: Node, c: CampaignState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not SolaceTideCampaign.active(c):
		return out
	var held: int = c.corp_theme.solace.tide.dose_cards().size()
	var top := mini(RunManager.config().dose_carry_max, held)
	for n in top + 1:
		if n == RunManager.launch_doses:
			continue
		var fn := n
		out.append(GameMoves.mv("dose:%d" % n, "DOSE: carry %d into the next netrun (%d held)" % [n, held], func(_a: Dictionary) -> String:
			RunManager.launch_doses = fn  # the DOSE row's - / + set this number
			hq.call("open_hand", int(hq.get("hand_tab")))  # the row shows it
			return ""))
	return out
