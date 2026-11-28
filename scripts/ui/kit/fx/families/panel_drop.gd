class_name FxPanelDrop
extends FxFamilyPlayer
## FX3 family 16, panel_drop (batch E, final: the tape drop): a page, panel or overlay arrives (toasts, the in-game
## menu, map doors, the work order, rows rising in, map beacons, a sign warming up). It moves the real piece
## (`ctx.target`, a Control) from where it comes from to its rest and draws its marks beside it (under it: the lifted
## shadow; over it: tape); the piece is at rest the moment the event ends or is skipped.
## The default is the tape drop: the sheet falls `reach_px` from above at a seeded tilt (+- `knock` deg), lands with a
## back-out settle and a 1 px squash, its lifted shadow closing in under it, and two strips of torn masking tape (a
## ragged edge, a few fibres; part `tape`) snap over its top corners on twos and lift away at the end. The tape sits on
## paper or kraft slips only: a glass panel (`ctx.surface` = &"glass", or an event with part `glass`) gets no drop at
## all (`play` returns null) and keeps today's glass_panel_enter. (History: the slide slap and pin swing options were
## cut at FX3, ids panel_drop B / C.)
## Events (content/config/fx/families/panel_drop.tres, FxFamilyEvents) differ by their parts: `slide` (comes in from
## the side, no tilt), `unfold` (grows from its top edge from `size_px` of its height), `pop` (grows from its centre
## from `size_px` of its size), `twos` (moves on the tier's drawn frames), `flicker` (alpha stutters `count` times),
## `glass` (no drop). ctx: target (Control, required), seed, side, surface, scrim (a CanvasItem whose alpha comes up
## with the sheet), budget (s).

const PATH := "res://content/config/fx/families/panel_drop.tres"
## The squash of the landing (a share of the height) and the share of the settle the tape takes to snap on.
const A_SQUASH := 0.012
const A_TAPE_SHARE := 0.6
## The tape lifts away over the last share of the play (a quick ease-in, not a fade-out).
const TAPE_OFF_SHARE := 0.2
## The torn ends: teeth per end, their depth (share of the tape's width) and the fibre lines.
const TAPE_TEETH := 5
const TAPE_JAG := 0.16
const TAPE_FIBRES := 3
## A flickering sign's dim level between its on frames.
const FLICKER_DIM := 0.25
## The pop's settle overshoot (share of the size).
const POP_OVERSHOOT := 0.05

static var _opts: FxFamilyEvents = null

var target: Control = null
var _rest_pos: Vector2 = Vector2.ZERO
var _rest_rot: float = 0.0
var _rest_scale: Vector2 = Vector2.ONE
var _rest_pivot: Vector2 = Vector2.ZERO
var _rest_alpha: float = 1.0
var _scrim: CanvasItem = null
var _scrim_a: float = 1.0
var _under: Control = null
var _over: Control = null
var _side: float = 1.0


## The family's config (loaded once; `use_options` swaps in a lab's duplicate).
static func options() -> FxFamilyEvents:
	if _opts == null:
		_opts = load(PATH) as FxFamilyEvents
	return _opts


## Uses `o` instead of the file (null: back to the file).
static func use_options(o: FxFamilyEvents) -> void:
	_opts = o


## The side a slide comes in from: ctx.side when given, else seeded (-1 left, +1 right).
static func side_of(ctx: Dictionary) -> float:
	if ctx.has("side"):
		return -1.0 if float(ctx["side"]) < 0.0 else 1.0
	return -1.0 if FxKit.h(FxKit.seed_of(ctx), 5) < 0.5 else 1.0


## True when event entry `o` has part `kind`.
static func has_part(o: FxEventData, kind: StringName) -> bool:
	return FxFamilyOptions.part(o, kind) != null


## True when the event keeps today's glass_panel_enter (no drop here): a glass event or a glass surface.
static func is_glass(o: FxEventData, ctx: Dictionary = {}) -> bool:
	return has_part(o, &"glass") or StringName(ctx.get("surface", &"paper")) == &"glass"


## The pose of a sheet of `size` at real time `at` of event `o` (seed `seed`, timeline `tl`, side `side`): {off (px from
## rest), rot (deg), scale, pivot (local px), scrim (0..1), alpha}. Pure: the lab, the player and the tests read the
## same numbers.
static func pose(o: FxEventData, seed: int, tl: Dictionary, at: float, size: Vector2, side: float = 1.0) -> Dictionary:
	var out: Dictionary = {"off": Vector2.ZERO, "rot": 0.0, "scale": Vector2.ONE, "pivot": size * 0.5, "scrim": 1.0, "alpha": 1.0}
	var total_s: float = float(tl[&"total"])
	if o == null or total_s <= 0.0 or at >= total_s:
		return out
	var ph: Array = phase_at(tl, at)
	var i: int = ph[0]
	var u: float = ph[1]
	var tr_: FxTierData = FxKit.config().tier(o.tier)
	var arrive: float = 1.0  # 0 = where it comes from, 1 = at rest
	if i <= 1:
		arrive = 0.0
	elif i == 2:
		var iu: float = u
		if has_part(o, &"twos"):
			iu = drawn(u, float(tl[&"imp"]), tr_.drawn_fps)
		arrive = eased(iu, o.impact_trans, o.impact_ease)
	out["scrim"] = clampf(at / maxf(phase_start(tl, 3), 0.0001), 0.0, 1.0)
	var settle: float = 0.0
	if i == 3:
		settle = eased(u, o.settle_trans, o.settle_ease)
	var pop: FxEffectData = FxFamilyOptions.part(o, &"pop")
	var unf: FxEffectData = FxFamilyOptions.part(o, &"unfold")
	var fl: FxEffectData = FxFamilyOptions.part(o, &"flicker")
	if pop != null:
		var k: float = lerpf(pop.size_px, 1.0, arrive)
		if i == 3:
			k = 1.0 + POP_OVERSHOOT * sin(u * PI) * (1.0 - u)
		out["scale"] = Vector2(k, k)
		out["alpha"] = clampf(arrive * 2.0, 0.0, 1.0)
	elif unf != null:
		out["scale"] = Vector2(1.0, lerpf(unf.size_px, 1.0, arrive))
		out["pivot"] = Vector2(size.x * 0.5, 0.0)
		out["alpha"] = clampf(arrive * 2.0, 0.0, 1.0)
	elif fl != null:
		var span: float = phase_start(tl, 3)
		if at < span and fl.count > 0:
			var step: int = int(floorf(at / span * float(fl.count) * 2.0))
			out["alpha"] = FLICKER_DIM if step % 2 == 0 else 1.0
	elif has_part(o, &"slide"):
		out["off"] = Vector2(side * o.reach_px * (1.0 - arrive), 0.0)
	else:
		var tilt: float = (FxKit.h(seed, 1) * 2.0 - 1.0) * o.knock
		if i == 3:
			out["off"] = Vector2(0.0, (1.0 - settle) * -2.0)
			out["rot"] = tilt * 0.15 * (1.0 - settle)
			var sq: float = A_SQUASH * sin(u * PI)
			out["scale"] = Vector2(1.0 + sq, 1.0 - sq)
		else:
			out["off"] = Vector2(0.0, -o.reach_px * (1.0 - arrive))
			out["rot"] = lerpf(tilt, tilt * 0.15, arrive)
		out["pivot"] = Vector2(size.x * 0.5, size.y)
	return out


## Plays event `ev` (empty: the family's default) on `host`, or returns null when nothing plays (reduce effects,
## headless, the budget entry switched off, no target, or a glass panel: the caller shows the end state / keeps its
## glass_panel_enter).
static func play(host: Control, ctx: Dictionary, ev: StringName = &"", own_input: bool = false) -> FxPanelDrop:
	var o: FxEventData = options().event(ev)
	var tg: Variant = ctx.get("target")
	if o == null or not (tg is Control) or is_glass(o, ctx) or not Motion.live(o.budget_motion):
		return null
	var tl: Dictionary = timeline(o, float(ctx.get("budget", -1.0)))
	if float(tl[&"total"]) <= 0.0:
		return null
	var p := FxPanelDrop.new()
	p.name = "FxPanelDrop"
	p.own_input = own_input
	p.begin(o, &"A", ctx, host, tl)
	return p


func _setup() -> void:
	target = ctx.get("target") as Control
	_rest_pos = target.position
	_rest_rot = target.rotation_degrees
	_rest_scale = target.scale
	_rest_pivot = target.pivot_offset
	_rest_alpha = target.modulate.a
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
	var p: Dictionary = pose(opt, seed_n(), times, t, target.size, _side)
	target.pivot_offset = p["pivot"]
	target.position = _rest_pos + (p["off"] as Vector2)
	target.rotation_degrees = _rest_rot + float(p["rot"])
	target.scale = _rest_scale * (p["scale"] as Vector2)
	target.modulate.a = _rest_alpha * float(p["alpha"])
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
		target.modulate.a = _rest_alpha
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
	if sh == null or opt.reach_px <= 0.0:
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
	_draw_tape()


## Two strips of torn masking tape over the top corners: cream, a ragged (toothed) edge at each torn end, a few fibres.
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
		if reach < 4.0:
			continue
		var a: Vector2 = corner - dir * d.size_px * 0.5
		var b: Vector2 = a + dir * reach
		var w: float = d.spread_px
		var lift_px: float = off_u * off_u * w * 2.0
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for n in TAPE_TEETH + 1:
			var f: float = float(n) / TAPE_TEETH - 0.5
			var jl: float = w * TAPE_JAG * (FxKit.h(seed_n(), 140 + k * 20 + n) if n % 2 == 1 else -FxKit.h(seed_n(), 160 + k * 20 + n) * 0.5)
			var jr: float = w * TAPE_JAG * (FxKit.h(seed_n(), 180 + k * 20 + n) if n % 2 == 0 else -FxKit.h(seed_n(), 200 + k * 20 + n) * 0.5)
			left.append(a + nrm * w * f + dir * jl)
			right.append(b + nrm * w * f - dir * jr)
		right.reverse()
		var poly := PackedVector2Array()
		poly.append_array(left)
		poly.append_array(right)
		for n in poly.size():
			poly[n] = xf * poly[n] + Vector2(0.0, -lift_px)
		var al: float = 1.0 - off_u
		_over.draw_colored_polygon(poly, Color(d.color, d.color.a * al))
		for fb in TAPE_FIBRES:
			var fo: float = (float(fb) + 0.5) / TAPE_FIBRES - 0.5
			var p0: Vector2 = xf * (a + nrm * w * fo + dir * reach * 0.12) + Vector2(0.0, -lift_px)
			var p1: Vector2 = xf * (a + nrm * w * fo + dir * reach * 0.88) + Vector2(0.0, -lift_px)
			_over.draw_line(p0, p1, Color(d.color_2, 0.22 * al), 1.0)
		poly.append(poly[0])
		_over.draw_polyline(poly, Color(d.color_2, 0.6 * al), 1.0)
