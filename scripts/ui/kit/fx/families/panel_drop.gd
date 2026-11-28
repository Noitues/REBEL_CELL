class_name FxPanelDrop
extends FxFamilyPlayer
## FX2 family 16, panel_drop (batch E): a page, panel or overlay arrives (overlays, menus, doors, toasts in, the
## work order, rows rising in, the map's beacons). It moves the real piece (`ctx.target`, a Control) from where it
## comes from to its rest and draws its marks beside it (under it: the lifted shadow; over it: tape, streaks, the
## pin); the piece is at rest the moment the option ends or is skipped. Options (content/config/fx/families/
## panel_drop.tres, FxFamilyOptions):
##   A tape drop: the sheet falls `reach_px` from above at a seeded tilt (+- `knock` deg), lands with a back-out
##     settle and a 1 px squash, its lifted shadow closing in under it; two strips of tape snap over its top corners
##     on twos (part `tape`) and lift away at the end.
##   B slide slap: the sheet shoots in from the side (`ctx.side` -1 / +1, else seeded) `reach_px` on a hard expo,
##     stops dead with a 2 px kick (the shake), ink speed streaks trailing it (part `streak`) and a few paper flecks
##     knocked off its leading edge (part `fleck`).
##   C pin swing: a push pin slaps in at the top centre (part `pin`); the sheet drops `reach_px` off it and swings
##     on the pin, a damped pendulum of `knock` deg at `shake_hz` with `shake_decay`, until it hangs still.
## ctx: target (Control, required), seed, side, scrim (a CanvasItem whose alpha comes up with the sheet), budget (s).

const PATH := "res://content/config/fx/families/panel_drop.tres"
## The squash of A's landing (a share of the height) and the share of A's settle the tape takes to snap on.
const A_SQUASH := 0.012
const A_TAPE_SHARE := 0.6
## The tape lifts away over the last share of the play (a quick ease-in, not a fade-out).
const TAPE_OFF_SHARE := 0.2
## B: the share of the impact the streaks stay drawn after the stop.
const B_STREAK_HOLD := 0.35
## C: the pin's slap (from this scale) over this share of the anticipation.
const C_PIN_FROM := 1.6

static var _opts: FxFamilyOptions = null

var target: Control = null
var _rest_pos: Vector2 = Vector2.ZERO
var _rest_rot: float = 0.0
var _rest_scale: Vector2 = Vector2.ONE
var _rest_pivot: Vector2 = Vector2.ZERO
var _scrim: CanvasItem = null
var _scrim_a: float = 1.0
var _under: Control = null
var _over: Control = null
var _side: float = 1.0


## The family's options (loaded once; `use_options` swaps in a lab's duplicate).
static func options() -> FxFamilyOptions:
	if _opts == null:
		_opts = load(PATH) as FxFamilyOptions
	return _opts


## Uses `o` instead of the file (null: back to the file).
static func use_options(o: FxFamilyOptions) -> void:
	_opts = o


## The side B comes in from: ctx.side when given, else seeded (-1 left, +1 right).
static func side_of(ctx: Dictionary) -> float:
	if ctx.has("side"):
		return -1.0 if float(ctx["side"]) < 0.0 else 1.0
	return -1.0 if FxKit.h(FxKit.seed_of(ctx), 5) < 0.5 else 1.0


## The pose of a sheet of `size` at real time `at` of option `o` (variant `v`, seed `seed`, timeline `tl`, side
## `side`): {off (px from rest), rot (deg), scale, pivot (local px), scrim (0..1)}. Pure: the lab, the player and the
## tests read the same numbers.
static func pose(o: FxEventData, v: StringName, seed: int, tl: Dictionary, at: float, size: Vector2, side: float = 1.0) -> Dictionary:
	var out: Dictionary = {"off": Vector2.ZERO, "rot": 0.0, "scale": Vector2.ONE, "pivot": size * 0.5, "scrim": 1.0}
	var total_s: float = float(tl[&"total"])
	if o == null or total_s <= 0.0 or at >= total_s:
		return out
	var ph: Array = phase_at(tl, at)
	var i: int = ph[0]
	var u: float = ph[1]
	var arrive: float = 1.0  # 0 = where it comes from, 1 = at rest
	if i <= 1:
		arrive = 0.0
	elif i == 2:
		arrive = eased(u, o.impact_trans, o.impact_ease)
	out["scrim"] = clampf(at / maxf(phase_start(tl, 3), 0.0001), 0.0, 1.0)
	match v:
		&"A":
			var tilt: float = (FxKit.h(seed, 1) * 2.0 - 1.0) * o.knock
			if i == 3:
				var s: float = eased(u, o.settle_trans, o.settle_ease)
				out["off"] = Vector2(0.0, (1.0 - s) * -2.0)
				out["rot"] = tilt * 0.15 * (1.0 - s)
				var sq: float = A_SQUASH * sin(u * PI)
				out["scale"] = Vector2(1.0 + sq, 1.0 - sq)
			else:
				out["off"] = Vector2(0.0, -o.reach_px * (1.0 - arrive))
				out["rot"] = lerpf(tilt, tilt * 0.15, arrive)
			out["pivot"] = Vector2(size.x * 0.5, size.y)
		&"B":
			out["off"] = Vector2(side * o.reach_px * (1.0 - arrive), 0.0)
			if i == 3:
				var since: float = at - phase_start(tl, 3)
				out["off"] = Vector2(shake_of(seed, o.shake_px, o.shake_hz, o.shake_decay, since, float(tl[&"set"]), FxKit.config().tier(o.tier).shake_cap_px()).x, 0.0)
		&"C":
			out["pivot"] = Vector2(size.x * 0.5, 0.0)
			if i <= 1:
				out["off"] = Vector2(0.0, -o.reach_px)
				out["rot"] = 0.0
			else:
				var since2: float = at - phase_start(tl, 2)
				var swing_len: float = float(tl[&"imp"]) + float(tl[&"set"])
				var amp: float = o.knock * (1.0 if FxKit.h(seed, 2) < 0.5 else -1.0)
				var damp: float = exp(-o.shake_decay * since2) * (1.0 - since2 / maxf(swing_len, 0.0001))
				out["rot"] = amp * cos(since2 * o.shake_hz * TAU) * damp
				out["off"] = Vector2(0.0, -o.reach_px * (1.0 - arrive))
	return out


## Plays variant `v` (empty: the config's) of panel_drop on `host`, or returns null when motion does not play
## (reduce effects, headless, the budget entry switched off, no target): the caller shows the end state.
static func play(host: Control, ctx: Dictionary, v: StringName = &"", own_input: bool = false) -> FxPanelDrop:
	var set_: FxFamilyOptions = options()
	var vv: StringName = set_.variant if v == &"" else v
	var o: FxEventData = set_.option(vv)
	var tg: Variant = ctx.get("target")
	if o == null or not (tg is Control) or not Motion.live(o.budget_motion):
		return null
	var tl: Dictionary = timeline(o, float(ctx.get("budget", -1.0)))
	if float(tl[&"total"]) <= 0.0:
		return null
	var p := FxPanelDrop.new()
	p.name = "FxPanelDrop"
	p.own_input = own_input
	p.begin(o, vv, ctx, host, tl)
	return p


func _setup() -> void:
	target = ctx.get("target") as Control
	_rest_pos = target.position
	_rest_rot = target.rotation_degrees
	_rest_scale = target.scale
	_rest_pivot = target.pivot_offset
	_side = side_of(ctx)
	var sc: Variant = ctx.get("scrim")
	if sc is CanvasItem and is_instance_valid(sc):
		_scrim = sc
		_scrim_a = (sc as CanvasItem).modulate.a
	var par: Node = target.get_parent()
	if par is Control:
		_under = _layer("FxPanelDropUnder", _draw_under)
		par.add_child(_under)
		par.move_child(_under, target.get_index())
		_over = _layer("FxPanelDropOver", _draw_over)
		par.add_child(_over)
		par.move_child(_over, target.get_index() + 1)


func _layer(n: String, cb: Callable) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.draw.connect(cb)
	return c


func _pose() -> void:
	if target == null or not is_instance_valid(target):
		return
	var p: Dictionary = pose(opt, variant, seed_n(), times, t, target.size, _side)
	var pv: Vector2 = p["pivot"]
	target.pivot_offset = pv
	target.position = _rest_pos + (p["off"] as Vector2)
	target.rotation_degrees = _rest_rot + float(p["rot"])
	target.scale = _rest_scale * (p["scale"] as Vector2)
	if _scrim != null and is_instance_valid(_scrim):
		_scrim.modulate.a = _scrim_a * float(p["scrim"])
	if _under != null:
		_under.queue_redraw()
	if _over != null:
		_over.queue_redraw()


func _rest() -> void:
	if target != null and is_instance_valid(target):
		target.position = _rest_pos
		target.rotation_degrees = _rest_rot
		target.scale = _rest_scale
		target.pivot_offset = _rest_pivot
	if _scrim != null and is_instance_valid(_scrim):
		_scrim.modulate.a = _scrim_a
	for c in [_under, _over]:
		if c != null and is_instance_valid(c):
			c.queue_free()
	_under = null
	_over = null


## The sheet's transform now (parent px): its rest rect moved, turned and scaled as the pose says.
func _xf() -> Transform2D:
	return Transform2D(deg_to_rad(target.rotation_degrees), target.scale, 0.0, target.position + target.pivot_offset) \
		* Transform2D(0.0, -target.pivot_offset)


func _draw_under() -> void:
	if _done or target == null or not is_instance_valid(target):
		return
	var sh: FxEffectData = FxFamilyOptions.part(opt, &"shadow")
	if sh == null:
		return
	# the lifted shadow: wide and soft while the sheet is in the air, closing in under it as it lands
	var lift: float = clampf(1.0 - ((target.position - _rest_pos).length() / maxf(opt.reach_px, 1.0)), 0.0, 1.0)
	var far: float = sh.size_px * (1.0 - lift)
	var r := Rect2(_rest_pos + Vector2(sh.spread_px, sh.spread_px + far), target.size)
	for k in 3:
		var g: float = (far + 2.0) * (k + 1) * 0.5
		_under.draw_rect(r.grow(g), Color(sh.color, sh.color.a * (0.35 + 0.5 * lift) / 3.0))


func _draw_over() -> void:
	if _done or target == null or not is_instance_valid(target):
		return
	match variant:
		&"A":
			_draw_tape()
		&"B":
			_draw_streaks()
		&"C":
			_draw_pin()


func _draw_tape() -> void:
	var d: FxEffectData = FxFamilyOptions.part(opt, &"tape")
	if d == null:
		return
	var s0: float = phase_start(times, 3) - float(times[&"imp"]) * (1.0 - A_TAPE_SHARE)
	var len_s: float = maxf(total() * (1.0 - TAPE_OFF_SHARE) - s0, 0.001)
	var u: float = drawn((t - s0) / len_s, len_s, tier.drawn_fps)
	if t < s0:
		return
	var off_u: float = clampf((t - total() * (1.0 - TAPE_OFF_SHARE)) / (total() * TAPE_OFF_SHARE), 0.0, 1.0)
	var xf: Transform2D = _xf()
	var sz: Vector2 = target.size
	for k in mini(d.count, 2):
		var corner: Vector2 = Vector2(0.0 if k == 0 else sz.x, 0.0)
		var ang: float = deg_to_rad((-38.0 if k == 0 else 38.0) + (FxKit.h(seed_n(), 20 + k) - 0.5) * 14.0)
		var dir: Vector2 = Vector2.from_angle(ang)
		var nrm: Vector2 = dir.orthogonal()
		var reach: float = d.size_px * minf(1.0, u * 1.4)
		var a: Vector2 = corner - dir * d.size_px * 0.5
		var b: Vector2 = a + dir * reach
		var lift_px: float = off_u * off_u * d.spread_px * 2.0
		var w: float = d.spread_px
		var poly := PackedVector2Array([a - nrm * w * 0.5, b - nrm * w * 0.5, b + nrm * w * 0.5, a + nrm * w * 0.5])
		for n in poly.size():
			poly[n] = xf * poly[n] + Vector2(0.0, -lift_px)
		var col: Color = Color(d.color, d.color.a * (1.0 - off_u))
		_over.draw_colored_polygon(poly, col)
		# the torn ends: a darker serrated line on each short side
		_over.draw_line(poly[0], poly[3], Color(d.color_2, col.a), 1.5)
		_over.draw_line(poly[1], poly[2], Color(d.color_2, col.a), 1.5)


func _draw_streaks() -> void:
	var d: FxEffectData = FxFamilyOptions.part(opt, &"streak")
	var imp_end: float = phase_start(times, 3)
	var xf: Transform2D = _xf()
	var sz: Vector2 = target.size
	if d != null:
		var hold: float = imp_end + float(times[&"set"]) * B_STREAK_HOLD
		if t < hold:
			var k_out: float = 1.0 - clampf((t - imp_end) / maxf(hold - imp_end, 0.001), 0.0, 1.0) if t > imp_end else 1.0
			var speed: float = (target.position.x - _rest_pos.x) / maxf(opt.reach_px, 1.0)
			for k in d.count:
				var y: float = sz.y * (0.15 + 0.7 * (float(k) + FxKit.h(seed_n(), 30 + k) * 0.6) / float(d.count))
				var trail: float = d.spread_px * (0.5 + 0.5 * FxKit.h(seed_n(), 40 + k)) * (absf(speed) * 0.7 + 0.3) * k_out
				var edge: float = sz.x if _side > 0.0 else 0.0
				var p0: Vector2 = xf * Vector2(edge, y)
				var dirx: float = _side
				_over.draw_line(p0, p0 + Vector2(dirx * trail, 0.0), Color(d.color, d.color.a * k_out), d.size_px)
	var f: FxEffectData = FxFamilyOptions.part(opt, &"fleck")
	if f != null and t >= imp_end:
		var since: float = t - imp_end
		var len_s: float = maxf(float(times[&"set"]), 0.001)
		var u: float = clampf(since / len_s, 0.0, 1.0)
		var lead: float = 0.0 if _side > 0.0 else sz.x
		for k in mini(f.count, tier.debris_max):
			var y2: float = sz.y * FxKit.h(seed_n(), 50 + k)
			var ang: float = PI if _side > 0.0 else 0.0
			ang += (FxKit.h(seed_n(), 60 + k) - 0.5) * deg_to_rad(f.cone_deg)
			var dist: float = f.spread_px * (0.4 + 0.6 * FxKit.h(seed_n(), 70 + k)) * (1.0 - pow(1.0 - u, 3.0))
			var p: Vector2 = xf * Vector2(lead, y2) + Vector2.from_angle(ang) * dist + Vector2(0.0, 12.0 * u * u)
			var s: float = f.size_px * (0.5 + FxKit.h(seed_n(), 80 + k))
			_over.draw_rect(Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s * 0.7)), Color(f.color if k % 2 == 0 else f.color_2, 1.0 - u))


func _draw_pin() -> void:
	var d: FxEffectData = FxFamilyOptions.part(opt, &"pin")
	if d == null:
		return
	var pin: Vector2 = _rest_pos + Vector2(target.size.x * 0.5, 0.0) + Vector2(0.0, d.spread_px)
	var ant: float = float(times[&"ant"])
	var u: float = clampf(t / maxf(ant, 0.001), 0.0, 1.0) if ant > 0.0 else 1.0
	var sc: float = lerpf(C_PIN_FROM, 1.0, eased(u, Tween.TRANS_BACK, Tween.EASE_OUT))
	var fade: float = 1.0 - clampf((t - total() * (1.0 - TAPE_OFF_SHARE)) / (total() * TAPE_OFF_SHARE), 0.0, 1.0)
	var r: float = d.size_px * sc
	_over.draw_circle(pin + Vector2(2.0, 3.0), r, Color(Palette.SHADOW, 0.35 * fade))
	_over.draw_circle(pin, r, Color(d.color, fade))
	_over.draw_circle(pin - Vector2(r, r) * 0.3, r * 0.35, Color(d.color_2, 0.8 * fade))
