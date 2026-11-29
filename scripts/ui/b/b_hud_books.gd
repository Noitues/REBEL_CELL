class_name BHudBooks
extends Control
## PHB1 (designer 2026-11-28): the HUD notebook dock. DOCK2 / PHB5 (designer 2026-11-29): the dock is two overlapping index tabs (NbIndexTab:
## R = ROSTER, V = ARCHIVE) at the kit's fixed top-right anchor on every Campaign B screen (no per-screen avoid, no reserve strip). A click
## on a tab or R / V opens its book: the notebook drops from the top right and turns upright (`NbTabSlide.book_pose`, t 0 -> 1), then opens
## through the notebook stage (NotebookStage + the cover-open effect); ESC or the same key / tab closes it (the fold, then the drop in
## reverse). Motion off or headless: the end state at once; MotionSkip lands it. The
## ARCHIVE's sections are in BDossierScreen (embedded). A right-click on anything tagged `ArchiveLookup` (a sticker, implant, weapon,
## trait, operative, enemy wedge, raid unit) opens the ARCHIVE on its entry page. While a book is open the raid playback waits
## (`books_open` on the view). A view: it changes no state; the ROSTER's crew moves go up as `intent`.
##
## PHB2 (designer 2026-11-29): R opens / closes the ROSTER and V the ARCHIVE on every screen (Tab and Ctrl+Tab no longer do: the fight
## and the raid keep Tab for themselves). The raid playback's HOLO / CITY toggle moved from V to C.

signal intent(move: String)

const WORD_SCALE := 1.0
const SCRIM_A := 0.6
const ROSTER := &"roster"
const ARCHIVE := &"archive"

var gs: BCampaignSession = null
## What the dock asks the host: the screen's view (for the look-up seam and `books_open`) and the open overlay's blocking (a menu, a dialog).
var view_of: Callable = Callable()
var blocked_of: Callable = Callable()
## The open book (ROSTER / ARCHIVE; &"" none) and its parts.
var open_id: StringName = &""
var tabs: Array[NbIndexTab] = []
## The drop of the notebook: its progress (0 = parked off screen at the corner, 1 = upright at its open rect), the way it is going
## (+1 dropping in, -1 going back up, 0 at rest) and the open rect it ends on (this control's px).
var drop_t: float = 0.0
var drop_dir: int = 0
var _rest: Rect2 = Rect2()
var stage: NotebookStage = null
var content: Control = null
var dossier: BDossierScreen = null
var roster: BRosterBook = null
var _scrim: ColorRect = null


func _init() -> void:
	name = "HudBooks"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in NbTabSlide.TABS.size():
		var tab := NbIndexTab.new(i)
		tab.pressed.connect(_tab_pressed.bind(i))
		add_child(tab)
		tabs.append(tab)
	set_process(true)
	MotionSkip.register(self)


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
	if not visible:
		return
	if drop_dir != 0:
		var secs: float = Motion.seconds(NotebookOpenMotion.SLIDE_ID) if Motion.live(NotebookOpenMotion.SLIDE_ID) else 0.0
		_drop_to(drop_t + float(drop_dir) * (delta / secs if secs > 0.0 else 1.0))
	_layout()


## Places the two tabs at the kit's fixed anchor (a hovered one is pulled out while no book is open).
func _layout() -> void:
	if tabs.is_empty() or size.x < 1.0:
		return
	for i in tabs.size():
		var tab: NbIndexTab = tabs[i]
		tab.position = NbTabSlide.tab_rect(i, size, 0.0, tab.hot and open_id == &"").position


## The drop at progress `t` (clamped): poses the cover about its bottom-right corner (`NbTabSlide.book_pose`); reaching 1 hands the book
## to the stage to open, reaching 0 (going up) ends the close.
func _drop_to(t: float) -> void:
	if stage == null or not is_instance_valid(stage) or stage.cover == null:
		drop_dir = 0
		return
	drop_t = clampf(t, 0.0, 1.0)
	var cover: ClosedNotebook = stage.cover
	_pose_book(cover, drop_t)
	if drop_dir > 0 and drop_t >= 1.0:
		drop_dir = 0
		cover.rotation = 0.0
		cover.pivot_offset = Vector2.ZERO
		cover.position = _rest.position
		stage.open()
	elif drop_dir < 0 and drop_t <= 0.0:
		drop_dir = 0
		_finish_close()


## The ONE place the notebook's drop pose is applied (the seam for the art call that will carry the tabs with the book, DOCK3): the
## cover posed about its bottom-right corner by `NbTabSlide.book_pose` at progress `t`.
func _pose_book(cover: ClosedNotebook, t: float) -> void:
	var pose: Dictionary = NbTabSlide.book_pose(size, t, _rest)
	cover.pivot_offset = cover.size
	cover.rotation = float(pose["rot"])
	cover.position = (pose["pivot"] as Vector2) - cover.size
	cover.visible = true


## MotionSkip: the drop is running.
func motion_running() -> bool:
	return drop_dir != 0


## MotionSkip: the drop ends at once (the book stands open, or is gone).
func complete_motion() -> void:
	if drop_dir != 0:
		_drop_to(1.0 if drop_dir > 0 else 0.0)


func _raise_tabs() -> void:
	for t in tabs:
		move_child(t, get_child_count() - 1)


## Call Down: the session the books read (null on the title screen: the dock hides).
func set_session(p_gs: BCampaignSession) -> void:
	if gs != p_gs and open_id != &"":
		close_now()
	gs = p_gs
	visible = gs != null
	_layout()


func is_open() -> bool:
	return open_id != &""


## Opens the ROSTER (the crew page) through the stage; false when a book is open already or there is no session.
func open_roster() -> bool:
	return _open(ROSTER)


## Opens the ARCHIVE (FILES, its last section) through the stage; `entry` = [kind, id] opens that entry's page.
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
	var cover := ClosedNotebook.new(tr("ROSTER") if which == ROSTER else tr("ARCHIVE"), NotebookCoverArt.STYLE_ROSTER if which == ROSTER else NotebookCoverArt.STYLE_ARCHIVE)
	var csz: Vector2 = NbTabSlide.book_size(size)
	cover.fit(csz, WORD_SCALE)
	cover.rotation_degrees = 0.0
	cover.pivot_offset = Vector2.ZERO
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.focus_mode = Control.FOCUS_NONE
	stage = NotebookStage.new()
	stage.attach(cover, content, NotebookStage.style_of(ROSTER if which == ROSTER else ARCHIVE), Rect2(Vector2.ZERO, csz), Rect2())
	stage.opened.connect(_set_books_open.bind(true))
	stage.closed.connect(_folded)
	add_child(stage)
	cover.visible = false  # shown by the first drop pose
	_raise_tabs()
	_set_books_open(true)
	(func() -> void:
		if stage == null or not is_instance_valid(stage) or content == null:
			return
		var sp: Rect2 = _book_rect()
		stage.spread_rect = sp
		_rest = Rect2(sp.position + (sp.size - cover.size) * 0.5, cover.size)
		stage.park = _rest
		stage.home = _rest
		drop_dir = 1
		_drop_to(0.0)
		if not Motion.live(NotebookOpenMotion.SLIDE_ID):
			_drop_to(1.0)).call_deferred()
	return true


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


## Closes the open book: the fold through the stage, then the drop in reverse; no-op when none is open. Pressed while the book is
## still dropping in, it lands first.
func close_book() -> void:
	if open_id == &"" or stage == null or not is_instance_valid(stage) or drop_dir < 0:
		return
	if drop_dir > 0:
		complete_motion()
	if stage.state == NotebookStage.State.OPEN:
		if open_id == ROSTER and roster != null:
			stage.content = roster.stage_node()
		stage.close()
	elif stage.moving():
		stage.skip()
		close_book()


## Closes it at once (a lookup from another book, a new session).
func close_now() -> void:
	if open_id == &"":
		return
	drop_dir = 0
	_finish_close()


## The stage folded the book shut: the notebook goes back up to the corner.
func _folded() -> void:
	if _scrim != null and is_instance_valid(_scrim):
		_scrim.queue_free()
		_scrim = null
	drop_dir = -1
	if not Motion.live(NotebookOpenMotion.SLIDE_ID):
		_drop_to(0.0)


func _finish_close() -> void:
	for n in [stage, content, _scrim]:
		if n != null and is_instance_valid(n):
			remove_child(n)
			(n as Node).queue_free()
	stage = null
	content = null
	dossier = null
	roster = null
	_scrim = null
	open_id = &""
	drop_t = 0.0
	drop_dir = 0
	_set_books_open(false)
	_layout()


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
