class_name FwWheelView
extends Control
## FW2 lab: the four-wedge wheel (direction A) rebuilt from one still of the PK2 kit, drawn in the 1920x1080 capture frame. Fixed
## states only, no rules engine. Shapes and icons come from the kit's role layers (FwKit.layer, rasterised by Godot's SVG importer,
## camera inside); the text they drop comes from FwSvgText; our painted wedges get the FwWedgePaint bake and FwDripPass drips between
## paper and ink; the grease pen (forecast arches, TAKE / LOSE, HP loops) is FwPenLayer on the port's GreasePencilMark; the SEND IT
## dim / glow / outline / rings are FwSenditFx from the still's sendit_lighting. Views never change state: this one only draws.

const SEED_BASE := 7001
## Pen captions (forecast numbers) fade as one group; the reference pen reads about twice as strong as that opacity, because its wax grain is
## opaque where it lands (FW7 item 2: the group alone left the golden numbers near invisible, and the wedge-8 region fell out of band).
const CAPTION_ALPHA_GAIN := 2.0

## "bake" = FwWedgePaint + FwDripPass, "svg" = the kit's wedge_paint and drips layers (flat, filter-less).
var paint_source: String = "bake"
## FWB6: "gen" = the wheel's role layers (base, paper, ink, hub, stickers, needles) generated from the state by FwWheelSvg;
## "kit" = the kit's per-still SVGs (the FW9 lab; in-band counts equal on the 5 stills, FWB6). Paint, drips, under splats (bake) and the pen (kit pen data) are not layers here.
var layer_source: String = "gen"
var state: Dictionary = {}
var still_name: String = ""
var _pen: FwPenLayer = null
## FWB7: a live model's generated pen group (FwWheelPen.build()["svg"]), for the knock halos; "" for a kit still (its full.svg).
var _pen_svg: String = ""
var _overlay_nodes: Array[Node] = []
var _bakes: Dictionary = {}   ## wedge index -> FwWedgePaint bake
var _drips: Array[Dictionary] = []
var _wedge_cache: Dictionary = {}   ## wedge index -> {key, bake, under, drips}; the bake-on-change rule (FwWedgePaint.bake_count)
## The painted wedges of all fights: "centre|angle|type" -> {key, bake, under, drips}. Painting one takes longer than a frame, and a spin moves
## every wedge: so the paint belongs to the place on the ring and its type, not to the wedge, and is kept. 12 places by 5 types and NULL fit in.
static var _painted: Dictionary = {}
const PAINTED_MAX := 72
var _under: Array[Dictionary] = []   ## own-seed under-splat discs of the ours wedges
var _spray: FwSprayStage = null   ## KVG3: the cell's numbers and icons through the f14 stencil (layer_source "gen" only)
var _spray_reg: Dictionary = {}
var _spray_crisp_rel: String = ""   ## the ink layer without the sprayed groups ("" = no spray: the plain wedge_ink draws)
var _centre: Vector2 = Vector2(960, 468)
var _r0: float = 146.0
var _r1: float = 372.0
## FWB8 SEND IT playback: the wheel's turn in degrees (clockwise) drawn about the centre while the ratchet runs (the backdrop and the
## needles stay put), and the share every drip is drawn to (the fresh drips grow after the spin). 0 / 1 at rest.
var spin_deg: float = 0.0
var drip_k: float = 1.0
var _parts: FwWheelParts = null   ## what stands on the wedges, piece by piece; made when a turn begins
## No ground of its own: the wheel hangs in a room that is seen round it.
var clear := false:
	set(v):
		clear = v
		queue_redraw()


## Loads the still's state and bakes the paint and drips. Returns false when the kit has no such still.
func build(p_still: String) -> bool:
	still_name = p_still
	state = FwKit.still_state(p_still)
	if state.is_empty():
		return false
	return _build_from_state()


## FWB6: draws a live wheel model (FwWheelModel.from_fight) under the name `p_name`; the kit's per-still extras (pen, placements,
## SEND IT lighting) are absent for a live state, so only the wheel's layers, paint and drips draw.
func build_model(model: Dictionary, p_name: String = "live") -> bool:
	still_name = p_name
	state = model
	layer_source = "gen"
	return _build_from_state()


func _build_from_state() -> bool:
	_parts = null
	_generate_layers()
	_setup_spray()
	var g: Dictionary = state.get("geometry", {})
	_centre = Vector2(float(g.get("cx", 960)), float(g.get("cy", 468)))
	_r0 = float(g.get("R0", 146))
	_r1 = float(g.get("R1", 372))
	_assemble_wedges()
	size = Vector2(1920, 1080)
	for old: Node in _overlay_nodes:
		old.queue_free()
	_overlay_nodes.clear()
	var cam_xf: Transform2D = _camera_xf()
	# reference paint order after the roles: sendit_dim, sendit_fx_under (additive glows), forecast_pen, sendit_fx_top
	for p: FwSenditFx.Pass in [FwSenditFx.Pass.DIM, FwSenditFx.Pass.GLOW]:
		_add_fx(p, cam_xf)
	_add_placements("sendit_fx_under", false)
	_pen = FwPenLayer.new()
	add_child(_pen)
	_overlay_nodes.append(_pen)
	_pen_svg = ""
	if state.has("reach"):
		# FWB7: a live model draws its own forecast pen (FwWheelPen), not the kit's pen.json
		var pb: Dictionary = FwWheelPen.build(state)
		_pen_svg = String(pb["svg"])
		_pen.build_data({"strokes": pb["strokes"]})
	else:
		_pen.build(still_name)
	_add_captions()
	_add_fx(FwSenditFx.Pass.TOP, cam_xf)
	_add_placements("sendit_fx_top", false)
	_add_placements("sendit_fx_top_add", true)
	queue_redraw()
	return true


## Rebuilds the bake / under-splat / drip lists from the per-wedge cache. A wedge is baked only when its key (angle, type, seed) is new
## or changed (UNREACHABLE item 8: the CPU bake never runs per frame, only when a wedge changes).
func _generate_layers() -> void:
	var prefix: String = "vector/wheel/%s/" % still_name
	for k in FwKit.generated.keys():
		if String(k).begins_with(prefix):
			FwKit.generated.erase(k)
	if layer_source != "gen":
		FwKit.prune_generated(prefix)
		return
	# a live model (FwWheelModel.from_fight: it carries "reach") is drawn as it is; a kit still is made a model first
	var model: Dictionary = state if state.has("reach") else FwWheelModel.from_kit_state(state)
	var layers: Dictionary = FwWheelSvg.layers(model)
	for role: String in layers.keys():
		# full.svg is not drawn; the knock halos read the kit's (a still) or the generated pen group (a live model)
		if role != "full" and role != "forecast_pen":
			FwKit.generated[prefix + role + ".svg"] = layers[role]
	# KVG3: the ours wedges' icons and value numbers are f14 spray groups; they leave the crisp ink layer for the stencil stage
	_spray_reg = FwSpraySplit.register(prefix + "wedge_ink", String(layers["wedge_ink"]))
	FwKit.prune_generated(prefix)


## KVG3: (re)points the spray stage at the generated spray documents; no stage and the crisp ink layer when nothing is sprayed.
func _setup_spray() -> void:
	_spray_crisp_rel = ""
	if not FwSprayStage.enabled or layer_source != "gen" or _spray_reg.is_empty() or int(_spray_reg["count"]) == 0:
		if _spray != null:
			_spray.set_docs([])
		return
	_spray_crisp_rel = String(_spray_reg["crisp"])
	if _spray == null:
		_spray = FwSprayStage.new()
		add_child(_spray)
		_spray.setup(Vector2i(1920, 1080), Vector2.ZERO, FwSprayStage.WHEEL_UNIT_PX, FwSprayStage.CELL_OVERSPRAY)
		_spray.rendered.connect(queue_redraw)
	var by_variant: Array = []
	for r in _spray_reg["spray"] as Array:
		by_variant.append([r])
	_spray.set_docs(by_variant)


func _ready() -> void:
	if _spray != null:
		_spray.refresh()


func _assemble_wedges() -> void:
	_bakes.clear()
	_drips.clear()
	_under.clear()
	var live: Array[int] = []
	for w: Dictionary in state.get("wedges", []):
		if String(w["side"]) != "ours":
			continue
		var idx: int = int(w["index"])
		live.append(idx)
		var hit: Dictionary = _wedge_cache.get(idx, {})
		if hit.is_empty() or hit["centre"] != _centre or String(hit["type"]) != String(w["type"]):
			hit = _painted_wedge(_centre, w)
			_wedge_cache[idx] = hit
		# painted once where it stood then, and turned with its wedge from there on
		var turn: Transform2D = _turned(float(w["angle_deg"]) - float(hit["angle_deg"]))
		_bakes[idx] = {"tex": hit["bake"]["tex"], "off": hit["bake"]["off"], "turn": turn}
		for u: Dictionary in hit["under"]:
			var uu: Dictionary = u.duplicate()
			uu["pos"] = turn * (u["pos"] as Vector2)
			_under.append(uu)
		for d: Dictionary in hit["drips"]:
			var dd: Dictionary = d.duplicate()  # the paint is shared, whose it is now is not
			dd["wedge"] = idx
			dd["turn"] = turn
			_drips.append(dd)
	for k in _wedge_cache.keys():
		if not live.has(int(k)):
			_wedge_cache.erase(k)


## The paint of `w` at its place, from an earlier turn or fight if there is one.
static func _painted_wedge(centre: Vector2, w: Dictionary) -> Dictionary:
	var key: String = "%s|%s|%s" % [centre, float(w["angle_deg"]), String(w["type"])]
	if not _painted.has(key):
		if _painted.size() >= PAINTED_MAX:
			_painted.erase(_painted.keys()[0])  # the oldest
		_painted[key] = _bake_wedge(centre, w)
		_painted[key].merge({"centre": centre, "type": String(w["type"]), "angle_deg": float(w["angle_deg"])})
	return _painted[key]


## No painted wedge is kept from before (tests that count them).
static func forget_painted() -> void:
	_painted.clear()


static func _bake_wedge(centre: Vector2, w: Dictionary) -> Dictionary:
	var angle: float = float(w["angle_deg"])
	var place: int = posmod(roundi((angle + 90.0) / 30.0), 12)  # a wedge's own number when a fight starts
	var bk: Dictionary = FwWedgePaint.bake(centre, angle, String(w["type"]), SEED_BASE + place * 31, place % 4, false)
	bk["tex"] = ImageTexture.create_from_image(bk["image"])
	var drips: Array[Dictionary] = []
	drips.assign(FwDripPass.for_wedge(bk, SEED_BASE + place * 77))
	for heavy: String in ["image", "rgba", "paper", "paint"]:
		bk.erase(heavy)  # only the texture is drawn
	return {"bake": bk, "drips": drips,
			"under": FwWedgePaint.under_splats(centre, angle, String(w["type"]), SEED_BASE + place * 53)}


## Changes the type of one wedge (the only runtime change a wedge takes here): re-bakes that wedge alone and redraws. Returns false
## when the index is not an ours wedge. Other wedges keep their bake.
func retype_wedge(idx: int, new_type: String) -> bool:
	var wedges: Array = state.get("wedges", [])
	for w: Dictionary in wedges:
		if int(w["index"]) == idx and String(w["side"]) == "ours":
			w["type"] = new_type
			_assemble_wedges()
			queue_redraw()
			return true
	return false


func _add_placements(role: String, additive: bool) -> void:
	var pl := FwPlacements.new()
	add_child(pl)
	pl.setup(state, role, additive)
	_overlay_nodes.append(pl)


func _add_fx(p: FwSenditFx.Pass, cam_xf: Transform2D) -> void:
	var fx := FwSenditFx.new()
	add_child(fx)
	fx.setup(p, state, cam_xf)
	_overlay_nodes.append(fx)


func _camera_xf() -> Transform2D:
	var cam: float = float(state.get("camera_scale", 1.0))
	if cam == 1.0:
		return Transform2D.IDENTITY
	# the exact camera the kit's layer SVGs carry (translate(x,y) scale(k) on the root group); the focus-point formula is the fallback
	var ink: String = FwKit.kit_text("vector/wheel/%s/wedge_ink.svg" % still_name)
	if ink != "":
		var re := RegEx.new()
		re.compile("<g transform=\"translate\\((-?[0-9.]+),(-?[0-9.]+)\\) scale\\(([0-9.]+)\\)\"")
		var m: RegExMatch = re.search(ink)
		if m != null:
			var k: float = float(m.get_string(3))
			return Transform2D(0.0, Vector2(k, k), 0.0, Vector2(float(m.get_string(1)), float(m.get_string(2))))
	var fp: Vector2 = _focus_point()
	return Transform2D(0.0, Vector2(cam, cam), 0.0, fp - fp * cam)


## Number of grease-pen marks (tests).
func pen_mark_count() -> int:
	return _pen.mark_count() if _pen != null else 0


## The pen's words (forecast numbers, TAKE / LOSE, +n / -n) in Permanent Marker with the pen's ink outline. Each is one FwCaptionNode
## under a CanvasGroup at the caption's opacity (FW6: the outline copies fade as one shape, not stacked), put under the overlay nodes.
func _add_captions() -> void:
	var at: int = 0
	for c: Dictionary in _pen.captions():
		var grp := CanvasGroup.new()
		grp.modulate.a = minf(1.0, float(c.get("opacity", 1.0)) * CAPTION_ALPHA_GAIN)
		var node := FwCaptionNode.new()
		grp.add_child(node)
		node.setup(c)
		add_child(grp)
		move_child(grp, at)
		at += 1
		_overlay_nodes.append(grp)


## Number of drips baked (tests).
func drip_count() -> int:
	return _drips.size()


## Number of baked ours wedges (tests).
func baked_count() -> int:
	return _bakes.size()


## The baked drips (tests / reports).
func drips() -> Array[Dictionary]:
	return _drips


func _pal(key: String, fallback: String) -> Color:
	return Color(str(FwKit.v(["wheel", "palette", key], fallback)))


func _draw() -> void:
	if state.is_empty():
		return
	## The role layers (kit SVGs, camera already inside them) carry every shape and icon; text comes from FwSvgText; our painted
	## wedges get the FwWedgePaint bake and the FwDripPass drips between paper and ink (the layers' own paint is filter-made).
	var wedges: Array = state.get("wedges", [])
	if not clear:
		draw_rect(Rect2(Vector2.ZERO, size), _pal("bg", "#07090d"))
		_draw_layer("backdrop")
	var spin_xf: Transform2D = _spin_xf()
	draw_set_transform_matrix(spin_xf)
	_draw_layer("wheel_base")
	if paint_source == "svg":
		_draw_layer("wedge_under")
		_draw_layer("wedge_paper")
	else:
		# the ours wedges are rebuilt (own seeds): their under splats and torn paper come from the bake, the corp plates from the kit
		# the bake and the under splats are laid out at 1x about the wheel centre: the still's camera (push-in) applies to them here,
		# the kit's SVG layers carry it inside
		draw_set_transform_matrix(spin_xf * _camera_xf())
		for u: Dictionary in _under:
			draw_circle(u["pos"] as Vector2, float(u["r"]), Color(u["col"] as Color, float(u["a"])))
		draw_set_transform_matrix(spin_xf)
		for w: Dictionary in wedges:
			if String(w["side"]) != "ours":
				var tex: Texture2D = FwKit.svg_texture("vector/wheel/%s/wedge_paper_%02d.svg" % [still_name, int(w["index"])])
				if tex != null:
					draw_texture(tex, Vector2.ZERO)
	if paint_source == "svg":
		_draw_layer("wedge_paint")
		_draw_layer("drips")
	else:
		draw_set_transform_matrix(spin_xf * _camera_xf())
		for w: Dictionary in wedges:
			if String(w["side"]) == "ours":
				var bk: Dictionary = _bakes.get(int(w["index"]), {})
				if not bk.is_empty():
					draw_set_transform_matrix(spin_xf * _camera_xf() * (bk["turn"] as Transform2D))
					draw_texture(bk["tex"] as Texture2D, Vector2(bk["off"]))
					draw_set_transform_matrix(spin_xf * _camera_xf())
					FwWedgePaint.draw_mist(self, _centre, float(w["angle_deg"]), String(w["type"]))
		for d in _drips:
			draw_set_transform_matrix(spin_xf * _camera_xf() * (d["turn"] as Transform2D))
			FwDripPass.draw_drip(self, d, drip_k)
		draw_set_transform_matrix(spin_xf)
	FwKnockHalo.draw(self, still_name, _pen_svg)   # FW7: the pen glyphs' wide soft dark halo goes under the ink layers
	if spin_deg != 0.0 and layer_source == "gen":
		_draw_turning()
		return
	for role in ["wedge_ink", "hub", "wedge_st", "needles"]:
		if role == "needles":
			draw_set_transform_matrix(Transform2D.IDENTITY)
		if role == "wedge_ink" and _spray_crisp_rel != "" and _spray != null and _spray.is_ready():
			_draw_layer("wedge_ink_crisp")
			FwSvgText.draw_role(self, still_name, "wedge_ink_crisp")
			draw_texture(_spray.texture(), Vector2.ZERO)
			continue
		_draw_layer(role)
		FwSvgText.draw_role(self, still_name, role)


## What is drawn on the wedges while the wheel turns: every icon, number and tag goes with its wedge and stays upright. Hub and needles stand.
func _draw_turning() -> void:
	if _parts == null:
		_parts = FwWheelParts.new(state if state.has("reach") else FwWheelModel.from_kit_state(state))
	var xf := _spin_xf()
	var sprayed := _spray_crisp_rel != "" and _spray != null and _spray.is_ready()
	for role: String in ["wedge_ink", "hub", "wedge_st", "needles"]:
		var of := "ink" if role == "wedge_ink" else "st"
		var file := "wedge_ink_crisp" if role == "wedge_ink" and sprayed else role
		if role == "hub" or role == "needles":
			draw_set_transform_matrix(Transform2D.IDENTITY)
			_draw_layer(role)
			FwSvgText.draw_role(self, still_name, role)
			continue
		var tex: Texture2D = FwKit.layer(still_name, file)
		if tex != null:
			_parts.draw(self, tex, of, xf)
		for it: Dictionary in FwSvgText.items(still_name, file):
			FwSvgText.draw_item(self, it, _parts.way(of, FwWheelParts.middle_of(it), xf))
		if role == "wedge_ink" and sprayed:
			_parts.draw(self, _spray.texture(), of, xf)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## FWB8: the playback's wheel turn (spin_deg about the wheel centre); identity at rest.
func _spin_xf() -> Transform2D:
	return _turned(spin_deg)


func _turned(deg: float) -> Transform2D:
	if deg == 0.0:
		return Transform2D.IDENTITY
	return Transform2D(0.0, _centre) * Transform2D(deg_to_rad(deg), Vector2.ZERO) * Transform2D(0.0, -_centre)


func _draw_layer(role: String) -> void:
	var tex: Texture2D = FwKit.layer(still_name, role)
	if tex != null:
		draw_texture(tex, Vector2.ZERO)


func _focus_point() -> Vector2:
	var steps: Array = state.get("active_steps", [])
	if steps.is_empty():
		return _centre
	var wi: int = int((steps[steps.size() - 1] as Dictionary).get("wedge", 0))
	for w: Dictionary in state.get("wedges", []):
		if int(w["index"]) == wi:
			var a: float = deg_to_rad(float(w["angle_deg"]))
			return _centre + Vector2(cos(a), sin(a)) * float(state.get("geometry", {}).get("RA", {}).get("icon", 306))
	return _centre

