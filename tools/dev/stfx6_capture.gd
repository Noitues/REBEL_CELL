extends Node
## STFX6 capture (windowed only, via tools/run_windowed.py): a title verb press (slam, stays), a StickerButton press (slam, stays), an implant
## chip at rest and hover-peeled at 1x and at 3x (the snapshot is taken at the on-screen scale).
## Usage: python tools/run_windowed.py --log <log> -- res://tools/dev/stfx6_capture.tscn -- --out=D:/rc_tmp/stfx6/frames

var _out: String = "D:/rc_tmp/stfx6/frames"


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


## Stops the fx's own clock and sets the slam clock by hand (deterministic frames).
func _at(fx: StickerFx, ms: float) -> void:
	fx.set_process(false)
	fx.state.slam_ms = ms
	fx.call("_refresh")


func _slam_frames(tag: String, fx: StickerFx, press: Callable) -> void:
	fx.hover_enter(Vector2(10, 10))
	await _settle(6)
	fx.hover_exit()
	await _settle(4)
	await _frame(tag + "_00_rest")
	press.call()
	await _settle(1)
	for step: Array in [["01_fall", 45.0], ["02_squash", 110.0], ["03_rebound_dust", 170.0]]:
		_at(fx, float(step[1]))
		await _frame("%s_%s" % [tag, step[0]])
	fx.state.step(500.0)
	fx.call("_refresh")
	await _settle(3)
	print("STFX6 %s phase after slam: %d (0 = REST) visible fx: %s" % [tag, fx.state.phase, fx.visible])
	await _frame(tag + "_04_after_stays")


func _run() -> void:
	get_window().size = Vector2i(1280, 720)
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.18, 0.24)
	bg.size = Vector2(1280, 720)
	add_child(bg)
	var v := VerbSticker.new("BREACH", VerbSticker.Fill.PINK, 64.0, -2.0, "breach")
	v.position = Vector2(100, 80)
	bg.add_child(v)
	await _settle(8)
	var vin: VinylSticker = v.vinyl
	vin.set_state(VinylSticker.State.HOVER)
	await _settle(6)
	vin.set_state(VinylSticker.State.REST)
	await _settle(4)
	await _slam_frames("title", vin.fx, func() -> void: v.pressed.emit())
	v.queue_free()
	var b := StickerButton.new("RESPIN", Palette.NOTE_YELLOW, -2.0)
	b.position = Vector2(100, 300)
	b.scale = Vector2(2, 2)
	bg.add_child(b)
	await _settle(6)
	await _slam_frames("button", b.fx, func() -> void: b.pressed.emit())
	b.queue_free()
	for k: float in [1.0, 3.0]:
		var holder := Control.new()
		holder.scale = Vector2(k, k)
		holder.position = Vector2(700, 80 if k == 1.0 else 200)
		bg.add_child(holder)
		var row: BIconRow = BIconRow.new().setup("neutral", Palette.CELL_PINK, "IMPLANT", "tip", Palette.TEXT_HI, 14)
		holder.add_child(row)
		var fx: StickerFx = _find_fx(row.get_child(0) as Control)
		await _settle()
		await _frame("implant_%dx_00_rest" % int(k))
		fx.hover_enter(Vector2(16, 4))
		await _settle(4)
		fx.set_process(false)
		fx.state.step(200.0)
		fx.call("_refresh")
		await _frame("implant_%dx_01_hover_peel" % int(k))
		fx.hover_exit()
		fx.state.step(400.0)
		fx.call("_refresh")
		holder.queue_free()
	get_tree().quit()
