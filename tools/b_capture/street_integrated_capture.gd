extends Node
## Captures the integrated netrun street (art, B-106 / B-107: the rooms are the city's own buildings cut away from the street
## camera with our 3D room kit inside, the links lines on the road, underground rooms below grade with the foreground cut,
## the MAINFRAME sign only inside Rebel Cell territory) in the real game on the campaign's own city: plays a seeded campaign
## (the flow driver's moves), lands the first street's zoom at once, then saves:
##   land.png    the landing (rooms open, options amber),
##   hover.png   the same with the most central option hovered (pick B: pink ring, brighter room),
##   visited.png the first step that shows a walked room,
##   ug.png      the first step that shows an underground room,
##   mf.png      the first step that shows a MAINFRAME room with its sign (Rebel Cell territory); none: says so,
## and prints STREETINT lines per step and per shown room (id, type, underground, territory, sign). It walks at most
## `--streets` netrun streets. `--site=ID` (capture only, not a game rule): the first netrun goes straight to site ID's street
## (the launch is made as the session's enter_site makes it, without the reach rule), so a street with underground rooms
## or a MAINFRAME in Rebel Cell territory is reached without playing the campaign up to it. Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 2400 -- --resolution 1920x1080 \
##       res://tools/b_capture/street_integrated_capture.tscn -- --out=<dir> [--seed=7] [--streets=3] [--site=B1]

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 6000
const CITY_WAIT_CAP := 3000
const SETTLE := 60

var _out := "user://street_integrated"
var _seed := 7
var _streets := 3
var _site := ""
var _steps := 99
var game: BGame = null
var _taken: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--streets="):
			_streets = int(a.trim_prefix("--streets="))
		elif a.begins_with("--site="):
			_site = a.trim_prefix("--site=")
		elif a.begins_with("--steps="):
			_steps = int(a.trim_prefix("--steps="))
	DirAccess.make_dir_recursive_absolute(_out)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file))
	_taken[file] = true
	print("STREETINT shot ", file)


func _street_view() -> Control:
	# art lane B's flow (port-campaign-b SC3 / T1-T5): the jack-in holds the map view until its switch shows the street, and the
	# room bits play over the screens: wait (capped) until none of it plays
	for i in CITY_WAIT_CAP:
		if not (game.jacking or (game.jack != null and game.jack.playing()) or (game.fx != null and game.fx.playing())):
			break
		await get_tree().process_frame
	var v: Control = game.view if game.view != null and game.view.has_method("look_3d") else null
	if v == null:
		return null
	for i in CITY_WAIT_CAP:
		if bool(v.call("city_built")) and v.get("_city") != null and (v.get("_city") as CityView3D).model != null:
			break
		await get_tree().process_frame
	var z: CityZoomToRun = v.get("zoom")
	if z != null and is_instance_valid(z) and z.playing:
		z.complete_motion()
	# the street's own moves (lane B's K_ENTRY REVEAL / MARK / ZOOM; the chrome fades in with it): land them
	var mo: BStreetMotion = v.get("motion")
	if mo != null and is_instance_valid(mo) and mo.playing():
		mo.complete_motion()
	await _frames(SETTLE)
	return v


func _report(v: Control, tag: String) -> Dictionary:
	var s: StreetState = game.gs.c.street
	var r3: CityStreetRooms = v.get("rooms3d")
	var out := {"ug": false, "walked": false, "mf": false, "mf_room": false}
	var cam: CityIsoCamera = v.get("cam")
	print("STREETINT %s street=%s pos=%d path=%s in_street=%s shown=%d links=%d eye=%s yaw=%.1f pitch=%.1f" % [tag, s.name, s.pos, str(s.path),
		str(v.get("in_street")), r3.shown.size() if r3 != null else -1, r3.link_count if r3 != null else -1,
		str(cam.eye()) if cam != null else "-", cam.yaw_deg if cam != null else 0.0, cam.pitch_deg if cam != null else 0.0])
	if r3 == null:
		return out
	var city: CityView3D = v.get("_city")
	if cam != null and city != null:
		var e: Vector3 = cam.eye()
		print("STREETINT   eye cleared(landmark)=%s ground=%.2f" % [str(city.is_cleared(Vector2(e.x, e.z))), city.model.ground_at(CityIsoCamera.world_to_lot(city.cfg, e))])
	var ids: Array = r3.shown.keys()
	IdSort.sort_ids(ids)
	var terr: Dictionary = v.get("_terr")
	for id in ids:
		var n: StreetNodeState = s.node(int(id))
		var rec: Dictionary = r3.shown[id]
		var recs: Dictionary = v.get("_recs")
		var ug: bool = bool((rec["box"] as Dictionary)["underground"]) or not ((recs.get(int(id), {}) as Dictionary).get("slot", {}) as Dictionary).is_empty()
		print("STREETINT   room %d type=%s ug=%s terr=%s open=%.1f sign='%s' rect=%s" % [int(id), n.type, str(ug), str(terr.get(int(id), "")),
			float(rec["open"]), String(rec.get("sign", "")), str(v.call("room_rect", int(id)))])
		out["ug"] = bool(out["ug"]) or (ug and float(rec["open"]) > 0.5)
		out["walked"] = bool(out["walked"]) or s.path.has(int(id)) and int(id) != s.pos
		out["mf"] = bool(out["mf"]) or String(rec.get("sign", "")) != ""
		out["mf_room"] = bool(out["mf_room"]) or n.type == StreetNodeState.T_SHOP
	# every shop room of this street: its territory (the census for the MAINFRAME rule)
	for nd in s.nodes():
		if nd.type == StreetNodeState.T_SHOP:
			print("STREETINT   shop %d terr=%s in_frame=%s" % [nd.id, str(terr.get(nd.id, "")), str(r3.shown.has(nd.id))])
	return out


## Capture only: launches the first crew member's netrun on site `id`'s street the way BCampaignSession.enter_site does
## (district record, then start_street), skipping the reach rule, at street tier 1 (the fights stay winnable for the
## flow driver; the street, its rooms and lots come from the site and its seed, not the tier), and shows it.
func _jump(id: String) -> void:
	var gs: BCampaignSession = game.gs
	var s: Dictionary = gs.c.site(id)
	if s.is_empty() or gs.c.crew.is_empty():
		print("STREETINT no site %s" % id)
		return
	s["tries"] = int(s["tries"]) + 1
	gs.c.district = {"site": s["id"], "st": 1, "name": s["name"], "seed": s["seed"], "streetNo": int(s["tries"]) - 1,
		"boss": String(s["id"]) == BCampaignState.HQ, "reclaim": false}
	gs.c.offer = null
	gs.start_street(gs.c.crew[0])
	game.refresh()
	print("STREETINT jumped to site %s" % id)


## A debug look from above at the street's place (an iso camera over the eye), then back to the street pose.
func _overview(v: Control) -> void:
	var city: CityView3D = v.get("_city")
	var cam: CityIsoCamera = v.get("cam")
	if city == null or cam == null:
		return
	var e: Vector3 = cam.eye()
	city.set_iso(CityIsoCamera.make(city.cfg, Vector3(e.x, 0.0, e.z) + cam.forward() * 20.0, 140.0, Vector2(city.size)))
	await _frames(SETTLE)
	await _shot("overview.png")
	city.set_iso(cam)
	await _frames(SETTLE)


## The option whose rect is nearest the view's middle (ties by id).
func _central_option(v: Control) -> int:
	var best := -1
	var best_d := INF
	var ids: Array = (v.call("next_ids") as Array).duplicate()
	IdSort.sort_ids(ids)
	var mid: Vector2 = v.size * 0.5
	for id in ids:
		var r: Rect2 = v.call("room_rect", int(id))
		if r.has_area() and r.get_center().distance_to(mid) < best_d:
			best_d = r.get_center().distance_to(mid)
			best = int(id)
	return best


func _run() -> void:
	game.new_campaign(_seed)
	print("STREETINT seed=%d city_seed=%d" % [_seed, game.gs.c.city_seed])
	var last_key := ""
	var streets := 0
	var cur_street := ""
	for n in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		if _site != "" and c.screen == BCampaignState.SCREEN_MAP and streets == 0:
			_jump(_site)
			c = game.gs.c
		if c.screen == BCampaignState.SCREEN_NETRUN and c.street != null:
			var key := "%s/%d" % [c.street.name, c.street.path.size()]
			if key != last_key:
				last_key = key
				if c.street.name != cur_street:
					cur_street = c.street.name
					streets += 1
					if streets > _streets:
						break
				var v: Control = await _street_view()
				if v != null:
					var info: Dictionary = _report(v, "step")
					if not _taken.has("land.png"):
						await _shot("land.png")
						await _overview(v)
						var h := _central_option(v)
						if h >= 0:
							v.call("set_hover", h)
							await _frames(SETTLE)
							_report(v, "hover %d" % h)
							await _shot("hover.png")
							v.call("set_hover", -1)
							await _frames(5)
					if bool(info["walked"]) and not _taken.has("visited.png"):
						await _shot("visited.png")
					if bool(info["ug"]) and not _taken.has("ug.png"):
						await _shot("ug.png")
					if bool(info["mf"]) and not _taken.has("mf.png"):
						await _shot("mf.png")
					if bool(info["mf_room"]) and not bool(info["mf"]) and not _taken.has("mf_out.png"):
						await _shot("mf_out.png")
					if _taken.has("visited.png") and _taken.has("ug.png") and _taken.has("mf.png"):
						break
					if c.street.path.size() >= _steps:
						break
		var m: String = Driver.next_move(game.gs)
		if m == "" or not bool(game.apply_intent(m)["ok"]):
			break
	print("STREETINT done streets=%d shots=%s mf=%s" % [streets, str(_taken.keys()), str(_taken.has("mf.png"))])
	await _frames(5)
	get_tree().quit(0)
