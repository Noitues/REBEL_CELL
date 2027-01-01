extends Node
## STFX1 capture (windowed only, via tools/run_windowed.py): one multi-piece sticker and one StickerButton go through
## rest / hover (0.5, 1.0, top-left) / lift / slam / dissolve, driven frame by frame (the state is stepped by hand, so the
## frames are exact). Writes frames to the folder given after "--" (`--out=<dir>`) and contact sheets.
## Usage: python tools/run_windowed.py --log <log> -- res://tools/dev/stfx1_capture.tscn -- --out=D:/rc_tmp/stfx1/frames

const CELL := Vector2(260, 220)
const CARD := Vector2(144, 144)

var _out: String = "D:/rc_tmp/stfx1/frames"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _card_tex() -> Texture2D:
	var img := Image.create(int(CARD.x), int(CARD.y), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in int(CARD.y):
		for x in int(CARD.x):
			var inside: bool = x >= 8 and x < CARD.x - 8 and y >= 8 and y < CARD.y - 8
			if inside:
				var k: float = float(y) / CARD.y
				img.set_pixel(x, y, Color(0.95 - 0.3 * k, 0.75 - 0.3 * k, 0.25 + 0.4 * k, 1.0))
	for i in 5:   # ink bars (the card's text)
		img.fill_rect(Rect2i(24, 30 + i * 18, 70 + (i % 3) * 14, 7), Color(0.1, 0.09, 0.14, 1.0))
	img.fill_rect(Rect2i(100, 14, 24, 24), Color(0.1, 0.09, 0.14, 1.0))   # a cost chip inside the body
	return ImageTexture.create_from_image(img)


func _frame(root: Control, name: String) -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [_out, name])
	return img


func _step(fx: StickerFx, ms: float) -> void:
	fx.set_process(false)
	fx.state.step(ms)
	fx.call("_refresh")


func _run() -> void:
	get_window().size = Vector2i(1280, 720)
	var bg := ColorRect.new()
	bg.color = Color(0.59, 0.57, 0.54)
	bg.size = Vector2(1280, 720)
	add_child(bg)
	var host := Control.new()
	host.size = CARD
	host.position = Vector2(60, 60)
	bg.add_child(host)
	var fx: StickerFx = StickerFx.attach(host)
	fx.set_texture(_card_tex(), Rect2(Vector2.ZERO, CARD))
	fx.set_process(false)
	await get_tree().process_frame
	var sheet: Array[Image] = []
	var steps: Array = [
		["rest", func() -> void: pass],
		["hover_tr_half", func() -> void: fx.hover_enter(Vector2(CARD.x * 0.8, 20)); _step(fx, 75.0)],
		["hover_tr_full", func() -> void: _step(fx, 100.0)],
		["lift", func() -> void: fx.set_lifted(true); _step(fx, 150.0)],
		["slam_fall", func() -> void: fx.execute(); _step(fx, 85.0)],
		["slam_impact", func() -> void: _step(fx, 75.0)],
		["dissolve_015", func() -> void: _step(fx, 130.0 + 0.15 * 520.0 - 160.0)],
		["dissolve_050", func() -> void: _step(fx, 0.35 * 520.0)],
		["dissolve_085", func() -> void: _step(fx, 0.35 * 520.0)],
	]
	for st: Array in steps:
		(st[1] as Callable).call()
		var img: Image = await _frame(bg, "hand_card_%02d_%s" % [sheet.size(), st[0]])
		sheet.append(img.get_region(Rect2i(0, 0, 360, 280)))
	# top-left corner (cursor entered the left half) on a fresh sticker
	var host2 := Control.new()
	host2.size = CARD
	host2.position = Vector2(700, 60)
	bg.add_child(host2)
	var fx2: StickerFx = StickerFx.attach(host2)
	fx2.set_texture(_card_tex(), Rect2(Vector2.ZERO, CARD))
	fx2.set_process(false)
	fx2.hover_enter(Vector2(10, 20))
	_step(fx2, 200.0)
	await _frame(bg, "hand_card_tl")
	# the code-drawn button
	var btn := StickerButton.new("SEND IT", Palette.NOTE_YELLOW, -2.0)
	btn.position = Vector2(700, 300)
	bg.add_child(btn)
	await get_tree().process_frame
	await get_tree().process_frame
	btn.fx.hover_enter(Vector2(btn.size.x * 0.8, 6))
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	btn.fx.set_process(false)
	_step(btn.fx, 200.0)
	await _frame(bg, "button_hover")
	btn.fx.set_lifted(true)
	_step(btn.fx, 200.0)
	await _frame(bg, "button_lift")
	var contact := Image.create(360 * sheet.size(), 280, false, Image.FORMAT_RGBA8)
	for i in sheet.size():
		contact.blit_rect(sheet[i], Rect2i(0, 0, 360, 280), Vector2i(360 * i, 0))
	contact.save_png("%s/hand_card_strip.png" % _out)
	print("STFX1_CAPTURE_DONE ", _out)
	get_tree().quit()
