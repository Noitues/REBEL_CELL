class_name TideProtoOverlay
extends Control
## P3 prototype: the 2D half of the two moments (head sprite, stop block, flashes, star, ring, scorch) over the real HQ scene, drawn through TideFx from tide_look.tres.
## The lab sets the frame (`set_frame`); everything here is a pure function of it (deterministic, no wall clock, no RNG). Points come from the 3D city's own camera
## (`proj`), so they sit on the ribbon the 3D view lays on the street.

var v3: CityView3D = null
var city: NeonCity = null
var ribbon: TideRibbon = null
var type: String = "D"
var moment: String = "daemon"
var reduce: bool = false
## The route (world points on the ground) the head runs: `path` is its logic polyline (corners), `times` the cumulative frame at each vertex.
var path: PackedVector3Array = PackedVector3Array()
var times: PackedFloat32Array = PackedFloat32Array()
## HOME's centre in the world (home moment) and the stop block's tier colour (daemon moment).
var home_world: Vector3 = Vector3.ZERO
var tier_col: Color = TideFx.TIER_COLOR["HOLDS"]
var frame: float = 0.0
## The schedule (frames) of this moment: the telegraph hold ends, the travel starts, the head arrives.
var t_coil: float = 0.0
var t_travel: float = 0.0
var t_arrive: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Sets the route; derives the schedule from the look (telegraph hold, coil, travel to the stop / the approach to HOME).
func set_route(logic: PackedVector3Array, p_type: String) -> void:
	var lk := TideFx.look()
	type = p_type
	path = logic
	times = TideFx.travel_times(path)
	t_coil = float(lk.daemon_telegraph_f)
	t_travel = t_coil + float(lk.daemon_anticipate_f)
	if moment == "daemon":
		t_arrive = t_travel + times[times.size() - 1]
	else:
		t_arrive = t_coil + float(lk.home_approach_f)


## Frames the moment lasts (through the aftermath hold).
func total_frames() -> int:
	var lk := TideFx.look()
	if moment == "daemon":
		return int(ceil(t_arrive)) + lk.shield_flash_f + lk.shield_peak_hold_f + lk.shield_decay_f + lk.after_hold_f
	return int(ceil(t_arrive)) + lk.home_flash_f + lk.home_hold_f + lk.home_decay_f + lk.after_hold_f


## The pixel (this control's, global) of world point `w`.
func proj(w: Vector3) -> Vector2:
	var cover := city.cover_rect()
	var pv := v3.project(w)
	var local := cover.position + pv * (cover.size / Vector2(v3.size))
	return get_global_transform().affine_inverse() * (city.get_global_transform() * local)


## Px per BU along the screen's x of the ground at `w`.
func px_per_bu(w: Vector3) -> float:
	return proj(w + v3.iso.right()).distance_to(proj(w))


## The head's distance along the route, its alpha and the coil's pull-back at frame `f`: {d, a, back}.
func head_state(f: float) -> Dictionary:
	var lk := TideFx.look()
	var total := TideFx.path_len(path)
	if moment == "daemon":
		if f < t_coil:
			return {"d": 0.0, "a": 1.0, "back": 0.0}
		if f < t_travel:
			var k := (f - t_coil) / float(lk.daemon_anticipate_f)
			return {"d": 0.0, "a": 1.0, "back": lk.daemon_coil_bu * k * k}
		if reduce:
			# No travel: the head fades out at the start and in at the stop (a state cut).
			var kk := clampf((f - t_travel) / float(lk.reduce_fade_f), 0.0, 1.0)
			return {"d": total if kk > 0.5 else 0.0, "a": absf(kk - 0.5) * 2.0, "back": 0.0}
		return {"d": TideFx.travel_dist(path, times, f - t_travel), "a": 1.0, "back": 0.0}
	var d0 := total - lk.home_approach_bu
	if f < t_coil:
		return {"d": d0, "a": 1.0, "back": 0.0}
	if reduce:
		return {"d": total if f >= t_arrive else d0, "a": 1.0, "back": 0.0}
	var k2 := clampf((f - t_coil) / float(lk.home_approach_f), 0.0, 1.0)
	return {"d": d0 + lk.home_approach_bu * (1.0 - (1.0 - k2) * (1.0 - k2)), "a": 1.0, "back": 0.0}


func set_frame(f: float) -> void:
	frame = f
	var lk := TideFx.look()
	if ribbon != null:
		var hs := head_state(f)
		var lit := float(hs["d"])
		var scroll := 0.0 if reduce else f * lk.ribbon_scroll_bu_f
		ribbon.set_state(lit, scroll)
	queue_redraw()


func _draw() -> void:
	if v3 == null or city == null or path.size() < 2:
		return
	if moment == "daemon":
		_draw_daemon()
	else:
		_draw_home()


## The head at route distance `d` (pulled back `back` BU), heading along the screen tangent, with alpha `a` (halo > 0: above a flash).
func _draw_head(d: float, back: float, a: float, halo: float, scale: float = 1.0) -> void:
	var s := TideFx.point_on(path, d)
	var p: Vector3 = s["p"]
	var dir: Vector3 = s["dir"]
	var q := proj(p - dir * back)
	var tang := proj(p + dir * 2.0) - proj(p)
	TideFx.head(self, type, q, tang.angle(), a, halo, scale)


func _block_quad() -> PackedVector2Array:
	var lk := TideFx.look()
	var s := TideFx.point_on(path, TideFx.path_len(path))
	var c: Vector3 = s["p"]
	var d: Vector3 = s["dir"]
	var n := Vector3(-d.z, 0.0, d.x)
	var w := lk.stop_block_w_bu * 0.5
	var h := lk.stop_block_h_bu * 0.5
	var lift := Vector3(0.0, lk.ribbon_lift_bu, 0.0)
	return PackedVector2Array([proj(c + n * w - d * h + lift), proj(c + n * w + d * h + lift), proj(c - n * w + d * h + lift), proj(c - n * w - d * h + lift)])


func _draw_daemon() -> void:
	var lk := TideFx.look()
	var f := frame
	var fi := f - t_arrive
	var hs := head_state(f)
	var pulse := 0.5 + 0.5 * sin(f * TAU / float(lk.fps) * lk.stop_block_pulse_hz) if not reduce else 1.0
	TideFx.stop_block(self, _block_quad(), tier_col, pulse, 1.0)
	var stop: Vector3 = TideFx.point_on(path, TideFx.path_len(path))["p"]
	var sp := proj(stop)
	if fi >= 0.0:
		TideFx.shield_flash(self, sp, fi, TideFx.type_color(type), reduce)
	# The head dies at the wall: held above the flash with an ink halo through the peak hold, then fades over the decay.
	var peak_end := float(lk.shield_flash_f + lk.shield_peak_hold_f)
	var ha := float(hs["a"])
	var halo := 0.0
	if fi >= 0.0:
		halo = lk.head_halo_px
		ha *= 1.0 - clampf((fi - peak_end) / float(lk.shield_decay_f), 0.0, 1.0)
	if ha > 0.0:
		_draw_head(float(hs["d"]), float(hs["back"]), ha, halo)


func _draw_home() -> void:
	var lk := TideFx.look()
	var f := frame
	var fh := f - t_arrive
	var hp := proj(home_world)
	var r := px_per_bu(home_world) * lk.home_ring_bu
	var hs := head_state(f)
	var s := TideFx.point_on(path, TideFx.path_len(path))
	var tang := proj((s["p"] as Vector3) - (s["dir"] as Vector3) * 4.0) - proj(s["p"] as Vector3)
	var arrive := tang.angle()
	# The world dims during the hit (less in reduce motion); HOME stays the brightest object.
	var dim := lk.home_dim_reduce if reduce else lk.home_dim
	if fh >= 0.0:
		var k := clampf(fh / 2.0, 0.0, 1.0) * (1.0 - clampf((fh - float(lk.home_hold_f)) / float(lk.home_decay_f), 0.0, 1.0))
		draw_rect(Rect2(Vector2.ZERO, size), Color(TideFx.HEAD_INK, dim * k))
	var wash := TideFx.flash_alpha(fh, lk.home_flash_f, lk.home_hold_f, lk.home_decay_f, lk.home_wash_alpha, reduce)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.93, 0.8, wash))
	TideFx.glow(self, hp, r * 1.5, TideFx.HOME_WHITE, 0.5, lk.iso_squash)
	if fh >= 0.0:
		var sa := clampf((fh - float(lk.home_hold_f)) / float(lk.home_decay_f), 0.0, 1.0)
		TideFx.scorch(self, hp, sa if not reduce else 1.0)
	TideFx.home_ring(self, hp, r, fh, arrive, reduce)
	if fh >= 0.0:
		TideFx.shock_ring(self, hp, r, fh, reduce)
		if not reduce:
			TideFx.fracture_star(self, hp, r, fh)
		TideFx.hit_chip(self, hp + lk.home_chip_off, 6, fh)
		var fl := TideFx.flash_alpha(fh, lk.home_flash_f, lk.home_hold_f, lk.home_decay_f, lk.home_flash_peak, reduce)
		TideFx.glow(self, hp, r * lk.home_star_k, Color(1.0, 0.96, 0.85), fl, lk.iso_squash)
	var peak_end := float(lk.home_flash_f + lk.home_hold_f)
	var ha := float(hs["a"])
	var halo := 0.0
	if fh >= 0.0:
		halo = lk.head_halo_px
		ha *= 1.0 - clampf((fh - peak_end) / float(lk.home_decay_f), 0.0, 1.0)
	if ha > 0.0:
		_draw_head(float(hs["d"]), 0.0, ha, halo, lk.head_hit_scale if fh >= 0.0 else 1.0)
