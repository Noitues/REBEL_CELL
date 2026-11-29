extends Node
## FX3-B lab (ART-FX3): the batch-B effect families (pen_draw_on, code_bits, number_pop, press_in), every event of
## each (the winning option), played on the real fight (the real BFightView, its wheel, hand stickers, hub and
## SEND IT sticker; a real seeded campaign's first fight, booted as fx_lab.gd boots it). Nothing lands: the board is
## frozen and every effect plays on a fixed 30 fps clock (FxPlayer.seek), filmed into
## <out>/<family>/<variant>/<event>/f_NNNN.jpg. A drawn mark holds for HOLD_S after its end (it holds still).
## tools/art_pipeline/fx_lab/families/fam_capture.py runs it and builds the sheets. Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1280x720 --fixed-fps 30 \
##       res://tools/art_pipeline/fx_lab/families/fam_lab.tscn -- --out=<dir> [--families=pen_draw_on,...] [--seed=7]
## Dev tooling: no player text.
## FX5-2: the HUD stickers (number_pop credits_count / hud_tag / heat_rail) are filmed on the map, on the real HUD
## (FxFamNumberPop.hud_ctx, the player over the whole game); a family with `hooks()` draws through both its hooks;
## take_us and dissolve hold their end a beat.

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
	if fam == FxFamPressIn and ctx.has("core"):
		await _film_send_it(dir, p, ctx)
		return
	var backing: Control = null
	if ctx.has("lab_paper"):
		backing = _paper_backing(ctx)
		view.add_child(backing)
	var holds: bool = fam == FxFamPenDrawOn or (fam == FxFamCodeBits and event == &"take_us")
	var hold: float = HOLD_S if holds else 0.1
	var host: Control = ctx.get("lab_host", view)
	var n: int = PAD_PRE + ceili((end + hold) * FPS) + PAD_POST
	var fp: FxPlayer = null
	for i in n:
		var t: float = float(i - PAD_PRE) / FPS
		if i == PAD_PRE:
			fp = FxPlayer.new()
			fp.name = "FamLab"
			fp.frame_fn = Callable(fam, &"frame")
			if (fam as Script).get_script_method_list().any(func(m: Dictionary) -> bool: return m["name"] == "hooks"):
				var hk: Dictionary = fam.call("hooks")
				fp.frame_fn = hk.get("frame", fp.frame_fn)
				fp.draw_fn = hk.get("draw", Callable())
			if fam == FxFamPressIn:
				fp.pose_fn = Callable(FxFamPressIn, &"pose")
			host.add_child(fp)
			fp.start(p, ctx)
			fp.set_process(false)
		if fp != null and is_instance_valid(fp):
			if t < end:
				fp.seek(t)
			elif holds and t < end + hold:
				fp.seek(end - 0.0001)  # the mark as it holds (the view draws it from here on)
			else:
				fp.complete_motion()
				fp = null
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % i), 0.9)
	if fp != null and is_instance_valid(fp):
		fp.complete_motion()
	if backing != null:
		backing.queue_free()
	print("FAM_LAB %s %s %s frames=%d end=%.3f tier=%s ms=%d" % [fam_name, v, event, n, end, p["tier"], roundi(float(p["total"]) * 1000.0)])


## FX5 (#71): SEND IT played live as build plays it (FxFamPressIn.send_it: the peel, flight and slap on the core, then
## FxFamCodeBits gain_ram dissolving it on the core), filmed on the fixed clock until the bits are done.
func _film_send_it(dir: String, p: Dictionary, ctx: Dictionary) -> void:
	var view: Control = game.view
	var done: Array[bool] = [false]
	var bits_end: float = float(FxFamCodeBits.plan(&"gain_ram", {"seed": 1, "at": ctx["core"], "to": ctx["core"],
		"size": ctx.get("size", Vector2.ZERO)}).get("end", 0.0))
	var n: int = PAD_PRE + ceili((float(p["end"]) + bits_end + 0.3) * FPS) + PAD_POST
	# the clip's box holds the sticker's spot and the wheel core it flies to (screen px)
	var screen: Transform2D = view.get_global_transform_with_canvas()
	var r := Rect2(screen * Vector2(ctx["at"]), Vector2.ZERO).expand(screen * Vector2(ctx["core"])).grow(130.0)
	print("FAM_LAB box press_in send_it %d %d %d %d" % [int(r.position.x), int(r.position.y), int(r.end.x), int(r.end.y)])
	for i in n:
		if i == PAD_PRE:
			FxFamPressIn.send_it(ctx, view, func() -> void: done[0] = true)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % i), 0.9)
	print("FAM_LAB press_in A send_it frames=%d end=%.3f tier=%s ms=%d done=%s" % [n, float(p["end"]) + bits_end,
		p["tier"], roundi(float(p["total"]) * 1000.0), done[0]])


## The lab contexts of each family's events on `view`: {event: ctx}. Events that live elsewhere in the game (the raid
## city, the campaign screens) are shown on the fight's wheel as stand-ins (the capture manifest says "lab").
func _contexts(fam_name: String, view: Control, ours: int, corp: int) -> Dictionary:
	var k: Dictionary = (view.get_script() as Script).get_script_constant_map()
	var r_in: float = k["R_IN"]
	var r_out: float = k["R_OUT"]
	var mid: float = (r_in + r_out) * 0.5
	var centre: Vector2 = k["CENTER"]
	var fs: TakeoverSession = view.get("fs")
	var n: int = fs.s.segs.size()
	var far: int = (ours + int(n / 3.0)) % n
	var far2: int = (ours + int(2.0 * n / 3.0)) % n
	match fam_name:
		"pen_draw_on":
			# a raid-style route round the rim, from our wedge a third of the way round (anchor path)
			var a0: float = (Vector2(view.call("seg_point", ours, mid)) - centre).angle()
			var a1: float = (Vector2(view.call("seg_point", far, mid)) - centre).angle()
			var rim: PackedVector2Array = FxFamPrims.arc(centre, r_out + 18.0, a0, wrapf(a1 - a0, -PI, PI))
			var route := PackedVector2Array([view.call("seg_point", ours, mid)])
			route.append_array(rim)
			route.append(view.call("seg_point", far, r_out - 12.0))
			var b0: float = (Vector2(view.call("seg_point", far2, mid)) - centre).angle()
			var b1: float = (Vector2(view.call("seg_point", corp, mid)) - centre).angle()
			var rim2: PackedVector2Array = FxFamPrims.arc(centre, r_out + 18.0, b0, wrapf(b1 - b0, -PI, PI))
			var threat := PackedVector2Array([view.call("seg_point", far2, mid)])
			threat.append_array(rim2)
			threat.append(view.call("seg_point", corp, r_out - 12.0))
			var corp_at: Vector2 = view.call("seg_point", corp, mid)
			var polys: Array = []
			for i in mini(5, n):
				polys.append(view.call("wedge_poly", i, r_in, r_out))
			var card: Control = view.find_child("Card_0", true, false) as Control
			var frame_poly := PackedVector2Array()
			if card != null:
				# FX5 (#55): in the view's own space (the fight view is scaled into the window), so the frame sits round the card
				var xf: Transform2D = view.get_global_transform().affine_inverse() * card.get_global_transform()
				var cs: Vector2 = card.size
				frame_poly = PackedVector2Array([xf * Vector2.ZERO, xf * Vector2(cs.x, 0.0), xf * cs, xf * Vector2(0.0, cs.y)])
			var pencil: PackedVector2Array = FxFamPrims.arc(centre, r_in - 26.0, -2.4, 3.4)
			# FX5 (#46): a route on the wheel runs radially, hub side to rim, along our wedge's spoke
			return {&"route": {"seed": hash(["route", ours, far]), "center": centre, "at": view.call("seg_point", ours, r_out - 8.0),
					"r_in": r_in + 6.0, "r_out": r_out - 8.0},
				&"threat_route": {"seed": hash(["threat", far2, corp]), "path": threat, "at": threat[threat.size() - 1]},
				&"ring": {"seed": hash(["ring", corp]), "at": corp_at, "poly": view.call("wedge_poly", corp, r_in, r_out), "center": centre},
				&"retaken": {"seed": hash(["retaken", ours]), "at": view.call("seg_point", ours, mid),
					"poly": view.call("wedge_poly", ours, r_in, r_out), "center": centre},
				&"outline": {"seed": hash(["outline", ours]), "at": view.call("seg_point", ours, mid), "poly": view.call("wedge_poly", ours, r_in, r_out)},
				&"x_mark": {"seed": hash(["x", corp]), "at": corp_at, "r": 22.0},
				&"strike": {"seed": hash(["strike", corp]), "at": corp_at + DMG_AT + Vector2(34, -8), "from": corp_at + DMG_AT + Vector2(-34, 8)},
				&"chain_link": {"seed": hash(["chain", ours, far]), "from": view.call("seg_point", ours, mid), "at": view.call("seg_point", far, mid)},
				&"reach_hatch": {"seed": hash(["hatch", corp]), "at": corp_at, "r": 34.0},
				&"legal_cells": {"seed": hash(["cells", ours]), "at": centre, "polys": polys, "ink": Color(0.85, 0.85, 0.8)},
				&"frame_select": {"seed": hash(["frame", ours]), "at": centre, "poly": frame_poly, "ink": Palette.CELL_ACID},
				&"ink_over_pencil": {"seed": hash(["ink", ours]), "path": pencil, "at": pencil[pencil.size() - 1], "lab_pencil": pencil,
					"lab_paper": Rect2(centre - Vector2(r_in + 10.0, r_in + 10.0), Vector2(r_in + 10.0, r_in + 10.0) * 2.0)}}
		"code_bits":
			var card_ctx: Dictionary = FxFightCtx.of_card(view, 0, corp)
			card_ctx["at"] = card_ctx["to"]
			card_ctx["poly"] = view.call("wedge_poly", corp, r_in, r_out)
			return {&"card_play": card_ctx,
				&"gain_ram": {"seed": hash(["ram", ours]), "at": view.call("seg_point", ours, mid), "to": centre, "shake": view},
				&"take_us": {"seed": hash(["take", corp]), "hub": centre, "at": view.call("seg_point", corp, mid),
					"poly": view.call("wedge_poly", corp, r_in, r_out), "ink": DefaceLook.shared().vinyl_ours},
				&"dissolve": {"seed": hash(["send", ours]), "at": centre, "to": centre, "size": Vector2(118, 46), "label": "SEND IT",
					"sticker_color": Palette.CELL_PINK, "ink": Palette.CELL_ACID},
				&"reward_bits": {"seed": hash(["reward", far]), "at": view.call("seg_point", far, r_out + 30.0), "to": centre + Vector2(0, 150)},
				&"room_bits": {"seed": hash(["room", ours]), "at": centre + Vector2(0, -20), "to": centre + Vector2(0, -170), "size": Vector2(110, 60)},
				&"credits_flight": {"seed": hash(["credits", ours]), "at": view.call("seg_point", ours, mid),
					"to": _hud_point(view, &"credits", centre + Vector2(r_out + 40.0, -r_out))}}
		"number_pop":
			var hp: int = fs.s.segs[corp].hp
			var rhp: int = fs.s.rhp
			var cover: Color = Palette.NIGHT_STREET
			# FX5-2: charge_tick on a wedge's own number (a TIME BOMB / LOCK countdown); the HUD events are filmed on the map
			return {&"charge_tick": {"seed": hash(["ch", rhp]), "at": view.call("seg_point", corp, mid) + DMG_AT,
					"from_text": str(hp), "to_text": str(maxi(0, hp - 1)), "delta": "", "cover": cover, "ink": Palette.CELL_PINK},
				&"raid_hit": {"seed": hash(["raid", far]), "at": view.call("seg_point", far, mid) + DMG_AT, "from_text": "9",
					"to_text": "6", "delta": "-3", "cover": cover, "shake": view},
				&"counter": {"seed": hash(["count", rhp]), "at": centre, "from_text": str(rhp), "to_text": str(maxi(0, rhp - LOSS)),
					"delta": "-%d" % LOSS, "cover": cover}}
		"press_in":
			var send: Control = view.get("_commit")
			var chip: Control = null
			for c in view.find_children("*", "SendItSticker", true, false):
				if c != send and (c as Control).is_visible_in_tree():
					chip = c
			var cards: Array[Control] = []
			for ci in 4:
				var cc: Control = view.find_child("Card_%d" % ci, true, false) as Control
				if cc != null:
					cards.append(cc)
			if chip == null and not cards.is_empty():
				chip = cards[0]
			var stand: Callable = func(i: int) -> Control: return cards[mini(i, cards.size() - 1)] if not cards.is_empty() else chip
			var send_ctx: Dictionary = _press_ctx(view, send, "send_it")
			if not send_ctx.is_empty():
				send_ctx["core"] = centre  # FX5 (#71): it slaps on the wheel core and dissolves there
			return {&"send_it": send_ctx, &"chip": _press_ctx(view, chip, "chip"),
				&"deploy": _press_ctx(view, stand.call(1), "deploy"), &"verb": _press_ctx(view, stand.call(2), "verb"),
				&"continue": _press_ctx(view, stand.call(3), "continue"), &"menu_chip": _press_ctx(view, stand.call(0), "menu_chip")}
	return {}


## The centre of HUD item `item` in `view`'s space (`or_else` when the HUD does not show it).
func _hud_point(view: Control, item: StringName, or_else: Vector2) -> Vector2:
	var pl: Dictionary = FxFamNumberPop.hud_place(view, item)
	return pl["at"] if not pl.is_empty() else or_else


## FX5-2: the HUD sticker events on the map's real HUD: {event: ctx} (the player over the whole game).
func _hud_contexts() -> Dictionary:
	var out: Dictionary = {}
	var spec := {&"credits_count": [&"credits", "+12"], &"hud_tag": [&"crew", "+1"], &"heat_rail": [&"heat", "+1"]}
	for ev in spec:
		var ink: Color = StatIcon.color_of(&"heat") if spec[ev][0] == &"heat" else Palette.CELL_ACID  # Heat in its own colour
		var c: Dictionary = FxFamNumberPop.hud_ctx(game, spec[ev][0], spec[ev][1], hash(["hud", ev]), ink)
		if c.is_empty():
			print("FAM_LAB no hud item %s" % spec[ev][0])
			continue
		c["lab_host"] = game
		out[ev] = c
	return out


## A paper sheet with the pencil line on it (the lab's stand-in for the reward page under `ink_over_pencil`).
func _paper_backing(ctx: Dictionary) -> Control:
	var paper := ColorRect.new()
	var r: Rect2 = ctx["lab_paper"]
	paper.position = r.position
	paper.size = r.size
	paper.color = Palette.PAPER
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pencil := Line2D.new()
	pencil.points = ctx["lab_pencil"]
	pencil.width = 3.0
	pencil.default_color = Color(0.55, 0.55, 0.58)
	paper.add_child(pencil)
	pencil.position = -r.position
	return paper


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
	if only.is_empty() or only.has("number_pop"):
		var hud: Dictionary = _hud_contexts()
		for ev in hud:
			await _film("number_pop", FxFamNumberPop, ev, &"A", hud[ev])
			await _frames(4)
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
				if fam == FxFamNumberPop and event in FxFamNumberPop.HUD_EVENTS:
					continue  # filmed on the map
				await _film(fam_name, fam, event, v, ctxs.get(event, {}))
				await _frames(4)
	print("FAM_LAB done")
	await _frames(5)
	get_tree().quit()
