extends Node
## FX2-D / FX3-D lab (ART-FX1): films every event of the world-space families (the final option) on the real 3D raid
## city. The rs1b compact raid (critic_world_capture's: seed 2, route C2 > C1 > HQ) is opened through BGame;
## place_snap plays in planning on the legal cells (a lift on the cell of a piece placed for real), world_kill_burst
## and world_spawn_tracer in the first round's playback, frozen on the tick the event happens (the kill's token goes on
## the contact frame, as the sim's next tick), at the event's real spot where the round has one ("real"), else on a
## stand-in spot ("lab": no wall in the round, no crew death hook). With the FX3-D seam patch applied (the view has
## `_fx_tick`), a last clip plays the round's playback for real through the seam (cues, hit-stop).
## Each clip is <out>/<family>__<event>/f_####.jpg plus a meta.json (fps, the event's frame, its host px, real / lab,
## the plan's length). Windowed only (run_windowed.py), under the slot-3 lock (world_fx_capture.py takes it).
##
##   --out=<dir> --family=<world_kill_burst|world_spawn_tracer|place_snap|all>

const FPS := 30.0
const CITY_WAIT_CAP := 3000
const SETTLE := 45
const PAD_PRE := 6
const PAD_POST := 14
## The seam clip's length (frames).
const SEAM_FRAMES := 88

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
	if c < 0:
		return v._city.ground_world(v.target_lot())
	var g: RaidGrid = v.board.rs.grid
	var cl: RaidGrid.Cell = g.cells[c]
	return v._city.ground_world(BRaidStage.cell_lot(CityView3D.CONFIG, g, cl.x, cl.y, v.target_lot()))


func _cam() -> Camera3D:
	return _view()._city.camera


func _host() -> Control:
	if _pen_host != null and is_instance_valid(_pen_host) and _pen_host.get_parent() == _view() and not _pen_host.is_queued_for_deletion():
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
	var c: Dictionary = {"seed": seed, "at": at, "lot_bu": CityView3D.CONFIG.lot_bu, "owner": Palette.corp_color(_view().raid_corp())}
	if from != Vector3.INF:
		c["from"] = from
	return c


func _plan(fam: String, ev: StringName, ctx: Dictionary) -> Dictionary:
	match fam:
		"world_kill_burst":
			return WorldKillBurst.plan(ev, ctx)
		"world_spawn_tracer":
			return WorldSpawnTracer.plan(ev, ctx)
	return PlaceSnap.plan(ev, ctx)


func _play(fam: String, ev: StringName, ctx: Dictionary) -> void:
	var v: BRaidView = _view()
	var seam: CityStopSeam = v.city_stops()
	var bpp: float = seam.bpp() if seam != null else 1.0
	var b: WorldFxBurst = null
	match fam:
		"world_kill_burst":
			b = WorldKillBurst.play(ev, ctx, v._city, _cam(), _host(), _to_host, bpp)
		"world_spawn_tracer":
			b = WorldSpawnTracer.play(ev, ctx, v._city, _cam(), _host(), _to_host, bpp)
		"place_snap":
			b = PlaceSnap.play(ev, ctx, v._city, _cam(), _host(), _to_host, bpp)
	print("WFX_LAB play %s %s burst=%s" % [fam, ev, str(b != null)])


## Films one event clip: `act` (a Callable) PAD_PRE frames in; the plan's length plus PAD_POST after; `pts` the world
## points the crop holds; `kind` real / lab.
func _film(fam: String, ev: StringName, act: Callable, ctx: Dictionary, pts: Array, kind: String) -> void:
	var tag: String = "%s__%s" % [fam, ev]
	var dir: String = out_dir.path_join(tag)
	DirAccess.make_dir_recursive_absolute(dir)
	var p: Dictionary = _plan(fam, ev, ctx)
	var len_s: float = float(p.get("end", 0.3))
	var n: int = PAD_PRE + ceili(len_s * FPS) + PAD_POST
	for i in n:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if i == PAD_PRE:
			act.call()
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % i), 0.9)
	var meta := {"tag": tag, "family": fam, "event": String(ev), "frames": n, "fps": FPS, "events": [PAD_PRE], "pts": [],
		"kind": kind, "ms": roundi(len_s * 1000.0), "tier": String(p.get("tier", "")), "hitstop_ms": roundi(float(p.get("hitstop", 0.0)) * 1000.0)}
	for w in pts:
		var gp: Vector2 = _pen_host.get_global_transform() * _to_host(_cam().unproject_position(w))
		meta["pts"].append([gp.x, gp.y])
	var f := FileAccess.open(dir.path_join("meta.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(meta))
	f.close()
	print("WFX_LAB film %s frames=%d %s" % [tag, n, kind])


func _event(fam: String, ev: StringName, seed: int, at: Vector3, kind: String, from: Vector3 = Vector3.INF) -> void:
	var ctx: Dictionary = _ctx(seed, at, from)
	var pts: Array = [at] if from == Vector3.INF else [at, from]
	await _film(fam, ev, _play.bind(fam, ev, ctx), ctx, pts, kind)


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
	if family != "place_snap":
		await _to_playback()
		var tk: Dictionary = _ticks()
		if family == "all" or family == "world_spawn_tracer":
			await _spawn_tracer(tk)
		if family == "all" or family == "world_kill_burst":
			await _kill_burst(tk)
		if family == "all" and _view().has_method("_fx_tick"):
			await _seam_clip()
	print("WFX_LAB done")
	get_tree().quit(0)


func _free_cells() -> Array:
	var v: BRaidView = _view()
	var ids: Array = RaidHoloDraw.legal_cells(v.board).keys()
	IdSort.sort_ids(ids)
	var out: Array = []
	for c in ids:
		if v.model.piece_at(int(c)) == "":
			out.append(int(c))
	return out


## The first placed piece's cell, placing one for real (the view's hold + click_cell) when none is down.
func _placed_cell() -> int:
	var v: BRaidView = _view()
	for pc in v.model.pieces():
		if int(pc["at"]) >= 0:
			return int(pc["at"])
	for pc in v.model.pieces():
		if String(pc["kind"]) == BRaidPlaceModel.WEAPON and int(pc["at"]) < 0:
			for c in v.model.slots(String(pc["id"])):
				if v.model.piece_at(c) == "":
					v.hold(String(pc["id"]))
					v.click_cell(int(c))
					return int(c)
	return -1


func _place_snap() -> void:
	var cells: Array = _free_cells()
	if cells.size() < 4:
		print("WFX_LAB place: few free cells")
		return
	var pick: Array = [cells[0], cells[cells.size() / 3], cells[(2 * cells.size()) / 3], cells[cells.size() - 1]]
	var evs: Array[StringName] = [PlaceSnap.DOCK_WEAPON, PlaceSnap.DEPLOY_BOT, PlaceSnap.PLACE_OPERATIVE]
	for i in evs.size():
		await _event("place_snap", evs[i], 31 + i, _world_of_cell(int(pick[i])), "real")
	var placed: int = _placed_cell()
	await _show()
	_host()
	var swap_at: Vector3 = _world_of_cell(placed if placed >= 0 else int(pick[3]))
	await _event("place_snap", PlaceSnap.LIFT, 35, swap_at, "real" if placed >= 0 else "lab")
	await _event("place_snap", PlaceSnap.REPLACE_SUPPORT, 36, swap_at, "real" if placed >= 0 else "lab")


func _to_playback() -> void:
	var v: BRaidView = _view()
	if _placed_cell() >= 0:
		await _show()
	var b: Variant = _view().buttons.get("Primary")
	if b is Button and not (b as Button).disabled:
		(b as Button).pressed.emit()
	await _show()
	if _view().step() != BRaidView.STEP_PLAYBACK:
		print("WFX_LAB no playback (step %s)" % _view().step())
	_view().playing = false
	_host()


## The round's first tick of each event kind, read by the real cue reader: {event: [tick, cue]}.
func _ticks() -> Dictionary:
	var rev: Dictionary = _view().gs.c.rev
	var out: Dictionary = {}
	for i in (rev.get("frames", []) as Array).size():
		for q in WorldFxRaidCues.of_tick(rev, i):
			if not out.has(q["event"]):
				out[q["event"]] = [i, q]
	print("WFX_LAB events %s" % str(out.keys()))
	return out


## The cell of crew `cs`'s post (-1 when benched).
func _post_cell(cs: String) -> int:
	for p in _view().model.posts():
		if String(p["cs"]) == cs:
			return int(p["cell"])
	return -1


func _any_post() -> int:
	for p in _view().model.posts():
		if int(p["cell"]) >= 0:
			return int(p["cell"])
	return -1


## Freezes on the tick of `ev` (when the round has it); [world point, real/lab]; `fallback` stands in.
func _at(tk: Dictionary, ev: StringName, fallback: Vector3) -> Array:
	if not tk.has(ev):
		return [fallback, "lab"]
	var v: BRaidView = _view()
	v.set_tick(maxi(0, int(tk[ev][0]) - (1 if ev == WorldKillBurst.UNIT_KILL else 0)))
	return [_world_of_cell(int(tk[ev][1]["cell"])), "real"]


func _spawn_tracer(tk: Dictionary) -> void:
	var core: Vector3 = _world_of_cell(-1)
	var unit_at: Vector3 = core
	if tk.has(WorldSpawnTracer.ENEMY_SPAWN):
		unit_at = _world_of_cell(int(tk[WorldSpawnTracer.ENEMY_SPAWN][1]["cell"]))
	for ev in [WorldSpawnTracer.ENEMY_SPAWN, WorldSpawnTracer.HIT_RING, WorldSpawnTracer.UNIT_STATUS, WorldSpawnTracer.BARRICADE_DAMAGE]:
		var a: Array = _at(tk, ev, unit_at.lerp(core, 0.5))
		await _frames(6)
		await _event("world_spawn_tracer", ev, 41 + WorldSpawnTracer.EVENTS.find(ev), a[0], a[1])
	# the snipe: the round's own (shooter to its target's post), else the first unit at our first post
	var post: int = _any_post()
	var from: Vector3 = unit_at
	var to: Vector3 = _world_of_cell(post) if post >= 0 else core
	var kind: String = "lab"
	if tk.has(WorldSpawnTracer.ENEMY_SNIPE):
		var q: Dictionary = tk[WorldSpawnTracer.ENEMY_SNIPE][1]
		var tc: int = _post_cell(String((q["to_cs"] as Array)[0])) if not (q["to_cs"] as Array).is_empty() else -1
		if int(q["from_cell"]) >= 0 and tc >= 0:
			_view().set_tick(int(tk[WorldSpawnTracer.ENEMY_SNIPE][0]))
			from = _world_of_cell(int(q["from_cell"]))
			to = _world_of_cell(tc)
			kind = "real"
	await _frames(6)
	await _event("world_spawn_tracer", WorldSpawnTracer.ENEMY_SNIPE, 45, to, kind, from)


func _kill_burst(tk: Dictionary) -> void:
	var v: BRaidView = _view()
	var core: Vector3 = _world_of_cell(-1)
	var post: int = _any_post()
	# the unit kill: frozen the tick before, the token goes on the contact (the sim's next tick)
	var stand: Vector3 = _world_of_cell(int(tk[WorldSpawnTracer.ENEMY_SPAWN][1]["cell"])) if tk.has(WorldSpawnTracer.ENEMY_SPAWN) else core
	var a: Array = _at(tk, WorldKillBurst.UNIT_KILL, stand)
	await _frames(6)
	var ctx: Dictionary = _ctx(51, a[0])
	var t0: int = v.tick
	var kill := func() -> void:
		_play("world_kill_burst", WorldKillBurst.UNIT_KILL, ctx)
		get_tree().create_timer(float(WorldKillBurst.plan(WorldKillBurst.UNIT_KILL, ctx).get("contact", 0.0))).timeout.connect(
			func() -> void: v.set_tick(mini(t0 + 1, v._frames().size() - 1)))
	await _film("world_kill_burst", WorldKillBurst.UNIT_KILL, kill, ctx, [a[0]], a[1])
	var crew_at: Vector3 = _world_of_cell(post) if post >= 0 else core
	await _event("world_kill_burst", WorldKillBurst.CREW_DEATH, 52, crew_at, "lab")
	var w: Array = _at(tk, WorldKillBurst.BARRICADE_BROKEN, (a[0] as Vector3).lerp(core, 0.5))
	await _frames(6)
	await _event("world_kill_burst", WorldKillBurst.BARRICADE_BROKEN, 53, w[0], w[1])
	var b: Array = _at(tk, WorldKillBurst.BREACH, core)
	await _frames(6)
	await _event("world_kill_burst", WorldKillBurst.BREACH, 54, b[0], b[1])


## With the seam patch: the round's playback for real from the first kill's tick (cues and hit-stop through the view).
func _seam_clip() -> void:
	var v: BRaidView = _view()
	var tk: Dictionary = _ticks()
	var start: int = maxi(0, int(tk.get(WorldKillBurst.UNIT_KILL, [2])[0]) - 2)
	v.set_tick(start)
	await _frames(6)
	var dir: String = out_dir.path_join("seam__playback")
	DirAccess.make_dir_recursive_absolute(dir)
	v.playing = true
	for i in SEAM_FRAMES:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % i), 0.9)
	v.playing = false
	var meta := {"tag": "seam__playback", "family": "seam", "event": "playback", "frames": SEAM_FRAMES, "fps": FPS, "events": [0],
		"pts": [], "kind": "real", "ms": roundi(SEAM_FRAMES / FPS * 1000.0), "tier": "", "hitstop_ms": 0}
	var f := FileAccess.open(dir.path_join("meta.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(meta))
	f.close()
	print("WFX_LAB film seam__playback from tick %d" % start)
