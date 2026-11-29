class_name BHudBooks
extends Control
## PHB1 (designer 2026-11-28): the HUD notebook dock. PHB4 (designer 2026-11-29): the dock is two index tabs (NbIndexTab, art/dock1: R =
## ROSTER, V = ARCHIVE) sticking out of the screen's right edge on every Campaign B screen, or the left edge where the right has no free
## band (`dock_avoid`, `NbTabSlide.stack_top`). A click on a tab or R / V opens its book through the notebook stage: the book slides in
## from the edge tab first (the tab rides the book's edge), then opens (NotebookStage + the cover-open effect); ESC or the same key / tab
## closes it. The
## ARCHIVE's sections are in BDossierScreen (embedded). A right-click on anything tagged `ArchiveLookup` (a sticker, implant, weapon,
## trait, operative, enemy wedge, raid unit) opens the ARCHIVE on its entry page. While a book is open the raid playback waits
## (`books_open` on the view). A view: it changes no state; the ROSTER's crew moves go up as `intent`.
##
## PHB2 (designer 2026-11-29): R opens / closes the ROSTER and V the ARCHIVE on every screen (Tab and Ctrl+Tab no longer do: the fight
## and the raid keep Tab for themselves). The raid playback's HOLO / CITY toggle moved from V to C.

signal intent(move: String)

const WORD_SCALE := 1.0
## Frames between two scans of the screen for the HUD panels the tabs keep clear of.
const SCAN_EVERY := 20
## A panel counts as an obstacle when it is smaller than these shares of the screen (a full-screen layer does not) and at least MIN_PANEL px.
const PANEL_MAX_K := Vector2(0.6, 0.9)
const MIN_PANEL := 24.0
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
## The dock's current layout: the edge it sits on (true = left), the avoid rects it was laid out against (screen px) and the strip the
## host should keep free when neither edge has a free band (`NbTabSlide.reserve_px`; 0 when it fits).
var edge_left: bool = false
var avoid: Array[Rect2] = []
var reserve: float = 0.0
var _scan_in: int = 0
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


func _tab_pressed(slot: int) -> void:
	var which: StringName = NbTabSlide.TABS[slot]["id"]
	if open_id == which:
		close_book()
	elif open_id == &"":
		_open(which)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_scan()
		_layout()


func _process(_delta: float) -> void:
	if not visible:
		return
	_scan_in -= 1
	if _scan_in <= 0 and open_id == &"":
		_scan()
	_layout()


## Call Down: the HUD panels' rects in this control's px the tabs keep clear of: the view's own `dock_avoid()` when it has one, else every
## visible, mouse-taking control of the screen (and its overlays) that is panel-sized and touches either edge strip.
func dock_avoid() -> Array[Rect2]:
	var v: Object = view_of.call() if view_of.is_valid() else null
	if v != null and v.has_method("dock_avoid"):
		var r: Array[Rect2] = []
		r.assign(v.call("dock_avoid"))
		return r
	var out: Array[Rect2] = []
	var root: Node = get_parent() if get_parent() != null else self
	var inv: Transform2D = get_global_transform().affine_inverse()
	var strip: float = NbTabSlide.TAB_SIZE.x
	for n in root.find_children("*", "Control", true, false):
		var c := n as Control
		if c == self or c.get_parent() == self or not c.is_visible_in_tree() or c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			continue
		var gr: Rect2 = inv * c.get_global_rect()
		if gr.size.x < MIN_PANEL or gr.size.y < MIN_PANEL or gr.size.x >= size.x * PANEL_MAX_K.x or gr.size.y >= size.y * PANEL_MAX_K.y:
			continue
		if gr.end.x > size.x - strip or gr.position.x < strip:
			out.append(gr)
	return out


func _scan() -> void:
	_scan_in = SCAN_EVERY
	if size.x < 1.0:
		return
	avoid = dock_avoid()
	if NbTabSlide.fits(size, avoid):
		edge_left = false
		reserve = 0.0
	elif NbTabSlide.fits(size, _mirror_all(avoid)):
		edge_left = true
		reserve = 0.0
	else:
		edge_left = false
		reserve = NbTabSlide.reserve_px()


## `r` flipped across the vertical centre line of the screen (the left edge laid out as the right edge).
func _mirror(r: Rect2) -> Rect2:
	return Rect2(Vector2(size.x - r.end.x, r.position.y), r.size)


func _mirror_all(rs: Array[Rect2]) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for r in rs:
		out.append(_mirror(r))
	return out


## The left edge (in the right-edge frame) of the open book's closed cover or pages: where the open slot's tab rides.
func _book_edge_x() -> float:
	var x: float = size.x
	if stage != null and is_instance_valid(stage) and stage.cover != null and stage.cover.visible:
		var cr := Rect2(stage.cover.position, stage.cover.size)
		x = minf(x, (_mirror(cr) if edge_left else cr).position.x)
	if content != null and is_instance_valid(content) and stage != null and is_instance_valid(stage) and stage.state != NotebookStage.State.PARKED:
		var br: Rect2 = _book_rect()
		x = minf(x, (_mirror(br) if edge_left else br).position.x)
	return x


## Places the tabs: parked (hover pulls one out), or riding the open book's edge. A left-edge dock is the right-edge layout mirrored.
func _layout() -> void:
	if tabs.is_empty() or size.x < 1.0:
		return
	var av: Array[Rect2] = _mirror_all(avoid) if edge_left else avoid
	var ride: float = _book_edge_x()
	for i in tabs.size():
		var tab: NbIndexTab = tabs[i]
		var which: StringName = NbTabSlide.TABS[i]["id"]
		var r: Rect2
		if open_id == which:
			r = NbTabSlide.tab_riding(i, size, ride, av)
		else:
			r = NbTabSlide.tab_rect(i, size, 0.0, tab.hot and open_id == &"", av)
		tab.mirrored = edge_left
		if edge_left:
			tab.scale = Vector2(-1.0, 1.0)  # mirrored art; NbIndexTab.mirrored keeps the letters readable
			tab.position = Vector2(size.x - r.position.x, r.position.y)
		else:
			tab.scale = Vector2.ONE
			tab.position = r.position


func _raise_tabs() -> void:
	for t in tabs:
		move_child(t, get_child_count() - 1)


## Call Down: the session the books read (null on the title screen: the dock hides).
func set_session(p_gs: BCampaignSession) -> void:
	if gs != p_gs and open_id != &"":
		close_now()
	gs = p_gs
	visible = gs != null
	_scan()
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
	stage.attach(cover, content, NotebookStage.style_of(ROSTER if which == ROSTER else ARCHIVE), Rect2(Vector2(-csz.x if edge_left else size.x, (size.y - csz.y) * 0.5), csz), Rect2())
	stage.opened.connect(_set_books_open.bind(true))
	stage.closed.connect(_finish_close)
	add_child(stage)
	_raise_tabs()
	_set_books_open(true)
	(func() -> void:
		if stage == null or not is_instance_valid(stage) or content == null:
			return
		var sp: Rect2 = _book_rect()
		stage.spread_rect = sp
		stage.park = Rect2(sp.position + (sp.size - cover.size) * 0.5, cover.size)
		stage.open()).call_deferred()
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


## Closes the open book through the stage (the fold and the slide home); no-op when none is open.
func close_book() -> void:
	if open_id == &"" or stage == null or not is_instance_valid(stage):
		return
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
	_finish_close()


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
