class_name LevelWay
extends CanvasLayer
## The way between a photo on the city map and its owner's page in CREW (G1): the photo grows into its place on the page, a level that waits is laid
## open there, and when it is given, or the page is closed, the photo goes home. The page is panels' (`PanelRosterPage`); this only moves a photo over
## it. It reads and writes no game state. It frees itself.

const PAGE := &"crew"
const PHOTO := "BigPhoto"

## &"grow" there, &"" the player's time, &"read" the level is given, &"home".
var phase: StringName = &"grow"
var look := LevelWayLookData.shipped()

var _view: AnswerView
var _panels: PanelLayer
var _who := ""
var _pick := false
var _card: CityHandPhoto
var _t := 0.0
## Where the photo stands on the page.
var _at := Rect2()


## Opens CREW at `person` of `view.model.crew`, who is operative `op` of the rules; `pick`: the level that waits is laid open. Null when the panels
## cannot open now.
static func open(view: AnswerView, person: int, op: int, pick: bool) -> LevelWay:
	var panels := WorldPanels.layer()
	panels.open(PAGE, {"op": op})
	if panels.current != PAGE:
		return null
	var way := LevelWay.new()
	way._view = view
	way._panels = panels
	way._who = view.model.crew[person]["sign"]
	way._pick = pick
	panels.add_child(way)
	return way


func _init() -> void:
	name = "LevelWay"
	layer = PanelLayer.LAYER + 1
	process_mode = PROCESS_MODE_ALWAYS  # the game stands still under a panel


func _ready() -> void:
	_panels._photo.hide()  # its picture of the map still has the photo that is on its way; the map itself stands still under it
	_panels.picked.connect(_picked)
	_panels.closed.connect(_gone)
	_carry()
	_fly(0.0)


func _exit_tree() -> void:
	_give_back()


## The map has its photo again.
func _give_back() -> void:
	if is_instance_valid(_view) and _view.signs != null:
		_view.away("")


func seconds() -> float:
	match phase:
		&"grow":
			return look.grow
		&"read":
			return look.read
		&"home":
			return look.home
	return 0.0


func _process(dt: float) -> void:
	if phase != &"home" and _panels.current == &"":
		_go_home()
		return
	if phase != &"home" and _panels.current != PAGE:  # turned over to another panel
		_free()
		return
	if phase == &"":
		return
	if phase == &"grow" and not _at.has_area():
		_at = _page().photo_rect()
		if not _at.has_area():
			return
		_photo_shown(false)
	_t += dt
	if _t >= seconds() or not Motion.animating():
		_finish()
	elif phase == &"grow":
		_fly(1.0 - pow(1.0 - _t / look.grow, 3.0))
	elif phase == &"home":
		_fly(1.0 - smoothstep(0.0, 1.0, _t / look.home))


## A press ends what moves, and counts for what is under it.
func _input(event: InputEvent) -> void:
	if phase in [&"grow", &"home"] and MotionSkip.pressed(event):
		_finish()


func _finish() -> void:
	match phase:
		&"grow":
			phase = &""
			_photo_shown(true)
			_drop()
			if _pick:
				_page().open_pick()
		&"read":
			phase = &""
			_panels.close()
		&"home":
			_free()


# --- The photo --------------------------------------------------------------------------------------

func _page() -> PanelRosterPage:
	return _panels.page() as PanelRosterPage


## The map gives its photo away.
func _carry() -> void:
	_drop()
	_card = _view.photo_copy(_who)
	add_child(_card)
	_view.away(_who)


func _drop() -> void:
	if _card != null:
		_card.queue_free()
		_card = null


func _photo_shown(on: bool) -> void:
	var photo := _page().find_child(PHOTO, true, false) as Control if _page() != null else null
	if photo != null:
		photo.visible = on


## `u`: 0 on the map, 1 on the page.
func _fly(u: float) -> void:
	var map := _view.photo_place(_who)
	var big := _at.size.y / _card.size.y if _at.has_area() else map.z
	_card.stand(Vector2(map.x, map.y).lerp(_at.get_center() if _at.has_area() else Vector2(map.x, map.y), u), lerpf(map.z, big, u), lerpf(map.w, 0.0, u))
	if u >= look.print_over.x and phase == &"grow":
		_photo_shown(true)
	_card.modulate.a = 1.0 - smoothstep(look.print_over.x, look.print_over.y, u) if phase == &"grow" else 1.0  # on the way home its page is gone


# --- The page's words -------------------------------------------------------------------------------

func _picked(of: StringName, _op: int, _move: String) -> void:
	if of == &"talent" and _panels.current == PAGE:
		phase = &"read"
		_t = 0.0


func _go_home() -> void:
	if not _at.has_area() or not is_instance_valid(_view):
		_free()
		return
	_carry()  # the map may be a new one: the rules have moved
	phase = &"home"
	_t = 0.0
	if Motion.animating():
		_fly(1.0)
	else:
		_free()


## The panel is gone; the photo may still be on its way.
func _gone() -> void:
	if phase != &"home":
		_go_home()


func _free() -> void:
	phase = &""
	set_process(false)
	hide()
	_give_back()
	queue_free()
