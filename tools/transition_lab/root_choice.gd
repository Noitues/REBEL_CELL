class_name RootChoice
extends WaitingChoice
## Lab: a choice that waits at our HQ (G2). The house's coin on the map grows into the wheel /root on panels' HQ page, the chosen sticker is
## slapped onto its wedge, the wedge changes from there outwards, and the wheel shrinks back into the house. An upgrade goes the same way.
## The page is panels' (`HqPage`); here is only what moves between it and the city.

const CHANGE := preload("res://tools/transition_lab/root_change.gdshader")

## Where our HQ stands on the screen now, and how large its coin is.
var coin_at := Callable()
var coin_r := 24.0

var _coin := Control.new()
var _wheel: RootWheel = null
## The slap plays on two wheels of our own: as it was, over as it is. The page is quiet meanwhile, but for its frame.
var _was: RootWheel = null
var _now: RootWheel = null
var _sticker: StickerHand = null
var _hand: StickerHand = null
var _from := Vector2.ZERO
var _goal := Vector2.ZERO
var _wedge := -1
var _wheel_at := Vector2.ZERO
var _slot := Rect2()


static func mount(p_panels: PanelLayer) -> RootChoice:
	var c := RootChoice.new()
	c._mount(p_panels)
	return c


func _init() -> void:
	super()
	name = "RootChoice"
	_coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coin.visible = false
	add_child(_coin)
	_coin.draw.connect(_draw_coin)


func _panel() -> StringName:
	return &"hq"


func _page() -> HqPage:
	return panels.page() as HqPage


func _slap_seconds() -> float:
	return look.slam + look.stop + maxf(look.swing, look.change) + look.stand


func _watch() -> void:
	_hand = _page().hand if _page().hand != null else _hand


func _leave(to_city: bool) -> void:
	_hand = null
	super(to_city)


## The other one that waits.
func _next() -> bool:
	if _page() == null or _page().facts.choice.is_empty():
		return false
	_page().turn_to(HqPage.RAID)
	return true


# --- the coin and the wheel -------------------------------------------------------------------------

## What flies between the map and the page: a wheel of our own under the house's coin. The page's is hidden so long.
func _carry() -> void:
	_drop_carried()
	var p := _page()
	if p != null and p.wheel != null:
		_wheel = _copy(p.wheel, p.wheel.wedges)
		_goal = p.wheel.position + p.wheel.size * 0.5
	else:
		var i := PanelTabs.IDS.find(&"hq")
		_goal = panels.tabs.position + panels.tabs.tab_rect(i).get_center()
	_coin.visible = true
	move_child(_coin, -1)


func _copy(of: RootWheel, wedges: Array[Dictionary]) -> RootWheel:
	var w := RootWheel.new(of.health, wedges, of.radius)
	w.pivot_offset = w.size * 0.5
	w.position = of.position
	add_child(w)
	return w


func _drop_carried() -> void:
	if _wheel != null:
		_wheel.queue_free()
		_wheel = null
	_coin.visible = false
	if _page() != null and _page().wheel != null:
		_page().wheel.visible = true


## `u`: 0 on the map, 1 on the page.
func _fly(u: float) -> void:
	var at := (coin_at.call() as Vector2).lerp(_goal, u)
	var big := _wheel.radius if _wheel != null else look.at_tab
	var r := lerpf(coin_r, big, u)
	var house := smoothstep(look.house.x, look.house.y, u)
	if _wheel != null:
		_wheel.position = at - _wheel.size * 0.5
		_wheel.scale = Vector2.ONE * r / big
		if _page() != null and _page().wheel != null:
			_page().wheel.visible = false
	_coin.position = at
	_coin.scale = Vector2.ONE * (r * lerpf(1.0, RootWheel.HUB, smoothstep(0.0, look.house.x, u)) if _wheel != null else r) / coin_r
	_coin.modulate.a = 1.0 - house
	_coin.queue_redraw()


## The house as it stands on the map.
func _draw_coin() -> void:
	_coin.draw_circle(Vector2.ZERO, coin_r + CityViewSigns.INKED, Palette.STICKER_DIE_CUT, true, -1.0, true)
	_coin.draw_circle(Vector2.ZERO, coin_r, Palette.CELL_PINK, true, -1.0, true)
	RaidBoardGlyphs.site(_coin, "HQ", Vector2.ZERO, coin_r * 0.62, Palette.VINYL_INK)


# --- the slap ---------------------------------------------------------------------------------------

func _take(of: StringName, at: Variant, id: String) -> void:
	var p := _page()
	for o in _offers():
		if of == &"root" or o.visible == false:
			_let_fall(o, of == &"root" and String(o.thing["sign"]["id"]) == id)
	if of == &"root":
		_wedge = int(at)
		var thing: Dictionary = _hand.thing if is_instance_valid(_hand) else {"sign": {"of": "root", "id": id}}
		var wedges: Array[Dictionary] = p.wheel.wedges.duplicate(true)
		wedges[_wedge]["sticker"] = thing
		_now = _copy(p.wheel, wedges)
		_was = _copy(p.wheel, p.wheel.wedges.duplicate(true))
		var m := ShaderMaterial.new()
		m.shader = CHANGE
		_was.material = m
		for q: Array in [[&"mid", _was.size * 0.5], [&"at", _was.sticker_at(_wedge)], [&"hub", _was.radius * RootWheel.HUB], [&"from", TAU * _wedge / RootWheel.WEDGES],
				[&"to", TAU * (_wedge + 1) / RootWheel.WEDGES], [&"torn", look.torn], [&"paper", look.paper], [&"cream", Palette.STICKER_DIE_CUT]]:
			m.set_shader_parameter(q[0], q[1])
		_from = _hand.at if is_instance_valid(_hand) else _was.position + _was.size * 0.5
		_sticker = StickerHand.new(thing, -1, _from, _was.sticker_r())
		move_child(_flash, -1)
		add_child(_sticker)
		_wheel_at = p.wheel.position
		p.wheel.visible = false
	else:
		var n := p.facts.carried.size()
		@warning_ignore("integer_division")
		_slot = Rect2(HqPage.CARRY_AT + Vector2(n % 2 * HqPage.CARRY_STEP.x, 18 + n / 2 * HqPage.CARRY_STEP.y), Vector2.ONE * look.slot)
	_hand = null
	apply.call(of, at, id)
	_begin(&"slam")
	if of != &"root":
		panels.refresh()
		move_child(_flash, -1)
		_t = look.slam  # panels' own flight was the way down


func _clear_slap() -> void:
	super()
	for c: Control in [_was, _now, _sticker] as Array[Control]:
		if c != null:
			c.queue_free()
	_was = null
	_now = null
	_sticker = null
	_wedge = -1
	if _page() != null and _page().wheel != null:
		_page().wheel.visible = true


func _draw_flash() -> void:
	if _was == null:
		_flash.draw_rect(_slot, Palette.STICKER_DIE_CUT)
		return
	var c := _was.position + _was.size * 0.5
	var pts := PackedVector2Array()
	for k in RootWheel.STEPS + 1:
		pts.append(c + Vector2.UP.rotated(TAU * (_wedge + k / float(RootWheel.STEPS)) / RootWheel.WEDGES) * _was.radius)
	for k in RootWheel.STEPS + 1:
		pts.append(c + Vector2.UP.rotated(TAU * (_wedge + 1.0 - k / float(RootWheel.STEPS)) / RootWheel.WEDGES) * _was.radius * RootWheel.HUB)
	_flash.draw_colored_polygon(pts, Palette.STICKER_DIE_CUT)


## The slap `t` seconds after the hand let go.
func _slap(t: float) -> void:
	var hit := t - look.slam
	var after := hit - look.stop
	var swing := clampf(after / look.swing, 0.0, 1.0)
	var force := 0.0 if hit < 0.0 else pow(1.0 - swing, 2.0) * cos(swing * look.swings * TAU)
	_flash.visible = hit >= 0.0 and after < 0.0
	_flash.queue_redraw()
	var p := _page()
	p.position = Vector2(0, look.knock * (1.0 if hit >= 0.0 and after < 0.0 else 0.0))
	_fall(hit)
	if _was == null:
		return
	var out := _was.sticker_at(_wedge) - _was.size * 0.5
	for w: RootWheel in [_now, _was]:
		w.position = p.position + _wheel_at + out.normalized() * look.give * force
		w.rotation = deg_to_rad(look.turn) * force * (1.0 if out.x >= 0.0 else -1.0)
	var change := clampf(after / look.change, 0.0, 1.0)
	(_was.material as ShaderMaterial).set_shader_parameter(&"hole", _was.radius * change * 1.1)
	_was.visible = change < 1.0
	var down := clampf(t / look.slam, 0.0, 1.0)
	var goal := _was.position + _was.size * 0.5 + out.rotated(_was.rotation)
	_sticker.radius = _was.sticker_r() * (lerpf(StickerHand.LIFT, look.flat, down * down) if hit < 0.0 else lerpf(look.flat, 1.0, clampf(after / look.change * 2.0, 0.0, 1.0)))
	_sticker.at = _from.lerp(goal, down)
	_sticker.modulate.a = 1.0 - smoothstep(0.5, 0.8, change)
