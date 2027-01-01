extends Node
## FX5-3 lab (ART-FX1, designer notes #126-#128): films notebook_open's page turns LEFT and RIGHT on the real splayed
## spreads of a seeded campaign, through the seam build calls (FxESeams.still / FxESeams.turn): the HQ ARCHIVE
## (BDossierScreen: a spread forward and back = page_turn, a kind tab forward and back = archive_tab) and the map's
## ROSTER (BRosterBook: the crew page to an operative's spread and back = page_turn then sheet_back). Each clip plays its
## turns at real speed, then one again at a quarter speed (scrubbed with `seek`) so the bend reads.
## Frames go to <out>/<clip>/f_NNNN.jpg with <out>/<clip>/segments.txt (first frame, label per line);
## fx5_turn_capture.py makes the review WebPs. Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1280x720 --fixed-fps 60 \
##       res://tools/art_pipeline/fx_lab/families/fx5_turn_lab.tscn -- --out=<dir> [--seed=7]
## Dev tooling: no player text.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const FPS := 60.0
const SLOW := 0.25
const PAD := 8
const HOLD := 18
const MAP_SETTLE := 90
const OPEN_SETTLE := 40
const LOAD_FRAMES := 3600

var out_dir: String = "user://fx5_turn_lab"
var campaign_seed: int = 7
var game: BGame = null
var _i: int = 0
var _segs: PackedStringArray = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(dir: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % _i), 0.9)
	_i += 1


func _clip(name: String) -> String:
	var d: String = out_dir.path_join(name)
	DirAccess.make_dir_recursive_absolute(d)
	for f in DirAccess.get_files_at(d):
		DirAccess.remove_absolute(d.path_join(f))
	_i = 0
	_segs = PackedStringArray()
	return d


func _seg(label: String) -> void:
	_segs.append("%d\t%s" % [_i, label])


func _end_clip(d: String) -> void:
	var f := FileAccess.open(d.path_join("segments.txt"), FileAccess.WRITE)
	f.store_string("\n".join(_segs) + "\n")
	f.close()


func _hold(d: String, n: int) -> void:
	for k in n:
		await get_tree().process_frame
		await _snap(d)


## `host`-px rects of `book`'s two pages.
func _rects(host: Control, book: NotebookBook) -> Array[Rect2]:
	return FxESeams.page_rects(host, book)


## One turn: the still, `change` (rebuilds the book), the turn on `host` over the rebuilt book; filmed at real speed, or
## at SLOW (scrubbed) when `slow`.
func _turn(d: String, host: Control, ev: StringName, dir: int, change: Callable, book_of: Callable, slow: bool) -> void:
	var old: Texture2D = FxESeams.still(host)
	var before: Array[Node] = host.get_children()
	change.call()
	# with the seam patch (FX5_3_seams.patch) in the tree the view turns its own page; else the lab calls the seam
	var p: FxNotebookOpen = null
	for ch in host.get_children():
		if ch is FxNotebookOpen and not before.has(ch) and not ch.is_queued_for_deletion():
			p = ch
	var via: String = "view"
	if p == null:
		var rs: Array[Rect2] = _rects(host, book_of.call())
		p = FxESeams.turn(host, ev, dir, old, rs[0], rs[1], 5)
		via = "lab"
	print("FX5_TURN %s dir %d via %s" % [ev, dir, via])
	if p == null:
		push_error("FX5_TURN no player for %s" % ev)
		return
	var total: float = p.total()
	if slow:
		p.set_process(false)
		var at: float = 0.0
		while at < total:
			p.seek(at)
			await _snap(d)
			at += SLOW / FPS
		p.complete_motion()
	else:
		while is_instance_valid(p) and p.motion_running():
			await _snap(d)
			await get_tree().process_frame
	print("FX5_TURN %s dir %d %d ms" % [ev, dir, roundi(total * 1000.0)])


func _run() -> void:
	Motion.force_live = true
	game.new_campaign(campaign_seed)
	for i in LOAD_FRAMES:
		if game.gs != null:
			break
		await get_tree().process_frame
	await _frames(10)
	var gs: BCampaignSession = game.gs
	for step in 400:
		if gs.c.screen == BCampaignState.SCREEN_MAP:
			break
		var m0: String = Driver.next_move(gs)
		if m0 == "" or not bool(gs.move(m0)["ok"]):
			break
	game.refresh()
	await _frames(MAP_SETTLE)
	await _archive()
	await _roster(gs)
	print("FX5_TURN_LAB done")
	await _frames(5)
	get_tree().quit()


func _archive() -> void:
	game.open_workshop(BWorkshopScreen.TAB_DOSSIER)
	await _frames(OPEN_SETTLE)
	var ws: BDossierScreen = game.overlay as BDossierScreen
	if ws == null:
		push_error("FX5_TURN no archive")
		return
	var bk: Callable = func() -> NotebookBook: return ws._book
	# the kind with the most spreads, for the spread turns
	var many: String = BDossierScreen.KINDS[0]
	for k in BDossierScreen.KINDS:
		if ws.spreads(k) > ws.spreads(many):
			many = k
	ws.show_kind(many)
	await _frames(OPEN_SETTLE)
	for pass_ in [["page_turn_left", -1], ["page_turn_right", 1]]:
		var d: String = _clip(pass_[0])
		var dir: int = pass_[1]
		var there: int = 1 if dir < 0 else 0
		var back_: int = 0 if dir < 0 else 1
		if dir > 0:
			ws.turn_to(1)
			await _frames(OPEN_SETTLE)
		_seg("REAL SPEED")
		await _hold(d, PAD)
		await _turn(d, ws, &"page_turn", dir, func() -> void: ws.turn_to(there), bk, false)
		await _hold(d, HOLD)
		ws.turn_to(back_)
		await _frames(OPEN_SETTLE)
		_seg("1/4 SPEED")
		await _hold(d, 2)
		await _turn(d, ws, &"page_turn", dir, func() -> void: ws.turn_to(there), bk, true)
		await _hold(d, HOLD)
		_end_clip(d)
		ws.turn_to(0)
		await _frames(OPEN_SETTLE)
	# the kind tabs: forward (left) and back (right) at real speed, then forward slowed
	var d2: String = _clip("archive_tab")
	ws.show_kind(BDossierScreen.KINDS[0])
	await _frames(OPEN_SETTLE)
	_seg("REAL SPEED: TAB FORWARD, TAB BACK")
	await _hold(d2, PAD)
	await _turn(d2, ws, &"archive_tab", -1, func() -> void: ws.show_kind(BDossierScreen.KINDS[1]), bk, false)
	await _hold(d2, HOLD)
	await _turn(d2, ws, &"archive_tab", 1, func() -> void: ws.show_kind(BDossierScreen.KINDS[0]), bk, false)
	await _hold(d2, HOLD)
	_seg("1/4 SPEED: TAB FORWARD")
	await _turn(d2, ws, &"archive_tab", -1, func() -> void: ws.show_kind(BDossierScreen.KINDS[1]), bk, true)
	await _hold(d2, HOLD)
	_end_clip(d2)
	ws.closed.emit()
	await _frames(OPEN_SETTLE)


func _roster(gs: BCampaignSession) -> void:
	var mv: Control = game.view
	if mv == null or gs.c.crew.is_empty():
		push_error("FX5_TURN no roster")
		return
	mv.call("open_roster")
	await _frames(OPEN_SETTLE)
	var book: BRosterBook = mv.get("_roster") as BRosterBook
	var bk: Callable = func() -> NotebookBook: return book._book
	var id: int = (gs.c.crew[0] as BOperativeState).id
	var d: String = _clip("sheet_back")
	_seg("REAL SPEED: OPEN A FILE, BACK")
	await _hold(d, PAD)
	await _turn(d, book, &"page_turn", -1, func() -> void: book.open_op(id), bk, false)
	await _hold(d, HOLD)
	await _turn(d, book, &"sheet_back", 1, func() -> void: book.back(), bk, false)
	await _hold(d, HOLD)
	book.open_op(id)
	await _frames(OPEN_SETTLE)
	_seg("1/4 SPEED: BACK")
	await _hold(d, 2)
	await _turn(d, book, &"sheet_back", 1, func() -> void: book.back(), bk, true)
	await _hold(d, HOLD)
	_end_clip(d)
	mv.call("close_roster")
