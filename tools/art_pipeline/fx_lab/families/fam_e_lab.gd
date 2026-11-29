extends Node
## FX3-E lab (ART-FX1 FX3): films every event of batch E's three families (panel_drop, notebook_open, moment_outcome)
## with the finalized default look, on the real map of a seeded campaign: a real ToastNote and HudDialogPanel for the
## panel events they are, stand-in pieces for the rest, the real ClosedNotebook covers and BRosterBook spread as the
## notebook's stills, the Moment over the map.
## Each event is filmed on a fixed clock into <out>/<family>/<event>/f_NNNN.jpg; fam_e_capture.py makes the GIFs and the
## manifest. Windowed only, `--fixed-fps 30`:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1280x720 --fixed-fps 30 \
##       res://tools/art_pipeline/fx_lab/families/fam_e_lab.tscn -- --out=<dir> [--seed=7] [--only=<family>]
## Dev tooling: no player text beyond the game's own keys.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const FPS := 30.0
const PAD_PRE := 4
const PAD_POST := 6
const MAP_SETTLE := 120
const LOAD_FRAMES := 3600
## The notebook: one page of the spread (the parked book is one page), how much of it shows when parked, the hold open.
const PAGE := Vector2(540.0, 576.0)
const PARK_SHOW := 210.0
const OPEN_HOLD := 12
const HOLD_AFTER := 6
const STAND_IN := Vector2(360.0, 120.0)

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


func _dir(fam: String, ev: StringName) -> String:
	var d: String = out_dir.path_join(fam).path_join(String(ev))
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


func _secs(o: FxEventData, beats: int = 1) -> float:
	return float(FxFamPrims.timeline(o, -1.0, beats)[&"total"])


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

## A paper stand-in piece of `sz` at `at` in the view holding `text` (the lab's piece for events with no real screen
## to film).
func _stand_in(view: Control, text: String, sz: Vector2, at: Vector2) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.PAPER
	sb.border_color = Palette.INK
	sb.set_border_width_all(2)
	pc.add_theme_stylebox_override(&"panel", sb)
	var lb := Label.new()
	lb.text = text
	lb.add_theme_color_override(&"font_color", Palette.INK)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pc.add_child(lb)
	pc.custom_minimum_size = sz
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(pc)
	pc.size = sz
	pc.position = at
	return pc


func _panel_drop() -> void:
	var view: Control = game.view
	var centre: Vector2 = (view.size - STAND_IN) * 0.5
	for ev in FxPanelDrop.options().event_names().slice(1):
		if ev == &"glass_panel":
			continue  # keeps today's glass_panel_enter: no drop, nothing to film
		var o: FxEventData = FxPanelDrop.options().event_or_default(ev)
		var dir: String = _dir("panel_drop", ev)
		var secs: float = _secs(o)
		var keep: Array[Node] = []
		var i: int = 0
		match ev:
			&"toast_note", &"hq_result_toast":
				i = await _film(dir, 0, secs, func() -> void:
					var t: ToastNote = ToastNote.show_on(view, tr("SAVED"))
					t._place()
					keep.append(t)
					FxPanelDrop.play(view, {"target": t, "seed": 11}, ev))
			&"menu_toggle", &"map_door":
				var holder := Control.new()
				holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
				holder.set_anchors_preset(Control.PRESET_FULL_RECT)
				view.add_child(holder)
				var scrim := ColorRect.new()
				scrim.color = Color(Palette.SHADOW, 0.45)
				scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
				scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
				scrim.modulate.a = 0.0 if ev == &"menu_toggle" else 1.0
				holder.add_child(scrim)
				# the real abandon dialog is a glass panel (it keeps glass_panel_enter): the tape drop is filmed on a paper slip
				var dlg := _stand_in(holder, tr("ABANDON CAMPAIGN") if ev == &"menu_toggle" else tr("MAP DOOR"), Vector2(420.0, 170.0), Vector2.ZERO)
				dlg.position = (view.size - dlg.size) * 0.5
				dlg.visible = false
				keep.append(holder)
				i = await _film(dir, 0, secs, func() -> void:
					dlg.visible = true
					FxPanelDrop.play(view, {"target": dlg, "seed": 23, "scrim": scrim if ev == &"menu_toggle" else null}, ev))
			&"map_beacon_pop":
				var b := _stand_in(view, "", Vector2(36.0, 36.0), view.size * 0.5)
				var sb: StyleBoxFlat = b.get_theme_stylebox(&"panel") as StyleBoxFlat
				sb.bg_color = Palette.CELL_PINK
				sb.set_corner_radius_all(18)
				b.visible = false
				keep.append(b)
				i = await _film(dir, 0, secs, func() -> void:
					b.visible = true
					FxPanelDrop.play(view, {"target": b, "seed": 5}, ev))
			_:
				var txt: String = {&"menu_open": "MENU", &"work_order_unfold": "WORK ORDER", &"rows_rise_in": "ROW 1   +50", &"sign_warmup": "MAINFRAME"}.get(ev, String(ev))
				var pc := _stand_in(view, tr(txt), STAND_IN, centre)
				pc.visible = false
				keep.append(pc)
				i = await _film(dir, 0, secs, func() -> void:
					pc.visible = true
					FxPanelDrop.play(view, {"target": pc, "seed": 7, "side": 1}, ev))
		for k in HOLD_AFTER:
			await get_tree().process_frame
			await _snap(dir, i)
			i += 1
		for n in keep:
			if is_instance_valid(n):
				n.queue_free()
		var real: String = "real" if ev in [&"toast_note", &"hq_result_toast"] else "lab"
		print("FAM_E_EVENT panel_drop %s %s %d %s" % [ev, o.tier, roundi(secs * 1000.0), real])
		await _frames(8)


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
	var book := BRosterBook.new().setup(gs, -1)
	var spread_sz := Vector2(BRosterBook.BOOK_W, BRosterBook.BOOK_H)
	var book_vp: SubViewport = _still(book, spread_sz)
	var covers: Dictionary = {}
	var vps: Array[SubViewport] = [book_vp]
	for title in ["ROSTER", "SLAP STACK", "ARCHIVE"]:
		var nb := ClosedNotebook.new(tr(title))
		nb.fit(PAGE, 1.6)
		nb.rotation_degrees = 0.0
		nb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var vp: SubViewport = _still(nb, PAGE)
		vps.append(vp)
		covers[title] = vp
	await _frames(20)
	var whole: Texture2D = book_vp.get_texture()
	var pl := AtlasTexture.new()
	pl.atlas = whole
	pl.region = Rect2(Vector2.ZERO, Vector2(spread_sz.x * 0.5, spread_sz.y))
	var pr := AtlasTexture.new()
	pr.atlas = whole
	pr.region = Rect2(Vector2(spread_sz.x * 0.5, 0.0), Vector2(spread_sz.x * 0.5, spread_sz.y))
	var vs: Vector2 = view.size
	var spread := Rect2((vs - spread_sz) * 0.5, spread_sz)
	var half := Rect2(spread.position + Vector2(spread_sz.x * 0.5, 0.0), Vector2(spread_sz.x * 0.5, spread_sz.y))
	var park := Rect2(Vector2((vs.x - PAGE.x) * 0.5, vs.y - PARK_SHOW), PAGE)
	var parked := TextureRect.new()
	parked.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(parked)
	var open := TextureRect.new()
	open.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(open)
	var which: Dictionary = {&"roster": "ROSTER", &"slap_stack": "SLAP STACK", &"archive_door": "ARCHIVE"}
	for ev in FxNotebookOpen.options().event_names().slice(1):
		var o: FxEventData = FxNotebookOpen.options().event_or_default(ev)
		var dir: String = _dir("notebook_open", ev)
		var beats: int = FxNotebookOpen.beats_of(o)
		var secs: float = _secs(o, beats)
		var ctx: Dictionary
		var home: Rect2
		if beats == 2:
			ctx = {"seed": 5, "cover": (covers[which[ev]] as SubViewport).get_texture(), "page_l": pl, "page_r": pr, "park": park, "spread": spread}
			home = park
			parked.texture = ctx["cover"]
		else:
			# a page turn: the right-hand page turns over to the left (its back is the left page)
			ctx = {"seed": 5, "cover": pr, "page_l": pl, "page_r": pr, "park": half, "spread": spread}
			home = half
			parked.texture = pr
		parked.position = home.position
		parked.size = home.size
		open.texture = whole
		open.position = spread.position
		open.size = spread.size
		parked.visible = true
		open.visible = false
		var i: int = await _film(dir, 0, secs, func() -> void:
			parked.visible = false
			var p: FxNotebookOpen = FxNotebookOpen.play(view, ctx, ev)
			p.finished.connect(func() -> void: open.visible = true))
		for k in OPEN_HOLD:
			await get_tree().process_frame
			await _snap(dir, i)
			i += 1
		var cctx: Dictionary = ctx.duplicate()
		cctx["close"] = true
		i = await _film(dir, i, secs, func() -> void:
			open.visible = false
			var p: FxNotebookOpen = FxNotebookOpen.play(view, cctx, ev)
			p.finished.connect(func() -> void: parked.visible = true))
		var real: String = "real" if ev == &"roster" else "lab"
		print("FAM_E_EVENT notebook_open %s %s %d %s" % [ev, o.tier, roundi(secs * 1000.0), real])
		await _frames(6)
	parked.queue_free()
	open.queue_free()
	for vp in vps:
		vp.queue_free()


# --- moment_outcome ---------------------------------------------------------------------------------------------

func _moment_outcome() -> void:
	var view: Control = game.view
	var words: Dictionary = {&"combat_loss": "LOST", &"raid_held": "STILL AT LARGE", &"raid_lost": "TARGET CAPTURED", &"level_up": "LEVEL UP",
		&"campaign_end": "CAMPAIGN WON"}
	var n: int = 0
	for ev in FxMomentOutcome.options().event_names().slice(1):
		var o: FxEventData = FxMomentOutcome.options().event_or_default(ev)
		var dir: String = _dir("moment_outcome", ev)
		FxMomentOutcome.clear_screen(view)  # the lab's new screen: a real view clears it when it is rebuilt
		var i: int = await _film(dir, 0, _secs(o), func() -> void:
			FxMomentOutcome.play(view, {"seed": 3 + n, "word": tr(words[ev]), "shake": view}, ev))
		n += 1
		var real: String = "real" if ev in [&"raid_held", &"raid_lost"] else "lab"
		print("FAM_E_EVENT moment_outcome %s %s %d %s" % [ev, o.tier, roundi(_secs(o) * 1000.0), real])
		await _frames(10)
