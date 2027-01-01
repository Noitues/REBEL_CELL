class_name WorldFxPlan
extends RefCounted
## FX2-D / FX3-D: turns a world-space family option (WorldFxOptionData) and an event's context into a plan: every piece's
## clock (s, real time) and its look in world units (BU), fitted to the budget (the raid tick at the current speed) and
## held to the tier's caps. Deterministic: the only variation is FxKit.h over ctx.seed, so the same event shows the
## same burst on a replay and a different event a fresh one. Pure: no nodes; WorldFxBurst plays it.
##
## ctx keys: seed (int), at (Vector3: where it happens, on the ground), from (Vector3: the shooter, for a tracer),
## owner (Color: whose effect: our acid, the raiding corp's colour, damage pink), lot_bu (float: CityConfig.lot_bu),
## budget (s; else the family's budget_motion seconds), scale (float; else the family's event scale), pen (Color: the
## grease-pen ink; yellow plan, red threat).

## The grease-pen marks a plan may draw (the player's annotation over the picture).
const PEN_KINDS: Array[StringName] = [&"none", &"cross", &"ring", &"tick"]
## Shape constants (the geometry each mark is made of, not tuning).
const RING_POINTS := 18
const RING_OVERSHOOT := 0.12
const PEN_WOBBLE := 0.06
const MS := 1000.0
## The hash lanes (FxKit.h's second argument) each piece's variation reads from, so pieces never share a draw.
const LANE_SPARK := 100
const LANE_SMOKE := 300
const LANE_DEBRIS := 500
const LANE_PEN := 700
const LANE_MISC := 900
## The spread of the pieces' births after the contact (s, before the fit) and the debris tumble (rad / s at its most).
const SPARK_STAGGER := 0.04
const SMOKE_STAGGER := 0.06
const DEBRIS_SPIN := 40.0


## The pieces a plan may hold (an event row's `off` names them).
const PIECES: Array[StringName] = [&"flash", &"roof", &"glow", &"sparks", &"smoke", &"debris", &"ring", &"decal", &"drop",
	&"tracer", &"pen", &"shake"]


## The tier event `ev` plays at: its row's, else the option's.
static func tier_of(fam: WorldFxFamilyData, opt: WorldFxOptionData, ev: StringName) -> FxTierData:
	var r: WorldFxEventData = fam.row(ev) if fam != null else null
	var tid: StringName = r.tier if r != null and r.tier != &"" else (opt.tier if opt != null else &"")
	return FxKit.config().tier(tid)


## The raid playback hit-stop of event `ev` (s, real, at the current speed): its row's, held to the tier's cap.
static func hitstop_of(fam: WorldFxFamilyData, opt: WorldFxOptionData, ev: StringName) -> float:
	var r: WorldFxEventData = fam.row(ev) if fam != null else null
	var tier: FxTierData = tier_of(fam, opt, ev)
	if r == null or r.hitstop_ms <= 0.0 or tier == null:
		return 0.0
	return minf(r.hitstop_ms, tier.hitstop_cap_ms()) / MS / maxf(Motion.speed, 0.001)


## The most event `ev` may take (s): the budget entry's share, plus the hit-stop the playback holds for it.
static func budget_of(fam: WorldFxFamilyData, opt: WorldFxOptionData, ev: StringName) -> float:
	return Motion.seconds(fam.budget_motion) * fam.budget_share + hitstop_of(fam, opt, ev)


## The owner colour (whose effect) of row `r`: the corp's (ctx.owner, else the default corp ink), ours, damage pink.
static func owner_of(r: WorldFxEventData, ctx: Dictionary) -> Color:
	var role: StringName = r.owner if r != null else WorldFxEventData.OWNER_CORP
	match role:
		WorldFxEventData.OWNER_OURS:
			return Palette.CELL_ACID
		WorldFxEventData.OWNER_DAMAGE:
			return Palette.CELL_PINK
	return ctx.get("owner", Palette.corp_color(&""))


## The pen ink of row `r` (clear when it has no pen).
static func pen_ink_of(r: WorldFxEventData) -> Color:
	var role: StringName = r.pen if r != null else WorldFxEventData.PEN_PLAN
	match role:
		WorldFxEventData.PEN_ACID:
			return Palette.CELL_ACID
		WorldFxEventData.PEN_THREAT:
			return Palette.PENCIL_THREAT
		WorldFxEventData.PEN_NONE:
			return Palette.CLEAR
	return Palette.PENCIL_PLAN


## The plan of `opt` in family `fam` for event `ev` and `ctx` (empty when the option is missing or has no time). The
## event's row (WorldFxEventData) sets its tier, owner, pen, ring and shake and leaves its `off` pieces out.
static func build(fam: WorldFxFamilyData, opt: WorldFxOptionData, ev: StringName, ctx: Dictionary) -> Dictionary:
	if fam == null or opt == null:
		return {}
	var row: WorldFxEventData = fam.row(ev)
	var off: Array[StringName] = row.off if row != null else ([] as Array[StringName])
	var tier: FxTierData = tier_of(fam, opt, ev)
	var hold: float = hitstop_of(fam, opt, ev)
	var budget: float = float(ctx.get("budget", budget_of(fam, opt, ev)))
	var cap: float = budget
	if tier != null:
		cap = minf(cap, tier.length_cap_ms() / MS)
	var natural: float = opt.length_ms / MS
	if cap <= 0.0 or natural <= 0.0:
		return {}
	# the speed setting scales it all (2x plays in half the time); the budget then holds it
	var k: float = minf(1.0 / maxf(Motion.speed, 0.001), cap / natural)
	var seed: int = FxKit.seed_of(ctx)
	var sc: float = float(ctx.get("scale", fam.scale_of(ev)))
	var lot: float = float(ctx.get("lot_bu", 1.0))
	var at: Vector3 = ctx.get("at", Vector3.ZERO)
	var p: Dictionary = {
		"family": fam.id, "option": opt.variant, "event": ev, "seed": seed, "tier": tier.id if tier != null else opt.tier,
		"scale": sc, "end": natural * k, "contact": opt.windup_ms / MS * k, "fit": k, "hitstop": minf(hold, natural * k),
		"at": at, "from": ctx.get("from", at), "owner": owner_of(row, ctx), "hot": opt.hot_color,
		"pen_ink": ctx.get("pen", pen_ink_of(row)), "drawn_fps": tier.drawn_fps if tier != null else 0.0,
		"smoke_color": opt.smoke_color,
	}
	var c: float = p["contact"]
	var debris_cap: int = tier.debris_max if tier != null else 0
	var n_sparks: int = 0 if &"sparks" in off else mini(roundi(opt.spark_count * sc), debris_cap)
	var n_debris: int = 0 if &"debris" in off else mini(roundi(opt.debris_count * sc), maxi(0, debris_cap - n_sparks))
	if opt.flash_energy > 0.0 and opt.flash_ms > 0.0:
		p["flash"] = {"t0": c, "len": opt.flash_ms / MS * k, "energy": opt.flash_energy * sc, "range": opt.flash_range * lot * sc,
			"lift": opt.flash_lift * lot}
	if opt.roof_energy > 0.0 and opt.roof_ms > 0.0:
		p["roof"] = {"t0": c, "len": opt.roof_ms / MS * k, "energy": opt.roof_energy * sc, "range": opt.roof_range * lot * sc,
			"lift": opt.roof_lift * lot, "owner": opt.roof_owner}
	if opt.glow_size > 0.0 and opt.glow_ms > 0.0:
		p["glow"] = {"t0": c, "len": opt.glow_ms / MS * k, "size": opt.glow_size * lot * sc}
	p["sparks"] = sparks(opt, seed, n_sparks, c, k, lot, sc)
	p["smoke"] = [] if &"smoke" in off else smoke(opt, seed, roundi(opt.smoke_count * sc), c, k, lot, sc)
	p["debris"] = debris(opt, seed, n_debris, c, k, lot, sc)
	if opt.ring_radius > 0.0 and opt.ring_ms > 0.0:
		var r_a: float = row.ring_alpha if row != null and row.ring_alpha >= 0.0 else opt.ring_alpha
		p["ring"] = {"t0": c, "len": opt.ring_ms / MS * k, "r": opt.ring_radius * lot * sc, "w": opt.ring_width * lot,
			"alpha": r_a}
	if opt.decal_size > 0.0 and opt.decal_alpha > 0.0:
		p["decal"] = {"t0": c, "size": opt.decal_size * lot * sc, "alpha": opt.decal_alpha, "turn": FxKit.h(seed, LANE_MISC, 1) * TAU}
	if opt.drop_height > 0.0 and opt.drop_size > 0.0:
		p["drop"] = {"t0": 0.0, "len": c, "h": opt.drop_height * lot, "size": opt.drop_size * lot}
	if opt.tracer_width > 0.0 and opt.tracer_ms > 0.0:
		p["tracer"] = {"t0": c, "len": opt.tracer_ms / MS * k, "w": opt.tracer_width * lot, "glint": opt.glint_size * lot,
			"sight": opt.sight_width * lot}
	var pen_kind: StringName = row.pen_kind if row != null and row.pen_kind != &"" else opt.pen_kind
	var pen_on: bool = row == null or row.pen != WorldFxEventData.PEN_NONE
	if pen_on and pen_kind != &"none" and opt.pen_ms > 0.0:
		p["pen"] = {"kind": pen_kind, "t0": opt.pen_start * natural * k, "len": opt.pen_ms / MS * k,
			"size": opt.pen_size_px * sc, "px": opt.pen_px, "strokes": pen_strokes(pen_kind, seed)}
	var shake: float = row.shake_px if row != null and row.shake_px >= 0.0 else opt.shake_px * sc
	if tier != null and shake > 0.0 and tier.shake_cap_px() > 0.0:
		p["shake"] = {"t0": c, "px": minf(shake, tier.shake_cap_px()), "decay": opt.shake_decay,
			"settle": tier.shake_settle_ms / MS}
	for key in off:
		if key != &"sparks" and key != &"smoke" and key != &"debris":
			p.erase(String(key))
	_hold_to_end(p)
	return p


## Every piece of `p` ends by the plan's end (a tick's effect never runs into the next tick).
static func _hold_to_end(p: Dictionary) -> void:
	var e: float = float(p["end"])
	for key in ["flash", "roof", "glow", "ring", "drop", "tracer", "pen"]:
		if p.has(key):
			p[key]["t0"] = minf(float(p[key]["t0"]), e)
			p[key]["len"] = minf(float(p[key]["len"]), e - float(p[key]["t0"]))
	for key in ["sparks", "smoke", "debris"]:
		for q in p.get(key, []):
			q["t0"] = minf(float(q["t0"]), e)
			q["life"] = minf(float(q["life"]), e - float(q["t0"]))


## Sparks thrown from the contact in the cone round straight up: each {t0, life, v (BU/s), size, fall, streak}.
static func sparks(opt: WorldFxOptionData, seed: int, n: int, c: float, k: float, lot: float, sc: float) -> Array:
	var out: Array = []
	for i in n:
		var th: float = deg_to_rad(opt.spark_cone_deg) * 0.5 * sqrt(FxKit.h(seed, LANE_SPARK, i))
		var ph: float = FxKit.h(seed, LANE_SPARK + 1, i) * TAU
		var sp: float = opt.spark_speed * lot * sc * lerpf(0.45, 1.0, FxKit.h(seed, LANE_SPARK + 2, i))
		var dir := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
		out.append({"t0": c + FxKit.h(seed, LANE_SPARK + 3, i) * SPARK_STAGGER * k, "life": opt.spark_life_ms / MS * k * lerpf(0.6, 1.0, FxKit.h(seed, LANE_SPARK + 4, i)),
			"v": dir * sp, "size": opt.spark_size * lot, "fall": opt.spark_fall * lot, "streak": opt.spark_streak})
	return out


## Smoke / dust puffs round the contact: each {t0, life, off (BU), size, grow, rise, alpha}.
static func smoke(opt: WorldFxOptionData, seed: int, n: int, c: float, k: float, lot: float, sc: float) -> Array:
	var out: Array = []
	for i in n:
		var a: float = FxKit.h(seed, LANE_SMOKE, i) * TAU
		var r: float = opt.smoke_spread * lot * sc * sqrt(FxKit.h(seed, LANE_SMOKE + 1, i))
		out.append({"t0": c + FxKit.h(seed, LANE_SMOKE + 2, i) * SMOKE_STAGGER * k, "life": opt.smoke_life_ms / MS * k * lerpf(0.7, 1.0, FxKit.h(seed, LANE_SMOKE + 3, i)),
			"off": Vector3(cos(a) * r, 0.0, sin(a) * r), "size": opt.smoke_size * lot * sc * lerpf(0.7, 1.2, FxKit.h(seed, LANE_SMOKE + 4, i)),
			"grow": opt.smoke_grow, "rise": opt.smoke_rise * lot * sc, "alpha": opt.smoke_alpha, "turn": FxKit.h(seed, LANE_SMOKE + 5, i) * TAU})
	return out


## Debris chunks thrown low and wide: each {t0, life, v (BU/s), size, spin (rad/s per axis)}; they fall and bounce once.
static func debris(opt: WorldFxOptionData, seed: int, n: int, c: float, k: float, lot: float, sc: float) -> Array:
	var out: Array = []
	for i in n:
		var ph: float = FxKit.h(seed, LANE_DEBRIS, i) * TAU
		var up: float = lerpf(0.35, 0.9, FxKit.h(seed, LANE_DEBRIS + 1, i))
		var sp: float = opt.debris_speed * lot * sc * lerpf(0.5, 1.0, FxKit.h(seed, LANE_DEBRIS + 2, i))
		var dir := Vector3(cos(ph), up, sin(ph)).normalized()
		out.append({"t0": c, "life": (opt.length_ms - opt.windup_ms) / MS * k, "v": dir * sp,
			"size": opt.debris_size * lot * lerpf(0.6, 1.3, FxKit.h(seed, LANE_DEBRIS + 3, i)),
			"spin": Vector3(FxKit.h(seed, LANE_DEBRIS + 4, i) - 0.5, FxKit.h(seed, LANE_DEBRIS + 5, i) - 0.5, FxKit.h(seed, LANE_DEBRIS + 6, i) - 0.5) * DEBRIS_SPIN,
			"fall": opt.spark_fall * lot})
	return out


## The grease-pen mark `kind` as strokes in unit space (round the projected point, y down; a ring has radius 1), each
## point nudged by a seeded wobble so the line is imperfect (and stays still once drawn: no boil).
static func pen_strokes(kind: StringName, seed: int) -> Array:
	var raw: Array = []
	match kind:
		&"cross":
			raw = [[Vector2(-1, -1), Vector2(1, 1)], [Vector2(1, -1), Vector2(-1, 1)]]
		&"tick":
			raw = [[Vector2(-0.9, 0.0), Vector2(-0.3, 0.7), Vector2(1.0, -0.9)]]
		&"ring":
			var ring: Array = []
			var a0: float = FxKit.h(seed, LANE_PEN + 9, 0) * TAU
			for i in RING_POINTS + 1:
				var a: float = a0 + TAU * (1.0 + RING_OVERSHOOT) * float(i) / float(RING_POINTS)
				ring.append(Vector2(cos(a), sin(a) * 0.62))
			raw = [ring]
	var out: Array = []
	var n: int = 0
	for s in raw:
		var pts := PackedVector2Array()
		for q in s:
			pts.append((q as Vector2) + Vector2(FxKit.h(seed, LANE_PEN, n) - 0.5, FxKit.h(seed, LANE_PEN + 1, n) - 0.5) * 2.0 * PEN_WOBBLE)
			n += 1
		out.append(pts)
	return out


## The pieces a plan throws (sparks + debris): what the tier's debris cap holds.
static func pieces(p: Dictionary) -> int:
	return (p.get("sparks", []) as Array).size() + (p.get("debris", []) as Array).size()


## The latest moment anything of plan `p` still shows (s): never past its end.
static func last_t(p: Dictionary) -> float:
	var m: float = 0.0
	for key in ["flash", "roof", "glow", "ring", "drop", "tracer", "pen"]:
		if p.has(key):
			m = maxf(m, float(p[key]["t0"]) + float(p[key]["len"]))
	for key in ["sparks", "smoke", "debris"]:
		for q in p.get(key, []):
			m = maxf(m, float(q["t0"]) + float(q["life"]))
	return m


## Plays plan `p` in `world` (the city's 3D root, a CityView3D) seen by `camera`, the pen on `pen_host` (host px via
## `host_map`; `bu_per_px` turns the shake's px into the camera's offset). Null when motion does not play (reduce
## effects, headless, the budget entry switched off) or the plan is empty: the caller shows the end state.
static func play(fam: WorldFxFamilyData, p: Dictionary, world: Node, camera: Camera3D, pen_host: Control,
		host_map: Callable = Callable(), bu_per_px: float = 1.0) -> WorldFxBurst:
	if fam == null or p.is_empty() or world == null or not Motion.live(fam.budget_motion):
		return null
	var b := WorldFxBurst.new()
	b.name = "WorldFx_%s_%s" % [String(fam.id), String(p.get("event", &""))]
	world.add_child(b)
	b.start(p, camera, pen_host, host_map, bu_per_px)
	return b


## Loads a family's config at `path` (read only; a lab tunes a duplicate).
static func load_family(path: String) -> WorldFxFamilyData:
	return load(path) as WorldFxFamilyData
