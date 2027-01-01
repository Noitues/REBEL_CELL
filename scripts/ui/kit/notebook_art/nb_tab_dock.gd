class_name NbTabDock
extends Control
## DOCK3: the whole index-tab dock as one node: the real closed comp notebook (ClosedNotebook: the sticker-bombed cover) parked just off the
## top-right edge and turned sideways, only its thin black-marbled edge (NotebookCover.marble_texture) showing above the two index tabs
## (NbIndexTab), which are fixed to the book's right edge. `set_pose(t)` poses everything at open progress `t` in 0..1 (0 parked, 1 open):
## the book DROPS from the corner, TURNS upright with the tabs turning with it, then its cover FLIPS open over the spine into the open
## spread (phases overlap, `NbTabSlide.DROP_SPAN / TURN_SPAN / FLIP_SPAN`, so the motion never stops between them). `open()` / `close()`
## play it (close is the exact reverse); with motion off or headless the end state is set at once. The tabs are never moved relative to
## the book: they live in the book's frame, so the turn carries them. The open spread's pages come from `spread` (a texture of the open
## book at its rest rect, or empty: plain paper); the host swaps in its real open book when `opened` is emitted. Look only: nothing
## here changes game state; a press on a tab emits `tab_pressed(slot)`.
## Reuses ClosedNotebook, NotebookCover marble and NbIndexTab; the flip is a hinge about the spine (the cover squashes about its left
## edge and its inside becomes the left page), not FxNotebookOpen, which plays its own timeline from stills and cannot be scrubbed by t.

signal tab_pressed(slot: int)
signal opened
signal closed

## The full open and close time in seconds (build moves it to ui_motion.tres when it wires the dock).
const OPEN_S := 1.1
## The cover's shade at the flip's edge-on moment, and the page paper when no spread texture is set.
const FLIP_SHADE := 0.45

## The screen the dock lays out for (px) and the open spread's rest rect on it.
var screen: Vector2 = Vector2(1920.0, 1080.0)
var rest: Rect2 = Rect2()
## The open spread's picture at `rest` size (optional).
var spread: Texture2D = null:
	set(v):
		spread = v
		_pages.queue_redraw()
var t: float = 0.0
var slot: int = 0
var tabs: Array[NbIndexTab] = []
var cover: ClosedNotebook = null

## The clip: everything of the dock is cut at the HUD bar's lower edge (the book comes out from under the bar).
var _clip: Control = Control.new()
var _frame: Node2D = Node2D.new()
var _pages: _Pages = _Pages.new()
## The marbled edge band, above the cover.
var _edge: _Pages = _Pages.new()
var _tween: Tween = null
var _marble: Texture2D = null


## The page layer (the right page, the flipping left page, the marbled edge band): painted in the book's frame.
class _Pages extends Node2D:
	var dock: NbTabDock = null
	var edge: bool = false

	func _draw() -> void:
		if dock == null:
			return
		if edge:
			dock._paint_edge(self)
		else:
			dock._paint_pages(self)


func _init(p_screen: Vector2 = Vector2(1920.0, 1080.0), p_rest: Rect2 = Rect2()) -> void:
	name = "NbTabDock"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen = p_screen
	rest = p_rest if p_rest.size.x > 0.0 else NbTabSlide.book_rest(p_screen)
	size = screen
	_clip.position = Vector2(0.0, NbTabSlide.TOP_INSET)
	_clip.size = Vector2(screen.x, screen.y - NbTabSlide.TOP_INSET)
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)
	_clip.add_child(_frame)
	_pages.dock = self
	_edge.dock = self
	_edge.edge = true
	for i in NbTabSlide.TABS.size():
		var tab := NbIndexTab.new(i)
		_frame.add_child(tab)
		tabs.append(tab)
		var k: int = i
		tab.pressed.connect(func() -> void: tab_pressed.emit(k))
		tab.mouse_entered.connect(_place_tabs)
		tab.mouse_exited.connect(_place_tabs)
	_frame.add_child(_pages)
	_build_cover()
	_place_tabs()
	set_pose(0.0)


## Which tab's book the cover shows (0 ROSTER, 1 ARCHIVE).
func set_slot(p_slot: int) -> void:
	if p_slot == slot:
		return
	slot = p_slot
	_build_cover()
	set_pose(t)


func _build_cover() -> void:
	if cover != null:
		cover.queue_free()
		_frame.remove_child(cover)
	var archive: bool = slot == 1
	var word: String = String(NbTabSlide.TABS[slot]["word"])
	cover = ClosedNotebook.new(word, NotebookCoverArt.STYLE_ARCHIVE if archive else NotebookCoverArt.STYLE_ROSTER)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.focus_mode = Control.FOCUS_NONE
	cover.rotation = 0.0
	var cs: Vector2 = NbTabSlide.closed_rest(rest).size
	cover.fit(cs, 1.0)
	cover.pivot_offset = Vector2(0.0, cs.y * 0.5)  # the hinge: its left edge, the spine
	cover.position = -cs
	_frame.add_child(cover)
	if _edge.get_parent() != null:
		_frame.remove_child(_edge)
	_frame.add_child(_edge)  # re-added last: the edge band is above the cover
	_frame.move_child(_edge, _frame.get_child_count() - 1)
	_marble = NotebookCover.marble_texture(NotebookCover.seed_for(word, archive))


## The tabs sit in the book's frame: parked, a tab's rect on screen is `NbTabSlide.tab_rect`; its local place follows from the parked pose
## (the book turned 90 degrees about its corner), and the tab is counter-turned so the pair reads upright when the book is parked.
func _place_tabs() -> void:
	var pose: Dictionary = NbTabSlide.book_pose(screen, 0.0, NbTabSlide.closed_rest(rest))
	var piv: Vector2 = pose["pivot"]
	var turn: float = float(pose["rot"])
	for i in tabs.size():
		var r: Rect2 = NbTabSlide.tab_rect(i, screen, 0.0, tabs[i].hot)
		tabs[i].position = (r.position - piv).rotated(-turn)
		tabs[i].rotation = -turn


## Poses the book, the tabs and the edge at open progress `t` (clamped to 0..1).
func set_pose(p_t: float) -> void:
	t = clampf(p_t, 0.0, 1.0)
	var pose: Dictionary = NbTabSlide.book_pose(screen, t, NbTabSlide.closed_rest(rest))
	_frame.position = (pose["pivot"] as Vector2) - Vector2(0.0, NbTabSlide.TOP_INSET)
	_frame.rotation = pose["rot"]
	var a: float = NbTabSlide.flip_angle(t)
	var c: float = cos(a)
	cover.visible = c > 0.01
	cover.scale = Vector2(maxf(c, 0.0), 1.0)
	_edge.queue_redraw()
	_pages.queue_redraw()


## The end state at once (open: t = 1; closed: t = 0).
func skip_to(open_state: bool) -> void:
	_kill_tween()
	set_pose(1.0 if open_state else 0.0)
	(opened if open_state else closed).emit()


## Opens: the full drop, turn and flip. With motion off or headless it ends open at once.
func open() -> void:
	_run(1.0)


## Closes: the exact reverse of `open`.
func close() -> void:
	_run(0.0)


func _run(target: float) -> void:
	_kill_tween()
	if _instant() or not is_inside_tree():
		set_pose(target)
		(opened if target >= 1.0 else closed).emit()
		return
	var dur: float = OPEN_S * absf(target - t)
	_tween = create_tween()
	_tween.tween_method(set_pose, t, target, maxf(dur, 0.001))
	_tween.tween_callback(func() -> void: (opened if target >= 1.0 else closed).emit())


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


## True when the motion is not played: headless, or the player reduced motion / effects.
static func _instant() -> bool:
	return DisplayServer.get_name() == "headless" or Settings.reduce_motion or Settings.reduce_effects


## The page layer, in the book's frame (local origin = the closed book's bottom-right corner; the closed book spans (-w, -h)..(0, 0), the
## spine is its left edge x = -w, the left page lies at x < -w).
func _paint_pages(c: Node2D) -> void:
	var cs: Vector2 = NbTabSlide.closed_rest(rest).size
	var a: float = NbTabSlide.flip_angle(t)
	var cosa: float = cos(a)
	if a > 0.0:
		_page(c, Rect2(Vector2(-cs.x, -cs.y), cs), 1)  # the right page, uncovered as the cover lifts
	if cosa < 0.0:
		var w: float = cs.x * -cosa  # the cover's inside, swung over the spine: it is the left page, foreshortened
		var shade: float = FLIP_SHADE * (1.0 - absf(cosa))
		_page(c, Rect2(Vector2(-cs.x - w, -cs.y), Vector2(w, cs.y)), 0)
		if shade > 0.0:
			c.draw_rect(Rect2(Vector2(-cs.x - w, -cs.y), Vector2(w, cs.y)), Color(Palette.INK, shade))
	elif a > 0.0:
		c.draw_rect(Rect2(Vector2(-cs.x, -cs.y), cs), Color(Palette.INK, FLIP_SHADE * 0.5 * sin(a)))  # shade on the right page under the lifting cover


## The black marbled edge: the band along the book's right edge (what shows above the tabs when parked); it turns with the cover.
func _paint_edge(c: Node2D) -> void:
	var cs: Vector2 = NbTabSlide.closed_rest(rest).size
	var cosa: float = cos(NbTabSlide.flip_angle(t))
	if cosa <= 0.01 or _marble == null:
		return
	var e: float = NbTabSlide.EDGE_PEEK * cosa
	var band := Rect2(Vector2(-cs.x + (cs.x - NbTabSlide.EDGE_PEEK) * cosa, -cs.y), Vector2(e, cs.y))
	c.draw_texture_rect(_marble, band, false)
	c.draw_rect(band, Color(Palette.INK, 0.8), false, 2.0)


## One page (`which` 0 left, 1 right) into `r` (frame px): the spread picture's half, else plain paper with a ruled look.
func _page(c: Node2D, r: Rect2, which: int) -> void:
	if spread != null:
		var ts: Vector2 = spread.get_size()
		var half := Vector2(ts.x * 0.5, ts.y)
		c.draw_texture_rect_region(spread, r, Rect2(Vector2(half.x * float(which), 0.0), half))
		return
	c.draw_rect(r, Palette.PAPER)
	var y: float = r.position.y + 28.0
	while y < r.end.y - 8.0:
		c.draw_line(Vector2(r.position.x + 6.0, y), Vector2(r.end.x - 6.0, y), Color(Palette.NET_CYAN, 0.25), 1.0)
		y += 28.0
