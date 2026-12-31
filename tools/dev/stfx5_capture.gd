extends Node
## STFX5 capture (windowed only, via tools/run_windowed.py): SKIP GUIDE + an implant chip hover-peeled (min fold), a BLOCK sticker slam + dissolve
## (the player's own painter and scrub, stepped by hand), a title menu word (BREACH VerbSticker) hovered.
## Usage: python tools/run_windowed.py --log <log> -- res://tools/dev/stfx5_capture.tscn -- --out=D:/rc_tmp/stfx5/frames

var _out: String = "D:/rc_tmp/stfx5/frames"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _frame(name_: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])


func _settle(n: int = 6) -> void:
	for i in n:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _find_fx(n: Node) -> StickerFx:
	for c in n.get_children():
		if c is StickerFx:
			return c as StickerFx
	return null


func _find_vinyl(n: Node) -> VinylSticker:
	for c in n.get_children():
		if c is VinylSticker:
			return c as VinylSticker
		var r: VinylSticker = _find_vinyl(c)
		if r != null:
			return r
	return null


func _hover(fx: StickerFx, at: Vector2) -> void:
	fx.hover_enter(at)
	await _settle(4)
	fx.set_process(false)
	fx.state.step(200.0)
	fx.call("_refresh")


func _run() -> void:
	get_window().size = Vector2i(1280, 720)
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.18, 0.24)
	bg.size = Vector2(1280, 720)
	add_child(bg)
	var holder := Control.new()
	holder.scale = Vector2(6, 6)
	holder.position = Vector2(80, 60)
	bg.add_child(holder)
	var row: BIconRow = BIconRow.new().setup("neutral", Palette.CELL_PINK, "IMPLANT", "tip", Palette.TEXT_HI, 14)
	holder.add_child(row)
	var fx: StickerFx = _find_fx(row.get_child(0) as Control)
	await _settle()
	await _frame("implant_00_rest")
	await _hover(fx, Vector2(16, 4))
	await _frame("implant_01_hover_peel_minfold")
	fx.hover_exit()
	fx.state.step(400.0)
	fx.call("_refresh")
	holder.queue_free()
	var g := FwGuideOverlay.new()
	g.position = Vector2(300, 100)
	bg.add_child(g)
	g.scale = Vector2(1.5, 1.5)
	await _settle()
	g.skip_button.visible = true
	await _frame("skip_00_rest")
	await _hover(g.skip_fx, Vector2(150, 10))
	await _frame("skip_01_hover_peel_minfold")
	g.queue_free()
	await _settle(2)
	# BLOCK: the player's painter, scrubbed like FwSenditPlayer._sync_stickers does (slam at the contact, dissolve along the fade window).
	var stage := Control.new()
	stage.scale = Vector2(3, 3)
	stage.position = Vector2(300, 220)
	bg.add_child(stage)
	var face := Rect2(Vector2.ZERO, (FwSenditStickerArt.SLAB * 0.5 + Vector2.ONE * (FwKit.DIE_CUT_PX + 6.0)) * 2.0)
	var wv: Dictionary = FwWheelSvg.glyphs()["WV"]
	var col: Color = FwKit.type_colour("DEFEND")
	var st: Dictionary = {"wedge": 2, "t0": 1.0}
	var painter: Callable = func(ci: CanvasItem, origin: Vector2) -> void:
		FwSenditStickerArt.draw_sticker(ci, origin + face.get_center(), "BLOCK", col, Color(String(wv["paper"])), Color(String(wv["ink"])), 1.0, 1.0,
				FwSenditStickerArt.rng_for(st, 0, "sticker"), "wedge_DEFEND_ink")
	var bfx := StickerFx.new()
	stage.add_child(bfx)
	bfx.set_painter(painter, face)
	bfx.state.lift_k = 1.0
	await _settle(4)
	for step: Array in [["block_00_fall", 40.0, 0.0], ["block_01_impact", 110.0, 0.0], ["block_02_rest", 300.0, 0.0], ["block_03_dissolve_a", 330.0, 0.35], ["block_04_dissolve_b", 400.0, 0.7]]:
		bfx.scrub(float(step[1]), float(step[2]))
		await _settle(2)
		await _frame(String(step[0]))
	stage.queue_free()
	# Title: the BREACH verb (a clickable menu word) hovered.
	var v := VerbSticker.new("BREACH", VerbSticker.Fill.PINK, 64.0, -2.0, "breach")
	v.position = Vector2(500, 380)
	bg.add_child(v)
	await _settle(8)
	await _frame("title_00_rest")
	var vin: VinylSticker = v.vinyl
	if vin != null:
		vin.set_state(VinylSticker.State.HOVER)
		await _settle(6)
		if vin.fx != null:
			vin.fx.set_process(false)
			vin.fx.state.step(200.0)
			vin.fx.call("_refresh")
	await _frame("title_01_hover_peel")
	get_tree().quit()
