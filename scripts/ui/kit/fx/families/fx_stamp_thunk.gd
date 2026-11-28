class_name FxStampThunk
extends Resource
## ART-FX2 (FX2-A) family 2, stamp_thunk: an ink stamp hits paper (TAKEN, LOST, HELD, TARGET ACQUIRED, CLEARED, SITE
## CLAIMED, INCOMING, CLOSED, SAVED, LEVEL UP, the turn number). Three options for the critic panel, one FxEventData
## each in content/config/fx/families/stamp_thunk.tres (`variant` picks the one in play):
##   A thunk: the rubber block drops in from big (ease-in), hits, the print is there at once over-inked and its ink
##     squeezes out in speckle at the rim; the block's ghost lifts off (one hard beat, 2 px shake).
##   B rocker: no drop: a rocker stamp rolls the print on left to right, the ink heavy where it starts and thin where
##     it leaves (linear sweep, no shake, no debris).
##   C double tap: a light first tap leaves a misregistered ghost a few px off, then the real print lands with a
##     back-out pop and blots that drip (tap-TAP rhythm; the ghost stays: zine misprint).
## Plans come from FxKit.plan on the kit's tiers and these options; the player draws the family's kinds and hands the
## kit's own to FxDrawKit. Pure and seeded (ctx.seed). Context: seed, at, label (translated), size (optional: the
## print's frame), poly_color (the owner's ink), budget, shake.
## Per kind: size_px = the frame's line (px), spread_px = the print's height when ctx.size is not given (body kinds)
## or the drip's length (st_blots), cone_deg = the most the print tilts (seeded either way).

const PATH := "res://content/config/fx/families/stamp_thunk.tres"
const FAMILY := "stamp_thunk"
const VARIANTS: Array[StringName] = [&"A", &"B", &"C"]
const KINDS: Array[StringName] = [&"st_thunk", &"st_squeeze", &"st_rock", &"st_double", &"st_blots"]
## Shape constants: the frame's segments and the share of them the stamp missed, the label's height (share of the
## frame), the frame's side padding (share of its height), the block's margin round the print (share), the ghost's
## offset (px) and turn (deg), the ink left where the rocker leaves (share).
const FRAME_SEGS := 20
const MISS_SHARE := 0.16
const LABEL_SHARE := 0.52
const PAD_SHARE := 0.45
const BLOCK_MARGIN := 0.14
const GHOST_PX := 5.0
const GHOST_DEG := 3.0
const ROCK_TAIL_INK := 0.62

## The option in play (the critic panel's pick).
@export var variant: StringName = &"A"
## One event per option (ids stamp_thunk_a / _b / _c).
@export var options: Array[FxEventData] = []

static var _res: FxStampThunk = null
static var _lang: FxConfigData = null


## The family's config (loaded from PATH on first use).
static func config() -> FxStampThunk:
	if _res == null:
		_res = load(PATH) as FxStampThunk
	return _res


## Uses `res` instead of the file (a lab or a test); null goes back to the file.
static func use_config(res: FxStampThunk) -> void:
	_res = res
	_lang = null


## The event id of option `v` (empty: the one in play).
static func event_id(v: StringName = &"") -> StringName:
	return StringName("%s_%s" % [FAMILY, String(v if v != &"" else config().variant).to_lower()])


## The language the plans are made in: the kit's tiers and this family's options (built, never the loaded file).
static func lang() -> FxConfigData:
	if _lang == null:
		_lang = FxConfigData.new()
		_lang.tiers = FxKit.config().tiers
		_lang.events = config().options
	return _lang


## The plan of option `v` (empty: the one in play) for `ctx`: FxKit.plan on the family's language.
static func plan(ctx: Dictionary, v: StringName = &"") -> Dictionary:
	var keep: FxConfigData = FxKit.config()
	FxKit.use_config(lang())
	var p: Dictionary = FxKit.plan(event_id(v), ctx)
	FxKit.use_config(keep)
	return p


## Plays option `v` on `host`, or null when motion does not play: the caller shows the end state.
static func play(ctx: Dictionary, host: Control, own_input: bool = false, v: StringName = &"") -> FxPlayer:
	var e: FxEventData = lang().event(event_id(v))
	if e == null or not Motion.live(e.budget_motion):
		return null
	var p: Dictionary = plan(ctx, v)
	if p.is_empty():
		return null
	var fp := Player.new()
	fp.own_input = own_input
	fp.name = "Fx_%s" % String(event_id(v))
	host.add_child(fp)
	fp.start(p, ctx)
	return fp


## Draws effect `f` of plan `p` at real time `t` (the family's kinds; nothing outside its life).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var kind: StringName = f["kind"]
	var u: float = FxKit.drawn_u(p, f, t)[1] if kind in [&"st_squeeze", &"st_blots"] else FxKit.fx_u(p, f, t)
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
		&"st_rock":
			_rock(ci, d, p, t, ctx, size, rot, ink)
		&"st_double":
			_double(ci, d, p, t, ctx, size, rot, ink)
		&"st_squeeze":
			for s in squeeze(d, u, int(f["seed"]), int(f["count"]), size):
				ci.draw_set_transform(at, rot, Vector2.ONE)
				ci.draw_circle(s[0], float(s[1]), _a(ink, _fade(d, u)))
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		&"st_blots":
			for b in blots(d, u, int(f["seed"]), int(f["count"]), size):
				ci.draw_set_transform(at, rot, Vector2.ONE)
				ci.draw_circle(b[0], float(b[1]), _a(ink, _fade(d, u)))
				ci.draw_line(b[0], b[2], _a(ink, _fade(d, u)), maxf(1.0, float(b[1]) * 0.7), true)
				ci.draw_circle(b[2], float(b[1]) * 0.45, _a(ink, _fade(d, u)))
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


## A's ink squeezed out at the rim at progress `u`: [[pos (print-local), radius], ...] (pop on, then hold).
static func squeeze(d: FxEffectData, u: float, seed: int, count: int, size: Vector2) -> Array:
	var out: Array = []
	var grow: float = clampf(u / 0.3, 0.0, 1.0)
	for k in count:
		var e: Vector2 = _perimeter(size, FxKit.h(seed, k))
		var outw: Vector2 = Vector2(signf(e.x) * (1.0 if absf(e.x) >= size.x * 0.5 - 0.5 else 0.0),
			signf(e.y) * (1.0 if absf(e.y) >= size.y * 0.5 - 0.5 else 0.0))
		var push: float = lerpf(2.0, 6.0, FxKit.h(seed, k, 1)) * grow
		out.append([e + outw * push, d.size_px * lerpf(0.35, 0.8, FxKit.h(seed, k, 2)) * grow])
	return out


## C's blots at progress `u`: [[pos, radius, drip end], ...]: a blot at the frame, its drip run down on twos.
static func blots(d: FxEffectData, u: float, seed: int, count: int, size: Vector2) -> Array:
	var out: Array = []
	for k in count:
		var e: Vector2 = _perimeter(size, FxKit.h(seed, k, 3))
		var r: float = d.size_px * lerpf(0.8, 1.5, FxKit.h(seed, k, 4)) * clampf(u / 0.2, 0.0, 1.0)
		var run: float = d.spread_px * lerpf(0.4, 1.0, FxKit.h(seed, k, 5)) * clampf((u - 0.15) / 0.6, 0.0, 1.0)
		out.append([e, r, e + Vector2(0.0, run)])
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


## The print (frame and word) at `pos` turned `rot`, scaled `sc`: its line `wmul` x size_px, inked up to `reveal`
## (0..1 across its width, B), the ink thinning to `tail_ink` where the reveal ends.
static func print_at(ci: CanvasItem, d: FxEffectData, ctx: Dictionary, size: Vector2, pos: Vector2, rot: float, sc: float,
		ink: Color, alpha: float, wmul: float, reveal: float = 1.0, tail_ink: float = 1.0) -> void:
	var seed: int = int(ctx.get("seed", 0))
	ci.draw_set_transform(pos, rot, Vector2.ONE * sc)
	var hx: float = size.x * 0.5
	var lw: float = d.size_px * wmul
	var cut: float = -hx + size.x * reveal
	for k in inked_segments(seed):
		var a: Vector2 = _perimeter(size, float(k) / FRAME_SEGS)
		var b: Vector2 = _perimeter(size, float(k + 1) / FRAME_SEGS)
		if minf(a.x, b.x) > cut:
			continue
		if maxf(a.x, b.x) > cut:
			var w: float = (cut - a.x) / (b.x - a.x) if absf(b.x - a.x) > 0.01 else 1.0
			b = a.lerp(b, clampf(w, 0.0, 1.0))
		var ia: float = lerpf(1.0, tail_ink, (a.x + hx) / size.x)
		ci.draw_line(a, b, _a(ink, alpha * ia), lw, true)
	# the inner rule, thinner, inset
	var inset: Vector2 = size - Vector2.ONE * (lw * 2.0 + 3.0)
	for k in inked_segments(seed + 1):
		var a2: Vector2 = _perimeter(inset, float(k) / FRAME_SEGS)
		var b2: Vector2 = _perimeter(inset, float(k + 1) / FRAME_SEGS)
		if maxf(a2.x, b2.x) > cut:
			continue
		ci.draw_line(a2, b2, _a(ink, alpha * 0.8 * lerpf(1.0, tail_ink, (a2.x + hx) / size.x)), maxf(1.0, lw * 0.4), true)
	var label: String = ctx.get("label", "")
	if label != "":
		var f: Font = Palette.mono()
		var px: int = int(size.y * LABEL_SHARE)
		var w2: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var x: float = -w2 * 0.5
		for c in label:
			var cw: float = f.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			if x + cw * 0.5 <= cut:
				var ci_ink: float = lerpf(1.0, tail_ink, (x + hx) / size.x)
				ci.draw_string(f, Vector2(x, px * 0.36), c, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _a(ink, alpha * ci_ink))
			x += cw
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _block(ci: CanvasItem, size: Vector2, pos: Vector2, rot: float, sc: float, alpha: float, lift: float,
		outline_only: bool = false) -> void:
	var bs: Vector2 = size * (1.0 + BLOCK_MARGIN * 2.0)
	if not outline_only:
		ci.draw_set_transform(pos + Vector2(4.0, 6.0) + Vector2(10.0, 18.0) * lift, rot, Vector2.ONE * sc)
		ci.draw_rect(Rect2(-bs * 0.5, bs), _a(Palette.PENCIL_SHADOW, 0.35 * alpha))
	ci.draw_set_transform(pos, rot, Vector2.ONE * sc)
	if outline_only:
		ci.draw_rect(Rect2(-bs * 0.5, bs), _a(Palette.PAPER, alpha), false, 2.0)
	else:
		# the rubber block seen from above: a grey body with a paper-pale rim, so it reads on the dark board
		ci.draw_rect(Rect2(-bs * 0.5, bs), _a(Palette.DESK_METAL, alpha))
		ci.draw_rect(Rect2(-bs * 0.5, bs), _a(Palette.PAPER, 0.7 * alpha), false, 2.5)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A: the block falls in from big through the wind-up; at the contact the print is there, over-inked, spreading back;
## the block's ghost lifts off through the settle.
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


## B: the rocker rolls the print on across the wind-up (its edge a dark line where it touches), then lifts.
static func _rock(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, ctx: Dictionary, size: Vector2, rot: float,
		ink: Color) -> void:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var pose: Array = FxKit.body_pose(p, t)
	var eu: float = FxKit.ease_phase(p, int(pose[0]), pose[1])
	var reveal: float = eu if int(pose[0]) == FxEffectData.Phase.ANTICIPATION else 1.0
	print_at(ci, d, ctx, size, at, rot, 1.0, ink, 1.0, 1.0, reveal, ROCK_TAIL_INK)
	var lift: float = 0.0 if int(pose[0]) == FxEffectData.Phase.ANTICIPATION else (eu if int(pose[0]) == FxEffectData.Phase.IMPACT else 1.0)
	if lift >= 1.0:
		return
	var x: float = -size.x * 0.5 + size.x * reveal
	var hh: float = size.y * (0.5 + BLOCK_MARGIN)
	ci.draw_set_transform(at, rot, Vector2.ONE)
	ci.draw_rect(Rect2(Vector2(x - size.y * 0.5, -hh), Vector2(size.y * 0.5, hh * 2.0)), _a(Palette.PENCIL_SHADOW, 0.28 * (1.0 - lift)))
	ci.draw_line(Vector2(x, -hh), Vector2(x, hh), _a(Palette.DESK_METAL, 0.95 * (1.0 - lift)), 6.0, true)
	ci.draw_line(Vector2(x + 3.0, -hh), Vector2(x + 3.0, hh), _a(Palette.PAPER, 0.7 * (1.0 - lift)), 2.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## C: the first tap's ghost (offset, turned, faint) from the start; the block hovers back down; the real print pops
## on at the contact with a back-out and stays over its ghost.
static func _double(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, ctx: Dictionary, size: Vector2, rot: float,
		ink: Color) -> void:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var seed: int = p["seed"]
	var pose: Array = FxKit.body_pose(p, t)
	var off: Vector2 = Vector2.from_angle(FxKit.h(seed, 11) * TAU) * GHOST_PX
	var grot: float = rot + deg_to_rad(GHOST_DEG) * (1.0 if FxKit.h(seed, 12) > 0.5 else -1.0)
	var u0: float = pose[1]
	var pop: float = clampf(u0 / 0.25, 0.0, 1.0) if int(pose[0]) == FxEffectData.Phase.ANTICIPATION else 1.0
	print_at(ci, d, ctx, size, at + off, grot, lerpf(1.06, 1.0, pop), ink, 0.38 * pop, 0.8)
	match int(pose[0]):
		FxEffectData.Phase.ANTICIPATION:
			if u0 > 0.45:
				var w: float = (u0 - 0.45) / 0.55
				_block(ci, size, at, rot, lerpf(1.25, 1.0, w * w), 0.7 * w, 1.0 - w)
		FxEffectData.Phase.IMPACT, FxEffectData.Phase.SETTLE:
			var su: float = FxKit.ease_phase(p, FxEffectData.Phase.IMPACT, pose[1]) if int(pose[0]) == FxEffectData.Phase.IMPACT else 1.0
			print_at(ci, d, ctx, size, at, rot, lerpf(1.0 + float(p["knock"]), 1.0, su), ink, 1.0, 1.2)


## The family's player: the kit's FxPlayer, drawing this family's kinds beside the kit's.
class Player extends FxPlayer:
	func _draw_layer(ci: CanvasItem, grained: bool) -> void:
		if _done:
			return
		for f in plan.get("fx", []):
			var kind: StringName = f["kind"]
			if kind in FxDrawKit.KINDS:
				if (kind in FxDrawKit.GRAINED) == grained:
					FxDrawKit.draw(ci, plan, f, t, ctx)
			elif not grained:
				FxStampThunk.draw(ci, plan, f, t, ctx)
