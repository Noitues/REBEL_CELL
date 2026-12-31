class_name RootWay
extends Control
## The way between our HQ on the city map and the HQ screen (G2): the house's coin grows into the wheel /root where it stands on the page, a doctrine
## that is put on it is slapped down, and when the page closes the wheel shrinks back into the house. The page is `BHqScreen`; this lies over it and
## only moves pictures. It reads and writes no game state. It frees itself.

## &"grow" there, &"" the player's time, &"slam", &"home".
var phase: StringName = &"grow"
var look := RootWayLookData.shipped()

## Over all that the city view raises among its own (a photo in the hand, the sign of what waits).
const OVER_CITY := 3

var _hq: BHqScreen
var _view: CityView
## Opened because a doctrine waits: when none does any more it goes home by itself.
var _to_choose := false
var _t := 0.0
## Where the wheel stands on the page.
var _at := Rect2()
var _disc: Control = null
## The wheel as it will be, from the blow on.
var _next: Control = null
var _coin := Control.new()
var _sticker := Control.new()
var _flash := Control.new()
var _wedge := PackedVector2Array()
var _mid := Vector2.ZERO
var _from := Vector2.ZERO
var _small := 1.0
var _hq_at := Vector2.ZERO


## Lays the way over `hq`, which was just opened (set up, in the tree) from the city `view`. Call it before anybody else listens to `hq.closed`.
static func over(hq: BHqScreen, view: CityView) -> RootWay:
	var way := RootWay.new()
	way._hq = hq
	way._view = view
	way._to_choose = not hq.gs.c.doc_offer.is_empty()
	hq.picked.connect(way._picked)
	hq.closed.connect(way._closed)
	hq.tree_exited.connect(way._gone)
	hq.add_sibling(way)
	hq.z_index = OVER_CITY
	way.z_index = OVER_CITY
	return way


func _init() -> void:
	name = "RootWay"
	mouse_filter = MOUSE_FILTER_IGNORE
	for c: Control in [_coin, _sticker, _flash] as Array[Control]:
		c.mouse_filter = MOUSE_FILTER_IGNORE
		c.hide()
		add_child(c)
	_coin.draw.connect(_draw_coin)
	_flash.draw.connect(func() -> void: _flash.draw_colored_polygon(_wedge, Palette.STICKER_DIE_CUT))


func _ready() -> void:
	_house_away(true)
	_hq.root_visible(false)
	_hq.modulate.a = 0.0
	_coin.show()
	_place(_coin_at(), 0.0)


func _exit_tree() -> void:
	_house_away(false)


## Something moves: a press ends it.
func motion_running() -> bool:
	return phase != &""


func complete_motion() -> void:
	match phase:
		&"grow":
			_landed()
		&"slam":
			_stuck()
		&"home":
			_free()


func seconds() -> float:
	match phase:
		&"grow":
			return look.grow
		&"slam":
			return look.slam + look.stop + look.swing + look.stand
		&"home":
			return look.home
	return 0.0


func _process(dt: float) -> void:
	if phase == &"":
		return
	if phase == &"grow" and _disc == null:
		if not _hq.root_rect().has_area():
			return  # the page is not laid out yet
		_disc = _picture(_hq.gs.c.doc)
	_t += dt
	if _t >= seconds() or not Motion.animating():
		complete_motion()
	else:
		_show()


## A press ends what moves and counts for what is under it; but the slap's never closes or chooses anything else.
func _input(event: InputEvent) -> void:
	if phase == &"" or not MotionSkip.pressed(event):
		return
	var slapped := phase == &"slam"
	complete_motion()
	if slapped:
		get_viewport().set_input_as_handled()


func _show() -> void:
	match phase:
		&"grow":
			var u := 1.0 - pow(1.0 - _t / look.grow, 3.0)
			_hq.modulate.a = clampf(_t / look.grow / look.page, 0.0, 1.0)
			_fly(u)
		&"slam":
			_slap()
		&"home":
			_fly(1.0 - smoothstep(0.0, 1.0, _t / look.home))


# --- The coin and the wheel -----------------------------------------------------------------------

func _coin_at() -> Vector2:
	return _view.marks.get_global_transform() * _view.marks.px(CityViewModel.HOME).round()


## The wheel with the stickers `doc` where the page has it.
func _picture(doc: Dictionary) -> Control:
	_at = _hq.root_rect()
	var out := _hq.root_picture(doc)
	add_child(out)
	move_child(out, 0)
	out.pivot_offset = out.size * 0.5
	_stand(out, _at.get_center(), _at.size.x * 0.5)
	return out


## `disc` with its middle at `mid`, `r` px from there to its edge.
func _stand(disc: Control, mid: Vector2, r: float) -> void:
	disc.scale = Vector2.ONE * r * 2.0 / disc.size.x
	disc.position = mid - disc.size * 0.5


## `u`: 0 at the house on the map, 1 on the page.
func _fly(u: float) -> void:
	var mid := _coin_at().lerp(_at.get_center(), u)
	_stand(_disc, mid, lerpf(_view.look.coin_home, _at.size.x * 0.5, u))
	_place(mid, u)


## The house over the wheel: all of it on the map, its hub on the page.
func _place(mid: Vector2, u: float) -> void:
	var r := lerpf(_view.look.coin_home, _at.size.x * 0.5, u) * lerpf(1.0, _hub(), smoothstep(0.0, look.house.x, u))
	_coin.position = mid
	_coin.scale = Vector2.ONE * r / _view.look.coin_home
	_coin.modulate.a = 1.0 - smoothstep(look.house.x, look.house.y, u)


## The bare middle of the wheel, as a share of it.
func _hub() -> float:
	var disc := _disc.get_child(0) as HqPlatter if _disc != null else null
	return disc.look.r_in if disc != null and disc.look != null else 1.0


## The house as it stands on the map.
func _draw_coin() -> void:
	var r := _view.look.coin_home
	_coin.draw_circle(Vector2.ZERO, r + CityViewSigns.INKED, Palette.STICKER_DIE_CUT, true, -1.0, true)
	_coin.draw_circle(Vector2.ZERO, r, Palette.CELL_PINK, true, -1.0, true)
	RaidBoardGlyphs.site(_coin, "HQ", Vector2.ZERO, r * 0.62, Palette.VINYL_INK)


func _house_away(on: bool) -> void:
	if is_instance_valid(_view):
		_view.marks.hq_away = on
		_view.marks.queue_redraw()


## The page is the player's.
func _landed() -> void:
	phase = &""
	_hq.modulate.a = 1.0
	_hq.root_visible(true)
	_coin.hide()
	_drop(_disc)
	_disc = null


# --- The slap -------------------------------------------------------------------------------------

func _picked(n: int, wedge: int, from: Vector2, radius: float) -> void:
	complete_motion()
	var c := _hq.gs.c
	var id := c.doc_offer[n]
	_disc = _picture(c.doc)
	_next = _picture(c.doc.merged({wedge: id}))
	_next.hide()
	_wedge = _hq.wedge_outline(wedge)
	_mid = _hq.wedge_middle(wedge)
	_from = from
	var box := Rect2(_mid, Vector2.ZERO)
	for p in _wedge:
		box = box.expand(p)
	_small = radius * 2.0 / maxf(box.size.x, box.size.y)
	_drop(_sticker)
	_sticker = Control.new()
	_sticker.mouse_filter = MOUSE_FILTER_IGNORE
	_sticker.draw.connect(_draw_sticker.bind(id, wedge, c.root_dmg.has(wedge)))
	add_child(_sticker)
	_hq_at = _hq.position
	_hq.root_visible(false)
	_begin(&"slam")


## The doctrine as it will lie on the wheel, its middle at (0, 0).
func _draw_sticker(id: String, wedge: int, cracked: bool) -> void:
	var disc := _next.get_child(0) as HqPlatter
	var r := _at.size.x * 0.5
	HqStickerKit.doctrine_wedge(_sticker, _at.get_center() - _mid, disc.look.r_in * r, disc.look.r_out * r, disc.wedge_deg(wedge), 360.0 / disc.wedge_count(), id,
			RootDoctrineLayer.tag_color(BCellDoctrine.doc_of(id).tags[0]), cracked)


func _slap() -> void:
	var down := clampf(_t / look.slam, 0.0, 1.0)
	var after := _t - look.slam - look.stop
	var hit := down >= 1.0
	_sticker.visible = not hit
	_sticker.position = _from.lerp(_mid, down * down)
	_sticker.scale = Vector2.ONE * lerpf(_small, 1.0, down) * lerpf(look.lift, 1.0, down * down)
	_disc.visible = not hit
	_next.visible = hit
	_flash.visible = hit and after < 0.0
	_hq.position.y = _hq_at.y + (look.knock if _flash.visible else 0.0)
	if not hit:
		return
	var rest := clampf(after / look.swing, 0.0, 1.0)
	var force := pow(1.0 - rest, 2.0) * cos(rest * look.swings * TAU)
	var out := (_mid - _at.get_center()).normalized()
	_stand(_next, _at.get_center() + out * look.give * force, _at.size.x * 0.5)
	_next.rotation = deg_to_rad(look.turn) * force * (1.0 if out.x >= 0.0 else -1.0)


## The sticker lies: the page shows its own wheel again, or it goes home.
func _stuck() -> void:
	phase = &""
	_hq.position = _hq_at
	_hq.root_visible(true)
	_flash.hide()
	_sticker.hide()
	_drop(_disc)
	_drop(_next)
	_disc = null
	_next = null
	if _to_choose and _hq.gs.c.doc_offer.is_empty():
		_hq.closed.emit()


# --- Home -----------------------------------------------------------------------------------------

func _closed() -> void:
	if phase == &"home":
		return
	complete_motion()
	if not _hq.root_rect().has_area():
		_free()
		return
	_disc = _picture(_hq.gs.c.doc)
	_coin.show()
	_begin(&"home")


## The page went without closing: another page or another screen is there.
func _gone() -> void:
	if phase != &"home":
		_free()


func _free() -> void:
	phase = &""
	set_process(false)
	hide()
	_house_away(false)
	queue_free()


func _begin(p: StringName) -> void:
	phase = p
	_t = 0.0
	if Motion.animating():
		_show()
	else:
		complete_motion()


func _drop(c: Control) -> void:
	if c != null:
		c.queue_free()
