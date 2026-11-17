class_name BStreetMotion
extends Node
## Art lane B (transitions v6, B-107): plays the netrun street camera's moves (CityZoomMotion) on the real netrun screen, view
## only: the node zoom (the street wide <-> a close framing of the current node, and back), T2 (the camera alone moves into the
## chosen room's combat pose while the other walls come down) and T4 (the move reversed back to the street; won: the walls
## redissolve; lost: the others redissolve and the lost room's wall goes up). It lives under the street's CityView3D, points the
## city's camera (`CityView3D.set_iso`), rolls the city's picture, moves the walls on the rooms' cut (CityZoomWallCut) and tells
## the street view the chrome's alpha (`chrome_changed`) and when a move has landed (`settled`): Signal Up, it never touches game
## state. One press (MotionSkip) lands the end state; with no animation (headless, reduce effects, reduce motion) a move lands
## at once. Every duration and curve is CityConfig zr_mo_*.

## A move ended (played, skipped or landed at once): its kind.
signal finished(kind: StringName)
## A move landed: the street view lays its rooms out on the new framing.
signal settled
## The street chrome's alpha (top bar, tags, legend, the room web) changed.
signal chrome_changed(alpha: float)

var cfg: CityConfig = null
var city: CityView3D = null
## The city's picture (rolled in the combat pose).
var picture: Control = null
var cut: CityZoomWallCut = null
## The framing shown (or being moved to's start) and the playing move (&"" = none).
var mode: CityZoomMotion.Mode = CityZoomMotion.Mode.WIDE
var kind: StringName = &""
var from_mode: CityZoomMotion.Mode = CityZoomMotion.Mode.WIDE
## The room the framing is on (the node, the chosen or the lost room; -1 = none).
var room: int = -1
## Seconds into the playing move at 1x.
var t: float = 0.0
## Captures: the clock stands still (`seek` drives it).
var hold: bool = false
## The street's own state of each room (id -> open; CityZoomWallCut.natural, or set by a test).
var natural: Dictionary = {}
## The last state laid: {cam, roll, chrome, walls} (tests, captures).
var last: Dictionary = {}
var _wide: CityIsoCamera = null
var _start: CityIsoCamera = null
var _shown: CityIsoCamera = null
var _centres: Dictionary = {}
var _rank: Dictionary = {}


func _init() -> void:
	MotionSkip.register(self)


## Binds the street's city, its picture and its rooms (null rooms: no walls to move).
func setup(p_cfg: CityConfig, p_city: CityView3D, p_picture: Control, p_rooms: CityStreetRooms) -> void:
	cfg = p_cfg
	city = p_city
	picture = p_picture
	cut = CityZoomWallCut.new(p_rooms, p_city) if p_rooms != null else null


## The camera to show for the street's wide pose `wide` (the street view's layout calls it; `recs` the room records with
## their boxes, id -> {box: {centre ...}}): the static framing, or the playing move's camera now.
func framed(wide: CityIsoCamera, recs: Dictionary) -> CityIsoCamera:
	_wide = wide.copy()
	_centres.clear()
	for id: Variant in recs.keys():
		var box: Dictionary = (recs[id] as Dictionary).get("box", {})
		if not box.is_empty():
			_centres[int(id)] = box["centre"]
	var c: CityIsoCamera = _cam_now() if playing() else CityZoomMotion.static_cam(cfg, mode, _wide, centre(room))
	_shown = c
	return c


## The world centre of room `id`'s box (the wide pose's target when it has none).
func centre(id: int) -> Vector3:
	if _centres.has(id):
		return _centres[id]
	return _wide.target if _wide != null else Vector3.ZERO


## True while a move plays.
func playing() -> bool:
	return kind != &""


## Plays move `p_kind` (CityZoomMotion.K_*) on room `id` (-1: the room of the framing shown). A move that cannot start from the
## framing shown is ignored; a playing move lands first. No animation: it lands at once (`finished` still comes).
func play(p_kind: StringName, id: int = -1) -> void:
	if playing():
		complete_motion()
	if not CityZoomMotion.from_modes(p_kind).has(mode):
		return
	from_mode = mode
	if id >= 0:
		room = id
	kind = p_kind
	t = 0.0
	_rank = CityZoomMotion.ranks(_centres, room)
	if _wide == null:
		_finish()
		return
	_start = _shown.copy() if _shown != null else CityZoomMotion.static_cam(cfg, from_mode, _wide, centre(room))
	if not animates():
		_finish()
		return
	_lay()


## True when moves animate now (effects on, a real display or Motion.force_live, camera moves allowed).
static func animates() -> bool:
	return Motion.animating() and Motion.camera_moves_allowed()


## The playing move's length (1x seconds).
func length() -> float:
	return CityZoomMotion.duration(cfg, kind) if playing() else 0.0


## Captures: the playing move at `sec` seconds (1x).
func seek(sec: float) -> void:
	if not playing():
		return
	t = clampf(sec, 0.0, length())
	_lay()


func _process(delta: float) -> void:
	if not playing() or hold:
		return
	t += delta * maxf(Motion.speed, Motion.SPEED_MIN)
	if t >= length():
		_finish()
	else:
		_lay()


func _input(event: InputEvent) -> void:
	if playing() and not hold:
		MotionSkip.handle(event, self)


## MotionSkip: the helper contract.
func motion_running() -> bool:
	return playing()


## MotionSkip: a press lands the move's end state.
func complete_motion() -> void:
	if playing():
		_finish()


## The street view showed its rooms again (CityStreetRooms.show_street): read the street's own state and lay the walls of the
## framing (or the move) on it.
func walls_shown() -> void:
	if cut == null:
		return
	cut.capture()
	natural = cut.natural()
	_lay_walls(_walls_now())


func _finish() -> void:
	var k: StringName = kind
	mode = CityZoomMotion.to_mode(k)
	kind = &""
	t = 0.0
	if _wide != null:
		_shown = CityZoomMotion.static_cam(cfg, mode, _wide, centre(room))
		_lay_state(_shown, CityZoomMotion.static_roll(cfg, mode), CityZoomMotion.static_chrome(mode), _walls_now())
	finished.emit(k)
	settled.emit()


func _cam_now() -> CityIsoCamera:
	var fin: CityIsoCamera = CityZoomMotion.static_cam(cfg, CityZoomMotion.to_mode(kind), _wide, centre(room))
	return CityZoomMotion.cam_between(_start if _start != null else fin, fin, CityZoomMotion.cam_share(cfg, kind, t))


func _walls_now() -> Dictionary:
	if playing():
		return CityZoomMotion.walls_at(cfg, kind, t, from_mode, room, natural, _rank)
	return CityZoomMotion.static_walls(mode, room, natural)


func _lay() -> void:
	_shown = _cam_now()
	_lay_state(_shown, CityZoomMotion.roll_at(cfg, kind, t, from_mode), CityZoomMotion.chrome_at(cfg, kind, t, from_mode), _walls_now())


func _lay_state(cam: CityIsoCamera, roll: float, chrome: float, walls: Dictionary) -> void:
	last = {"cam": cam, "roll": roll, "chrome": chrome, "walls": walls}
	if city != null and cam != null:
		city.set_iso(cam)
	if picture != null:
		picture.pivot_offset = picture.size * 0.5
		picture.rotation = deg_to_rad(roll)
		picture.scale = Vector2.ONE * CityZoomMotion.roll_cover(picture.size, roll)
	chrome_changed.emit(chrome)
	_lay_walls(walls)


func _lay_walls(walls: Dictionary) -> void:
	if cut != null:
		cut.apply(walls, Palette.PENCIL_THREAT)
