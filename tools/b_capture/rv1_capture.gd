extends Node
## RV1 capture: the raid view with the C5 units, the C6 weapons and unit states, the G1c notices. A Solace city-mode
## campaign (the RC1 raid: tiers 1 and 2 claimed, one operative stationed) with the levers weaponC6 / C5 / wheel2 on and the
## raid state patched for the scene (waves, weapons, wheels: a capture, never a rule). Frames: 01 briefing, 02 incoming list
## (the order unfolded: unit legend, six states), 03 the plan with the shop under HAGGLER, 04..07 a round per weapon pair with the
## tick that shows the most of what is labelled, 08 the notices / walls / relayed reach. Prints what each frame shows.
## Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/rv1_capture.tscn -- --out=<dir>`.

const SETTLE := 40
const CITY_WAIT_CAP := 1800
const PAIRS: Array = [["EMP", "WORMP"], ["GAUSS", "SONIC"], ["CRYO", "THERM"], ["PRISM", "TESLA"]]
const WAVE: Array = [{"k": "A", "lane": 1}, {"k": "Z", "lane": 1}, {"k": "K", "lane": 1}, {"k": "N", "lane": 1}, {"k": "A", "lane": 1},
	{"k": "K", "lane": 1}]
const V1: Array = ["QUICK", "COMBO", "OVERRIDE", "W_TRACER", "W_ACID", "W_SPIKE", "STAR", "W_EDGE", "SHOT"]
const V2: Array = ["FORT", "TRAINER", "EXEC", "W_RELAY", "W_TILL", "REACH", "W_TRACER", "SHOT", "W_EDGE"]

var out_dir: String = "user://rv1_capture"
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	Settings.resolution = Vector2i(1920, 1080)
	Settings.apply_display()
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(SETTLE)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("rv1_capture: shot ", name)


func _view() -> BRaidView:
	return game.view as BRaidView


func _wait_city() -> void:
	for i in CITY_WAIT_CAP:
		if game.view is BRaidView and _view().city_built():
			await _frames(30)
			return
		await get_tree().process_frame
	print("rv1_capture: city wait hit the cap")


func _press(id: String) -> void:
	var b: Variant = _view().buttons.get(id)
	if b is Button and not (b as Button).disabled:
		(b as Button).pressed.emit()


func _session(seed: int) -> BCampaignSession:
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
	g.c.stn_at[g.c.crew[0].id] = String(t2["id"])
	g.c.stn_launches[String(t2["id"])] = 1
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	return g


func _wheel(core: String, seg: Array) -> Dictionary:
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = core
	for i in seg.size():
		(w["seg"] as Array)[i] = String(seg[i])
	return w


## The scene's patch of the raid state: the levers on, wheel2 wheels (HAGGLE + COMBO + OVERRIDE; FORT + RELAY), the waves of
## every round the C5 units, and the weapons `keys` handed to the operatives in turn.
func _patch(keys: Array) -> void:
	var s: BRaidState = game.gs.c.rs
	s.lv = s.lv.duplicate()
	s.lv.r_weapon6 = 1
	s.lv.r_dmg_type = 1
	s.lv.r_shield = 1
	s.lv.r_behavior = 1
	s.lv.wheel_rule = 1
	s.lv.wheel2 = 1
	game.gs.c.w2 = 1
	var i: int = 0
	for o in s.d["ops"]:
		var core: String = "HAGGLE" if i == 0 else "CQB"
		var seg: Array = V1 if i == 0 else V2
		o["wheel"] = _wheel(core, seg)
		o["tal"] = [core] + seg
		i += 1
	var waves: Array = s.d["waves"]
	for r in waves.size():
		waves[r] = WAVE.duplicate(true)
	var ws: Array = []
	var wid: int = int(s.d["wid"])
	for j in keys.size():
		var o2: Dictionary = (s.d["ops"] as Array)[j % (s.d["ops"] as Array).size()]
		ws.append({"id": wid, "k": String(keys[j]), "st": 1, "hold": int(o2["id"])})
		wid += 1
	s.d["wid"] = wid
	s.d["wpns"] = ws


func _dock_all() -> void:
	for pc in _view().model.pieces():
		if String(pc["kind"]) != BRaidPlaceModel.WEAPON or int(pc["at"]) >= 0:
			continue
		_view().hold(String(pc["id"]))
		var legal: Array[int] = _view().model.targets(String(pc["id"]))
		if not legal.is_empty():
			_view().click_cell(legal[0])
		await _frames(4)


## The playback tick whose frame scores best by `score` (Callable(frame) -> int).
func _best_tick(score: Callable) -> int:
	var fr: Array = _view().gs.c.rev["frames"]
	var best: int = 0
	var bs: int = -1
	for t in fr.size():
		var sc: int = int(score.call(fr[t]))
		if sc > bs:
			bs = sc
			best = t
	print("rv1_capture: best tick ", best, " of ", fr.size(), " score ", bs)
	return best


func _run() -> void:
	var lv: Dictionary = TakeoverContent.shared().levers
	var saved: Dictionary = lv.duplicate()
	for k in ["weaponC6", "dmgTypeRule", "shieldRule", "behaviorRule", "wheel2", "wheelRule", "routeRule"]:
		lv[k] = 1
	for idx in PAIRS.size():
		var keys: Array = PAIRS[idx]
		var beam_keys: Array = ["PRISM"] if idx == 3 else keys
		game.gs = _session(1)
		game.refresh()
		await _wait_city()
		if idx == 0:
			await _shot("01_briefing")
			var sk: RaidLookSkin = _view().look_skin()
			sk.set_open(true)
			_view()._fold_order()
			await _shot("02_incoming_list_legend")
			sk.set_open(false)
			_view()._fold_order()
		_press("Primary")
		await _frames(10)
		await _wait_city()
		_patch(keys)
		game.refresh()
		await _wait_city()
		if idx == 0:
			await _shot("03_plan_shop_haggler")
			print("rv1_capture: haggle ", RaidRolls.haggle(game.gs.c.rs, game.gs.RK))
			var sk2: RaidLookSkin = _view().look_skin()
			sk2.set_open(true)
			_view()._fold_order()
			await _shot("02b_incoming_list_legend_units")
			sk2.set_open(false)
			_view()._fold_order()
		await _dock_all()
		if idx == 0:
			await _beacon_reach()
		await _shot("04_%d_plan_%s" % [idx, "_".join(keys)])
		_press("Primary")
		await _frames(10)
		if _view().step() != BRaidView.STEP_PLAYBACK:
			print("rv1_capture: pair ", idx, " did not reach playback: ", _view().step())
			continue
		var m: BRaidPlaceModel = _view().model
		var fr: Array = _view().gs.c.rev["frames"]
		var tk: int = _best_tick(func(f: Dictionary) -> int:
			var n: int = 0
			for p in f["pops"]:
				if p.get("from") != null and beam_keys.has(RaidLookMarks.weapon_key_at(m, int(p["from"]))):
					n += 1
			for u in f["units"]:
				n += String(u.get("st", "")).length() * 3
			return n)
		_view().set_tick(tk)
		var sts: Array = []
		for u in fr[tk]["units"]:
			sts.append("%s:%s" % [u["k"], u.get("st", "")])
		print("rv1_capture: pair ", idx, " tick ", tk, " statuses ", sts)
		await _shot("05_%d_round_%s" % [idx, "_".join(keys)])
		if true:
			var tn: int = _best_tick(func(f: Dictionary) -> int:
				var n: int = 0
				for x in f["fired"]:
					if RaidLookMarks.NOTICE_PROCS.has(String(x["id"])):
						n += 100
				return n)
			var notice: Array = []
			for x in fr[tn]["fired"]:
				if RaidLookMarks.NOTICE_PROCS.has(String(x["id"])):
					notice.append(x["id"])
			print("rv1_capture: notice tick ", tn, " procs ", notice)
			if not notice.is_empty():
				_view().set_tick(tn)
				await _shot("06_notice_%d_%s" % [idx, notice[0].replace(" ", "_")])
	for k in saved:
		lv[k] = saved[k]
	get_tree().quit(0)


## A BEACON from the inventory onto the board, hovered: its reach with the RELAY extra (the operative holds W_RELAY).
func _beacon_reach() -> void:
	for pc in _view().model.pieces():
		if String(pc["kind"]) == BRaidPlaceModel.DEVICE and String(pc["key"]) == "BEACON" and int(pc["at"]) < 0:
			_view().hold(String(pc["id"]))
			var tg: Array[int] = _view().model.targets(String(pc["id"]))
			print("rv1_capture: beacon targets ", tg.size())
			if tg.is_empty():
				return
			_view().click_cell(tg[0])
			await _frames(6)
			for pc2 in _view().model.pieces():
				if String(pc2["kind"]) == BRaidPlaceModel.DEVICE and int(pc2["at"]) >= 0:
					_view().hold(String(pc2["id"]))
					_view().board.set_hover(int(pc2["at"]))
					print("rv1_capture: relay reach ", _view().model.device_reach(String(pc2["id"])))
					await _shot("04_relayed_device_reach")
					_view().hold("")
					return
			return
