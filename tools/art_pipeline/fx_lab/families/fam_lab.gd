extends Node
## FX2-B lab (ART-FX2): the batch-B effect families (pen_draw_on, code_bits, number_pop, press_in), each option on
## its two representative events, played on the real fight (the real BFightView, its wheel, hand stickers, hub and
## SEND IT sticker; a real seeded campaign's first fight, booted as fx_lab.gd boots it). Nothing lands: the board is
## frozen and every effect plays on a fixed 30 fps clock (FxFamPlayer.seek), filmed into
## <out>/<family>/<variant>/<event>/f_NNNN.jpg. A drawn mark holds for HOLD_S after its end (it holds still).
## tools/art_pipeline/fx_lab/families/fam_capture.py runs it and builds the sheets. Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1280x720 --fixed-fps 30 \
##       res://tools/art_pipeline/fx_lab/families/fam_lab.tscn -- --out=<dir> [--families=pen_draw_on,...] [--seed=7]
## Dev tooling: no player text.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const FPS := 30.0
const PAD_PRE := 4
const PAD_POST := 4
const HOLD_S := 0.4
const MAP_SETTLE := 120
const LOAD_FRAMES := 3600
var families: Dictionary = {"pen_draw_on": FxFamPenDrawOn, "code_bits": FxFamCodeBits, "number_pop": FxFamNumberPop,
	"press_in": FxFamPressIn}
## The number a damage or count loses in the lab.
const LOSS := 3
## Where a wedge's own hp number sits from its mid point (the wheel's lettering), measured off a capture.
const DMG_AT := Vector2(13, -30)

var out_dir: String = "user://fam_lab"
var campaign_seed: int = 7
var only: PackedStringArray = []
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
		elif a.begins_with("--families="):
			only = a.substr(11).split(",", false)
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _settle() -> void:
	for i in 600:
		await get_tree().process_frame
		var busy: bool = game.jacking or (game.jack != null and game.jack.playing()) or (game.fx != null and game.fx.playing())
		var v: Control = game.view
		var cine: Variant = v.get_node_or_null("FightCine") if v != null and is_instance_valid(v) else null
		if cine != null:
			(cine as BFightCine).complete_motion()
		if i > 10 and not busy and cine == null:
			return


func _first_launchable(gs: BCampaignSession) -> Dictionary:
	for s in gs.c.sites:
		for o in gs.c.crew:
			if gs.site_why(String(s["id"]), o.id).is_empty():
				return {"site": String(s["id"]), "op": o.id}
	return {}


## Films option `v` of `event` of `fam` with `ctx` on the fight view.
func _film(fam_name: String, fam: Script, event: StringName, v: StringName, ctx: Dictionary) -> void:
	var view: Control = game.view
	var dir: String = out_dir.path_join(fam_name).path_join(String(v)).path_join(String(event))
	DirAccess.make_dir_recursive_absolute(dir)
	var p: Dictionary = fam.call("plan", event, ctx, v)
	if p.is_empty():
		print("FAM_LAB no plan %s %s %s" % [fam_name, event, v])
		return
	var end: float = float(p["end"])
	var hold: float = HOLD_S if fam == FxFamPenDrawOn else 0.1
	var n: int = PAD_PRE + ceili((end + hold) * FPS) + PAD_POST
	var fp: FxFamPlayer = null
	for i in n:
		var t: float = float(i - PAD_PRE) / FPS
		if i == PAD_PRE:
			fp = FxFamPlayer.new()
			fp.name = "FamLab"
			view.add_child(fp)
			var pose_fn: Callable = Callable()
			if fam == FxFamPressIn:
				pose_fn = func(pp: Dictionary, tt: float, cc: Dictionary) -> Dictionary: return FxFamPressIn.pose(pp, tt, cc)
			fp.start(p, ctx, func(pp: Dictionary, tt: float, cc: Dictionary) -> Array: return fam.call("frame", pp, tt, cc), pose_fn)
			fp.set_process(false)
		if fp != null and is_instance_valid(fp):
			if t < end:
				fp.seek(t)
			elif fam == FxFamPenDrawOn and t < end + hold:
				fp.seek(end - 0.0001)  # the mark as it holds (the view draws it from here on)
			else:
				fp.complete_motion()
				fp = null
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % i), 0.9)
	if fp != null and is_instance_valid(fp):
		fp.complete_motion()
	print("FAM_LAB %s %s %s frames=%d end=%.3f" % [fam_name, v, event, n, end])


## The lab contexts of each family's events on `view`: {event: ctx}.
func _contexts(fam_name: String, view: Control, ours: int, corp: int) -> Dictionary:
	var k: Dictionary = (view.get_script() as Script).get_script_constant_map()
	var r_in: float = k["R_IN"]
	var r_out: float = k["R_OUT"]
	var mid: float = (r_in + r_out) * 0.5
	var centre: Vector2 = k["CENTER"]
	var fs: TakeoverSession = view.get("fs")
	var n: int = fs.s.segs.size()
	match fam_name:
		"pen_draw_on":
			# a raid-style route round the rim, from our wedge a third of the way round (anchor path)
			var far: int = (ours + int(n / 3.0)) % n
			var a0: float = (Vector2(view.call("seg_point", ours, mid)) - centre).angle()
			var a1: float = (Vector2(view.call("seg_point", far, mid)) - centre).angle()
			var sweep: float = wrapf(a1 - a0, -PI, PI)
			var rim: PackedVector2Array = FxFamPrims.arc(centre, r_out + 18.0, a0, sweep)
			var route := PackedVector2Array([view.call("seg_point", ours, mid)])
			route.append_array(rim)
			route.append(view.call("seg_point", far, r_out - 12.0))
			return {&"route": {"seed": hash(["route", ours, far]), "path": route, "at": route[route.size() - 1]},
				&"ring": {"seed": hash(["ring", corp]), "at": view.call("seg_point", corp, mid), "poly": view.call("wedge_poly", corp, r_in, r_out)}}
		"code_bits":
			var card: Dictionary = FxFightCtx.of_card(view, 0, corp)
			card["at"] = card["to"]
			card["poly"] = view.call("wedge_poly", corp, r_in, r_out)
			return {&"card_play": card,
				&"gain_ram": {"seed": hash(["ram", ours]), "at": view.call("seg_point", ours, mid), "to": centre, "shake": view}}
		"number_pop":
			var hp: int = fs.s.segs[corp].hp
			var rhp: int = fs.s.rhp
			return {&"damage": {"seed": hash(["dmg", corp]), "at": view.call("seg_point", corp, mid) + DMG_AT,
					"from_text": str(hp), "to_text": str(maxi(0, hp - LOSS)), "delta": "-%d" % LOSS, "cover": Palette.NIGHT_STREET, "shake": view},
				&"counter": {"seed": hash(["count", rhp]), "at": centre, "from_text": str(rhp), "to_text": str(maxi(0, rhp - LOSS)),
					"delta": "-%d" % LOSS, "cover": Palette.NIGHT_STREET}}
		"press_in":
			var send: Control = view.get("_commit")
			var chip: Control = null
			for c in view.find_children("*", "SendItSticker", true, false):
				if c != send and (c as Control).is_visible_in_tree():
					chip = c
			if chip == null:
				chip = view.find_child("Card_0", true, false) as Control
			return {&"send_it": _press_ctx(view, send, "send_it"), &"chip": _press_ctx(view, chip, "chip")}
	return {}


func _press_ctx(view: Control, c: Control, tag: String) -> Dictionary:
	if c == null:
		return {}
	# in the view's own space (the fight view is scaled into the window): the player draws there
	# a SEND IT style sticker draws its lettering in part of its rect (its plate sits over the rest): use the lettering
	var local := Rect2(Vector2.ZERO, c.size)
	if c is SendItSticker:
		var st: SendItSticker = c
		var base: Vector2 = st._base()
		local = Rect2(Vector2(st._sticker_x(), base.y - st.font_size * 0.85), Vector2(st.lettering_room(), st.font_size * 1.05))
	var to_view: Transform2D = view.get_global_transform().affine_inverse() * c.get_global_transform()
	var centre: Vector2 = to_view * local.get_center()
	var size: Vector2 = abs(to_view.basis_xform(local.size))
	var screen: Transform2D = c.get_global_transform_with_canvas()
	var cc: Vector2 = screen * local.get_center()
	var half: float = maxf(150.0, maxf(size.x, size.y) * 1.1)
	print("FAM_LAB box press_in %s %d %d %d %d" % [tag, int(cc.x - half), int(cc.y - half), int(cc.x + half), int(cc.y + half)])
	return {"seed": hash(["press", tag]), "press": c, "at": centre, "size": size, "shake": view}


func _run() -> void:
	game.new_campaign(campaign_seed)
	for i in LOAD_FRAMES:
		if game.gs != null:
			break
		await get_tree().process_frame
	await _frames(10)
	var gs: BCampaignSession = game.gs
	for step in 400:
		if gs.c.screen == BCampaignState.SCREEN_MAP:
			break
		var m0: String = Driver.next_move(gs)
		if m0 == "" or not bool(gs.move(m0)["ok"]):
			break
	game.refresh()
	await _frames(MAP_SETTLE)
	var pick: Dictionary = _first_launchable(gs)
	if pick.is_empty():
		print("FAM_LAB no launchable site")
		get_tree().quit(1)
		return
	game.apply_intent("site:%s@%d" % [pick["site"], pick["op"]])
	await _settle()
	game.apply_intent(Driver.next_move(gs))
	await _settle()
	await _frames(30)
	if gs.c.screen != BCampaignState.SCREEN_FIGHT:
		print("FAM_LAB no fight")
		get_tree().quit(1)
		return
	var view: Control = game.view
	var fs: TakeoverSession = view.get("fs")
	var ours: int = -1
	var corp: int = -1
	for i in fs.s.segs.size():
		if fs.s.segs[i].is_ours() and ours < 0:
			ours = i
		elif not fs.s.segs[i].is_ours() and corp < 0:
			corp = i
	for fam_name in families:
		if not only.is_empty() and not only.has(fam_name):
			continue
		var fam: Script = families[fam_name]
		var ctxs: Dictionary = _contexts(fam_name, view, ours, corp)
		for v in fam.get_script_constant_map()["VARIANTS"]:
			for event in fam.get_script_constant_map()["EVENTS"]:
				await _film(fam_name, fam, event, v, ctxs.get(event, {}))
				await _frames(4)
	print("FAM_LAB done")
	await _frames(5)
	get_tree().quit()
