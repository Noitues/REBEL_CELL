extends Node
## STFX4 capture (windowed only, via tools/run_windowed.py): an implant / talent tag sticker (BIconRow) at rest and hover-peeled, the SKIP GUIDE sticker
## at rest and hover-peeled. The StickerFx states are stepped by hand.
## Usage: python tools/run_windowed.py --log <log> -- res://tools/dev/stfx4_capture.tscn -- --out=D:/rc_tmp/stfx4/frames

var _out: String = "D:/rc_tmp/stfx4/frames"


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
	var icon: Control = row.get_child(0) as Control
	var fx: StickerFx = _find_fx(icon)
	await _settle()
	await _frame("implant_00_rest")
	fx.hover_enter(Vector2(16, 4))
	await _settle(4)
	fx.set_process(false)
	fx.state.step(200.0)
	fx.call("_refresh")
	await _frame("implant_01_hover_peel")
	fx.hover_exit()
	fx.state.step(400.0)
	fx.call("_refresh")
	var g := FwGuideOverlay.new()
	g.position = Vector2(300, 100)
	bg.add_child(g)
	g.scale = Vector2(1.5, 1.5)
	await _settle()
	g.skip_button.visible = true
	await _frame("skip_00_rest")
	g.skip_fx.hover_enter(Vector2(150, 10))
	await _settle(4)
	g.skip_fx.set_process(false)
	g.skip_fx.state.step(200.0)
	g.skip_fx.call("_refresh")
	await _frame("skip_01_hover_peel")
	get_tree().quit()
