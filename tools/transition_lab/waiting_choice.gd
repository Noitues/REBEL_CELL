class_name WaitingChoice
extends CanvasLayer
## Lab: a choice that waits somewhere in the city and is made on a panels' page (G1, G2). A thing of the map grows into its place on the
## page, the chosen one is slapped down there while the others fall, and the thing goes home. What the thing is, and what the slap does, is
## the business of `RootChoice` and `LevelChoice`. It reads and writes no game state: `apply` does.

## Back in the city; `made`: all that waited has been chosen.
signal done(made: bool)
## It sets out for the city now.
signal leaving(made: bool)

var look := RootChoiceLook.new()
var panels: PanelLayer
## (of, at, id): the game takes the choice; afterwards the panels' facts tell it.
var apply := Callable()

## &"" none, &"grow" there, &"choose" the player's time, &"slam", &"deal" the next one that waits, &"home".
var phase: StringName = &""
var _t := 0.0
var _made := false
var _falling: Array[Control] = []
var _fall_from: Array[float] = []
var _flash := Control.new()


## Sits on `p_panels`, so that a press reaches it before the page.
func _mount(p_panels: PanelLayer) -> void:
	panels = p_panels
	layer = PanelLayer.LAYER + 1
	panels.add_child(self)
	panels.picked.connect(_on_picked)


func _init() -> void:
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.visible = false
	add_child(_flash)
	_flash.draw.connect(_draw_flash)


# --- what the kinds fill in -------------------------------------------------------------------------

## The page it is made on.
func _panel() -> StringName:
	return &""


## Makes what flies between map and page; the page's own is hidden so long.
func _carry() -> void:
	pass


func _drop_carried() -> void:
	pass


## `u`: 0 on the map, 1 on the page.
func _fly(_u: float) -> void:
	pass


## The player's time begins.
func _wait() -> void:
	pass


## The player's time: the page is open and still.
func _watch() -> void:
	pass


func _take(_of: StringName, _at: Variant, _id: String) -> void:
	pass


## The picture `t` seconds after the hand let go.
func _slap(_t_now: float) -> void:
	pass


func _slap_seconds() -> float:
	return 0.0


func _clear_slap() -> void:
	_drop_falling()


func _draw_flash() -> void:
	pass


## Turns the page to the next one that waits; false: none does.
func _next() -> bool:
	return false


# --- the clock --------------------------------------------------------------------------------------

## Opens the page at `at`, where something waits.
func open(at: StringName) -> void:
	if phase != &"":
		return
	_made = false
	panels.open(_panel(), at)
	if panels.current != _panel():
		return
	panels._photo.hide()  # its picture of the map still has what is on its way now; the map itself stands still under it
	_carry()
	_begin(&"grow")


func _begin(p: StringName) -> void:
	phase = p
	_t = 0.0
	if not Motion.animating():
		_finish()
	else:
		_show()


func seconds() -> float:
	match phase:
		&"grow", &"deal":
			return maxf(look.grow, look.deal_at + look.deal_apart * 2.0 + look.deal)
		&"slam":
			return _slap_seconds()
		&"home":
			return look.home
	return 0.0


func _process(dt: float) -> void:
	if phase == &"choose":
		if panels.page() != null and panels.current == _panel():
			_watch()
		else:  # closed, or turned over to another panel: the choice goes on waiting
			_leave(panels.current == &"")
		return
	if phase == &"":
		return
	_t += dt
	if _t >= seconds():
		_finish()
	else:
		_show()


## A press ends what moves. It counts for what is under it, but never chooses the next thing.
func _input(event: InputEvent) -> void:
	if phase in [&"", &"choose"] or not MotionSkip.pressed(event):
		return
	var slapped := phase == &"slam"
	_finish()
	if slapped and phase in [&"deal", &"choose"]:
		_finish()
		get_viewport().set_input_as_handled()
	elif phase == &"home":
		_finish()


## What moves is at its end; what follows begins.
func _finish() -> void:
	match phase:
		&"grow", &"deal":
			_t = seconds()
			_show()
			_drop_carried()
			panels.finish()
			phase = &"choose"
			_wait()
		&"slam":
			_t = seconds()
			_show()
			_clear_slap()
			panels.refresh()
			if _next():
				_begin(&"deal")
			else:
				_made = true
				_leave(true)
		&"home":
			phase = &""
			panels.close_now()
			_drop_carried()
			done.emit(_made)


func _leave(to_city: bool) -> void:
	if not to_city:
		phase = &""
		done.emit(false)
		return
	leaving.emit(_made)
	_carry()
	if panels.current != &"":
		panels.close()
	_begin(&"home")


func _on_picked(of: StringName, at: Variant, id: String) -> void:
	if phase != &"choose" or panels.current != _panel():
		return
	if id == "":  # none of them
		apply.call(of, at, id)
		_made = true
		_leave(true)
		return
	_clear_slap()
	_take(of, at, id)


func _show() -> void:
	if phase in [&"slam", &"deal", &"home"] and panels.page() is PanelSheet:
		(panels.page() as PanelSheet).lens.drop()  # the pointer lies there only because it chose
	match phase:
		&"grow", &"deal":
			if phase == &"grow":
				_fly(1.0 - pow(1.0 - clampf(_t / look.grow, 0.0, 1.0), 3.0))
			var all := _offers()
			for i in all.size():
				var v := clampf((_t - look.deal_at - i * look.deal_apart) / look.deal, 0.0, 1.0)
				all[i].modulate.a = v
				all[i].scale = Vector2.ONE * lerpf(1.25, 1.0, v * v)
		&"slam":
			_slap(_t)
		&"home":
			_fly(1.0 - smoothstep(0.0, 1.0, _t / look.home))


# --- the offers -------------------------------------------------------------------------------------

func _offers() -> Array[PanelOffer]:
	var out: Array[PanelOffer] = []
	if panels.page() is PanelSheet:
		for c in (panels.page() as PanelSheet).rest.get_children():
			if c is PanelOffer and not c.is_queued_for_deletion():
				out.append(c)
	return out


## A copy of offer `o` that can fall, in its place; `gone`: its sticker is taken from it.
func _let_fall(o: PanelOffer, gone: bool) -> void:
	var c := PanelOffer.new(o.thing, o.n)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = o.position
	c.lifted = gone
	c.modulate.v = 1.0 if gone else HqPage.OFFER_REST
	add_child(c)
	UiTheme.apply(c)
	_falling.append(c)
	_fall_from.append(c.position.y)
	o.visible = false


## The ones not taken, `t` seconds after the blow.
func _fall(t: float) -> void:
	for i in _falling.size():
		var f := clampf(t / look.fall, 0.0, 1.0)
		_falling[i].position.y = _fall_from[i] + look.fall_far * f * f
		_falling[i].visible = f < 1.0


func _drop_falling() -> void:
	for c in _falling:
		c.queue_free()
	_falling = []
	_fall_from = []
	_flash.visible = false
	if panels.page() != null:
		panels.page().position = Vector2.ZERO
