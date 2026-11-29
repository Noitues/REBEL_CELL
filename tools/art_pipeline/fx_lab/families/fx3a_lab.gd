extends Node
## FX3-A lab (ART-FX3): batch A's families (sticker_slap, stamp_thunk, peel_away, refuse), every configured event of each,
## on the real fight (the real BFightView of a seeded campaign's first fight, frozen: the effects draw over it, nothing
## lands). An event whose piece exists on the fight (the block sticker, the TAKEN / LOST stamps, the turn number, the
## discarded card, the expiring status, a refused card or wedge) is filmed on it with that piece's real position and
## size ("real"); the others (a purchase, a raid brief, a notebook page, a price) are filmed on the same view at a
## stand-in position ("lab"). Each take is filmed on a fixed clock into <out>/raw/<family>/<event>/f_NNNN.jpg, each
## event's crop box (host px) goes to <out>/raw/boxes.json and its line (family, event, tier, ms, real|lab) to
## <out>/raw/meta.tsv. tools/art_pipeline/fx_lab/families/fx3a_capture.py runs it and builds the GIFs and the manifest.
## Windowed only, `--fixed-fps 30`:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1280x720 --fixed-fps 30 \
##       res://tools/art_pipeline/fx_lab/families/fx3a_lab.tscn -- --out=<dir> [--families=a,b] [--seed=7]
## Dev tooling: the sticker words are lab labels, not player text.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const FPS := 30.0
const PAD_PRE := 4
const PAD_POST := 6
const MAP_SETTLE := 120
const LOAD_FRAMES := 3600
const FAMILIES: Array[String] = ["sticker_slap", "stamp_thunk", "peel_away", "refuse"]
## Each family's events: event -> [anchor, label, real (the piece exists on the fight)]. Anchors: ours / corp (a wedge
## of that side), top (above the wheel), hub (the wheel's centre), card (the hand's first sticker), rect (a stand-in
## box left of the wheel).
const SPEC := {
	"sticker_slap": {
		"default": ["ours", "STICKER", false], "block": ["ours", "BLOCK", true], "shield": ["corp", "SHIELD", true],
		"bought": ["rect", "BOUGHT", false], "sold": ["rect", "SOLD", false], "crew": ["rect", "CREW", false],
		"brief_sticker": ["top", "RAID", false], "outcome_sticker": ["hub", "REPORT", false],
		"crew_result": ["rect", "CREW +1", false], "go_stay": ["rect", "GO", false], "heat_tag": ["heat", "+1", true],
	},
	"stamp_thunk": {
		"default": ["corp", "STAMP", false], "lost": ["ours", "LOST", true],
		"held": ["hub", "STILL AT LARGE", false], "target_acquired": ["hub", "TARGET CAPTURED", false], "cleared": ["rect", "CLEARED", false],
		"site_claimed": ["rect", "SITE CLAIMED", false], "incoming": ["rect", "INCOMING", false], "closed": ["rect", "CLOSED", false],
		"level_up": ["hub", "LEVEL UP", false], "turn": ["hub", "TURN 3", true],
	},
	"peel_away": {
		"default": ["ours", "GUARD", false], "discard": ["card", "DEL", true], "expiry": ["ours", "GUARD", true],
		"undo": ["card", "BACK", false], "toast_out": ["top", "SAVED", false], "overlay_close": ["rect", "PAGE", false],
		"sell_tear_out": ["rect", "SELL", false], "reward_skip": ["rect", "SKIP", false],
	},
	"refuse": {
		"default": ["card", "", false], "card": ["card", "", true], "wedge": ["corp", "", true], "place": ["rect", "", false],
		"price": ["rect", "", false], "disabled_reason": ["rect", "", false],
		"move": ["corp", "", false],
	},
}
## FX5: the raid outcome stamps (held, target_acquired) are the corp's voice; the shield is the corp's seal.
const OWNER := {"shield": "corp", "brief_sticker": "corp", "incoming": "corp", "lost": "alert", "target_acquired": "corp",
	"held": "corp", "heat_tag": "alert", "closed": "neutral", "turn": "neutral", "sold": "neutral"}
const BOX_MARGIN := 50.0
const BOX_MIN := Vector2(300, 210)
## The families whose result stays on the board (a sticker, a print): after the take the lab holds the effect's last
## frame, standing in for the board's own result (nothing lands in the lab).
const STAYS: Array[String] = ["sticker_slap", "stamp_thunk"]
const EXPIRY_BUDGET := 0.2
const TURN_BUDGET := 0.15
const SAVED_BUDGET := 0.15

var out_dir: String = "user://fx3a_lab"
var only: Array[String] = []
var campaign_seed: int = 7
var game: BGame = null
var boxes: Dictionary = {}
var meta: PackedStringArray = PackedStringArray()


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
	print("FX3A_LAB %s frames=%d" % [dir, n])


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


## The hand's first sticker as it shows: visible, lowest on screen.
func _hand_card(v: Control) -> Control:
	var best: Control = null
	for n in v.find_children("Card_*", "Button", true, false):
		var c := n as Control
		if c.is_visible_in_tree() and (best == null or c.get_global_rect().position.x < best.get_global_rect().position.x - 1.0
				or (absf(c.get_global_rect().position.x - best.get_global_rect().position.x) <= 1.0 and c.get_global_rect().position.y > best.get_global_rect().position.y)):
			best = c
	return best


## FX5: the HUD's HEAT gauge (shown for the take when the screen hides it) in `v`'s space; empty when there is none.
func _heat_rect(v: Control) -> Rect2:
	var stack: Array[Node] = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is HudBar and (n as HudBar).heat_gauge != null:
			return _local_rect(v, (n as HudBar).heat_gauge)
		stack.append_array(n.get_children())
	return Rect2()


func _show_heat() -> void:
	var stack: Array[Node] = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is HudBar and (n as HudBar).heat_gauge != null and not (n as HudBar).heat_gauge.visible:
			var marks: Array[int] = [3, 6, 9]
			(n as HudBar).set_heat(4, 12, marks, false)
		stack.append_array(n.get_children())


func _rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## The context of `event` of `family` on the fight view `v`.
func _ctx(family: String, event: String, v: Control, ours: int, corp: int) -> Dictionary:
	var k: Dictionary = (v.get_script() as Script).get_script_constant_map()
	var mid: float = (float(k["R_IN"]) + float(k["R_OUT"])) * 0.5
	var look: DefaceLook = DefaceLook.shared()
	var tape: Vector2 = FxFightCtx.of_beat(v, {"kind": "shield", "tgt": ours, "src": -1, "k": 0}, 0.5).get("size", Vector2(62, 31))
	var sticker := Vector2(maxf(tape.x, 66.0), maxf(tape.y, 30.0))
	var spec: Array = SPEC[family][event]
	var label: String = spec[1]
	var center: Vector2 = Vector2(k["CENTER"])
	var c: Dictionary = {"seed": hash([family, event]), "label": label}
	var owner: String = OWNER.get(event, "ours")
	# the owner's colour: ours = the acid vinyl, corp = a corp's own colour (the dark enamel would vanish on the board),
	# alert = pink, neutral = paper; the pen X of refuse keeps its own pink
	var inks := {"ours": look.vinyl_ours, "corp": Palette.CORP_MERIDIAN, "alert": Palette.CELL_PINK, "neutral": Palette.PAPER}
	if family != "refuse":
		c["poly_color"] = inks[owner]
		c["accent"] = inks[owner] if owner != "neutral" else Palette.PAPER
	match spec[0]:
		"ours":
			c["at"] = v.call("seg_point", ours, mid)
			c["size"] = sticker
			if family == "sticker_slap":  # FX5: the shield / block crystal grows up the wedge from the hub
				c["poly"] = v.call("wedge_poly", ours, float(k["R_IN"]), float(k["R_OUT"]))
				c["center"] = center
		"corp":
			c["at"] = v.call("seg_point", corp, mid)
			c["size"] = sticker
			c["poly"] = v.call("wedge_poly", corp, float(k["R_IN"]), float(k["R_OUT"]))
			c["center"] = center
		"heat":
			# FX5 (#17): "+1" on the HUD's HEAT bar (the gauge shown for the take: the fight screen hides it)
			var hr: Rect2 = _heat_rect(v)
			c["at"] = Vector2(hr.end.x - hr.size.y * 0.6, hr.get_center().y) if hr.size != Vector2.ZERO else center
			c["size"] = Vector2(maxf(hr.size.y * 1.3, 34.0), maxf(hr.size.y * 0.8, 22.0))
		"top":
			c["at"] = center + Vector2(0.0, -float(k["R_OUT"]) - 24.0)
			c["size"] = sticker
		"hub":
			c["at"] = center
			c["size"] = sticker * 1.5
		"rect":
			c["at"] = center + Vector2(-float(k["R_OUT"]) - 120.0, 0.0)
			c["size"] = sticker * 1.2
			c["poly"] = _rect_poly(Rect2(Vector2(c["at"]) - Vector2(46, 22), Vector2(92, 44)))
		"card":
			var card: Control = _hand_card(v)
			var r: Rect2 = _local_rect(v, card) if card != null else Rect2(Vector2(560, 600), Vector2(k["CARD"]))
			c["at"] = r.get_center()
			c["size"] = r.size * 0.82
			c["poly"] = _rect_poly(r)
	if family == "stamp_thunk":
		c.erase("size")  # a print is framed by its own word
	if family == "peel_away":
		if event == "discard" or event == "undo":
			var gone: Control = v.find_child("DeletedTab", true, false) as Control
			c["to"] = _local_rect(v, gone).get_center() if gone != null else Vector2(c["at"]) + Vector2(260, -40)
			c["poly_color"] = Palette.NOTE_YELLOW
			# FX5-2 (#31): the hand card's real sticker (its own die-cut) peels, not a paper rectangle
			var cc: Dictionary = FxFightCtx.of_card(v, 0, -1)
			if cc.has("paint"):
				c["paint"] = cc["paint"]
				c["at"] = cc["from"]
				c["size"] = Vector2(k["CARD"]) * FxFightCtx.CARD_SHARE
		if event == "expiry":
			c["budget"] = EXPIRY_BUDGET
	if event == "turn":
		c["budget"] = TURN_BUDGET
	return c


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


## Plays the take; for a family whose result stays, the effect's last frame is held after it.
func _play(fam: Script, family: String, ctx: Dictionary, v: Control, ev: StringName, hold: Array[Control]) -> void:
	var fp: FxPlayer = fam.call("play", ctx, v, false, ev)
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
		print("FX3A_LAB no launchable site")
		get_tree().quit(1)
		return
	game.apply_intent("site:%s@%d" % [pick["site"], pick["op"]])
	await _settle()
	game.apply_intent(Driver.next_move(gs))
	await _settle()
	await _frames(30)
	if gs.c.screen != BCampaignState.SCREEN_FIGHT:
		print("FX3A_LAB no fight")
		get_tree().quit(1)
		return
	var v: Control = game.view
	var fs: TakeoverSession = v.get("fs")
	var ours: int = -1
	var corp: int = -1
	for i in fs.s.segs.size():
		if fs.s.segs[i].is_ours():
			if ours < 0:
				ours = i
		elif corp < 0:
			corp = i
	_show_heat()
	await _frames(4)
	for family in FAMILIES:
		if not only.is_empty() and not family in only:
			continue
		var fam: Script = _fam(family)
		for event in SPEC[family]:
			var ctx: Dictionary = _ctx(family, event, v, ours, corp)
			var p: Dictionary = fam.call("plan", ctx, StringName(event))
			if p.is_empty():
				print("FX3A_LAB empty plan %s %s" % [family, event])
				continue
			if float(p["shake"]) > 0.0:
				ctx["shake"] = v.get("_wheel")  # the seam fix: the wheel layer shakes, never the view that holds the FX layer
			boxes["%s/%s" % [family, event]] = _box(ctx)
			var secs: float = float(p["end"])
			var dir: String = out_dir.path_join("raw").path_join(family).path_join(event)
			var hold: Array[Control] = []
			await _film(dir, secs, func() -> void: _play(fam, family, ctx, v, StringName(event), hold))
			for h in hold:
				h.queue_free()
			meta.append("%s\t%s\t%s\t%d\t%s" % [family, event, p["tier"], roundi(secs * 1000.0), "real" if SPEC[family][event][2] else "lab"])
			print("FX3A_PLAN %s %s total_ms=%d" % [family, event, roundi(secs * 1000.0)])
			await _frames(6)
	var f := FileAccess.open(out_dir.path_join("raw").path_join("boxes.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(boxes))
	f.close()
	var m := FileAccess.open(out_dir.path_join("raw").path_join("meta.tsv"), FileAccess.WRITE)
	m.store_string("\n".join(meta) + "\n")
	m.close()
	print("FX3A_LAB done")
	await _frames(5)
	get_tree().quit()
