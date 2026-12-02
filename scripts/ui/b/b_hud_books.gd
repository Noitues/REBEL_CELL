class_name BHudBooks
extends Control
## PHB1 (designer 2026-11-28): the HUD notebook dock. DOCK2 / PHB5 / PHB6 (designer 2026-11-29): the dock is art's NbTabDock (the parked
## book's marbled edge over two overlapping index tabs, R = ROSTER, V = ARCHIVE) at the kit's fixed top-right anchor on every Campaign B
## screen (the HUD bar keeps `NbTabSlide.dock_reserve()` free there). A click on a tab or R / V opens its book: the dock drops from the
## top right, turns upright with its tabs and flips open (`NbTabDock.set_pose`, t 0 -> 1 over `hud_book_open` seconds), then the real
## open book shows; ESC or the same key / tab closes it (the reverse). Motion off or headless: the end state at once; MotionSkip lands it. The
## ARCHIVE's sections are in BDossierScreen (embedded). A right-click on anything tagged `ArchiveLookup` (a sticker, implant, weapon,
## trait, operative, enemy wedge, raid unit) opens the ARCHIVE on its entry page. While a book is open the raid playback waits
## (`books_open` on the view). A view: it changes no state; the ROSTER's crew moves go up as `intent`.
##
## PHB2 (designer 2026-11-29): R opens / closes the ROSTER and V the ARCHIVE on every screen (Tab and Ctrl+Tab no longer do: the fight
## and the raid keep Tab for themselves). The raid playback's HOLO / CITY toggle moved from V to C.

signal intent(move: String)

const WORD_SCALE := 1.0
const SCRIM_A := 0.6
## PT5a: the CLOSE sticker's inset from the book's top-right corner, in px.
const CLOSE_INSET := 16.0
## Motion id (ui_motion.tres): the full drop, turn and flip, in seconds.
const OPEN_ID := &"hud_book_open"
const ROSTER := &"roster"
const ARCHIVE := &"archive"

var gs: BCampaignSession = null
## What the dock asks the host: the screen's view (for the look-up seam and `books_open`) and the open overlay's blocking (a menu, a dialog).
var view_of: Callable = Callable()
var blocked_of: Callable = Callable()
## The open book (ROSTER / ARCHIVE; &"" none) and its parts.
var open_id: StringName = &""
## The kit's tab dock (the parked book edge, the book that drops / turns / flips, the two tabs) and its tabs.
var dock: NbTabDock = null
var tabs: Array[NbIndexTab] = []
## The dock's open progress (0 = parked at the corner, 1 = open and upright) and the way it is going (+1 opening, -1 closing, 0 at rest).
var drop_t: float = 0.0
var drop_dir: int = 0
var content: Control = null
var dossier: BDossierScreen = null
var roster: BRosterBook = null
var _scrim: ColorRect = null
## PT5a: the CLOSE sticker over the open book's corner (both books; Esc closes too).
var _close_sticker: VerbSticker = null


func _init() -> void:
	name = "HudBooks"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)
	MotionSkip.register(self)


## (Re)builds the dock for this control's size, its open spread at `p_rest` (empty: the kit's default), parked, above everything else.
func _make_dock(p_rest: Rect2 = Rect2(), slot: int = 0) -> void:
	if dock != null and is_instance_valid(dock):
		remove_child(dock)
		dock.queue_free()
	dock = NbTabDock.new(size, p_rest)
	dock.tab_pressed.connect(_tab_pressed)
	add_child(dock)
	if slot != 0:
		dock.set_slot(slot)
	tabs = dock.tabs


func _tab_pressed(slot: int) -> void:
	var which: StringName = NbTabSlide.TABS[slot]["id"]
	if open_id == which:
		close_book()
	elif open_id == &"":
		_open(which)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()


func _process(delta: float) -> void:
	if not visible or drop_dir == 0:
		return
	var secs: float = Motion.seconds(OPEN_ID) if Motion.live(OPEN_ID) else 0.0
	_drive(drop_t + float(drop_dir) * (delta / secs if secs > 0.0 else 1.0))


## Keeps the dock built for this control's size while parked (a book that is open keeps its own).
func _layout() -> void:
	if size.x < 1.0 or open_id != &"":
		return
	if dock == null or not is_instance_valid(dock) or dock.screen != size:
		_make_dock()


## The dock at progress `t` (clamped): reaching 1 opening shows the real book, reaching 0 closing ends the close.
func _drive(t: float) -> void:
	if dock == null or not is_instance_valid(dock):
		drop_dir = 0
		return
	drop_t = clampf(t, 0.0, 1.0)
	dock.set_pose(drop_t)
	if drop_dir > 0 and drop_t >= 1.0:
		_land_open()
	elif drop_dir < 0 and drop_t <= 0.0:
		drop_dir = 0
		_finish_close()


## The dock stands open: its pages go clear (a blank spread) and the real open book shows under the tabs.
func _land_open() -> void:
	drop_dir = 0
	drop_t = 1.0
	if dock != null and is_instance_valid(dock):
		dock.set_pose(1.0)
		dock.spread = _clear_spread()
	if content != null and is_instance_valid(content):
		content.visible = true
	_add_close_sticker()


## PT5a: a CLOSE sticker at the open book's top-right corner, above the book and the tabs.
func _add_close_sticker() -> void:
	_drop_close_sticker()
	var r: Rect2 = _book_rect()
	var b: VerbSticker = BVerb.sticker(tr("CLOSE"), VerbSticker.Fill.BLUE)
	b.name = "CloseSticker"
	b.position = Vector2(clampf(r.end.x - b.size.x - CLOSE_INSET, 0.0, maxf(0.0, size.x - b.size.x)), maxf(0.0, r.position.y + CLOSE_INSET))
	b.pressed.connect(close_book)
	add_child(b)
	_close_sticker = b


func _drop_close_sticker() -> void:
	if _close_sticker != null and is_instance_valid(_close_sticker):
		remove_child(_close_sticker)
		_close_sticker.queue_free()
	_close_sticker = null


static var _clear_tex: ImageTexture = null


## A blank (fully clear) 2x2 spread picture: the dock's pages draw nothing at rest, so the real book shows through.
static func _clear_spread() -> Texture2D:
	if _clear_tex == null:
		_clear_tex = ImageTexture.create_from_image(Image.create_empty(2, 2, false, Image.FORMAT_RGBA8))
	return _clear_tex


## MotionSkip: the drop is running.
func motion_running() -> bool:
	return drop_dir != 0


## MotionSkip: the drop ends at once (the book stands open, or is gone).
func complete_motion() -> void:
	if drop_dir != 0:
		_drive(1.0 if drop_dir > 0 else 0.0)


func _raise_dock() -> void:
	if dock != null and is_instance_valid(dock):
		move_child(dock, get_child_count() - 1)


## Call Down: the session the books read (null on the title screen: the dock hides).
func set_session(p_gs: BCampaignSession) -> void:
	if gs != p_gs and open_id != &"":
		close_now()
	gs = p_gs
	visible = gs != null
	_layout()


func is_open() -> bool:
	return open_id != &""


## Opens the ROSTER (the crew page); false when a book is open already or there is no session.
func open_roster() -> bool:
	return _open(ROSTER)


## Opens the ARCHIVE (FILES, its last section); `entry` = [kind, id] opens that entry's page.
func open_archive(entry: PackedStringArray = PackedStringArray()) -> bool:
	return _open(ARCHIVE, entry)


## The right-click look-up: the ARCHIVE on entry `id` of `kind` (a book already open is closed at once first).
func lookup(kind: String, id: String) -> bool:
	if gs == null:
		return false
	if open_id == ARCHIVE and dossier != null:
		return dossier.open_entry(kind, id)
	if open_id != &"":
		close_now()
	return _open(ARCHIVE, PackedStringArray([kind, id]))


func _open(which: StringName, entry: PackedStringArray = PackedStringArray()) -> bool:
	if gs == null or open_id != &"" or not visible:
		return false
	if blocked_of.is_valid() and bool(blocked_of.call()):
		return false
	open_id = which
	gs.archive.sweep(gs)
	_scrim = ColorRect.new()
	_scrim.name = "BookScrim"
	_scrim.color = Color(Palette.INK, SCRIM_A)
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_scrim)
	if which == ROSTER:
		roster = BRosterBook.new().setup(gs, -1)
		roster.closed.connect(close_book)
		roster.intent.connect(func(m: String) -> void:
			intent.emit(m)
			if roster != null and is_instance_valid(roster):
				roster.setup(gs, roster.op_id))  # the crew moved: the book reads the session again
		roster.deck_requested.connect(_deck_requested)
		content = roster
	else:
		dossier = BDossierScreen.new()
		dossier.embedded = true
		dossier.name = "ArchiveBook"
		dossier.roster_requested.connect(func() -> void:
			close_now()
			open_roster())
		content = dossier
	add_child(content)
	if which == ARCHIVE:
		dossier.setup(gs)
		if entry.size() == 2:
			dossier.open_entry(entry[0], entry[1])
	content.visible = false  # shown when the dock stands open
	_set_books_open(true)
	_start_open.call_deferred(which)
	return true


## The deferred start of `_open`: bound to this node (a freed HudBooks skips it, no dangling lambda).
func _start_open(which: StringName) -> void:
	if not is_inside_tree() or open_id != which or content == null or not is_instance_valid(content):
		return
	_make_dock(_book_rect(), 0 if which == ROSTER else 1)
	_raise_dock()
	drop_t = 0.0
	drop_dir = 1
	dock.set_pose(0.0)
	if not Motion.live(OPEN_ID):
		_drive(1.0)


## The open book's rect in this control's px (the two pages).
func _book_rect() -> Rect2:
	if open_id == ROSTER and roster != null and roster.stage_node() != null:
		var n: Control = roster.stage_node()
		return Rect2(get_global_transform().affine_inverse() * n.get_global_position(), n.size)
	if dossier != null:
		var k: float = dossier._frame.scale.x if dossier._frame != null else 1.0
		var at: Vector2 = dossier._frame.position if dossier._frame != null else Vector2.ZERO
		return Rect2(at + BDossierScreen.BOOK_AT * k, Vector2(BDossierScreen.BOOK_W, BDossierScreen.BOOK_H) * k)
	return Rect2(Vector2.ZERO, size)


## ROSTER: the runner's deck sticker: on the map it opens the Slap Stack sheet; elsewhere the book stays.
func _deck_requested(op_id: int) -> void:
	var v: Object = view_of.call() if view_of.is_valid() else null
	if v != null and v.has_method("open_stack") and "sel_op" in v:
		close_now()
		v.set("sel_op", op_id)
		v.call("open_stack")


## Closes the open book: the dock goes back up in reverse (the book turns shut, rises and parks); no-op when none is open. Pressed while the
## book is still opening, it lands first.
func close_book() -> void:
	if open_id == &"" or dock == null or not is_instance_valid(dock) or drop_dir < 0:
		return
	if drop_dir > 0:
		complete_motion()
	if drop_t < 1.0:
		close_now()  # never got to open (the deferred start has not run)
		return
	if content != null and is_instance_valid(content):
		content.visible = false
	_drop_close_sticker()
	dock.spread = null
	if _scrim != null and is_instance_valid(_scrim):
		_scrim.queue_free()
		_scrim = null
	drop_dir = -1
	if not Motion.live(OPEN_ID):
		_drive(0.0)


## Closes it at once (a lookup from another book, a new session).
func close_now() -> void:
	if open_id == &"":
		return
	drop_dir = 0
	_finish_close()


func _finish_close() -> void:
	_drop_close_sticker()
	for n in [content, _scrim]:
		if n != null and is_instance_valid(n):
			remove_child(n)
			(n as Node).queue_free()
	content = null
	dossier = null
	roster = null
	_scrim = null
	open_id = &""
	drop_t = 0.0
	drop_dir = 0
	_set_books_open(false)
	_make_dock()


func _set_books_open(on: bool) -> void:
	var v: Object = view_of.call() if view_of.is_valid() else null
	if v != null and "books_open" in v:
		v.set("books_open", on and open_id != &"")


func _screen() -> String:
	return gs.c.screen if gs != null else ""


func _typing() -> bool:
	return get_viewport() != null and get_viewport().gui_get_focus_owner() is LineEdit


func _input(e: InputEvent) -> void:
	if gs == null or not visible:
		return
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and not _typing():
		_key(k)
		return
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		var f: PackedStringArray = _found(mb.global_position)
		if f.size() == 2 and lookup(f[0], f[1]):
			get_viewport().set_input_as_handled()


func _key(k: InputEventKey) -> void:
	if k.ctrl_pressed or k.alt_pressed or k.meta_pressed:
		return
	if k.keycode == KEY_R or k.keycode == KEY_V:
		if open_id == &"" and _modal_up():
			return  # a menu or a confirm is up: its own keys answer (the pause menu's ABANDON, a confirm's yes)
		var which: StringName = ROSTER if k.keycode == KEY_R else ARCHIVE
		if open_id == which:
			close_book()
		elif open_id == &"":
			_open(which)
		else:
			return
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_ESCAPE and open_id == ARCHIVE:
		close_book()
		get_viewport().set_input_as_handled()


## True while the pause menu, the quit dialog or any confirm dialog is up (the dock's keys rest).
func _modal_up() -> bool:
	if blocked_of.is_valid() and bool(blocked_of.call()):
		return true
	for n in get_tree().root.find_children("*", "ConfirmDialog", true, false):
		if (n as Control).is_visible_in_tree() and not n.is_queued_for_deletion():
			return true
	return false


## [kind, id] under the global point `g`: the tagged control the mouse is on, else the screen's own seam (a wedge, a raid unit).
func _found(g: Vector2) -> PackedStringArray:
	var v: Object = view_of.call() if view_of.is_valid() else null
	if v != null:
		var h: Variant = v.get("held")
		if (h is int and int(h) >= 0) or (h is String and String(h) != ""):
			return PackedStringArray()  # a held sticker / unit: a right-click puts it back
	var hov: Control = get_viewport().gui_get_hovered_control()
	if hov != null:
		var f: PackedStringArray = ArchiveLookup.find(hov)
		if f.size() == 2:
			return f
	if v != null and v.has_method("lookup_at"):
		return v.call("lookup_at", g) as PackedStringArray
	return PackedStringArray()
