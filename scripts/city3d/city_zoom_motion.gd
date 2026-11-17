class_name CityZoomMotion
extends RefCounted
## Art lane B (transitions v6, B-107): the netrun street camera's moves as pure maths, view only (BStreetMotion plays them on
## the real netrun screen). Four static framings (`Mode`) and the moves between them (`kind`):
## - WIDE: the street's plate view (BStreetStage.run_pose), every room as the street shows it, the street chrome up.
## - NODE: a close framing of the current node's room (`node_cam`), the chrome up (node zoom in / out on the netrun screen).
## - COMBAT: v6 T2 K5, the combat pose on the chosen room (`combat_cam`: zoomed, tilted down, the picture rolled); only the chosen
##   room open, every other wall back; the chrome gone (the room's screen sits over it).
## - LOST: the street wide after a lost room: the lost room's wall shut with its ring in the loss colour (designer ruling
##   2026-11-16: no redissolve), the chrome gone (the street is being left).
## Kinds: K_NODE_IN (WIDE -> NODE), K_NODE_OUT (NODE -> WIDE), K_T2 (WIDE or NODE -> COMBAT: v6 T2, the camera alone moves, the
## other walls come down), K_T4 (COMBAT -> WIDE: v6 T4 won, the move reversed, the walls redissolve), K_T4_LOST (COMBAT -> LOST:
## the move reversed, the others redissolve, then the lost room's wall goes up). Every duration, ease and transition is CityConfig
## zr_mo_*. A move's state at t = 0 is its start framing's static state and at t = duration its end framing's (tested).
## Walls: room id -> {open (the cut's share, CityStreetRooms' `open`), drop (share of the wall come down from the top), rise (share
## risen from the bottom), lost (the ring in the loss colour)}; `natural` (id -> open) is the street's own state of each room.

enum Mode { WIDE, NODE, COMBAT, LOST }

const K_NODE_IN := &"node_in"
const K_NODE_OUT := &"node_out"
const K_T2 := &"t2"
const K_T4 := &"t4"
const K_T4_LOST := &"t4_lost"
const KINDS: Array[StringName] = [K_NODE_IN, K_NODE_OUT, K_T2, K_T4, K_T4_LOST]


## The framing kind `kind` ends on.
static func to_mode(kind: StringName) -> Mode:
	match kind:
		K_NODE_IN:
			return Mode.NODE
		K_T2:
			return Mode.COMBAT
		K_T4_LOST:
			return Mode.LOST
	return Mode.WIDE


## The framings kind `kind` may start from.
static func from_modes(kind: StringName) -> Array[Mode]:
	match kind:
		K_NODE_IN:
			return [Mode.WIDE]
		K_NODE_OUT:
			return [Mode.NODE]
		K_T2:
			return [Mode.WIDE, Mode.NODE]
	return [Mode.COMBAT]


## Seconds of kind `kind` at 1x (CityConfig zr_mo_*).
static func duration(cfg: CityConfig, kind: StringName) -> float:
	match kind:
		K_NODE_IN, K_NODE_OUT:
			return cfg.zr_mo_node_s
		K_T2:
			return cfg.zr_mo_t2_s
		K_T4:
			return cfg.zr_mo_t4_s
		K_T4_LOST:
			return cfg.zr_mo_t4_s + cfg.zr_mo_lost_wall_s + cfg.zr_mo_lost_hold_s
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


## The node framing (NODE) on the room at `centre`.
static func node_cam(cfg: CityConfig, wide: CityIsoCamera, centre: Vector3) -> CityIsoCamera:
	return framed_on(wide, centre, cfg.zr_mo_node_zoom, cfg.zr_mo_node_tilt_deg)


## The combat pose (COMBAT, v6 T2 K5) on the room at `centre`.
static func combat_cam(cfg: CityConfig, wide: CityIsoCamera, centre: Vector3) -> CityIsoCamera:
	return framed_on(wide, centre, cfg.zr_mo_combat_zoom, cfg.zr_mo_combat_tilt_deg)


## The static camera of framing `mode` (the room at `centre`).
static func static_cam(cfg: CityConfig, mode: Mode, wide: CityIsoCamera, centre: Vector3) -> CityIsoCamera:
	match mode:
		Mode.NODE:
			return node_cam(cfg, wide, centre)
		Mode.COMBAT:
			return combat_cam(cfg, wide, centre)
	return wide.copy()


## The camera share `w` of the way from `a` to `b`: target, lens and heights linear, the frame width log-linear (a zoom reads
## even), the heading by the short way round.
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


## The eased share of kind `kind`'s camera move at `t` seconds (1x).
static func cam_share(cfg: CityConfig, kind: StringName, t: float) -> float:
	match kind:
		K_NODE_IN, K_NODE_OUT:
			return eased(t / maxf(cfg.zr_mo_node_s, 0.001), cfg.zr_mo_node_trans, cfg.zr_mo_node_ease)
		K_T2:
			var span: float = maxf(cfg.zr_mo_t2_s - cfg.zr_mo_t2_cam_from_s, 0.001)
			return eased((t - cfg.zr_mo_t2_cam_from_s) / span, cfg.zr_mo_cam_trans, cfg.zr_mo_cam_ease)
		K_T4, K_T4_LOST:
			return eased(t / maxf(cfg.zr_mo_t4_s, 0.001), cfg.zr_mo_cam_trans, cfg.zr_mo_cam_ease)
	return 1.0


# ---------------------------------------------------------------- roll and chrome

## The picture's roll (degrees) of framing `mode`.
static func static_roll(cfg: CityConfig, mode: Mode) -> float:
	return cfg.zr_mo_combat_roll_deg if mode == Mode.COMBAT else 0.0


## The roll at `t` of kind `kind` (with the camera move).
static func roll_at(cfg: CityConfig, kind: StringName, t: float, from_mode: Mode) -> float:
	return lerpf(static_roll(cfg, from_mode), static_roll(cfg, to_mode(kind)), cam_share(cfg, kind, t))


## The scale that keeps a frame of `size` covered when its picture is rolled `roll_deg` about its centre.
static func roll_cover(size: Vector2, roll_deg: float) -> float:
	if size.x <= 0.0 or size.y <= 0.0 or is_zero_approx(roll_deg):
		return 1.0
	var a: float = absf(deg_to_rad(roll_deg))
	return maxf(cos(a) + sin(a) * size.y / size.x, cos(a) + sin(a) * size.x / size.y)


## The street chrome's alpha (top bar, tags, legend) of framing `mode`.
static func static_chrome(mode: Mode) -> float:
	return 1.0 if mode == Mode.WIDE or mode == Mode.NODE else 0.0


## The chrome's alpha at `t` of kind `kind`: T2 takes it out (v6 0.15-0.35 s), T4 brings it back over its last
## zr_mo_chrome_in_s, a lost T4 leaves it out; the node zoom keeps it.
static func chrome_at(cfg: CityConfig, kind: StringName, t: float, from_mode: Mode) -> float:
	match kind:
		K_T2:
			var k: float = eased((t - cfg.zr_mo_chrome_out_from_s) / maxf(cfg.zr_mo_chrome_s, 0.001), cfg.zr_mo_chrome_trans,
				cfg.zr_mo_chrome_ease)
			return lerpf(static_chrome(from_mode), 0.0, k)
		K_T4:
			var t0: float = cfg.zr_mo_t4_s - cfg.zr_mo_chrome_in_s
			return eased((t - t0) / maxf(cfg.zr_mo_chrome_in_s, 0.001), cfg.zr_mo_chrome_trans, cfg.zr_mo_chrome_ease)
		K_T4_LOST:
			return 0.0
	return static_chrome(from_mode)


# ---------------------------------------------------------------- walls

## A room's wall state: `open` the cut's share, `drop` / `rise` the share of the wall back from the top / the bottom, `lost`.
static func wall(open: float, drop: float = 0.0, rise: float = 0.0, lost: bool = false) -> Dictionary:
	return {"open": open, "drop": drop, "rise": rise, "lost": lost}


## The walls of framing `mode` for the street's own state `natural` (id -> open), `room` the chosen (or lost) room.
static func static_walls(mode: Mode, room: int, natural: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for id: int in _ids(natural):
		var n: float = float(natural[id])
		match mode:
			Mode.COMBAT:
				out[id] = wall(n if id == room else 0.0)
			Mode.LOST:
				out[id] = wall(0.0, 0.0, 0.0, true) if id == room else wall(n)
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


## How far a T2 wall of rank `rank` has come down at `t` (0..1): from zr_mo_t2_walls_from_s plus the stagger per rank, each
## zr_mo_wall_s long, the start squeezed so the wall is shut by zr_mo_t2_walls_to_s.
static func wall_close(cfg: CityConfig, rank: int, t: float) -> float:
	var last: float = maxf(cfg.zr_mo_t2_walls_to_s - cfg.zr_mo_wall_s, cfg.zr_mo_t2_walls_from_s)
	var t0: float = minf(cfg.zr_mo_t2_walls_from_s + float(maxi(rank - 1, 0)) * cfg.zr_mo_wall_stagger_s, last)
	return eased((t - t0) / maxf(cfg.zr_mo_wall_s, 0.001), cfg.zr_mo_wall_trans, cfg.zr_mo_wall_ease)


## The walls at `t` of kind `kind` (from framing `from_mode`), `room` the chosen room, `natural` the street's state, `rank` the
## rooms' ranks outward (ranks()).
static func walls_at(cfg: CityConfig, kind: StringName, t: float, from_mode: Mode, room: int, natural: Dictionary,
		rank: Dictionary) -> Dictionary:
	match kind:
		K_T2:
			var out: Dictionary = {}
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
			var out2: Dictionary = {}
			for id: int in _ids(natural):
				var n2: float = float(natural[id])
				if id != room:
					out2[id] = wall(n2 * o)
				elif kind == K_T4:
					out2[id] = wall(n2)
				else:
					var r: float = eased((t - cfg.zr_mo_t4_s) / maxf(cfg.zr_mo_lost_wall_s, 0.001), cfg.zr_mo_lost_trans, cfg.zr_mo_lost_ease)
					if r <= 0.0:
						out2[id] = wall(n2)
					elif r >= 1.0:
						out2[id] = wall(0.0, 0.0, 0.0, true)
					else:
						out2[id] = wall(maxf(n2, 1.0), 0.0, r, true)
			return out2
	return static_walls(from_mode, room, natural)


static func _ids(d: Dictionary) -> Array:
	var ids: Array = d.keys()
	IdSort.sort_ids(ids)
	return ids
