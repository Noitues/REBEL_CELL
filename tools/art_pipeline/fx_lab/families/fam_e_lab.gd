extends Node
## FX2-E lab (ART-FX1 FX2): films batch E's three families, every option, on the real map of a seeded campaign (the
## real BGame, its map view, a real ToastNote and HudDialogPanel, the real ClosedNotebook ROSTER cover and the real
## BRosterBook spread as the notebook's stills):
##   panel_drop     a toast note, then the abandon dialog, arriving (one clip per option);
##   notebook_open  the ROSTER book parked at the screen's foot slides up, parks, flips open (the real spread shows
##                  at the end), holds, then closes (the same backwards);
##   moment_outcome HELD in acid, then (a new screen) LOST in magenta, screen-wide over the map.
## Each is filmed on a fixed clock into <out>/<family>/<variant>/f_NNNN.jpg; fam_e_capture.py makes the sheets.
## Windowed only, `--fixed-fps 30`:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1280x720 --fixed-fps 30 \
##       res://tools/art_pipeline/fx_lab/families/fam_e_lab.tscn -- --out=<dir> [--seed=7] [--only=<family>]
## Dev tooling: no player text beyond the game's own keys.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const FPS := 30.0
const PAD_PRE := 4
const PAD_POST := 6
const MAP_SETTLE := 120
const LOAD_FRAMES := 3600
const VARIANTS: Array[StringName] = [&"A", &"B", &"C"]
## The notebook: one page of the spread (the parked book is one page), how much of it shows when parked, the hold open.
const PAGE := Vector2(540.0, 576.0)
const PARK_SHOW := 210.0
const OPEN_HOLD := 12
const MOMENT_GAP := 6

var out_dir: String = "user://fam_e_lab"
var campaign_seed: int = 7
var only: String = ""
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
		elif a.begins_with("--only="):
			only = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(dir: String, i: int) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % i), 0.9)


func _dir(fam: String, v: StringName) -> String:
	var d: String = out_dir.path_join(fam).path_join(String(v))
	DirAccess.make_dir_recursive_absolute(d)
	for f in DirAccess.get_files_at(d):
		DirAccess.remove_absolute(d.path_join(f))
	return d


## Films `seconds` after `trigger` (called after PAD_PRE frames) into `dir`, numbering on from `from`; returns the
## next frame number.
func _film(dir: String, from: int, seconds: float, trigger: Callable) -> int:
	var n: int = PAD_PRE + ceili(seconds * FPS) + PAD_POST
	var i: int = from
	for k in n:
		await get_tree().process_frame
		if k == PAD_PRE:
			trigger.call()
		await _snap(dir, i)
		i += 1
	return i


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
	if only == "" or only == "panel_drop":
		await _panel_drop()
	if only == "" or only == "notebook_open":
		await _notebook_open(gs)
	if only == "" or only == "moment_outcome":
		await _moment_outcome()
	print("FAM_E_LAB done")
	await _frames(5)
	get_tree().quit()


# --- panel_drop -------------------------------------------------------------------------------------------------

func _panel_drop() -> void:
	var view: Control = game.view
	for v in VARIANTS:
		var dir: String = _dir("panel_drop", v)
		var budget: float = Motion.seconds(FxPanelDrop.options().option(v).budget_motion)
		var state: Dictionary = {}
		var i: int = await _film(dir, 0, budget, func() -> void:
			var t: ToastNote = ToastNote.show_on(view, tr("SAVED"))
			t._place()
			state["toast"] = t
			FxPanelDrop.play(view, {"target": t, "seed": 11, "side": 1}, v))
		await _frames(8)
		var holder := Control.new()
		holder.name = "LabDialogHolder"
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.set_anchors_preset(Control.PRESET_FULL_RECT)
		view.add_child(holder)
		var dlg := HudDialogPanel.new(tr("ABANDON CAMPAIGN"), true)
		var lb := Label.new()
		lb.text = tr("CANNOT UNDO")
		dlg.body.add_child(lb)
		dlg.custom_minimum_size = Vector2(420.0, 170.0)
		dlg.visible = false
		holder.add_child(dlg)
		await _frames(2)
		dlg.size = dlg.get_combined_minimum_size()
		dlg.position = (view.size - dlg.size) * 0.5
		i = await _film(dir, i, budget, func() -> void:
			dlg.visible = true
			FxPanelDrop.play(view, {"target": dlg, "seed": 23}, v))
		holder.queue_free()
		if state.get("toast") != null and is_instance_valid(state["toast"]):
			(state["toast"] as Node).queue_free()
		print("FAM_E_LAB panel_drop %s frames=%d" % [v, i])
		await _frames(10)


# --- notebook_open ----------------------------------------------------------------------------------------------

## A still host: a SubViewport with a transparent background holding `c` at `sz`.
func _still(c: Control, sz: Vector2) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(sz)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	vp.add_child(c)
	return vp


func _notebook_open(gs: BCampaignSession) -> void:
	var view: Control = game.view
	var nb := ClosedNotebook.new(tr("ROSTER"))
	nb.fit(PAGE, 1.6)
	nb.rotation_degrees = 0.0
	nb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cover_vp: SubViewport = _still(nb, PAGE)
	var book := BRosterBook.new().setup(gs, -1)
	var spread_sz := Vector2(BRosterBook.BOOK_W, BRosterBook.BOOK_H)
	var book_vp: SubViewport = _still(book, spread_sz)
	await _frames(20)
	var cover: Texture2D = cover_vp.get_texture()
	var whole: Texture2D = book_vp.get_texture()
	var pl := AtlasTexture.new()
	pl.atlas = whole
	pl.region = Rect2(Vector2.ZERO, Vector2(spread_sz.x * 0.5, spread_sz.y))
	var pr := AtlasTexture.new()
	pr.atlas = whole
	pr.region = Rect2(Vector2(spread_sz.x * 0.5, 0.0), Vector2(spread_sz.x * 0.5, spread_sz.y))
	var vs: Vector2 = view.size
	var spread := Rect2((vs - spread_sz) * 0.5, spread_sz)
	var park := Rect2(Vector2((vs.x - PAGE.x) * 0.5, vs.y - PARK_SHOW), PAGE)
	# the parked book and the open one on screen (the real pieces the player stands in for while it plays)
	var parked := TextureRect.new()
	parked.texture = cover
	parked.position = park.position
	parked.size = park.size
	parked.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(parked)
	var open := TextureRect.new()
	open.texture = whole
	open.position = spread.position
	open.size = spread.size
	open.visible = false
	open.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(open)
	for v in VARIANTS:
		var dir: String = _dir("notebook_open", v)
		var o: FxEventData = FxNotebookOpen.options().option(v)
		var secs: float = float(FxFamilyPlayer.timeline(o, -1.0, FxNotebookOpen.BEATS)[&"total"])
		var ctx: Dictionary = {"seed": 5, "cover": cover, "page_l": pl, "page_r": pr, "park": park, "spread": spread}
		if v == &"B":
			# B ends on one page: the real spread's right-hand page, centred
			ctx["page_l"] = null
		parked.visible = true
		open.visible = false
		var i: int = await _film(dir, 0, secs, func() -> void:
			parked.visible = false
			var p: FxNotebookOpen = FxNotebookOpen.play(view, ctx, v)
			p.finished.connect(func() -> void: _show_open(open, pr, whole, spread, v == &"B")))
		for k in OPEN_HOLD:
			await get_tree().process_frame
			await _snap(dir, i)
			i += 1
		var cctx: Dictionary = ctx.duplicate()
		cctx["close"] = true
		i = await _film(dir, i, secs, func() -> void:
			open.visible = false
			var p: FxNotebookOpen = FxNotebookOpen.play(view, cctx, v)
			p.finished.connect(func() -> void: parked.visible = true))
		print("FAM_E_LAB notebook_open %s frames=%d" % [v, i])
		await _frames(6)
	parked.queue_free()
	open.queue_free()
	cover_vp.queue_free()
	book_vp.queue_free()


func _show_open(open: TextureRect, pr: Texture2D, whole: Texture2D, spread: Rect2, one_page: bool) -> void:
	open.visible = true
	if one_page:
		open.texture = pr
		open.size = Vector2(spread.size.x * 0.5, spread.size.y)
		open.position = spread.get_center() - open.size * 0.5
	else:
		open.texture = whole
		open.size = spread.size
		open.position = spread.position


# --- moment_outcome ---------------------------------------------------------------------------------------------

func _moment_outcome() -> void:
	var view: Control = game.view
	for v in VARIANTS:
		var dir: String = _dir("moment_outcome", v)
		var o: FxEventData = FxMomentOutcome.options().option(v)
		var secs: float = float(FxFamilyPlayer.timeline(o)[&"total"])
		FxMomentOutcome.clear_screen(view)
		var i: int = await _film(dir, 0, secs, func() -> void:
			FxMomentOutcome.play(view, {"seed": 3, "word": tr("HELD"), "color": Palette.CELL_ACID, "shake": view}, v))
		await _frames(MOMENT_GAP)
		FxMomentOutcome.clear_screen(view)  # the lab's new screen: a real view clears it when it is rebuilt
		i = await _film(dir, i, secs, func() -> void:
			FxMomentOutcome.play(view, {"seed": 9, "word": tr("LOST"), "color": Palette.CELL_PINK, "shake": view}, v))
		print("FAM_E_LAB moment_outcome %s frames=%d" % [v, i])
		await _frames(10)
