class_name FxStampThunk
extends RefCounted
## ART-FX3 (FX3-A) family 2, stamp_thunk: an ink stamp hits paper (TAKEN, LOST, HELD, TARGET ACQUIRED, CLEARED, SITE
## CLAIMED, INCOMING, CLOSED, SAVED, LEVEL UP, the turn number). One thunk for every event, tuned per event in
## content/config/fx/families/stamp_thunk.tres (FxFamilyOptions: `variant` is the event in play when none is named; one
## FxEventData per event, ids stamp_thunk_<event>): a faint, small rubber block drops in from big (ease-in) and hits;
## the print is there at once, over-inked, with a slight misregistration of its word against its frame, and its ink
## squeezes out in wet speckle at the rim; the block lifts off a beat sooner (one hard beat, 2 px shake). Losing FX2
## options (B rocker, C double tap with its permanent ghost) are gone: ids stamp_thunk_b / _c in history.
## Plans come from FxKit.plan on the kit's tiers and these events; the player draws the family's kinds and hands the
## kit's own to FxDrawKit. Pure and seeded (ctx.seed). Context: seed, at, label (translated), size (optional: the
## print's frame), poly_color (the owner's ink), accent (optional: the speckle's colour), budget, shake.
## Per kind: size_px = the frame's line (px), spread_px = the print's height when ctx.size is not given, cone_deg =
## the most the print tilts (seeded either way).

const PATH := "res://content/config/fx/families/stamp_thunk.tres"
const FAMILY := "stamp_thunk"
const KINDS: Array[StringName] = [&"st_thunk", &"st_squeeze"]
## Shape constants: the frame's segments and the share of them the stamp missed, the label's height (share of the
## frame), the frame's side padding (share of its height), the block's margin round the print (share), the block's
## strongest alpha, the word's misregistration against the frame (px).
const FRAME_SEGS := 20
const MISS_SHARE := 0.16
const LABEL_SHARE := 0.52
const PAD_SHARE := 0.45
const BLOCK_MARGIN := 0.05
const BLOCK_ALPHA := 0.38
const MISREG_PX := 1.6

## The family's options (the file, FxFamilyOptions; ResourceLoader caches it).
static func config() -> FxFamilyOptions:
	return load(PATH) as FxFamilyOptions


## The event id of event `v` (empty: the one in play).
static func event_id(v: StringName = &"") -> StringName:
	return StringName("%s_%s" % [FAMILY, String(v if v != &"" else config().variant).to_lower()])


## The language the plans are made in: the kit's tiers and this family's options (built per call, never the loaded
## file).
static func lang() -> FxConfigData:
	var l := FxConfigData.new()
	l.tiers = FxKit.config().tiers
	l.events = config().options
	return l


## The plan of event `v` (empty: the one in play) for `ctx`: FxKit.plan on the family's language.
static func plan(ctx: Dictionary, v: StringName = &"") -> Dictionary:
	var keep: FxConfigData = FxKit.config()
	FxKit.use_config(lang())
	var p: Dictionary = FxKit.plan(event_id(v), ctx)
	FxKit.use_config(keep)
	return p


## Plays event `v` on `host`, or null when motion does not play: the caller shows the end state.
static func play(ctx: Dictionary, host: Control, own_input: bool = false, v: StringName = &"") -> FxPlayer:
	var e: FxEventData = lang().event(event_id(v))
	if e == null or not Motion.live(e.budget_motion):
		return null
	var p: Dictionary = plan(ctx, v)
	if p.is_empty():
		return null
	var fp := Player.new()
	fp.own_input = own_input
	fp.draw_fn = Callable(FxStampThunk, &"draw")
	fp.name = "Fx_%s" % String(event_id(v))
	host.add_child(fp)
	fp.start(p, ctx)
	return fp


## Draws effect `f` of plan `p` at real time `t` (the family's kinds; nothing outside its life).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var kind: StringName = f["kind"]
	var u: float = FxKit.drawn_u(p, f, t)[1] if kind == &"st_squeeze" else FxKit.fx_u(p, f, t)
	if u < 0.0 or u > 1.0:
		return
	var d: FxEffectData = f["data"]
	var seed: int = p["seed"]
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var ink: Color = ctx.get("poly_color", d.color)
	var bd: FxEffectData = p["fx"][0]["data"]  # the print (the body: the first effect) sets the frame and tilt
	var size: Vector2 = frame_size(bd, ctx)
	var rot: float = tilt(bd, seed)
	match kind:
		&"st_thunk":
			_thunk(ci, d, p, t, ctx, size, rot, ink)
		&"st_squeeze":
			for s in squeeze(d, u, int(f["seed"]), int(f["count"]), size):
				ci.draw_set_transform(at, rot, Vector2.ONE)
				ci.draw_circle(s[0], float(s[1]), _a(ctx.get("accent", ink), _fade(d, u)))
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The print's frame: ctx.size, else the label's width padded, `spread_px` tall.
static func frame_size(d: FxEffectData, ctx: Dictionary) -> Vector2:
	if ctx.has("size"):
		return ctx["size"]
	var h: float = d.spread_px
	var label: String = ctx.get("label", "")
	var w: float = Palette.mono().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * LABEL_SHARE)).x
	return Vector2(w + h * PAD_SHARE * 2.0, h)


## The print's tilt (rad, seeded either way up to cone_deg).
static func tilt(d: FxEffectData, seed: int) -> float:
	return deg_to_rad(d.cone_deg) * lerpf(-1.0, 1.0, FxKit.h(seed, 3))


## The frame's segments the stamp inked (index list: the missed ones left out; seeded).
static func inked_segments(seed: int) -> Array[int]:
	var out: Array[int] = []
	for k in FRAME_SEGS:
		if FxKit.h(seed, 40 + k) >= MISS_SHARE:
			out.append(k)
	return out


## The ink squeezed out at the rim at progress `u`: [[pos (print-local), radius], ...] (pop on, then hold).
static func squeeze(d: FxEffectData, u: float, seed: int, count: int, size: Vector2) -> Array:
	var out: Array = []
	var grow: float = clampf(u / 0.3, 0.0, 1.0)
	for k in count:
		var e: Vector2 = _perimeter(size, FxKit.h(seed, k))
		var outw: Vector2 = Vector2(signf(e.x) * (1.0 if absf(e.x) >= size.x * 0.5 - 0.5 else 0.0),
			signf(e.y) * (1.0 if absf(e.y) >= size.y * 0.5 - 0.5 else 0.0))
		var push: float = lerpf(2.0, 6.0, FxKit.h(seed, k, 1)) * grow
		out.append([e + outw * push, d.size_px * lerpf(0.35, 0.8, FxKit.h(seed, k, 2)) * grow])
		# wet rubber: a tiny satellite speck beads off further out
		out.append([e + outw * (push + lerpf(2.0, 4.0, FxKit.h(seed, k, 6))) + Vector2(lerpf(-1.5, 1.5, FxKit.h(seed, k, 7)), 0.0),
			d.size_px * 0.3 * grow])
	return out


## The point at share `s` round the frame's outline (print-local).
static func _perimeter(size: Vector2, s: float) -> Vector2:
	var per: float = 2.0 * (size.x + size.y)
	var l: float = s * per
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	if l < size.x:
		return Vector2(-hx + l, -hy)
	l -= size.x
	if l < size.y:
		return Vector2(hx, -hy + l)
	l -= size.y
	if l < size.x:
		return Vector2(hx - l, hy)
	return Vector2(-hx, hy - (l - size.x))


static func _fade(d: FxEffectData, u: float) -> float:
	return clampf((1.0 - u) / d.fade_share, 0.0, 1.0) if d.fade_share > 0.0 else 1.0


static func _a(c: Color, a: float) -> Color:
	return Color(c, c.a * a)


## The print (frame and word) at `pos` turned `rot`, scaled `sc`, its line `wmul` x size_px. The inner rule and the
## word sit MISREG_PX off the frame (seeded): a slight misregistration inside the print itself.
static func print_at(ci: CanvasItem, d: FxEffectData, ctx: Dictionary, size: Vector2, pos: Vector2, rot: float, sc: float,
		ink: Color, alpha: float, wmul: float) -> void:
	var seed: int = int(ctx.get("seed", 0))
	ci.draw_set_transform(pos, rot, Vector2.ONE * sc)
	var lw: float = d.size_px * wmul
	for k in inked_segments(seed):
		var a: Vector2 = _perimeter(size, float(k) / FRAME_SEGS)
		var b: Vector2 = _perimeter(size, float(k + 1) / FRAME_SEGS)
		ci.draw_line(a, b, _a(ink, alpha), lw, true)
	var mis: Vector2 = misregistration(seed)
	var inset: Vector2 = size - Vector2.ONE * (lw * 2.0 + 3.0)
	for k in inked_segments(seed + 1):
		var a2: Vector2 = _perimeter(inset, float(k) / FRAME_SEGS) + mis
		var b2: Vector2 = _perimeter(inset, float(k + 1) / FRAME_SEGS) + mis
		ci.draw_line(a2, b2, _a(ink, alpha * 0.8), maxf(1.0, lw * 0.4), true)
	var label: String = ctx.get("label", "")
	if label != "":
		var f: Font = Palette.mono()
		var px: int = int(size.y * LABEL_SHARE)
		var w2: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		ci.draw_string(f, Vector2(-w2 * 0.5, px * 0.36) + mis, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _a(ink, alpha))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The word's and inner rule's offset from the frame (px, seeded; never zero).
static func misregistration(seed: int) -> Vector2:
	return Vector2.from_angle(FxKit.h(seed, 11) * TAU) * MISREG_PX


static func _block(ci: CanvasItem, size: Vector2, pos: Vector2, rot: float, sc: float, alpha: float, lift: float,
		outline_only: bool = false) -> void:
	var bs: Vector2 = size * (1.0 + BLOCK_MARGIN * 2.0)
	if not outline_only:
		ci.draw_set_transform(pos + Vector2(4.0, 6.0) + Vector2(10.0, 18.0) * lift, rot, Vector2.ONE * sc)
		ci.draw_rect(Rect2(-bs * 0.5, bs), _a(Palette.PENCIL_SHADOW, 0.2 * alpha))
	ci.draw_set_transform(pos, rot, Vector2.ONE * sc)
	if outline_only:
		ci.draw_rect(Rect2(-bs * 0.5, bs), _a(Palette.PAPER, alpha), false, 2.0)
	else:
		# the rubber block seen from above: faint, so it never hides a number under it
		ci.draw_rect(Rect2(-bs * 0.5, bs), _a(Palette.DESK_METAL, BLOCK_ALPHA * alpha))
		ci.draw_rect(Rect2(-bs * 0.5, bs), _a(Palette.PAPER, 0.7 * alpha), false, 2.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The block falls in from big through the wind-up; at the contact the print is there, over-inked, spreading back; the
## block's faint outline lifts off through the settle.
static func _thunk(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, ctx: Dictionary, size: Vector2, rot: float,
		ink: Color) -> void:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var pose: Array = FxKit.body_pose(p, t)
	var eu: float = FxKit.ease_phase(p, int(pose[0]), pose[1])
	match int(pose[0]):
		FxEffectData.Phase.ANTICIPATION:
			_block(ci, size, at, rot, lerpf(1.0 + float(p["reach"]), 1.0, eu), clampf(eu * 2.5, 0.0, 0.9), 1.0 - eu)
		FxEffectData.Phase.IMPACT:
			print_at(ci, d, ctx, size, at, rot, 1.0 + float(p["knock"]) * (1.0 - eu), ink, 1.0, lerpf(1.6, 1.0, eu))
		FxEffectData.Phase.SETTLE:
			print_at(ci, d, ctx, size, at, rot, 1.0, ink, 1.0, 1.0)
			_block(ci, size, at + Vector2(0.0, -8.0 * eu), rot, 1.0 + 0.12 * eu, 0.5 * (1.0 - eu), eu, true)


## The family's player: the kit's FxPlayer, drawing this family's kinds beside the kit's (through `draw_fn`: the
## inner class never names its outer one, which would tie the two scripts in a cycle that leaks at exit).
class Player extends FxPlayer:
	var draw_fn: Callable

	func _draw_layer(ci: CanvasItem, grained: bool) -> void:
		if _done:
			return
		for f in plan.get("fx", []):
			var kind: StringName = f["kind"]
			if kind in FxDrawKit.KINDS:
				if (kind in FxDrawKit.GRAINED) == grained:
					FxDrawKit.draw(ci, plan, f, t, ctx)
			elif not grained:
				draw_fn.call(ci, plan, f, t, ctx)
