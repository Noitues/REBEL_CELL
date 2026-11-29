class_name FxStickerSlap
extends RefCounted
## ART-FX3 (FX3-A) family 1, sticker_slap: a sticker lands (block, the status stamps, RETAKEN, BOUGHT / SOLD, CREW,
## brief, outcome and crew result stickers, GO / STAY, the heat tag). One drop for every event, tuned per event in
## content/config/fx/families/sticker_slap.tres (FxFamilyData: the `default` event plays when none is named;
## one FxEventData per event, ids sticker_slap_<event>): it falls from above with its shadow closing in under it, lands
## flat with a hard squash and a back-out settle; six comic impact lines kick out from the edge of the tag (never over
## the label); as it presses one corner lifts a hair and a gloss sweeps across it (vinyl). Losing FX2 options (B press,
## C flick) are gone: ids sticker_slap_b / _c in history.
## FX5 round 1: no impact lines (#7, #10-#16: speed and a hard stop are enough); RETAKEN is gone (#9: a green
## grease-pen ring, pen_draw_on `ring`); the heat tag is a "+1" on the HUD HEAT bar (#17, the caller's `at`). `shield`
## and `block` (#3, #8) are one look: blue / clear code bits rise up the wedge from the hub (ctx.center) to the rim,
## crystallize into clear glass with a slight sheen that sweeps once and is gone, then the sticker drops on
## (`ss_crystal`; the drop's `start` holds it back until the glass is set). Context adds poly (the wedge) and center.
## Plans come from FxKit.plan (tier caps, budget fit); the player draws the family's kinds and hands the kit's own to
## FxDrawKit. Pure and seeded (ctx.seed). Context (host-local px): seed, at (where it lands), size, label (translated),
## poly_color (the owner's colour: the sticker's body), accent (optional: the owner's colour for the lines), paint
## (optional: the owner's real sticker), budget, shake.
## The body fields of each event are read per kind: reach_px = the lift (share of size), knock = the squash (share).

const PATH := "res://content/config/fx/families/sticker_slap.tres"
const FAMILY := "sticker_slap"
const KINDS: Array[StringName] = [&"ss_drop", &"ss_crystal"]
## Shape constants (geometry, not tuning): the tag's chamfer (share of its height), the size of the label (share of
## its height), the gloss band's width (share of the width), the tilt every sticker keeps at rest (deg, seeded either
## way), the lifted corner's size (share of the height).
const CHAMFER := 0.18
const LABEL_SHARE := 0.5
const GLOSS_W := 0.22
const REST_TILT_DEG := 4.0
const CORNER_SHARE := 0.3
## FX5 crystal (shares of its life): the bits' rise ends, the glass has set, the sheen's sweep starts and ends; the
## glass's fill and rim alpha, the sheen band's width (share of the wedge's depth), the facets.
const CRYSTAL_RISE := 0.3
const CRYSTAL_SET := 0.42
const SHEEN_FROM := 0.42
const SHEEN_TO := 0.6
const GLASS_FILL_A := 0.22
const GLASS_RIM_A := 0.75
const SHEEN_W := 0.35
const FACETS := 4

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
	return FxKit.play_event(event(v), ctx, host, own_input, {"draw": Callable(FxStickerSlap, &"draw")})


## Draws effect `f` of plan `p` at real time `t` (the family's kinds; nothing outside its life).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var kind: StringName = f["kind"]
	var u: float = FxKit.fx_u(p, f, t)
	if u < 0.0 or u > 1.0:
		return
	var d: FxEffectData = f["data"]
	match kind:
		&"ss_drop":
			_draw_body(ci, d, body(p, f, t, ctx), ctx)
		&"ss_crystal":
			crystal(ci, d, u, int(f["seed"]), int(FxKit.drawn_u(p, f, t)[0]), ctx)


## The sticker's body at real time `t`: {pos, rot, sc (scale), lift (0..1: how high off the paper), corner (0..1: the
## lifted corner), gloss (-1 none, else 0..1 across)}.
static func body(p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> Dictionary:
	var d: FxEffectData = f["data"]
	var seed: int = p["seed"]
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var pose: Array = FxKit.body_pose(p, t)
	var s0: float = clampf(d.start, 0.0, 0.95) if d.phase == FxEffectData.Phase.ANTICIPATION else 0.0
	var ph: int = pose[0]
	var w: float = pose[1]
	if ph == FxEffectData.Phase.ANTICIPATION:
		w = clampf((w - s0) / (1.0 - s0), 0.0, 1.0)  # FX5: the drop starts at its own `start` (after the glass sets)
	var eu: float = FxKit.ease_phase(p, ph, w)
	var rest: float = rest_tilt(seed)
	var out: Dictionary = {"pos": at, "rot": rest, "sc": Vector2.ONE, "lift": 0.0, "corner": 0.0, "gloss": -1.0}
	var squash: float = p["knock"]
	var tilt0: float = deg_to_rad(d.cone_deg) * (1.0 if FxKit.h(seed, 5) > 0.5 else -1.0)
	match ph:
		FxEffectData.Phase.ANTICIPATION:
			var hgt: float = 1.0 - eu
			out["pos"] = at + Vector2(0.0, -d.spread_px * hgt)
			out["sc"] = Vector2.ONE * (1.0 + float(p["reach"]) * hgt)
			out["rot"] = rest + tilt0 * hgt
			out["lift"] = hgt
		FxEffectData.Phase.IMPACT:
			out["sc"] = Vector2(1.0 + squash * (1.0 - eu), 1.0 - squash * (1.0 - eu))
			out["corner"] = eu
		FxEffectData.Phase.SETTLE:
			var bounce: float = sin(clampf(w, 0.0, 1.0) * PI) * squash * 0.35
			out["sc"] = Vector2(1.0 - bounce, 1.0 + bounce)
			out["rot"] = rest + tilt0 * 0.12 * (1.0 - eu)
			out["corner"] = 1.0 - eu
			out["gloss"] = eu
	return out


## The tilt every sticker keeps at rest (rad, seeded).
static func rest_tilt(seed: int) -> float:
	return deg_to_rad(lerpf(-REST_TILT_DEG, REST_TILT_DEG, FxKit.h(seed, 3)))


## A sticker's size: ctx.size, else a 1.6 : 1 tag `size_px * 3` tall.
static func size_of(d: FxEffectData, ctx: Dictionary) -> Vector2:
	return ctx.get("size", Vector2(d.size_px * 4.8, d.size_px * 3.0))


## The tag's outline round the origin: a rect with chamfered corners.
static func tag_poly(size: Vector2) -> PackedVector2Array:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var c: float = size.y * CHAMFER
	return PackedVector2Array([Vector2(-hx + c, -hy), Vector2(hx - c, -hy), Vector2(hx, -hy + c), Vector2(hx, hy - c),
		Vector2(hx - c, hy), Vector2(-hx + c, hy), Vector2(-hx, hy - c), Vector2(-hx, -hy + c)])


static func _a(c: Color, a: float) -> Color:
	return Color(c, c.a * a)


static func _draw_body(ci: CanvasItem, d: FxEffectData, b: Dictionary, ctx: Dictionary) -> void:
	var size: Vector2 = size_of(d, ctx)
	var pos: Vector2 = b["pos"]
	var rot: float = b["rot"]
	var sc: Vector2 = b["sc"]
	var lift: float = b["lift"]
	var paint: Variant = ctx.get("paint")
	if paint is Callable and (paint as Callable).is_valid():
		(paint as Callable).call(ci, pos, rad_to_deg(rot), lift * size.y * 0.3)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var fill: Color = ctx.get("poly_color", d.color)
	var poly: PackedVector2Array = tag_poly(size)
	var die: PackedVector2Array = tag_poly(size + Vector2.ONE * d.size_px * 2.0)
	# the shadow: far and soft while it is in the air, tight once it is down
	ci.draw_set_transform(pos + Vector2(3.0, 4.0) + Vector2(10.0, 22.0) * lift, rot, sc * (1.0 + 0.12 * lift))
	ci.draw_colored_polygon(die, _a(Palette.PENCIL_SHADOW, 0.35 + 0.2 * (1.0 - lift)))
	ci.draw_set_transform(pos, rot, sc)
	ci.draw_colored_polygon(die, d.color_2)
	ci.draw_colored_polygon(poly, fill)
	ci.draw_polyline(poly + PackedVector2Array([poly[0]]), Palette.INK, 2.0, true)
	_label(ci, ctx, size, 1.0)
	var corner: float = b["corner"]
	if corner > 0.0:
		# one corner (bottom right) lifts a hair: its back shows as a small paper triangle with a shadow
		var c: float = size.y * CORNER_SHARE * corner
		var hx: float = size.x * 0.5
		var hy: float = size.y * 0.5
		var tri := PackedVector2Array([Vector2(hx - c, hy), Vector2(hx, hy - c), Vector2(hx - c * 0.55, hy - c * 0.55)])
		ci.draw_colored_polygon(PackedVector2Array([tri[0] + Vector2(1.5, 2.0), tri[1] + Vector2(2.0, 1.5), tri[2] + Vector2(2.5, 2.5)]),
			_a(Palette.PENCIL_SHADOW, 0.5))
		ci.draw_colored_polygon(tri, d.color_2)
	var g: float = b["gloss"]
	if g >= 0.0:
		var x: float = lerpf(-size.x * 0.75, size.x * 0.75, g)
		var band: PackedVector2Array = FxDrawKit.clip_half(poly, Vector2(x + size.x * GLOSS_W * 0.5, 0.0), Vector2(1.0, -0.4).normalized())
		band = FxDrawKit.clip_half(band, Vector2(x - size.x * GLOSS_W * 0.5, 0.0), Vector2(-1.0, 0.4).normalized())
		if band.size() >= 3:
			ci.draw_colored_polygon(band, _a(Palette.WHITE_HOT, 0.35 * sin(g * PI)))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _label(ci: CanvasItem, ctx: Dictionary, size: Vector2, alpha: float) -> void:
	var label: String = ctx.get("label", "")
	if label == "":
		return
	var f: Font = Palette.mono()
	var px: int = int(size.y * LABEL_SHARE)
	var w: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	ci.draw_string(f, Vector2(-w * 0.5, px * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _a(Palette.INK, alpha))


## FX5 (#3, #8) the shield / block crystal over ctx.poly (the wedge), from ctx.center (the hub) out: through
## CRYSTAL_RISE `count` blue / clear bits climb with a front from the hub side to the rim, the glass forming behind
## them; by CRYSTAL_SET it is clear glass with a bright rim and a few facets; one slight sheen sweeps across it
## (SHEEN_FROM..SHEEN_TO) and is gone; the glass holds, fading over the effect's fade_share at its end. Bits stepped
## on the drawn clock (`step`). color = the bits' blue, color_2 = the glass's clear.
static func crystal(ci: CanvasItem, d: FxEffectData, u: float, seed: int, step: int, ctx: Dictionary) -> void:
	var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
	if poly.size() < 3:
		return
	var mid: Vector2 = _centroid(poly)
	var hub: Vector2 = ctx.get("center", mid + Vector2(0.0, 1.0))
	var axis: Vector2 = (mid - hub).normalized() if mid.distance_to(hub) > 0.5 else Vector2.UP
	var r0: float = INF
	var r1: float = -INF
	for q in poly:
		r0 = minf(r0, (q - hub).dot(axis))
		r1 = maxf(r1, (q - hub).dot(axis))
	var fade: float = clampf((1.0 - u) / d.fade_share, 0.0, 1.0) if d.fade_share > 0.0 else 1.0
	var rise: float = _out(clampf(u / CRYSTAL_RISE, 0.0, 1.0))
	var front: float = lerpf(r0, r1, rise)
	var set_u: float = clampf((u - CRYSTAL_RISE) / maxf(0.001, CRYSTAL_SET - CRYSTAL_RISE), 0.0, 1.0)
	# the glass behind the front (cut square to the wedge's axis: the bits' water line)
	var glass: PackedVector2Array = FxDrawKit.clip_half(poly, hub + axis * front, axis)
	if glass.size() >= 3:
		ci.draw_colored_polygon(glass, _a(d.color_2, (GLASS_FILL_A * 0.5 + GLASS_FILL_A * 0.5 * set_u) * fade))
		ci.draw_colored_polygon(glass, _a(d.color, 0.12 * (1.0 - set_u) * fade))
	if set_u > 0.0:
		ci.draw_polyline(poly + PackedVector2Array([poly[0]]), _a(d.color_2, GLASS_RIM_A * set_u * fade), 2.0, true)
		for k in FACETS:
			var a: Vector2 = poly[int(FxKit.h(seed, 20 + k) * poly.size()) % poly.size()]
			var b: Vector2 = mid.lerp(poly[int(FxKit.h(seed, 30 + k) * poly.size()) % poly.size()], 0.5)
			ci.draw_line(a.lerp(mid, 0.15), b, _a(d.color_2, 0.35 * set_u * fade), 1.0, true)
	# the bits: climbing just under the front, gone as the glass sets
	if u < CRYSTAL_SET:
		var bit_a: float = 1.0 - set_u
		var side: Vector2 = axis.orthogonal()
		var depth: float = maxf(1.0, r1 - r0)
		for k in d.count:
			var lag: float = depth * 0.35 * FxKit.h(seed, k, step % 3)
			var r: float = clampf(front - lag, r0, r1)
			var half: float = _half_width(poly, hub, axis, side, r)
			var x: float = lerpf(-half, half, FxKit.h(seed, k, 1)) * 0.85
			var c: Vector2 = hub + axis * r + side * x
			var col: Color = d.color if k % 3 else d.color_2
			var sz: float = d.size_px * lerpf(0.6, 1.0, FxKit.h(seed, k, 2))
			ci.draw_rect(Rect2(c - Vector2.ONE * sz * 0.5, Vector2.ONE * sz), _a(col, 0.85 * bit_a * fade))
	# the sheen: one slight band across, gone before the sticker lands
	if u >= SHEEN_FROM and u <= SHEEN_TO:
		var su: float = (u - SHEEN_FROM) / (SHEEN_TO - SHEEN_FROM)
		var dirn: Vector2 = (axis + axis.orthogonal() * 0.6).normalized()
		var span: float = (r1 - r0) * 1.6
		var c0: Vector2 = mid + dirn * lerpf(-span * 0.5, span * 0.5, su)
		var w: float = (r1 - r0) * SHEEN_W * 0.5
		var band: PackedVector2Array = FxDrawKit.clip_half(poly, c0 + dirn * w, dirn)
		band = FxDrawKit.clip_half(band, c0 - dirn * w, -dirn)
		if band.size() >= 3:
			ci.draw_colored_polygon(band, _a(Palette.WHITE_HOT, 0.3 * sin(su * PI) * fade))


## Half the wedge's width at distance `r` along `axis` from `hub` (along `side`): the widest point of the polygon's
## cut there, measured from the axis.
static func _half_width(poly: PackedVector2Array, hub: Vector2, axis: Vector2, side: Vector2, r: float) -> float:
	var best: float = 0.0
	for k in poly.size():
		var a: Vector2 = poly[k] - hub
		var b: Vector2 = poly[(k + 1) % poly.size()] - hub
		var da: float = a.dot(axis) - r
		var db: float = b.dot(axis) - r
		if (da <= 0.0) != (db <= 0.0) and absf(da - db) > 0.0001:
			best = maxf(best, absf(a.lerp(b, da / (da - db)).dot(side)))
	return best


static func _centroid(poly: PackedVector2Array) -> Vector2:
	var m: Vector2 = Vector2.ZERO
	for q in poly:
		m += q
	return m / maxf(1.0, float(poly.size()))


static func _out(u: float) -> float:
	return 1.0 - pow(1.0 - u, 3.0)
