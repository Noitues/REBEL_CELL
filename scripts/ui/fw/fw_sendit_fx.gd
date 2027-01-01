class_name FwSenditFx
extends Node2D
## FW2 lab: the SEND IT lighting of one wheel still, drawn from the still's `sendit_lighting` block (refs/wheel/<still>_state.json):
## the per-wedge dim, the glows (additive), the white wedge outlines, the sector overlay tints and the flash rings. Three passes
## in the reference paint order: DIM (under the pen), GLOW (additive), TOP (outlines, tints, rings). The effect shapes the
## export only measured (`other` elements: stroke / splat paths with a length but no outline) are not redrawn: see the FW2 report.
## No scan ring runs in any of the five stills (sendit_lighting.scan_rings is empty). Views never change state: this only draws.

enum Pass { DIM, GLOW, TOP }

const DIM_INK := "#05070b"
const GLOW_STEPS := 14           ## concentric discs that stand in for one gaussian glow
const GLOW_SPREAD_PER_STD := 2.2 ## the glow reaches this many blur stds past its radius
const SECTOR_SEGMENTS := 12
const WEDGE_GLOW_MIN_R := 40.0
const WEDGE_GLOW_PASSES := 6
const WEDGE_GLOW_GAIN := 1.4
const SPARK_GLOW_GAIN := 0.9
const THREAT_FX := "threat4"
const DIM_GROW_PX := 14.0      ## the dim reaches past the paper rim
const BIG_OVERLAY_PX := 100.0   ## overlay shapes at least this wide are wedge tints, smaller ones are specks

var pass_kind: Pass = Pass.DIM
var _state: Dictionary = {}
var _light: Dictionary = {}
var _cam: Transform2D = Transform2D.IDENTITY


## Binds the pass to one still's state. `cam` is the still's camera transform (frame px).
func setup(p_pass: Pass, state: Dictionary, cam: Transform2D) -> void:
	pass_kind = p_pass
	_state = state
	_light = state.get("sendit_lighting", {})
	_cam = cam
	if pass_kind == Pass.GLOW:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat
	queue_redraw()


## True when the still carries any SEND IT lighting (idle / idle_clean / spin_end carry none).
func has_lighting() -> bool:
	return not _light.is_empty() and (not (_light.get("glows", []) as Array).is_empty() or not (_light.get("dim_alpha_per_wedge", []) as Array).is_empty())


func _wedge(i: int) -> Dictionary:
	for w: Dictionary in _state.get("wedges", []):
		if int(w["index"]) == i:
			return w
	return {}


func _sector(w: Dictionary, grow: float) -> PackedVector2Array:
	var g: Dictionary = _state.get("geometry", {})
	var c := Vector2(float(g.get("cx", 960)), float(g.get("cy", 468)))
	var r0: float = float(g.get("R0", 146)) - 3.0
	var r1: float = float(g.get("R1", 372)) + 6.0 + grow
	var a: float = float(w["angle_deg"])
	var half: float = float(w.get("half_angle_diecut_deg", 15.4))
	var pts := PackedVector2Array()
	for i in SECTOR_SEGMENTS + 1:
		var t: float = deg_to_rad(a - half + 2.0 * half * float(i) / float(SECTOR_SEGMENTS))
		pts.append(_cam * (c + Vector2(cos(t), sin(t)) * r1))
	for i in SECTOR_SEGMENTS + 1:
		var t2: float = deg_to_rad(a + half - 2.0 * half * float(i) / float(SECTOR_SEGMENTS))
		pts.append(_cam * (c + Vector2(cos(t2), sin(t2)) * (r0 - grow)))
	return pts


func _draw() -> void:
	if _light.is_empty():
		return
	match pass_kind:
		Pass.DIM:
			_draw_dim()
		Pass.GLOW:
			_draw_glows()
		Pass.TOP:
			_draw_overlays()
			_draw_outlines()
			# the flash rings and impact rings are `ring` placements now (FwPlacements, FW4), drawn there with their own stroke and blend


func _draw_dim() -> void:
	var dims: Array = _light.get("dim_alpha_per_wedge", [])
	for i in dims.size():
		var a: float = float(dims[i])
		if a <= 0.0:
			continue
		var w: Dictionary = _wedge(i)
		if not w.is_empty():
			draw_colored_polygon(_sector(w, DIM_GROW_PX), Color(Color(DIM_INK), a))


func _draw_glows() -> void:
	for gl: Dictionary in _light.get("glows", []):
		var c: Vector2 = Vector2(float(gl["centre"][0]), float(gl["centre"][1]))
		var col: Color = Color.from_string(String(gl.get("colour", "#ffffff")), FwKit.WHITE)
		var inten: float = float(gl.get("intensity", 1.0))
		var std: float = float(gl.get("blur_std", 4.0))
		var r: float = float(gl.get("radius_px", 20.0))
		var reach: float = r + std * GLOW_SPREAD_PER_STD
		if r >= WEDGE_GLOW_MIN_R and String(gl.get("radius_basis", "")) != "circle r":
			# a wedge-sized glow is the blurred wedge outline (the reference's halo hugs the wedge edge), not a disc
			var w: Dictionary = _wedge(int(gl["wedge"]))
			if not w.is_empty():
				var poly: PackedVector2Array = _sector(w, 0.0)
				poly.append(poly[0])
				for k in WEDGE_GLOW_PASSES:
					var kk: float = float(k + 1) / float(WEDGE_GLOW_PASSES)
					draw_polyline(poly, Color(col, inten * WEDGE_GLOW_GAIN * (1.0 - kk * 0.7) / float(WEDGE_GLOW_PASSES)), 2.0 + std * 2.2 * kk, true)
			continue
		for s in GLOW_STEPS:
			var t: float = float(s) / float(GLOW_STEPS)
			var rr: float = lerpf(reach, r * 0.35, t)
			# gaussian fall-off from the centre; every disc adds its slice
			var fall: float = exp(-pow(maxf(rr - r * 0.35, 0.0) / maxf(reach - r * 0.35, 1.0), 2.0) * 3.0)
			draw_circle(c, rr, Color(col, inten * fall / float(GLOW_STEPS) * SPARK_GLOW_GAIN))


func _draw_overlays() -> void:
	# the overlay shapes (bbox) come from the elements list: wedge-wide ones are sector tints, small ones are flecks
	for e: Dictionary in _light.get("elements", []):
		if String(e.get("kind", "")) != "overlay":
			continue
		var w: Dictionary = _wedge(int(e["wedge"]))
		var col := Color(Color.from_string(String(e.get("fill", "#ffffff")), FwKit.WHITE), float(e.get("alpha", 0.1)))
		var bb: Array = e.get("bbox", [0, 0, 0, 0])
		var rect := Rect2(Vector2(float(bb[0]), float(bb[1])), Vector2(float(bb[2]) - float(bb[0]), float(bb[3]) - float(bb[1])))
		if rect.size.x >= BIG_OVERLAY_PX and not w.is_empty():
			draw_colored_polygon(_sector(w, 0.0), col)
		# smaller overlay shapes are splat fragments (paths with no outline in the export): not redrawn


func _draw_outlines() -> void:
	# OUTLINES.md: the export lists every hit arc of an effect as its own white_outline entry (16 x 2 px at .81 on one wedge); the
	# wedge itself is outlined once per effect, so entries collapse to one stroke per (wedge, fx): widest width, highest alpha.
	# Only the THREAT rim is a wedge outline (4.8 px, alpha 1). The attackHit4 entries (2 to 2.6 px, alpha .7 to .81) are the hit arcs and
	# rings around the impact point, not the wedge's border: drawing them as sectors was FW2's over-strong outline (FW3 item 4).
	var best: Dictionary = {}
	for wo: Dictionary in _light.get("white_outlines", []):
		if str(wo.get("fx", "")) != THREAT_FX:
			continue
		var key: String = "%d|%s" % [int(wo["wedge"]), str(wo.get("fx", ""))]
		if not best.has(key) or float(wo.get("width_px", 0.0)) > float((best[key] as Dictionary).get("width_px", 0.0)):
			best[key] = wo
	var keys: Array = best.keys()
	IdSort.sort_ids(keys)
	for k: Variant in keys:
		var wo: Dictionary = best[k]
		var w: Dictionary = _wedge(int(wo["wedge"]))
		if w.is_empty():
			continue
		var poly: PackedVector2Array = _sector(w, 0.0)
		poly.append(poly[0])
		draw_polyline(poly, Color(Color.from_string(String(wo.get("colour", "#ffffff")), FwKit.WHITE), float(wo.get("alpha", 1.0))), float(wo.get("width_px", 2.0)), true)


func _draw_rings() -> void:
	for fr: Dictionary in _light.get("flash_rings", []):
		var c: Vector2 = Vector2(float(fr["centre"][0]), float(fr["centre"][1]))
		var col: Color = Color.from_string(String(fr.get("colour", "#ffffff")), FwKit.WHITE)
		draw_arc(c, float(fr["radius_px"]), 0.0, TAU, 48, Color(col, float(fr.get("alpha", 1.0))), float(fr.get("stroke_width", 3.0)), true)
