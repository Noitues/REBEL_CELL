class_name LevelChoice
extends WaitingChoice
## Lab: a level is given (G1). The photo on the map grows into its place on panels' CREW page; the chosen talent is slapped into the wheel,
## its two small ones follow, the level under the face ticks over, and the photo goes home to its place.

## Where the photo of a person stands on the screen now: (middle x, middle y, scale, tilt); and their photo as the map has it.
var photo_at := Callable()
var card_of := Callable()
## The one whose photo flies.
var who: StringName = &""

var _look: LevelChoiceLook
var _card: CityHandPhoto = null
var _print: Polaroid = null
var _was: Array[PanelTalentWheel] = []  # the wheel as it was, with the large one, with one small one, with both
var _shapes: Array = []
var _ticked := false
var _sticker: StickerHand = null
var _from := Vector2.ZERO
var _into := Vector2.ZERO


static func mount(p_panels: PanelLayer) -> LevelChoice:
	var c := LevelChoice.new()
	c._mount(p_panels)
	return c


func _init() -> void:
	super()
	name = "LevelChoice"
	_look = LevelChoiceLook.new()
	look = _look


func open(at: StringName) -> void:
	who = at
	super(at)


func _panel() -> StringName:
	return &"crew"


func _page() -> CrewPage:
	return panels.page() as CrewPage


func _carry() -> void:
	_drop_carried()
	if _page() != null:
		who = _page().chosen
		for q in _page().facts.people:
			if q["id"] == who:
				_print = Polaroid.new(String(q["name"]), "", 0.0)
				_print.set_operative(q["face"], q["id"])
				_print.caption = String(q["name"])
	if _print != null:
		_print.custom_minimum_size = CrewPage.PHOTO
		_print.size = CrewPage.PHOTO
		add_child(_print)
	_card = card_of.call(who)
	if _card != null:
		add_child(_card)


func _drop_carried() -> void:
	for c: Control in [_card, _print] as Array[Control]:
		if c != null:
			c.queue_free()
	_card = null
	_print = null
	_page_photo(true)


func _page_photo(on: bool) -> void:
	if _page() != null and _page()._spots.has(who):
		(_page()._spots[who]["node"] as Control).visible = on


func _fly(u: float) -> void:
	var map: Vector4 = photo_at.call(who)
	var small := map.z * (_card.look.card_size.y if _card != null else CrewPage.PHOTO.y)
	var mid := Vector2(map.x, map.y).lerp(CrewPage.PHOTO_AT + CrewPage.PHOTO * 0.5, u)
	var high := lerpf(small, CrewPage.PHOTO.y, u)
	var tilt := lerpf(map.w, _look.tilt, u)
	var over := smoothstep(_look.print_over.x, _look.print_over.y, u)
	_page_photo(false)
	if _print != null:
		_print.position = mid - _print.size * 0.5
		_print.pivot_offset = _print.size * 0.5
		_print.scale = Vector2.ONE * high / CrewPage.PHOTO.y
		_print.rotation_degrees = tilt
	if _card != null:
		_card.stand(mid, high / _card.look.card_size.y, tilt)
		_card.modulate.a = 1.0 - over


## The talent flies by itself, over both pages: panels' own flight of the whole note is at its end at once.
func _wait() -> void:
	for o in _offers():
		o.taken.connect(func() -> void: _page().complete_motion())


# --- the slap ---------------------------------------------------------------------------------------

func _take(of: StringName, at: Variant, id: String) -> void:
	var p := _page()
	var wheel := p._talent_wheel
	var taken: Dictionary = {}
	for o in _offers():
		if String(o.thing["sign"]["id"]) == id:
			taken = o.thing
			_from = CrewPage.OFFERS_AT + Vector2(0, o.n * CrewPage.OFFER_STEP) + PanelOffer.STICKER_AT
			o.position = _from - PanelOffer.STICKER_AT
			_let_fall(o, true)
		else:
			_let_fall(o, false)
	_into = p._open_at()
	_shapes = wheel.opens().map(func(q: Array) -> PackedVector2Array: return wheel._shape(q[0], q[1]))
	if _shapes.size() == 3:
		_shapes = [_shapes[0], _shapes[2], _shapes[1]]  # the order in which small ones fill their places: outer arc first
	var all: Array = wheel.talents.duplicate()
	_was = []
	for thing: Dictionary in [taken] + (taken.get("minors", []) as Array):
		all.append(thing)
		var w := PanelTalentWheel.new(all.duplicate(), false, wheel.radius)
		w.position = wheel.position
		w.visible = false
		add_child(w)
		_was.append(w)
	var before := PanelTalentWheel.new(wheel.talents, true, wheel.radius)  # until the blow
	before.position = wheel.position
	add_child(before)
	_was.push_front(before)
	_sticker = StickerHand.new(taken, -1, _from, PanelOffer.STICKER_R)
	add_child(_sticker)
	wheel.visible = false
	_ticked = false
	apply.call(of, at, id)
	move_child(_flash, -1)
	move_child(_sticker, -1)
	_begin(&"slam")


func _slap_seconds() -> float:
	return _tick() + _look.blink + _look.read


## They slide off while the talent and its small ones fly, the last one just before the new page.
func _fall(t: float) -> void:
	for i in _falling.size():
		var from := (_falling.size() - 1 - i) * _look.slide_apart  # the lowest first: none slides over another
		var f := clampf((t - from) / (_tick() - from), 0.0, 1.0)
		_falling[i].position.y = _fall_from[i] + look.fall_far * f * f * f
		_falling[i].visible = f < 1.0


## When number `i` of the taken ones hits (0: nothing yet, 1: the large one).
func _hit(i: int) -> float:
	return 0.0 if i == 0 else _look.throw if i == 1 else _look.throw + _look.small_at + (i - 2) * _look.small_apart


func _tick() -> float:
	return _look.throw + _look.tick_at


func _slap(t: float) -> void:
	var hit := t - _look.throw
	_fall(t)
	var p := _page()
	p.position = Vector2(0, look.knock if hit >= 0.0 and hit < look.stop else 0.0)
	var down := clampf(t / _look.throw, 0.0, 1.0)
	_sticker.visible = hit < look.stop
	_sticker.at = _from.lerp(p.position + _into, down * down)
	_sticker.radius = lerpf(PanelOffer.STICKER_R, CrewPage.TALENTS_R * PanelTalentWheel.PICTURE * 1.6, down * down) * lerpf(1.0, _look.lift, sin(down * PI))
	var on := 0
	for i in _was.size():
		on = i if t >= _hit(i) else on
	for i in _was.size():
		_was[i].visible = i == on and not _ticked
		_was[i].position = p.position + CrewPage.TALENTS_AT - _was[i].size * 0.5
	if t >= _tick() and not _ticked:  # from here on the page says it itself
		_ticked = true
		panels.refresh()
		for w in _was:
			w.visible = false
	_flash.visible = _lit(t) != -1
	_flash.queue_redraw()


## What lights up at `t`: a place of the wheel by its number, 9 = the level, -1 = nothing.
func _lit(t: float) -> int:
	for i in range(1, _was.size()):
		if t >= _hit(i) and t < _hit(i) + _look.blink:
			return i
	return 9 if t >= _tick() and t < _tick() + _look.blink else -1


func _draw_flash() -> void:
	var i := _lit(_t)
	if i == 9:
		_flash.draw_rect(_look.tick_box, Palette.STICKER_DIE_CUT)
	elif i >= 1 and i <= _shapes.size():
		_flash.draw_set_transform(_was[i].position)
		_flash.draw_colored_polygon(_shapes[i - 1], Palette.STICKER_DIE_CUT)
		_flash.draw_set_transform(Vector2.ZERO)


func _clear_slap() -> void:
	super()
	for w in _was:
		w.queue_free()
	_was = []
	_shapes = []
	if _sticker != null:
		_sticker.queue_free()
		_sticker = null


func _next() -> bool:
	var c := _page().facts.choice
	if c.get("of", &"") != &"talent" or c["at"] == who:
		return false
	who = c["at"]
	_page().choose(who)
	return true
