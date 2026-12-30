class_name PanelLayer
extends CanvasLayer
## The panels always within reach: PAUSE, HQ and CREW over whatever is going on, in every mode but the title. One class, mounted by each
## scene (`mount`); the scene only says which mode it is in. While one is open the game stands still under a photo of its last frame and
## goes on from there (GameClock). Boards: docs/storyboards/transitions/PA_open.md, PB_switch.md, PC_close.md.

signal opened(id: StringName)
signal closed
## Something was chosen on a page (PanelSheet.picked): the scene applies it, then calls `refresh`.
signal picked(of: StringName, at: Variant, id: String)
## A sticker of /root was moved (PanelSheet.moved): the same.
signal moved(from: int, to: int)

## Every mounted layer: a scene change closes what is open.
const GROUP := &"panel_layers"
const LOOK := preload("res://content/config/panel_look.tres")
## Over every scene's own layers, under Fx (100).
const LAYER := 95
const MODES: Array[StringName] = [&"city", &"street", &"fight", &"raid"]
const OPEN := &"panel_open"
const SWITCH := &"panel_switch"
const CLOSE := &"panel_close"

## A key pressed under a cover (a jack): that panel opens when the arriving scene can be seen.
static var wanted: StringName = &""

var current: StringName = &""
var pause_menu: PauseMenu = null
var tabs: PanelTabs
## The mode now (one of MODES), asked on every opening.
var mode_of := func() -> StringName: return &"street"
## Where the pause menu stands; empty: in the middle.
var pause_at := Callable()
## Called when the player leaves for the title (the panel is gone by then).
var leave := Callable()
## (mode) -> PanelFacts: what the pages say; the lab puts the browser rules' facts in here.
var facts_of := Callable()
## False: neither tabs nor keys (a scene that is not a mode of play yet).
var usable := func() -> bool: return true

var _photo := TextureRect.new()
var _scrim := GlassScrim.new()
var _wall := Control.new()
var _page: PanelPage = null
var _old: PanelPage = null
var _phase: StringName = &""
var _t := 0.0
## The new page lies further on in the book than the old one.
var _onward := true
var _focus: Control = null
var _mouse := 0
## The SAVED stamp lies over everything (Fx): it waits too.
var _stamp := false


## Puts the panels over `scene`. The scene owns the layer.
static func mount(scene: Node, mode: Callable) -> PanelLayer:
	var p := PanelLayer.new()
	p.mode_of = mode
	scene.add_child(p)
	scene.child_order_changed.connect(p._stay_last, CONNECT_DEFERRED)
	return p


## The layer that serves `node`: its own scene's or that of a scene around it. Null when there is none.
static func of(node: Node) -> PanelLayer:
	var n := node
	while n != null:
		for c in n.get_children():
			if c is PanelLayer:
				return c
		n = n.get_parent()
	return null


## Keeps the panel a press asks for until a cover is gone. True when it was one of the keys.
static func remember(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.is_pressed() or event.is_echo():
		return false
	for i in PanelTabs.IDS:
		if event.is_action(PanelTabs.ACTIONS[i]):
			wanted = i
			return true
	return false


func _init() -> void:
	name = "Panels"
	add_to_group(GROUP)
	layer = LAYER
	process_mode = PROCESS_MODE_ALWAYS
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wall.mouse_filter = Control.MOUSE_FILTER_STOP
	_wall.focus_mode = Control.FOCUS_NONE
	tabs = PanelTabs.new(LOOK)
	tabs.z_index = 2  # over a page that stands on edge
	for c: Control in [_photo, _scrim, _wall]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.visible = false
		add_child(c)
	add_child(tabs)
	UiTheme.apply(tabs)


func _exit_tree() -> void:
	close_now()


## First in the order of input among the scene's children: a key of ours is never a press for what plays.
func _stay_last() -> void:
	if is_inside_tree() and get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)


## True while the game stands under a panel, also while it lifts off.
func standing() -> bool:
	return _phase != &"" or current != &""


## Opens `id`, turns over to it, or closes it when it is the open one.
func toggle(id: StringName) -> void:
	if current == id:
		close()
	else:
		open(id)


## Opens `id` over the game, or turns over to it from the open one. `at` is where on it: a person's id for CREW, &"root" or &"upgrade" for HQ.
func open(id: StringName, at: Variant = null) -> void:
	if not is_inside_tree() or not bool(usable.call()):
		return
	if Fx.transitioning():
		wanted = id
		return
	var from_game := not standing()
	if from_game:
		_stop_game()
	_drop_old()
	if _page != null:
		_old = _page
		_page = null
	pause_menu = null
	_onward = PanelTabs.IDS.find(id) > PanelTabs.IDS.find(current)
	current = id
	tabs.open = id
	_page = _make(id)
	add_child(_page)
	move_child(tabs, -1)
	UiTheme.apply(_page)
	var mode: StringName = mode_of.call()
	if _page is PanelSheet:
		(_page as PanelSheet).start = at
		(_page as PanelSheet).picked.connect(func(of: StringName, where: Variant, what: String) -> void: picked.emit(of, where, what))
		(_page as PanelSheet).moved.connect(func(a: int, b: int) -> void: moved.emit(a, b))
	_page.fill(mode, _facts(mode))
	_play(OPEN if from_game or _phase == CLOSE else SWITCH)
	opened.emit(id)


## Lets the things go and the game go on.
func close() -> void:
	if current == &"":
		return
	current = &""
	tabs.open = &""
	pause_menu = null
	_drop_old()
	_play(CLOSE)


## What the panels tell now.
func facts() -> PanelFacts:
	return _facts(mode_of.call())


func _facts(mode: StringName) -> PanelFacts:
	return facts_of.call(mode) if facts_of.is_valid() else PanelFacts.of_game(get_parent())


## Reads the facts again for the open page: something was chosen.
func refresh() -> void:
	if _page is PanelSheet:
		var sheet := _page as PanelSheet
		sheet.facts = _facts(sheet.mode)
		sheet.build()


## The open page (null: none).
func page() -> PanelPage:
	return _page


## What moves is at its end at once.
func finish() -> void:
	if _phase != &"":
		_t = 1.0
		_show()


## Everything gone at once and the game running: a scene is about to change, or a press came while it closed.
func close_now() -> void:
	if not standing():
		return
	current = &""
	tabs.open = &""
	pause_menu = null
	_phase = &""
	_drop_old()
	_let_go(_page)
	_page = null
	for c: Control in [_photo, _scrim, _wall]:
		c.visible = false
	_photo.texture = null
	Fx.saved_label.visible = _stamp
	if is_inside_tree() or GameClock.standing():
		GameClock.go(Engine.get_main_loop() as SceneTree)
	if is_inside_tree():
		_give_back()
	closed.emit()


func _make(id: StringName) -> PanelPage:
	if id == &"pause":
		var p := PausePage.new()
		pause_menu = p.menu
		p.menu.resumed.connect(close)
		p.menu.quit_to_title.connect(func() -> void:
			close_now()
			if leave.is_valid():
				leave.call()
			else:
				RunManager.go_to_title())
		p.at = pause_at
		return p
	return HqPage.new() if id == &"hq" else CrewPage.new()


# --- the game under it -------------------------------------------------------------------------

func _stop_game() -> void:
	var img := get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	_photo.texture = ImageTexture.create_from_image(img) if img != null and not img.is_empty() else null
	_focus = get_viewport().gui_get_focus_owner()
	_mouse = Input.get_mouse_button_mask()
	for c: Control in [_photo, _scrim, _wall]:
		c.visible = true
	_stamp = Fx.saved_label.visible
	Fx.saved_label.visible = false
	GameClock.stop(get_tree())


## The hand is where it was: the focus, and a drag whose button was let go over the panel.
func _give_back() -> void:
	if _focus != null and is_instance_valid(_focus) and _focus.is_inside_tree() and _focus.is_visible_in_tree():
		_focus.grab_focus()
	_focus = null
	if (_mouse & MOUSE_BUTTON_MASK_LEFT) != 0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var up := InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT
		up.position = get_viewport().get_mouse_position()
		up.global_position = up.position
		get_viewport().push_input.call_deferred(up, true)
	_mouse = 0


# --- moving ------------------------------------------------------------------------------------

func _play(phase: StringName) -> void:
	_phase = phase
	_t = 0.0
	if not Motion.animating() or not Motion.switched_on(phase):
		_t = 1.0
	_show()


func _process(delta: float) -> void:
	if wanted != &"" and not Fx.transitioning() and bool(usable.call()):
		var id := wanted
		wanted = &""
		open(id)
	tabs.visible = standing() or bool(usable.call())
	if _phase == &"":
		return
	# The replay of a turn may run the engine's clock faster; a panel keeps its own time.
	_t = minf(1.0, _t + delta / maxf(Engine.time_scale, 0.01) / maxf(Motion.seconds(_phase), 0.001))
	_show()


func _show() -> void:
	match _phase:
		OPEN:
			_dark(LOOK.dim if _t >= LOOK.dim_steps.y else LOOK.dim_first if _t >= LOOK.dim_steps.x else 0.0)
		SWITCH:
			_dark(LOOK.dim)
		CLOSE:
			_dark(0.0 if _t >= LOOK.light_steps.y else LOOK.dim_first if _t >= LOOK.light_steps.x else LOOK.dim)
			if _page != null:
				_page.go(_t, LOOK)
	if _phase == SWITCH and _old is PanelSheet and _page is PanelSheet:
		PanelSheet.turn_over(_old as PanelSheet, _page as PanelSheet, _t, _onward)  # two pages of one book
	elif _phase != CLOSE and _page != null:
		_page.arrive(_t, LOOK)
		if _old != null:
			_old.go(_t, LOOK)
	if _t < 1.0:
		return
	_drop_old()
	if _phase == CLOSE:
		close_now()
	else:
		_phase = &""
		# All is quiet when the page has landed: the pencil is done writing too.
		MotionSkip.complete_all(_page, null)


func _dark(dim: float) -> void:
	_scrim.visible = dim > 0.0
	if not is_equal_approx(_scrim.dim_alpha, dim):
		_scrim.dim_alpha = dim
		_scrim.sync()


func _drop_old() -> void:
	_let_go(_old)
	_old = null


func _let_go(p: PanelPage) -> void:
	if p != null and is_instance_valid(p):
		if p.get_parent() != null:
			p.get_parent().remove_child(p)
		p.queue_free()


# --- input -------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not standing():
		_input_closed(event)
		return
	# The button of a drag that began before the panel: kept for later (_give_back).
	if event is InputEventMouseButton and not event.is_pressed() and (_mouse & MOUSE_BUTTON_MASK_LEFT) != 0 \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		return
	if current == &"":
		# It lifts off: a press ends that now and counts in the game as usual.
		if MotionSkip.pressed(event) and not Fx.transitioning():
			close_now()
			_input_closed(event)
		return
	if _page is PanelSheet and (_page as PanelSheet).ends(event):
		_take(event)  # one press ends what plays, no more
		return
	var id := _asked(event)
	if id == &"pause" and event is InputEventKey and current == &"pause":
		return  # the menu's own: it closes its page first, then itself
	if id != &"":
		_take(event)
		if current == &"pause" and pause_menu != null and pause_menu.exit_dialog != null and is_instance_valid(pause_menu.exit_dialog):
			return  # a question is open: it is answered first
		if id == &"pause" and event is InputEventKey:
			close()  # Esc closes whatever is open; the sticker turns over to PAUSE
		else:
			toggle(id)
		return
	if current == &"pause":
		return
	if _page.take_key(event):
		_take(event)
	elif event is InputEventMouseButton:
		if event.is_pressed() and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] \
				and not _page.holds((event as InputEventMouseButton).global_position):
			_take(event)
			close()
	elif not event is InputEventMouseMotion:
		if event.is_action_pressed(&"ui_cancel"):
			close()
		_take(event)


func _input_closed(event: InputEvent) -> void:
	if not bool(usable.call()):
		return
	var id := _asked(event)
	if id == &"":
		return
	# Esc belongs to the scene first (a dialog, a card in hand, the last play taken back), but it never skips what plays.
	if id == &"pause" and not event is InputEventMouseButton and MotionSkip.running(get_parent()).is_empty():
		return
	_take(event)
	open(id)


func _take(event: InputEvent) -> void:
	Settings.observe_device(event)
	get_viewport().set_input_as_handled()


## The panel a press asks for: a tab under the pointer or its key. Letters typed into a field are letters.
func _asked(event: InputEvent) -> StringName:
	if not event.is_pressed() or event.is_echo():
		return &""
	if event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		return tabs.tab_at(b.global_position) if b.button_index == MOUSE_BUTTON_LEFT and tabs.visible else &""
	var typing := get_viewport().gui_get_focus_owner()
	if typing is LineEdit or typing is TextEdit:
		return &""
	for i in PanelTabs.IDS:
		if event.is_action(PanelTabs.ACTIONS[i]):
			# A player who put a key of the fight on H or C keeps it there: the tab still opens the panel.
			for a in Settings.REBINDABLE:
				if a != PanelTabs.ACTIONS[i] and event.is_action(a):
					return &""
			return i
	return &""
