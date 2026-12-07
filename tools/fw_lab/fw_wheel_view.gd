class_name FwWheelView
extends Control
## FW2 lab: the four-wedge wheel (direction A) rebuilt from one still of the PK2 kit, drawn in the 1920x1080 capture frame. Fixed
## states only, no rules engine. Shapes and icons come from the kit's role layers (FwKit.layer, rasterised by Godot's SVG importer,
## camera inside); the text they drop comes from FwSvgText; our painted wedges get the FwWedgePaint bake and FwDripPass drips between
## paper and ink; the grease pen (forecast arches, TAKE / LOSE, HP loops) is FwPenLayer on the port's GreasePencilMark; the SEND IT
## dim / glow / outline / rings are FwSenditFx from the still's sendit_lighting. Views never change state: this one only draws.

const SEED_BASE := 7001

## "bake" = FwWedgePaint + FwDripPass, "svg" = the kit's wedge_paint and drips layers (flat, filter-less).
var paint_source: String = "bake"
var state: Dictionary = {}
var still_name: String = ""
var _pen: FwPenLayer = null
var _overlay_nodes: Array[Node] = []
var _bakes: Dictionary = {}   ## wedge index -> FwWedgePaint bake
var _drips: Array[Dictionary] = []
var _wedge_cache: Dictionary = {}   ## wedge index -> {key, bake, under, drips}; the bake-on-change rule (FwWedgePaint.bake_count)
var _under: Array[Dictionary] = []   ## own-seed under-splat discs of the ours wedges
var _centre: Vector2 = Vector2(960, 468)
var _r0: float = 146.0
var _r1: float = 372.0


## Loads the still's state and bakes the paint and drips. Returns false when the kit has no such still.
func build(p_still: String) -> bool:
	still_name = p_still
	state = FwKit.still_state(p_still)
	if state.is_empty():
		return false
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
	_pen.build(p_still)
	_add_fx(FwSenditFx.Pass.TOP, cam_xf)
	_add_placements("sendit_fx_top", false)
	_add_placements("sendit_fx_top_add", true)
	queue_redraw()
	return true


## Rebuilds the bake / under-splat / drip lists from the per-wedge cache. A wedge is baked only when its key (angle, type, seed) is new
## or changed (UNREACHABLE item 8: the CPU bake never runs per frame, only when a wedge changes).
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
		var key: String = "%s|%s|%s" % [_centre, float(w["angle_deg"]), String(w["type"])]
		var hit: Dictionary = _wedge_cache.get(idx, {})
		if hit.is_empty() or String(hit["key"]) != key:
			hit = _bake_wedge(idx, w)
			hit["key"] = key
			_wedge_cache[idx] = hit
		_bakes[idx] = hit["bake"]
		_under.append_array(hit["under"] as Array[Dictionary])
		_drips.append_array(hit["drips"] as Array[Dictionary])
	for k in _wedge_cache.keys():
		if not live.has(int(k)):
			_wedge_cache.erase(k)


func _bake_wedge(idx: int, w: Dictionary) -> Dictionary:
	var bk: Dictionary = FwWedgePaint.bake(_centre, float(w["angle_deg"]), String(w["type"]), SEED_BASE + idx * 31, idx % 4)
	bk["tex"] = ImageTexture.create_from_image(bk["image"])
	var drips: Array[Dictionary] = []
	for d in FwDripPass.for_wedge(bk, SEED_BASE + idx * 77):
		var dd: Dictionary = d
		dd["wedge"] = idx
		drips.append(dd)
	return {"bake": bk, "drips": drips,
			"under": FwWedgePaint.under_splats(_centre, float(w["angle_deg"]), String(w["type"]), SEED_BASE + idx * 53)}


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
	var f := FileAccess.open("%s/vector/wheel/%s/wedge_ink.svg" % [FwKit.KIT_DIR, still_name], FileAccess.READ)
	if f != null:
		var re := RegEx.new()
		re.compile("<g transform=\"translate\\((-?[0-9.]+),(-?[0-9.]+)\\) scale\\(([0-9.]+)\\)\"")
		var m: RegExMatch = re.search(f.get_as_text())
		if m != null:
			var k: float = float(m.get_string(3))
			return Transform2D(0.0, Vector2(k, k), 0.0, Vector2(float(m.get_string(1)), float(m.get_string(2))))
	var fp: Vector2 = _focus_point()
	return Transform2D(0.0, Vector2(cam, cam), 0.0, fp - fp * cam)


## Number of grease-pen marks (tests).
func pen_mark_count() -> int:
	return _pen.mark_count() if _pen != null else 0


func _draw_captions() -> void:
	## The pen's words (forecast numbers, TAKE / LOSE, +n / -n) in Permanent Marker with the pen's ink outline.
	if _pen == null:
		return
	var font: Font = FwKit.font_for("Permanent Marker")
	for c: Dictionary in _pen.captions():
		var fs: int = int(roundf(float(c.get("font_size", 22)) * float(c.get("scale", 1.0))))
		var txt: String = String(c.get("text", ""))
		var w: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x0: float = -w * 0.5 if String(c.get("anchor", "start")) == "middle" else 0.0
		draw_set_transform(Vector2(float(c["x"]), float(c["y"])), deg_to_rad(float(c.get("rotation_deg", 0.0))))
		var a: float = float(c.get("opacity", 1.0))
		if float(c.get("outline_width", 0.0)) > 0.0:
			FwSvgText.draw_stroked(self, font, Vector2(x0, 0.0), txt, fs, float(c["outline_width"]) * FwSvgText.OUTLINE_K, Color(Color(str(c.get("outline_colour", "#0b0a10"))), a))
		draw_string(font, Vector2(x0, 0.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Color(str(c.get("fill", "#ffffff"))), a))
	draw_set_transform_matrix(Transform2D.IDENTITY)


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
	draw_rect(Rect2(Vector2.ZERO, size), _pal("bg", "#07090d"))
	var wedges: Array = state.get("wedges", [])
	for role in ["backdrop", "wheel_base"]:
		_draw_layer(role)
	if paint_source == "svg":
		_draw_layer("wedge_under")
		_draw_layer("wedge_paper")
	else:
		# the ours wedges are rebuilt (own seeds): their under splats and torn paper come from the bake, the corp plates from the kit
		# the bake and the under splats are laid out at 1x about the wheel centre: the still's camera (push-in) applies to them here,
		# the kit's SVG layers carry it inside
		draw_set_transform_matrix(_camera_xf())
		for u: Dictionary in _under:
			draw_circle(u["pos"] as Vector2, float(u["r"]), Color(u["col"] as Color, float(u["a"])))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		for w: Dictionary in wedges:
			if String(w["side"]) != "ours":
				var tex: Texture2D = FwKit.svg_texture("vector/wheel/%s/wedge_paper_%02d.svg" % [still_name, int(w["index"])])
				if tex != null:
					draw_texture(tex, Vector2.ZERO)
	if paint_source == "svg":
		_draw_layer("wedge_paint")
		_draw_layer("drips")
	else:
		draw_set_transform_matrix(_camera_xf())
		for w: Dictionary in wedges:
			if String(w["side"]) == "ours":
				var bk: Dictionary = _bakes.get(int(w["index"]), {})
				if not bk.is_empty():
					draw_texture(bk["tex"] as Texture2D, Vector2(bk["off"]))
		for d in _drips:
			FwDripPass.draw_drip(self, d)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	for role in ["wedge_ink", "hub", "wedge_st", "needles"]:
		_draw_layer(role)
		FwSvgText.draw_role(self, still_name, role)
	_draw_captions()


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

