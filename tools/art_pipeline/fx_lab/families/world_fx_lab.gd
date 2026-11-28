extends Node
## FX2-D lab (ART-FX2): films the world-space families' options on the real 3D raid city. The rs1b compact raid
## (critic_world_capture's: seed 2, route C2 > C1 > HQ) is opened through BGame; place_snap plays in planning on the
## legal cells, world_kill_burst and world_spawn_tracer in the first round's playback, frozen on the tick the event
## happens (the kill's token goes on the contact frame, as the sim's next tick). Each option is filmed as one clip
## with two events (place: dock a weapon, then post an operative; kill: a corp unit, then a breach at the core; spawn:
## a unit at the lane mouth, then a sniper's tracer at our post). Frames go to <out>/<family>_<option>/f_####.jpg
## with a meta.json (the events' host px, for the crop). Windowed only (run_windowed.py), under the slot-3 lock
## (tools/art_pipeline/fx_lab/families/world_fx_capture.py takes it).
##
##   --out=<dir> --family=<world_kill_burst|world_spawn_tracer|place_snap|all>

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const FPS := 30.0
const CITY_WAIT_CAP := 3000
const SETTLE := 45
## The clip: the first event this many frames in, the second one this many after it, frames after the second.
const PAD_PRE := 5
const GAP := 20
const PAD_POST := 16
const OPTIONS: Array[StringName] = [&"A", &"B", &"C"]
const FAMILIES: Array[String] = ["place_snap", "world_spawn_tracer", "world_kill_burst"]

var out_dir: String = "user://world_fx_lab"
var family: String = "all"
var game: BGame = null
var _pen_host: Control = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--family="):
			family = a.substr(9)
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _view() -> BRaidView:
	return game.view as BRaidView if game != null and game.view is BRaidView else null


func _show() -> void:
	game.refresh()
	for i in CITY_WAIT_CAP:
		var v: BRaidView = _view()
		if v != null and v.city_built() and not v.blending():
			break
		await get_tree().process_frame
	await _frames(SETTLE)


## critic_world_capture._rs1b_session: tiers 1 and 2 on our row claimed, one operative at tier 2, the raid begun.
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
	g.c.stn_at[g.c.crew[0].id] = String(t2["id"])
	g.c.stn_launches[String(t2["id"])] = 1
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	return g


# --- the city seams (lab only) ----------------------------------------------------------------------------------------

func _world_of_cell(c: int) -> Vector3:
	var v: BRaidView = _view()
	var g: RaidGrid = v.board.rs.grid
	var cl: RaidGrid.Cell = g.cells[c]
	var lot: Vector2 = BRaidStage.cell_lot(CityView3D.CONFIG, g, cl.x, cl.y, v.target_lot())
	return v._city.ground_world(lot)


func _world_of_lot(lot: Vector2) -> Vector3:
	return _view()._city.ground_world(lot)


func _cam() -> Camera3D:
	return _view()._city.camera


## The pen host: a full-rect Control over the raid view (on top), the city's px mapped by its stop seam.
func _host() -> Control:
	if _pen_host != null and is_instance_valid(_pen_host):
		return _pen_host
	_pen_host = Control.new()
	_pen_host.name = "FxLabPen"
	_pen_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pen_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pen_host.z_index = 100
	_view().add_child(_pen_host)
	return _pen_host


func _to_host(q: Vector2) -> Vector2:
	var seam: CityStopSeam = _view().city_stops()
	var hp: Vector2 = seam.to_host(q) if seam != null else q
	return _pen_host.get_global_transform().affine_inverse() * (_view().get_global_transform() * hp)


func _ctx(seed: int, at: Vector3, from: Vector3 = Vector3.INF) -> Dictionary:
	var c: Dictionary = {"seed": seed, "at": at, "lot_bu": CityView3D.CONFIG.lot_bu}
	if from != Vector3.INF:
		c["from"] = from
	return c


func _play(fam: String, ev: StringName, ctx: Dictionary, oid: StringName) -> void:
	var v: BRaidView = _view()
	var seam: CityStopSeam = v.city_stops()
	var bpp: float = seam.bpp() if seam != null else 1.0
	var b: WorldFxBurst = null
	match fam:
		"world_kill_burst":
			b = WorldKillBurst.play(ev, ctx, v._city, _cam(), _host(), _to_host, bpp, oid)
		"world_spawn_tracer":
			b = WorldSpawnTracer.play(ev, ctx, v._city, _cam(), _host(), _to_host, bpp, oid)
		"place_snap":
			b = PlaceSnap.play(ev, ctx, v._city, _cam(), _host(), _to_host, bpp, oid)
	print("WFX_LAB play %s %s %s burst=%s" % [fam, ev, oid, str(b != null)])


## Films one clip: event `e1` (a Callable) PAD_PRE frames in, `e2` GAP frames after, PAD_POST after the second's end.
func _film(tag: String, e1: Callable, e2: Callable, length_s: float, pts: Array) -> void:
	var dir: String = out_dir.path_join(tag)
	DirAccess.make_dir_recursive_absolute(dir)
	var n: int = PAD_PRE + GAP + ceili(length_s * FPS) + PAD_POST
	for i in n:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if i == PAD_PRE:
			e1.call()
		if i == PAD_PRE + GAP:
			e2.call()
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % i), 0.9)
	var meta := {"tag": tag, "frames": n, "fps": FPS, "events": [PAD_PRE, PAD_PRE + GAP], "pts": []}
	for w in pts:
		var hp: Vector2 = _to_host(_cam().unproject_position(w))
		var gp: Vector2 = _pen_host.get_global_transform() * hp
		meta["pts"].append([gp.x, gp.y])
	var f := FileAccess.open(dir.path_join("meta.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(meta))
	f.close()
	print("WFX_LAB film %s frames=%d" % [tag, n])


# --- the run ----------------------------------------------------------------------------------------------------------

func _run() -> void:
	var g: BCampaignSession = _session(2)
	game.gs = g
	await _show()
	g.move("deploy")
	await _show()
	var v: BRaidView = _view()
	if v == null or v.board == null:
		print("WFX_LAB no raid view")
		get_tree().quit(1)
		return
	_host()
	if family == "all" or family == "place_snap":
		await _place_snap()
	if family == "all" or family != "place_snap":
		await _to_playback()
		if family == "all" or family == "world_spawn_tracer":
			await _spawn_tracer()
		if family == "all" or family == "world_kill_burst":
			await _kill_burst()
	print("WFX_LAB done")
	get_tree().quit(0)


## Two free legal cells (ids sorted) for the planning clip.
func _free_cells() -> Array:
	var v: BRaidView = _view()
	var ids: Array = RaidHoloDraw.legal_cells(v.board).keys()
	IdSort.sort_ids(ids)
	var out: Array = []
	for c in ids:
		if v.model.piece_at(int(c)) == "":
			out.append(int(c))
	return out


func _place_snap() -> void:
	var cells: Array = _free_cells()
	if cells.size() < 2:
		print("WFX_LAB place: no free cells")
		return
	var a: Vector3 = _world_of_cell(int(cells[0]))
	var b: Vector3 = _world_of_cell(int(cells[mini(cells.size() - 1, cells.size() / 2)]))
	var len_s: float = Motion.seconds(PlaceSnap.config().budget_motion)
	for oid in OPTIONS:
		await _film("place_snap_%s" % oid, _play.bind("place_snap", PlaceSnap.DOCK_WEAPON, _ctx(31, a), oid),
			_play.bind("place_snap", PlaceSnap.PLACE_OPERATIVE, _ctx(32, b), oid), len_s, [a, b])


func _to_playback() -> void:
	var v: BRaidView = _view()
	# one piece placed for real (the view's hold + click_cell) so the round has a shooter
	for pc in v.model.pieces():
		if String(pc["kind"]) == BRaidPlaceModel.WEAPON and int(pc["at"]) < 0:
			for c in v.model.slots(String(pc["id"])):
				if v.model.piece_at(c) == "":
					v.hold(String(pc["id"]))
					v.click_cell(int(c))
					break
			break
	await _show()
	var b: Variant = _view().buttons.get("Primary")
	if b is Button and not (b as Button).disabled:
		(b as Button).pressed.emit()
	await _show()
	if _view().step() != BRaidView.STEP_PLAYBACK:
		print("WFX_LAB no playback (step %s)" % _view().step())
	_view().playing = false


## [tick, cell] of the first unit on the board, and [tick, cell] of the first unit gone at the next tick (a kill).
func _ticks() -> Dictionary:
	var fr: Array = _view()._frames()
	var out: Dictionary = {"spawn": [-1, -1], "kill": [-1, -1]}
	var seen: Dictionary = {}
	for i in fr.size():
		var us: Array = (fr[i] as Dictionary).get("units", [])
		for u in us:
			if not seen.has(u["id"]):
				seen[u["id"]] = true
				if int(out["spawn"][0]) < 0:
					out["spawn"] = [i, int(u["cell"])]
		if int(out["kill"][0]) < 0 and i + 1 < fr.size() and int((fr[i + 1] as Dictionary).get("kills", 0)) > 0:
			var nxt: Dictionary = {}
			for u2 in (fr[i + 1] as Dictionary).get("units", []):
				nxt[u2["id"]] = true
			for u in us:
				if not nxt.has(u["id"]):
					out["kill"] = [i, int(u["cell"])]
					break
	print("WFX_LAB ticks %s of %d" % [str(out), fr.size()])
	return out


func _core_world() -> Vector3:
	return _world_of_lot(_view().target_lot())


func _spawn_tracer() -> void:
	var tk: Dictionary = _ticks()
	var sp: Array = tk["spawn"]
	if int(sp[0]) < 0:
		print("WFX_LAB spawn: no unit")
		return
	var v: BRaidView = _view()
	v.set_tick(maxi(0, int(sp[0])))
	await _frames(10)
	var at: Vector3 = _world_of_cell(int(sp[1]))
	var core: Vector3 = _core_world()
	var len_s: float = Motion.seconds(WorldSpawnTracer.config().budget_motion)
	for oid in OPTIONS:
		await _film("world_spawn_tracer_%s" % oid, _play.bind("world_spawn_tracer", WorldSpawnTracer.ENEMY_SPAWN, _ctx(41, at), oid),
			_play.bind("world_spawn_tracer", WorldSpawnTracer.ENEMY_SNIPE, _ctx(42, core, at), oid), len_s, [at, core])


func _kill_burst() -> void:
	var tk: Dictionary = _ticks()
	var kl: Array = tk["kill"]
	var v: BRaidView = _view()
	if int(kl[0]) < 0:
		# no kill in the round: the first unit's cell stands in (the burst still plays on the real city)
		kl = tk["spawn"]
		print("WFX_LAB kill: no kill in the round; the first unit stands in")
	var at: Vector3 = _world_of_cell(maxi(0, int(kl[1])))
	var core: Vector3 = _core_world()
	var len_s: float = Motion.seconds(WorldKillBurst.config().budget_motion)
	var t0: int = maxi(0, int(kl[0]))
	var kill := func(oid: StringName) -> void:
		_play("world_kill_burst", WorldKillBurst.UNIT_KILL, _ctx(51, at), oid)
		# the token goes on the contact: the sim's next tick
		get_tree().create_timer(float(WorldKillBurst.plan(WorldKillBurst.UNIT_KILL, _ctx(51, at), oid).get("contact", 0.0))).timeout.connect(
			func() -> void: v.set_tick(mini(t0 + 1, v._frames().size() - 1)))
	for oid in OPTIONS:
		v.set_tick(t0)
		await _frames(6)
		await _film("world_kill_burst_%s" % oid, kill.bind(oid),
			_play.bind("world_kill_burst", WorldKillBurst.BREACH, _ctx(52, core), oid), len_s, [at, core])
