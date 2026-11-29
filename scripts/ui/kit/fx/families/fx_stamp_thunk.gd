class_name FxStampThunk
extends RefCounted
## ART-FX3 (FX3-A) family 2, stamp_thunk: an ink stamp hits paper (TAKEN, LOST, HELD, TARGET ACQUIRED, CLEARED, SITE
## CLAIMED, INCOMING, CLOSED, SAVED, LEVEL UP, the turn number). One thunk for every event, tuned per event in
## content/config/fx/families/stamp_thunk.tres (FxFamilyData: the `default` event plays when none is named; one
## FxEventData per event, ids stamp_thunk_<event>): a faint, small rubber block drops in from big (ease-in) and hits;
## the print is there at once, over-inked, with a slight misregistration of its word against its frame, and its ink
## squeezes out in wet speckle at the rim; the block lifts off a beat sooner (one hard beat, 2 px shake). Losing FX2
## options (B rocker, C double tap with its permanent ghost) are gone: ids stamp_thunk_b / _c in history.
## Plans come from FxKit.plan on the kit's tiers and these events; the player draws the family's kinds and hands the
## kit's own to FxDrawKit. Pure and seeded (ctx.seed). Context: seed, at, label (translated), size (optional: the
## print's frame), poly_color (the owner's ink), accent (optional: the speckle's colour), budget, shake.
## Per kind: size_px = the frame's line (px), spread_px = the print's height when ctx.size is not given, cone_deg =
## the most the print tilts (seeded either way).
## FX5 round 1: the faint rubber block is gone (#18: the print lands at the contact, nothing before it); TAKEN and SAVED
## are gone (#19, #27: a flip is FX5-2's fill, nothing is stamped); the raid outcome stamps HELD / TARGET_ACQUIRED are
## the corp's voice (#130, #131: STILL AT LARGE / TARGET CAPTURED) in its holo print (`st_holo`); TURN stamps over the
## wheel core (#29, the caller's `at`).

## FX5 round 2: how far (px) the halo's passes sit from the print.
const HALO_PX := 2.0
const PATH := "res://content/config/fx/families/stamp_thunk.tres"
const FAMILY := "stamp_thunk"
const KINDS: Array[StringName] = [&"st_thunk", &"st_holo", &"st_squeeze"]
## Shape constants: the frame's segments and the share of them the stamp missed, the label's height (share of the
## frame), the frame's side padding (share of its height), the word's misregistration against the frame (px).
const FRAME_SEGS := 20
const MISS_SHARE := 0.16
const LABEL_SHARE := 0.52
const PAD_SHARE := 0.45
const MISREG_PX := 1.6
## FX5 holo print (geometry): the share of the wind-up before it glitches in, the chromatic split (px), the sideways
## tear (share of the width) and the scanline pitch (px).
const HOLO_IN := 0.45
const HOLO_SPLIT := 3.0
const HOLO_TEAR := 0.12
const HOLO_SCAN_PX := 3.0

## The family's events (the file, FxFamilyData; ResourceLoader caches it).
static func config() -> FxFamilyData:
	return load(PATH) as FxFamilyData


## The event id of event `v` (empty: the family's default).
static func event_id(v: StringName = &"") -> StringName:
	return StringName("%s_%s" % [FAMILY, String(v if v != &"" else &"default").to_lower()])


## The event resource of `v` (empty: the default), or null.
static func event(v: StringName = &"") -> FxEventData:
	return config().event_for(event_id(v))


## The plan of event `v` (empty: the default) for `ctx`: FxKit.plan_event on the family's event.
static func plan(ctx: Dictionary, v: StringName = &"") -> Dictionary:
	return FxKit.plan_event(event(v), ctx)


## Plays event `v` on `host`, or null when motion does not play (reduce effects, headless, an unknown event): the
## caller shows the end state. The family's kinds draw through FxPlayer's family-kind hook.
static func play(ctx: Dictionary, host: Control, own_input: bool = false, v: StringName = &"") -> FxPlayer:
	return FxKit.play_event(event(v), ctx, host, own_input, {"draw": Callable(FxStampThunk, &"draw")})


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
		&"st_holo":
			_holo(ci, d, p, t, ctx, size, rot, ink)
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


## FX5 round 2 (R1-stamp_thunk/turn: needs contrast): a print over a busy piece (the wheel core) carries `ctx.halo`, a
## colour laid round it: the print redrawn in it `HALO_PX` out in eight directions, under the print itself.
static func print_halo(ci: CanvasItem, d: FxEffectData, ctx: Dictionary, size: Vector2, pos: Vector2, rot: float, sc: float,
		wmul: float, alpha: float = 1.0) -> void:
	if not ctx.has("halo"):
		return
	for k in 8:
		var off: Vector2 = Vector2.from_angle(TAU * k / 8.0) * HALO_PX
		print_at(ci, d, ctx, size, pos + off, rot, sc, ctx["halo"], alpha, wmul)


## The word's and inner rule's offset from the frame (px, seeded; never zero).
static func misregistration(seed: int) -> Vector2:
	return Vector2.from_angle(FxKit.h(seed, 11) * TAU) * MISREG_PX


## FX5 (#18): no rubber block. The print is not there before the contact; at the contact it lands over-inked and big
## and spreads back to its size, then holds.
static func _thunk(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, ctx: Dictionary, size: Vector2, rot: float,
		ink: Color) -> void:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var pose: Array = FxKit.body_pose(p, t)
	var eu: float = FxKit.ease_phase(p, int(pose[0]), pose[1])
	match int(pose[0]):
		FxEffectData.Phase.IMPACT:
			var sc: float = 1.0 + float(p["knock"]) * (1.0 - eu)
			print_halo(ci, d, ctx, size, at, rot, sc, lerpf(1.6, 1.0, eu))
			print_at(ci, d, ctx, size, at, rot, sc, ink, 1.0, lerpf(1.6, 1.0, eu))
		FxEffectData.Phase.SETTLE:
			print_halo(ci, d, ctx, size, at, rot, 1.0, 1.0)
			print_at(ci, d, ctx, size, at, rot, 1.0, ink, 1.0, 1.0)


## FX5 (#22, #130, #131): the corp's holo stamp (the raid outcome stamps are the corporation speaking: STILL AT LARGE,
## TARGET CAPTURED). The print glitches in through the wind-up (stepped, torn sideways, faint), snaps on at the contact
## with a chromatic split (NET_CYAN and CELL_PINK ghosts up to 2 x HOLO_SPLIT px apart, fading) that closes
## through the settle, and holds in the corp's colour (ctx.poly_color) with scanlines across it. Stepped on the drawn
## clock (on twos).
static func _holo(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, ctx: Dictionary, size: Vector2, rot: float,
		ink: Color) -> void:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var seed: int = int(ctx.get("seed", 0))
	var pose: Array = FxKit.body_pose(p, t)
	var ph: int = int(pose[0])
	var eu: float = FxKit.ease_phase(p, ph, pose[1])
	var step: int = int(t * float(p.get("drawn_fps", 12.0)))
	match ph:
		FxEffectData.Phase.ANTICIPATION:
			if pose[1] < HOLO_IN:
				return
			var jit: float = (FxKit.h(seed, 70 + step) - 0.5) * size.x * HOLO_TEAR
			var a: float = 0.25 + 0.35 * FxKit.h(seed, 90 + step)
			holo_print(ci, d, ctx, size, at + Vector2(jit, 0.0), rot, 1.0 + float(p["reach"]) * (1.0 - eu), ink, a, HOLO_SPLIT * 2.0)
		FxEffectData.Phase.IMPACT:
			holo_print(ci, d, ctx, size, at, rot, 1.0 + float(p["knock"]) * 0.2 * (1.0 - eu), ink, 1.0, HOLO_SPLIT * (2.0 - eu))
		FxEffectData.Phase.SETTLE:
			var tear: float = (FxKit.h(seed, 110 + step) - 0.5) * size.x * HOLO_TEAR * 0.3 * (1.0 - eu)
			holo_print(ci, d, ctx, size, at + Vector2(tear, 0.0), rot, 1.0, ink, 1.0, HOLO_SPLIT * (1.0 - eu) + 1.0)


## The corp's holo print at `pos`: the cyan and pink ghosts `split` px either side, the print in `ink`, scanlines over it.
static func holo_print(ci: CanvasItem, d: FxEffectData, ctx: Dictionary, size: Vector2, pos: Vector2, rot: float, sc: float,
		ink: Color, alpha: float, split: float) -> void:
	var off: Vector2 = Vector2(split, 0.0).rotated(rot)
	print_halo(ci, d, ctx, size, pos, rot, sc, 1.0, alpha)  # FXSTOPS: a holo print over a busy piece (the wheel) carries a paper halo too
	var ghost: float = alpha * 0.55 * clampf(split / (HOLO_SPLIT * 2.0), 0.15, 1.0)  # the ghosts fade as the split closes
	print_at(ci, d, ctx, size, pos - off, rot, sc, Palette.NET_CYAN, ghost, 1.0)
	print_at(ci, d, ctx, size, pos + off, rot, sc, Palette.CELL_PINK, ghost, 1.0)
	print_at(ci, d, ctx, size, pos, rot, sc, ink, alpha, 1.0)
	ci.draw_set_transform(pos, rot, Vector2.ONE * sc)
	var y: float = -size.y * 0.5
	while y < size.y * 0.5:
		ci.draw_line(Vector2(-size.x * 0.5, y), Vector2(size.x * 0.5, y), _a(Palette.NIGHT_STREET, 0.35 * alpha), 1.0)
		y += HOLO_SCAN_PX
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
