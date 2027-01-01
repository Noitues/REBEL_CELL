extends Node
## STFX3 capture (windowed only, via tools/run_windowed.py): a rare reward sticker (rest, hover peel, lifted, rarity ring inside the rim), a
## holo verb sticker's hover peel (the VinylSticker overlay), the level-up offer tile. The StickerFx states are stepped by hand.
## Usage: python tools/run_windowed.py --log <log> -- res://tools/dev/stfx3_capture.tscn -- --out=D:/rc_tmp/stfx3/frames

var _out: String = "D:/rc_tmp/stfx3/frames"
var _bg: ColorRect = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _frame(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name])


func _step(fx: StickerFx, ms: float) -> void:
	fx.set_process(false)
	fx.state.step(ms)
	fx.call("_refresh")


func _settle(fx: StickerFx) -> void:
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	fx.set_process(false)


func _run() -> void:
	get_window().size = Vector2i(1280, 720)
	_bg = ColorRect.new()
	_bg.color = Color(0.86, 0.83, 0.76)
	_bg.size = Vector2(1280, 720)
	add_child(_bg)
	var K: TakeoverContent = TakeoverContent.shared()
	var picks: Array[String] = []
	for k in K.cards.keys():
		var d: BCardData = K.card(String(k))
		if d != null and (d.rarity5 if d.rarity5 != "" else d.rarity).to_lower() in ["rare", "epic"]:
			picks.append(String(k))
		if picks.size() >= 2:
			break
	var stickers: Array[BRewardSticker] = []
	for i in picks.size():
		var st := BRewardSticker.new().setup(picks[i], 0, K.card(picks[i]), Vector2(200, 160))
		st.position = Vector2(60 + i * 260, 60)
		_bg.add_child(st)
		stickers.append(st)
	await _settle(stickers[0].fx)
	await _frame("reward_00_rest")
	var s0: BRewardSticker = stickers[0]
	s0.fx.hover_enter(Vector2(170, 40))
	await _settle(s0.fx)
	_step(s0.fx, 200.0)
	await _frame("reward_01_hover_peel")
	s0.set_selected(true)
	_step(s0.fx, 200.0)
	await _frame("reward_02_selected_lift")
	s0.fx.execute()
	_step(s0.fx, 160.0)
	await _frame("reward_03_dissolve")
	# a holo verb sticker's hover peel (the kit overlay on the VinylSticker)
	var hs := HoloSticker.word("LEAVE", VinylSticker.Fill.PINK, 1.0, 40)
	hs.position = Vector2(100, 380)
	_bg.add_child(hs)
	for i in 6:
		await get_tree().process_frame
	await _frame("holo_00_rest")
	hs.sticker.set_state(VinylSticker.State.HOVER)
	for i in 6:
		await get_tree().process_frame
	if hs.sticker.fx != null:
		hs.sticker.fx.set_process(false)
		_step(hs.sticker.fx, 200.0)
	await _frame("holo_01_hover_peel")
	print("STFX3_CAPTURE_DONE ", _out, " ", picks)
	get_tree().quit()
