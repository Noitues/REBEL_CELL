class_name CityZoomMotion
extends RefCounted
## Art lane B (transitions v6, B-107): the netrun street's camera, walls, chrome and chosen-room look as pure maths, view only
## (BStreetMotion plays them on the real netrun screen). Static framings (`Mode`):
## - WIDE: the street's plate view (BStreetStage.run_pose), every room as the street shows it, the street chrome up.
## - NODE: a close framing of the current node's room (`node_cam`), the chrome up (node zoom in / out on the netrun screen).
## - COMBAT: v6 T2 K5, the combat pose on the chosen room (`combat_cam`: zoomed, tilted down, the picture rolled); only the chosen
##   room open, every other wall back, the room in the warm recessed look (lane A's section slot warm); no chrome.
## - COMBAT_WON / COMBAT_LOST: the combat pose after the fight (v6 T4 W3 / L3): the room turned our colour, or back to the warm
##   look after its flicker.
## - LOST: the node framing on a lost room (review fix a: the lost room held in view): its wall shut and shuttered in the loss
##   colour, its ring in the loss colour (designer ruling 2026-11-16: no redissolve); no chrome.
## - LANDED: the street wide as the jack-in's dive lands (v6 T1 K8): every wall shut, no chrome.
## - AWAY: the jack-out's dive back has risen zr_mo_exit_rise_k of the way to the city pose (CityZoomTo.city_pose), where the
##   CRT opens: every wall shut, no chrome.
## Kinds (`K_*`) move between them; `from_modes` says where each may start. A move's state at t = 0 is its start framing's static
## state and at its duration its end framing's (tested). Durations and curves: CityConfig zr_mo_*, the jack beats from ui_motion's
## entry_* entries (art/jack-6s). State: {cam, roll, chrome, walls, tint, energy_k, shutter}: walls room id -> {open, drop, rise,
## lost}; tint / energy_k the chosen room's colour multiplier and light share; shutter the share of its loss shutter risen.

enum Mode { WIDE, NODE, COMBAT, COMBAT_WON, COMBAT_LOST, LOST, LANDED, AWAY, CITY }

## The room look's neutral tint (the street's own colours, unchanged).
const NO_TINT := Color.WHITE
## A wall half way open (the jack's fronts turn to bits as they pass it).
const HALF := 0.5
const K_NODE_IN := &"node_in"
const K_NODE_OUT := &"node_out"
const K_T2 := &"t2"
const K_WON := &"won"
const K_LOSE := &"lose"
const K_T4 := &"t4"
const K_T4_LOST := &"t4_lost"
const K_ENTRY := &"entry"
const K_EXIT := &"exit"
## PTC1 NR9: the wheel's zoom out to the city and back (the street stays up and the run stays active; abbreviated from the jack-out's
## zoom and dive by `zr_mo_city_speed_k`).
const K_CITY_OUT := &"city_out"
const K_CITY_IN := &"city_in"
const KINDS: Array[StringName] = [K_NODE_IN, K_NODE_OUT, K_T2, K_WON, K_LOSE, K_T4, K_T4_LOST, K_ENTRY, K_EXIT, K_CITY_OUT, K_CITY_IN]


## The framing kind `kind` ends on.
static func to_mode(kind: StringName) -> Mode:
	match kind:
		K_NODE_IN:
			return Mode.NODE
		K_T2:
			return Mode.COMBAT
		K_WON:
			return Mode.COMBAT_WON
		K_LOSE:
			return Mode.COMBAT_LOST
		K_T4_LOST:
			return Mode.LOST
		K_EXIT:
			return Mode.AWAY
		K_CITY_OUT:
			return Mode.CITY
	return Mode.WIDE


## The framings kind `kind` may start from.
static func from_modes(kind: StringName) -> Array[int]:
	match kind:
		K_NODE_IN:
			return [Mode.WIDE]
		K_NODE_OUT:
			return [Mode.NODE]
		K_T2:
			return [Mode.WIDE, Mode.NODE]
		K_WON, K_LOSE:
			return [Mode.COMBAT]
		K_T4:
			return [Mode.COMBAT, Mode.COMBAT_WON]
		K_T4_LOST:
			return [Mode.COMBAT, Mode.COMBAT_LOST]
		K_ENTRY:
			return [Mode.LANDED]
		K_EXIT:
			return [Mode.WIDE, Mode.NODE, Mode.LOST]
		K_CITY_OUT:
			return [Mode.WIDE, Mode.NODE]
		K_CITY_IN:
			return [Mode.CITY]
	return []


## A jack beat's seconds at 1x (ui_motion's entry_* entries, art/jack-6s); 0 when the entry is switched off (Motion.live, G5ART).
static func beat(id: StringName) -> float:
	var e: UiMotionEntryData = Motion.entry(id)
	return e.duration if (e != null and Motion.live(id)) else 0.0


## The jack-in's beats after the dive (v6 T1: REVEAL, MARK + hold, ZOOM + settle): [reveal, mark, zoom] seconds.
static func entry_beats() -> PackedFloat32Array:
	return PackedFloat32Array([beat(&"entry_reveal"), beat(&"entry_mark") + beat(&"entry_mark_hold"),
		beat(&"entry_zoom") + beat(&"entry_zoom_settle")])


## The jack-out's street side (v6 T5, the entry backwards): [zoom out, mark back, reveal back, dive back] seconds. The mark
## back keeps `zr_mo_exit_mark_k` of the entry's mark and hold; the rest goes to the walls closing (the total stays v6's).
static func exit_beats(cfg: CityConfig = null) -> PackedFloat32Array:
	var c: CityConfig = cfg if cfg != null else CityView3D.CONFIG
	var e: PackedFloat32Array = entry_beats()
	var mark: float = e[1] * c.zr_mo_exit_mark_k
	# PZ1: the dive back rises to the map's camera (the whole city), as long as the jack-in's dive from it
	var dive_k: float = c.zr_pz_dive_k if c.zr_pz_on else 1.0
	return PackedFloat32Array([e[2], mark, e[0] + e[1] - mark, beat(&"entry_dive") * dive_k])


## Seconds of kind `kind` at 1x.
static func duration(cfg: CityConfig, kind: StringName) -> float:
	match kind:
		K_NODE_IN, K_NODE_OUT:
			return cfg.zr_mo_node_s
		K_T2:
			return cfg.zr_mo_t2_s
		K_WON:
			return cfg.zr_mo_recolour_from_s + cfg.zr_mo_recolour_s
		K_LOSE:
			return cfg.zr_mo_flicker_from_s + cfg.zr_mo_flicker_s
		K_T4:
			return cfg.zr_mo_t4_s
		K_T4_LOST:
			return cfg.zr_mo_t4_s + cfg.zr_mo_lost_wall_s + cfg.zr_mo_lost_hold_s
		K_ENTRY:
			return _sum(entry_beats())
		K_EXIT:
			return _sum(exit_beats(cfg))
		K_CITY_OUT, K_CITY_IN:
			var xb: PackedFloat32Array = exit_beats(cfg)
			return (xb[0] + xb[3]) / maxf(cfg.zr_mo_city_speed_k, 1.0)
	return 0.0


## `share` (clamped to 0..1) through the named tween curve `trans` / `ease_type`.
static func eased(share: float, trans: Tween.TransitionType, ease_type: Tween.EaseType) -> float:
	var k: float = clampf(share, 0.0, 1.0)
	if k <= 0.0 or k >= 1.0:
		return k
	return float(Tween.interpolate_value(0.0, 1.0, k, 1.0, trans, ease_type))


# ---------------------------------------------------------------- cameras

## A close framing of the room at world `centre` from the street's wide pose `wide`: the same lens and heading, aimed at the
## room, the frame `zoom` x narrower, pitched `tilt_deg` further down.
static func framed_on(wide: CityIsoCamera, centre: Vector3, zoom: float, tilt_deg: float) -> CityIsoCamera:
	var c: CityIsoCamera = wide.copy()
	c.target = centre
	c.ortho = wide.ortho / maxf(zoom, 0.001)
	c.pitch_deg = wide.pitch_deg + tilt_deg
	c.shift_y = 0.0
	return c


## The node framing (NODE, LOST) on the room at `centre`.
static func node_cam(cfg: CityConfig, wide: CityIsoCamera, centre: Vector3) -> CityIsoCamera:
	return framed_on(wide, centre, cfg.zr_mo_node_zoom, cfg.zr_mo_node_tilt_deg)


## The combat pose (COMBAT, v6 T2 K5) on the room at `centre`.
static func combat_cam(cfg: CityConfig, wide: CityIsoCamera, centre: Vector3) -> CityIsoCamera:
	return framed_on(wide, centre, cfg.zr_mo_combat_zoom, cfg.zr_mo_combat_tilt_deg)


## True for the combat pose's framings.
static func in_combat(mode: int) -> bool:
	return mode == Mode.COMBAT or mode == Mode.COMBAT_WON or mode == Mode.COMBAT_LOST


## The static camera of framing `mode` (the room at `centre`). `map_cam` (PZ1): the map's camera the jack's dive started
## from and the dive back lands on (CityZoomTo.start_pose); null: the lot's city pose.
static func static_cam(cfg: CityConfig, mode: int, wide: CityIsoCamera, centre: Vector3, map_cam: CityIsoCamera = null) -> CityIsoCamera:
	if in_combat(mode):
		return combat_cam(cfg, wide, centre)
	match mode:
		Mode.NODE, Mode.LOST:
			return node_cam(cfg, wide, centre)
		Mode.AWAY:
			return CityZoomTo.cam_at(cfg, CityZoomTo.start_pose(cfg, wide, map_cam), wide, 1.0 - cfg.zr_mo_exit_rise_k)
		Mode.CITY:
			return CityZoomTo.cam_at(cfg, CityZoomTo.start_pose(cfg, wide, map_cam), wide, 0.0)  # PTC1 NR9: the whole way up
	return wide.copy()


## The camera share `w` of the way from `a` to `b`: target, lens and heights linear, the frame width log-linear (a zoom reads
## even), the heading by the short way round; the pitch linear, so it runs monotonically between the two (review fix b).
static func cam_between(a: CityIsoCamera, b: CityIsoCamera, w: float) -> CityIsoCamera:
	var k: float = clampf(w, 0.0, 1.0)
	if k <= 0.0:
		return a.copy()
	if k >= 1.0:
		return b.copy()
	var c: CityIsoCamera = b.copy()
	c.target = a.target.lerp(b.target, k)
	c.ortho = exp(lerpf(log(maxf(a.ortho, 0.001)), log(maxf(b.ortho, 0.001)), k))
	c.pitch_deg = lerpf(a.pitch_deg, b.pitch_deg, k)
	c.yaw_deg = rad_to_deg(lerp_angle(deg_to_rad(a.yaw_deg), deg_to_rad(b.yaw_deg), k))
	c.fov_deg = lerpf(a.fov_deg, b.fov_deg, k)
	c.shift_y = lerpf(a.shift_y, b.shift_y, k)
	c.near_bu = lerpf(a.near_bu, b.near_bu, k)
	c.distance = lerpf(a.distance, b.distance, k)
	return c


## The eased share of kind `kind`'s camera move at `t` seconds (1x; the jack-out's zoom-out only, its dive back is `exit_cam`).
static func cam_share(cfg: CityConfig, kind: StringName, t: float) -> float:
	match kind:
		K_NODE_IN, K_NODE_OUT:
			return eased(t / maxf(cfg.zr_mo_node_s, 0.001), cfg.zr_mo_node_trans, cfg.zr_mo_node_ease)
		K_T2:
			var span: float = maxf(cfg.zr_mo_t2_s - cfg.zr_mo_t2_cam_from_s, 0.001)
			return eased((t - cfg.zr_mo_t2_cam_from_s) / span, cfg.zr_mo_cam_trans, cfg.zr_mo_cam_ease)
		K_T4, K_T4_LOST:
			return eased(t / maxf(cfg.zr_mo_t4_s, 0.001), cfg.zr_mo_cam_trans, cfg.zr_mo_cam_ease)
		K_EXIT:
			return eased(t / maxf(exit_beats(cfg)[0], 0.001), cfg.zr_mo_exit_trans, cfg.zr_mo_exit_ease)
		K_CITY_OUT, K_CITY_IN:
			return eased(t / maxf(duration(cfg, kind), 0.001), cfg.zr_mo_node_trans, cfg.zr_mo_node_ease)
		K_WON, K_LOSE, K_ENTRY:
			return 0.0
	return 1.0


## The camera at `t` of kind `kind` from `start` (the camera shown when it began) on the room at `centre`.
static func cam_at(cfg: CityConfig, kind: StringName, t: float, start: CityIsoCamera, wide: CityIsoCamera, centre: Vector3,
		map_cam: CityIsoCamera = null) -> CityIsoCamera:
	var fin: CityIsoCamera = static_cam(cfg, to_mode(kind), wide, centre, map_cam)
	match kind:
		K_WON, K_LOSE, K_ENTRY:
			return start.copy()
		K_EXIT:
			var b: PackedFloat32Array = exit_beats(cfg)
			var dive_from: float = b[0] + b[1] + b[2]
			if t < dive_from:
				return cam_between(start, wide, cam_share(cfg, kind, t))
			# the dive back: the jack-in's CityZoomTo path played backwards from the street pose up to the city pose
			var u: float = clampf((t - dive_from) / maxf(b[3], 0.001), 0.0, 1.0)
			if u >= 1.0:
				return fin
			# PCN1 NR14: the jack-in's own share run backwards (CityZoomToRun plays it linearly; CityZoomTo shapes zoom and angle
			# together), so the zoom and the angle land together on the city camera
			return CityZoomTo.cam_at(cfg, CityZoomTo.start_pose(cfg, wide, map_cam), wide, 1.0 - u * cfg.zr_mo_exit_rise_k)
	return cam_between(start, fin, cam_share(cfg, kind, t))


# ---------------------------------------------------------------- roll and chrome

## The picture's roll (degrees) of framing `mode`.
static func static_roll(cfg: CityConfig, mode: int) -> float:
	return cfg.zr_mo_combat_roll_deg if in_combat(mode) else 0.0


## The roll at `t` of kind `kind` (with the camera move).
static func roll_at(cfg: CityConfig, kind: StringName, t: float, from_mode: int) -> float:
	return lerpf(static_roll(cfg, from_mode), static_roll(cfg, to_mode(kind)), cam_share(cfg, kind, t))


## The scale that keeps a frame of `size` covered when its picture is rolled `roll_deg` about its centre.
static func roll_cover(size: Vector2, roll_deg: float) -> float:
	if size.x <= 0.0 or size.y <= 0.0 or is_zero_approx(roll_deg):
		return 1.0
	var a: float = absf(deg_to_rad(roll_deg))
	return maxf(cos(a) + sin(a) * size.y / size.x, cos(a) + sin(a) * size.x / size.y)


## The street chrome's alpha (top bar, tags, legend) of framing `mode`.
static func static_chrome(mode: int) -> float:
	return 1.0 if mode == Mode.WIDE or mode == Mode.NODE else 0.0


## The chrome's alpha at `t` of kind `kind`: T2 takes it out (v6 0.15-0.35 s), T4 brings it back over its last zr_mo_chrome_in_s,
## the jack-in's MARK brings it in, the jack-out's mark-back takes it out; the node zoom keeps it.
static func chrome_at(cfg: CityConfig, kind: StringName, t: float, from_mode: int) -> float:
	match kind:
		K_T2:
			var k: float = eased((t - cfg.zr_mo_chrome_out_from_s) / maxf(cfg.zr_mo_chrome_s, 0.001), cfg.zr_mo_chrome_trans,
				cfg.zr_mo_chrome_ease)
			return lerpf(static_chrome(from_mode), 0.0, k)
		K_T4:
			var t0: float = cfg.zr_mo_t4_s - cfg.zr_mo_chrome_in_s
			return eased((t - t0) / maxf(cfg.zr_mo_chrome_in_s, 0.001), cfg.zr_mo_chrome_trans, cfg.zr_mo_chrome_ease)
		K_ENTRY:
			var e: PackedFloat32Array = entry_beats()
			return eased((t - e[0]) / maxf(beat(&"entry_mark"), 0.001), cfg.zr_mo_chrome_trans, cfg.zr_mo_chrome_ease)
		K_EXIT:
			var x: PackedFloat32Array = exit_beats(cfg)
			var k2: float = eased((t - x[0]) / maxf(x[1], 0.001), cfg.zr_mo_chrome_trans, cfg.zr_mo_chrome_ease)
			return lerpf(static_chrome(from_mode), 0.0, k2)
		K_CITY_OUT, K_CITY_IN:
			return lerpf(static_chrome(from_mode), static_chrome(to_mode(kind)), cam_share(cfg, kind, t))
		K_T4_LOST, K_WON, K_LOSE:
			return 0.0
	return static_chrome(from_mode)


# ---------------------------------------------------------------- walls

## A room's wall state: `open` the cut's share, `drop` / `rise` the share of the wall back from the top / the bottom, `lost`.
static func wall(open: float, drop: float = 0.0, rise: float = 0.0, lost: bool = false) -> Dictionary:
	return {"open": open, "drop": drop, "rise": rise, "lost": lost}


## The walls of framing `mode` for the street's own state `natural` (id -> open), `room` the chosen (or lost) room, `lost` true
## when `room` was lost (its wall stays shut through the jack-out).
static func static_walls(mode: int, room: int, natural: Dictionary, lost: bool = false) -> Dictionary:
	var out: Dictionary = {}
	for id: int in _ids(natural):
		var n: float = float(natural[id])
		if in_combat(mode):
			out[id] = wall(n if id == room else 0.0)
			continue
		match mode:
			Mode.LOST:
				out[id] = wall(0.0, 0.0, 0.0, true) if id == room else wall(n)
			Mode.LANDED, Mode.AWAY:
				out[id] = wall(0.0, 0.0, 0.0, lost and id == room)
			_:
				out[id] = wall(n)
	return out


## The ranks of the rooms at `centres` (id -> world Vector3) outward from `room` (world x/z distance, ties by id; `room` 0).
static func ranks(centres: Dictionary, room: int) -> Dictionary:
	var c0: Vector3 = centres.get(room, Vector3.ZERO)
	var ids: Array = _ids(centres)
	ids.sort_custom(func(a: int, b: int) -> bool:
		var da: float = Vector2(centres[a].x - c0.x, centres[a].z - c0.z).length()
		var db: float = Vector2(centres[b].x - c0.x, centres[b].z - c0.z).length()
		if not is_equal_approx(da, db):
			return da < db
		return a < b)
	var out: Dictionary = {}
	var r: int = 0
	for id: int in ids:
		if id == room:
			out[id] = 0
			continue
		r += 1
		out[id] = r
	return out


## The rooms at `centres` left to right on screen under `cam` (ties by id): id -> share 0..1 of the way across the row.
static func order_lr(cam: CityIsoCamera, centres: Dictionary) -> Dictionary:
	var ids: Array = _ids(centres)
	var xs: Dictionary = {}
	for id: int in ids:
		var p: Vector2 = cam.project(centres[id]) if cam != null else Vector2.ZERO
		xs[id] = p.x if p.is_finite() else 0.0
	ids.sort_custom(func(a: int, b: int) -> bool:
		if not is_equal_approx(float(xs[a]), float(xs[b])):
			return float(xs[a]) < float(xs[b])
		return a < b)
	var out: Dictionary = {}
	for i in ids.size():
		out[int(ids[i])] = float(i) / maxf(float(ids.size() - 1), 1.0)
	return out


## How far a T2 wall of rank `rank` has come down at `t` (0..1): from zr_mo_t2_walls_from_s plus the stagger per rank, each
## zr_mo_wall_s long, the start squeezed so the wall is shut by zr_mo_t2_walls_to_s.
static func wall_close(cfg: CityConfig, rank: int, t: float) -> float:
	var last: float = maxf(cfg.zr_mo_t2_walls_to_s - cfg.zr_mo_wall_s, cfg.zr_mo_t2_walls_from_s)
	var t0: float = minf(cfg.zr_mo_t2_walls_from_s + float(maxi(rank - 1, 0)) * cfg.zr_mo_wall_stagger_s, last)
	return eased((t - t0) / maxf(cfg.zr_mo_wall_s, 0.001), cfg.zr_mo_wall_trans, cfg.zr_mo_wall_ease)


## The share of a reveal (the jack-in's REVEAL, v6: linear left to right) of a room at `x` (0..1 across the row) at `t` into a
## span of `span` seconds, each room breaking over entry_reveal_dissolve.
static func reveal_share(x: float, t: float, span: float) -> float:
	var per: float = minf(beat(&"entry_reveal_dissolve"), span)
	var t0: float = x * maxf(span - per, 0.0)
	return clampf((t - t0) / maxf(per, 0.001), 0.0, 1.0)


## The walls at `t` of kind `kind` (from framing `from_mode`); `ctx` {room, natural, rank (ranks()), order (order_lr()), lost}.
static func walls_at(cfg: CityConfig, kind: StringName, t: float, from_mode: int, ctx: Dictionary) -> Dictionary:
	var room: int = int(ctx.get("room", -1))
	var natural: Dictionary = ctx.get("natural", {})
	var rank: Dictionary = ctx.get("rank", {})
	var order: Dictionary = ctx.get("order", {})
	var lost: bool = bool(ctx.get("lost", false))
	var out: Dictionary = {}
	match kind:
		K_T2:
			for id: int in _ids(natural):
				var n: float = float(natural[id])
				if id == room or n <= 0.0:
					out[id] = wall(n)
					continue
				var c: float = wall_close(cfg, int(rank.get(id, 1)), t)
				out[id] = wall(0.0) if c >= 1.0 else wall(n, c)
			return out
		K_T4, K_T4_LOST:
			var o: float = eased(t / maxf(cfg.zr_mo_t4_s, 0.001), cfg.zr_mo_redissolve_trans, cfg.zr_mo_redissolve_ease)
			for id: int in _ids(natural):
				var n2: float = float(natural[id])
				if id != room:
					out[id] = wall(n2 * o)
				elif kind == K_T4:
					out[id] = wall(n2)
				else:
					var r: float = lost_rise(cfg, t)
					if r <= 0.0:
						out[id] = wall(n2)
					elif r >= 1.0:
						out[id] = wall(0.0, 0.0, 0.0, true)
					else:
						out[id] = wall(maxf(n2, 1.0), 0.0, r, true)
			return out
		K_ENTRY:
			var span: float = entry_beats()[0]
			for id: int in _ids(natural):
				out[id] = wall(float(natural[id]) * reveal_share(float(order.get(id, 0.0)), t, span))
			return out
		K_EXIT:
			var x: PackedFloat32Array = exit_beats(cfg)
			var t0: float = t - x[0] - x[1]
			for id: int in _ids(natural):
				if lost and id == room:
					out[id] = wall(0.0, 0.0, 0.0, true)
					continue
				var n3: float = 0.0 if from_mode == Mode.LOST and id == room else float(natural[id])
				# the reveal backwards: right to left, each room closing as the jack-in broke it open
				out[id] = wall(n3 * (1.0 - reveal_share(1.0 - float(order.get(id, 0.0)), t0, x[2])))
			return out
	return static_walls(from_mode, room, natural, lost)


## The lost room's wall risen at `t` of a lost T4 (0..1).
static func lost_rise(cfg: CityConfig, t: float) -> float:
	return eased((t - cfg.zr_mo_t4_s) / maxf(cfg.zr_mo_lost_wall_s, 0.001), cfg.zr_mo_lost_trans, cfg.zr_mo_lost_ease)


# ---------------------------------------------------------------- the chosen room's look

## The warm recessed look of the room in the combat pose (review fix c: lane A's section slot warm, zr_net_section_slot_warm_k).
static func warm_tint(cfg: CityConfig) -> Color:
	return NO_TINT.lerp(cfg.zr_net_section_slot_warm, cfg.zr_mo_room_warm_k)


## Our colour on a won room (v6 T4 W3).
static func won_tint(cfg: CityConfig) -> Color:
	return NO_TINT.lerp(Palette.CELL_ACID, cfg.zr_mo_won_tint_k)


## The chosen room's look of framing `mode`: {tint, energy_k, shutter}.
static func static_look(cfg: CityConfig, mode: int, lost: bool = false) -> Dictionary:
	match mode:
		Mode.COMBAT, Mode.COMBAT_LOST:
			return _look(warm_tint(cfg), cfg.zr_mo_room_energy_k, 0.0)
		Mode.COMBAT_WON:
			return _look(won_tint(cfg), cfg.zr_mo_room_energy_k, 0.0)
		Mode.LOST:
			return _look(NO_TINT, 1.0, 1.0)
		Mode.AWAY, Mode.LANDED:
			return _look(NO_TINT, 1.0, 1.0 if lost else 0.0)
	return _look(NO_TINT, 1.0, 0.0)


## The chosen room's look at `t` of kind `kind` (from framing `from_mode`).
static func look_at(cfg: CityConfig, kind: StringName, t: float, from_mode: int, lost: bool = false) -> Dictionary:
	var a: Dictionary = static_look(cfg, from_mode, lost)
	var b: Dictionary = static_look(cfg, to_mode(kind), lost or kind == K_T4_LOST)
	match kind:
		K_T2, K_T4, K_T4_LOST:
			var k: float = cam_share(cfg, kind, t)
			var out: Dictionary = _mix(a, b, k)
			out["shutter"] = lost_rise(cfg, t) if kind == K_T4_LOST else float(b["shutter"]) * k
			return out
		K_WON:
			return _mix(a, b, eased((t - cfg.zr_mo_recolour_from_s) / maxf(cfg.zr_mo_recolour_s, 0.001), cfg.zr_mo_recolour_trans,
				cfg.zr_mo_recolour_ease))
		K_LOSE:
			# v6 L2-L3: on / off in our colour, ending on the room's own look; zr_mo_flicker_beats beats (photosensitivity cap)
			var u: float = (t - cfg.zr_mo_flicker_from_s) / maxf(cfg.zr_mo_flicker_s, 0.001)
			if u <= 0.0 or u >= 1.0:
				return a if u <= 0.0 else b
			var beat_i: int = int(floor(u * float(maxi(cfg.zr_mo_flicker_beats, 1))))
			return static_look(cfg, Mode.COMBAT_WON) if beat_i % 2 == 0 else a
	return a if t <= 0.0 else b


static func _look(tint: Color, energy_k: float, shutter: float) -> Dictionary:
	return {"tint": tint, "energy_k": energy_k, "shutter": shutter}


static func _mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	return _look((a["tint"] as Color).lerp(b["tint"], k), lerpf(float(a["energy_k"]), float(b["energy_k"]), k),
		lerpf(float(a["shutter"]), float(b["shutter"]), k))


# ---------------------------------------------------------------- the whole state

## The whole static state of framing `mode`: {cam, roll, chrome, walls, tint, energy_k, shutter}. `ctx`: {wide, centre, room,
## natural, lost}.
static func static_state(cfg: CityConfig, mode: int, ctx: Dictionary) -> Dictionary:
	var lost: bool = bool(ctx.get("lost", false))
	var s: Dictionary = static_look(cfg, mode, lost)
	s["cam"] = static_cam(cfg, mode, ctx["wide"], ctx.get("centre", (ctx["wide"] as CityIsoCamera).target), ctx.get("map_cam", null))
	s["roll"] = static_roll(cfg, mode)
	s["chrome"] = static_chrome(mode)
	s["walls"] = static_walls(mode, int(ctx.get("room", -1)), ctx.get("natural", {}), lost)
	return s


## The whole state at `t` of kind `kind` from framing `from_mode`; `ctx` as static_state plus start (the camera shown when it
## began), rank and order.
static func state_at(cfg: CityConfig, kind: StringName, t: float, from_mode: int, ctx: Dictionary) -> Dictionary:
	var lost: bool = bool(ctx.get("lost", false))
	var wide: CityIsoCamera = ctx["wide"]
	var centre: Vector3 = ctx.get("centre", wide.target)
	var map_cam: CityIsoCamera = ctx.get("map_cam", null)
	var start: CityIsoCamera = ctx.get("start", static_cam(cfg, from_mode, wide, centre, map_cam))
	var s: Dictionary = look_at(cfg, kind, t, from_mode, lost)
	s["cam"] = cam_at(cfg, kind, t, start, wide, centre, map_cam)
	s["roll"] = roll_at(cfg, kind, t, from_mode)
	s["chrome"] = chrome_at(cfg, kind, t, from_mode)
	s["walls"] = walls_at(cfg, kind, t, from_mode, ctx)
	return s


static func _sum(a: PackedFloat32Array) -> float:
	var s: float = 0.0
	for v in a:
		s += v
	return s


static func _ids(d: Dictionary) -> Array:
	var ids: Array = d.keys()
	IdSort.sort_ids(ids)
	return ids


## The jack's light on a room (v6 T1 K9 / T5 K3): dark at `zr_mo_jack_dark_k` of its own while its wall is shut, its own light
## as the wall reaches its own state (`natural`: how open the street keeps it); a room the street keeps shut stays as it is.
static func jack_light(cfg: CityConfig, open: float, natural: float) -> float:
	if natural <= 0.0:
		return 1.0
	return lerpf(cfg.zr_mo_jack_dark_k, 1.0, clampf(open / natural, 0.0, 1.0))
