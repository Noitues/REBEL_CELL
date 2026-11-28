extends Node
## FX2-A lab (ART-FX2): batch A's families (sticker_slap, stamp_thunk, peel_away, refuse), each option A / B / C, on
## two representative events on the real fight (the real BFightView of a seeded campaign's first fight, frozen: the
## effects draw over it, nothing lands). Each take is filmed on a fixed clock into
## <out>/raw/<family>/<option>/<event>/f_NNNN.jpg, and each event's crop box (host px, the effect's reach) goes to
## <out>/raw/boxes.json. tools/art_pipeline/fx_lab/families/fx2a_capture.py runs it and builds the sheets.
## Windowed only, `--fixed-fps 30`:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1280x720 --fixed-fps 30 \
##       res://tools/art_pipeline/fx_lab/families/fx2a_lab.tscn -- --out=<dir> [--families=a,b] [--seed=7]
## Dev tooling: the sticker words are lab labels, not player text.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const FPS := 30.0
const PAD_PRE := 4
const PAD_POST := 6
const MAP_SETTLE := 120
const LOAD_FRAMES := 3600
const FAMILIES: Array[String] = ["sticker_slap", "stamp_thunk", "peel_away", "refuse"]
## Each family's two events: [event name, what it is].
const EVENTS := {
	"sticker_slap": ["block", "mark"],
	"stamp_thunk": ["taken", "turn"],
	"peel_away": ["discard", "expiry"],
	"refuse": ["card", "wedge"],
}
const BOX_MARGIN := 50.0
const BOX_MIN := Vector2(300, 210)
## The families whose result stays on the board (a sticker, a print): after the take the lab holds the effect's
## last frame, standing in for the board's own result (nothing lands in the lab).
const STAYS: Array[String] = ["sticker_slap", "stamp_thunk"]
const EXPIRY_BUDGET := 0.2
const TURN_BUDGET := 0.15

var out_dir: String = "user://fx2a_lab"
var only: Array[String] = []
var campaign_seed: int = 7
var game: BGame = null
var boxes: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--families="):
			for s in a.substr(11).split(","):
				only.append(s)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir.path_join("raw"))
	var bp: String = out_dir.path_join("raw").path_join("boxes.json")
	if FileAccess.file_exists(bp):
		var old: Variant = JSON.parse_string(FileAccess.get_file_as_string(bp))
		if old is Dictionary:
			boxes = old
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _film(dir: String, seconds: float, trigger: Callable) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var n: int = PAD_PRE + ceili(seconds * FPS) + PAD_POST
	for i in n:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if i == PAD_PRE:
			trigger.call()
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % i), 0.9)
	print("FX2A_LAB %s frames=%d" % [dir, n])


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


func _fam(family: String) -> Script:
	return load("res://scripts/ui/kit/fx/families/fx_%s.gd" % family) as Script


func _local_rect(v: Control, n: Control) -> Rect2:
	# the node's real box on screen (its page may scale it): through its global transform
	var xf: Transform2D = v.get_global_transform().affine_inverse() * n.get_global_transform()
	return Rect2(xf * Vector2.ZERO, n.size * xf.get_scale())


## The hand's first sticker as it shows (a replay page or a sheet may hold another Card_0): visible, lowest on screen.
func _hand_card(v: Control) -> Control:
	var best: Control = null
	for n in v.find_children("Card_*", "Button", true, false):
		var c := n as Control
		if c.is_visible_in_tree() and (best == null or c.get_global_rect().position.x < best.get_global_rect().position.x - 1.0
				or (absf(c.get_global_rect().position.x - best.get_global_rect().position.x) <= 1.0 and c.get_global_rect().position.y > best.get_global_rect().position.y)):
			best = c
	if best != null:
		print("FX2A_CARD %s %s" % [best.get_path(), _local_rect(v, best)])
	return best


func _rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## The context of `event` of `family` on the fight view `v` (ours / corp: a wedge of each side).
func _ctx(family: String, event: String, v: Control, ours: int, ours2: int, corp: int) -> Dictionary:
	var k: Dictionary = (v.get_script() as Script).get_script_constant_map()
	var mid: float = (float(k["R_IN"]) + float(k["R_OUT"])) * 0.5
	var look: DefaceLook = DefaceLook.shared()
	var tape: Vector2 = FxFightCtx.of_beat(v, {"kind": "shield", "tgt": ours, "src": -1, "k": 0}, 0.5).get("size", Vector2(62, 31))
	var sticker := Vector2(maxf(tape.x, 66.0), maxf(tape.y, 30.0))
	var card: Control = _hand_card(v)
	var seed: int = hash([family, event])
	match event:
		"block":
			return {"seed": seed, "at": v.call("seg_point", ours, mid), "size": sticker, "label": "BLOCK", "poly_color": look.vinyl_ours, "shake": v}
		"mark":
			return {"seed": seed, "at": v.call("seg_point", corp, mid), "size": sticker, "label": "GUARD", "poly_color": look.enamel_corp, "shake": v}
		"taken":
			return {"seed": seed, "at": v.call("seg_point", corp, mid), "label": "TAKEN", "poly_color": look.vinyl_ours, "shake": v}
		"turn":
			return {"seed": seed, "at": Vector2(k["CENTER"]) + Vector2(0.0, -float(k["R_OUT"]) - 24.0), "label": "TURN 3",
				"poly_color": Palette.PAPER, "budget": TURN_BUDGET, "shake": v}
		"discard":
			var r: Rect2 = _local_rect(v, card) if card != null else Rect2(Vector2(560, 600), Vector2(k["CARD"]))
			var gone: Control = v.find_child("DeletedTab", true, false) as Control
			var to: Vector2 = _local_rect(v, gone).get_center() if gone != null else r.get_center() + Vector2(260, -40)
			return {"seed": seed, "at": r.get_center(), "size": r.size * 0.82, "to": to, "poly_color": Palette.NOTE_YELLOW, "label": "DEL"}
		"expiry":
			return {"seed": seed, "at": v.call("seg_point", ours, mid), "size": sticker, "label": "GUARD", "poly_color": look.vinyl_ours,
				"budget": EXPIRY_BUDGET}
		"card":
			var r2: Rect2 = _local_rect(v, card) if card != null else Rect2(Vector2(560, 600), Vector2(k["CARD"]))
			var c: Dictionary = {"seed": seed, "at": r2.get_center(), "poly": _rect_poly(r2)}
			if card != null:
				c["shake"] = card
			return c
		"wedge":
			return {"seed": seed, "at": v.call("seg_point", corp, mid), "poly": v.call("wedge_poly", corp, float(k["R_IN"]), float(k["R_OUT"]))}
	return {}


func _box(ctx: Dictionary) -> Array:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var r := Rect2(at, Vector2.ZERO)
	for key in ["to", "from"]:
		if ctx.has(key):
			r = r.expand(ctx[key])
	if ctx.has("poly"):
		for q in ctx["poly"]:
			r = r.expand(q)
	r = r.grow(BOX_MARGIN)
	var grow: Vector2 = (BOX_MIN - r.size).max(Vector2.ZERO) * 0.5
	r = r.grow_individual(grow.x, grow.y, grow.x, grow.y)
	r = r.intersection(Rect2(Vector2.ZERO, Vector2(1280, 720)))
	return [int(r.position.x), int(r.position.y), int(r.end.x), int(r.end.y)]


## Plays the take; for a family whose result stays, the effect's last frame is held after it (`hold` gets the node).
func _play(fam: Script, family: String, ctx: Dictionary, v: Control, opt: StringName, hold: Array[Control]) -> void:
	var fp: FxPlayer = fam.call("play", ctx, v, false, opt)
	if fp == null or not family in STAYS:
		return
	var p: Dictionary = fp.plan
	var c := Control.new()
	c.name = "LabEndState"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.z_index = fp.z_index
	c.visible = false
	c.draw.connect(func() -> void: fam.call("draw", c, p, p["fx"][0], float(p["total"]) - 0.001, ctx))
	v.add_child(c)
	hold.append(c)
	fp.finished.connect(func() -> void: c.visible = true)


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
		print("FX2A_LAB no launchable site")
		get_tree().quit(1)
		return
	game.apply_intent("site:%s@%d" % [pick["site"], pick["op"]])
	await _settle()
	game.apply_intent(Driver.next_move(gs))
	await _settle()
	await _frames(30)
	if gs.c.screen != BCampaignState.SCREEN_FIGHT:
		print("FX2A_LAB no fight")
		get_tree().quit(1)
		return
	var v: Control = game.view
	var fs: TakeoverSession = v.get("fs")
	var ours: int = -1
	var ours2: int = -1
	var corp: int = -1
	for i in fs.s.segs.size():
		if fs.s.segs[i].is_ours():
			if ours < 0:
				ours = i
			elif ours2 < 0:
				ours2 = i
		elif corp < 0:
			corp = i
	if ours2 < 0:
		ours2 = ours
	for family in FAMILIES:
		if not only.is_empty() and not family in only:
			continue
		var fam: Script = _fam(family)
		for opt in ["A", "B", "C"]:
			for event in EVENTS[family]:
				var ctx: Dictionary = _ctx(family, event, v, ours, ours2, corp)
				boxes["%s/%s" % [family, event]] = _box(ctx)
				var p: Dictionary = fam.call("plan", ctx, StringName(opt))
				var secs: float = float(p.get("end", 0.3))
				var dir: String = out_dir.path_join("raw").path_join(family).path_join(opt).path_join(event)
				var hold: Array[Control] = []
				await _film(dir, secs, func() -> void: _play(fam, family, ctx, v, StringName(opt), hold))
				for h in hold:
					h.queue_free()
				print("FX2A_PLAN %s %s %s total_ms=%d" % [family, opt, event, roundi(secs * 1000.0)])
				await _frames(6)
	var f := FileAccess.open(out_dir.path_join("raw").path_join("boxes.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(boxes))
	f.close()
	print("FX2A_LAB done")
	await _frames(5)
	get_tree().quit()
